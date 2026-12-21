using System;
using System.IO;
using Emlang.CodeGen;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.Text;

namespace Emlang.Generators;

/// <summary>One participating spec as the compiler hands it over: its text and path, the
/// project's mode, the per-consumer facts, and the rules `.emlang.yaml` ignores (joined, so
/// that the value compares by content and the incremental pipeline can cache it).</summary>
internal readonly record struct SpecInput(string Yaml, string SpecPath, string Mode, EmitTarget Target, string IgnoredRules);

/// <summary>
/// Shared plumbing for both generators. A spec participates by carrying EmlangPrefix
/// metadata on its AdditionalFiles item (Directory.Build.props makes it compiler-visible);
/// the namespace is the per-file EmlangNamespace override or the project's RootNamespace.
/// Mode is the project-level EmlangEmit gate (absent = "surface"; tests projects set
/// "tests" and get SpecTests instead of records). The linter's configuration takes part as
/// an AdditionalFiles item of its own, `.emlang.yaml`.
///
/// A spec is read once, through the Emlang library (<see cref="SpecReading"/>), and what the
/// library's linter finds is reported on the line of the spec it is about: an error stops
/// the build, a warning is a warning of the compiler like any other (ADR 025).
/// </summary>
internal static class EmlangEmit
{
    internal static IncrementalValuesProvider<SpecInput> Specs(IncrementalGeneratorInitializationContext context)
    {
        var ignoredRules = context.AdditionalTextsProvider
            .Where(static text => Path.GetFileName(text.Path) == SpecReading.ConfigurationFile)
            .Select(static (text, ct) => string.Join(",", SpecReading.IgnoredRules(text.GetText(ct)?.ToString())))
            .Collect()
            .Select(static (all, _) => string.Join(",", all));

        return context.AdditionalTextsProvider
            .Where(static text => text.Path.EndsWith(".em.yaml", StringComparison.OrdinalIgnoreCase))
            .Combine(context.AnalyzerConfigOptionsProvider)
            .Combine(ignoredRules)
            .Select(static (input, ct) =>
            {
                var ((text, provider), ignored) = input;
                var options = provider.GetOptions(text);
                if (!options.TryGetValue("build_metadata.AdditionalFiles.EmlangPrefix", out var prefix)
                    || prefix.Length == 0)
                    return (SpecInput?)null;

                if (!options.TryGetValue("build_metadata.AdditionalFiles.EmlangNamespace", out var ns)
                    || ns.Length == 0)
                    provider.GlobalOptions.TryGetValue("build_property.RootNamespace", out ns);

                var mode = provider.GlobalOptions.TryGetValue("build_property.EmlangEmit", out var emit)
                    && emit.Length > 0 ? emit : "surface";

                return new SpecInput(
                    text.GetText(ct)?.ToString() ?? string.Empty,
                    text.Path,
                    mode,
                    new EmitTarget(ns ?? string.Empty, prefix, Path.GetFileName(text.Path)),
                    ignored);
            })
            .Where(static spec => spec is not null)
            .Select(static (spec, _) => spec!.Value);
    }

    /// <summary>Reads the spec and reports every finding. Null when the text is not an emlang
    /// document: there is then nothing to emit, and the diagnostic says why.</summary>
    internal static EmSpec? Read(SourceProductionContext production, SpecInput input)
    {
        var reading = SpecReading.Of(
            input.Yaml, input.IgnoredRules.Split([','], StringSplitOptions.RemoveEmptyEntries));
        foreach (var finding in reading.Findings)
            production.ReportDiagnostic(Diagnostic.Create(Descriptor(finding), Place(input.SpecPath, finding), finding.Message));
        return reading.Spec;
    }

    private static readonly DiagnosticDescriptor Unreadable = Rule(
        SpecFinding.Unreadable, "The spec is not an emlang document", DiagnosticSeverity.Error);

    private static readonly DiagnosticDescriptor LintError = Rule(
        SpecFinding.LintError, "The spec does not lint", DiagnosticSeverity.Error);

    private static readonly DiagnosticDescriptor LintWarning = Rule(
        SpecFinding.LintWarning, "The linter warns about the spec", DiagnosticSeverity.Warning);

    private static readonly DiagnosticDescriptor Convention = Rule(
        SpecFinding.Convention, "The generator has no convention for the spec", DiagnosticSeverity.Error);

    private static DiagnosticDescriptor Rule(string id, string title, DiagnosticSeverity severity) =>
        new(id, title, "{0}", "emlang", severity, isEnabledByDefault: true);

    private static DiagnosticDescriptor Descriptor(SpecFinding finding) => finding.Id switch
    {
        SpecFinding.Unreadable => Unreadable,
        SpecFinding.LintError => LintError,
        SpecFinding.LintWarning => LintWarning,
        _ => Convention,
    };

    /// <summary>The line of the spec file the finding is about (the library counts from 1,
    /// the compiler from 0), so the build output and the editor point into the spec.</summary>
    private static Location Place(string specPath, SpecFinding finding)
    {
        var position = new LinePosition(Math.Max(finding.Line - 1, 0), Math.Max(finding.Column - 1, 0));
        return Location.Create(specPath, default, new LinePositionSpan(position, position));
    }
}

/// <summary>
/// Thin analyzer wrapper over Emlang.CodeGen: each participating spec gets its stratum-1
/// Commands/Events/Errors plus the Decider Evolve/Decide switch skeletons, with the guards
/// and the phase folding of the declared lifecycle (ADR 022), and the declarations the spec
/// makes: the enums and records of `types:`, the state record and the view records (ADR 030).
/// All of it is emitted straight into the compilation (obj/, never disk). Correctness lives
/// in SurfaceEmitterTests' comparer round-trip, DeciderEmitterTests and TypesEmitterTests —
/// this class only routes text.
/// </summary>
[Generator]
public sealed class EmlangRecordsGenerator : IIncrementalGenerator
{
    public void Initialize(IncrementalGeneratorInitializationContext context)
    {
        context.RegisterSourceOutput(EmlangEmit.Specs(context), static (production, input) =>
        {
            if (input.Mode != "surface" || EmlangEmit.Read(production, input) is not { } spec)
                return;
            production.AddSource("Commands.g.cs", SurfaceEmitter.Emit(input.Target, spec, 'c'));
            production.AddSource("Events.g.cs", SurfaceEmitter.Emit(input.Target, spec, 'e'));
            production.AddSource("Errors.g.cs", SurfaceEmitter.Emit(input.Target, spec, 'x'));
            production.AddSource("Decider.g.cs", DeciderEmitter.Emit(input.Target, spec));
            production.AddSource(TypesEmitter.TypesFile, TypesEmitter.EmitTypes(input.Target, spec));
            if (TypesEmitter.EmitState(input.Target, spec) is { } state)
                production.AddSource(TypesEmitter.StateFile, state);
            if (TypesEmitter.EmitViews(input.Target, spec) is { } views)
                production.AddSource(TypesEmitter.ViewsFile, views);
        });
    }
}
