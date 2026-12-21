using System;
using System.Collections.Generic;
using System.Linq;
using Emlang.Linting;

namespace Emlang.CodeGen;

/// <summary>
/// One thing the build has to say about a spec, with the place in the spec it is about. The
/// generator reports each as a compiler diagnostic on that line of the spec file.
/// </summary>
public sealed record SpecFinding(string Id, bool IsError, string Message, int Line, int Column)
{
    /// <summary>The text is not an emlang document: nothing can be generated from it.</summary>
    public const string Unreadable = "EM0001";

    /// <summary>A finding of error severity of the dialect's linter.</summary>
    public const string LintError = "EM0002";

    /// <summary>A finding of warning severity of the dialect's linter.</summary>
    public const string LintWarning = "EM0003";

    /// <summary>The document is valid emlang, and this application's generator has no
    /// convention for what it declares.</summary>
    public const string Convention = "EM0004";
}

/// <summary>
/// A spec as the generator sees it (ADR 025): read ONCE, by the Emlang library, and judged
/// by the library's linter. The generator has no reader and no rules of its own: Spec is the
/// library's model (null when the text is not an emlang document), and Findings is what
/// `em lint` prints for the same text and the same ignored rules, plus what this
/// application's conventions cannot take. A spec that does not lint does not build.
/// </summary>
public sealed record SpecReading(EmSpec? Spec, IReadOnlyList<SpecFinding> Findings)
{
    public static SpecReading Of(string yaml, IEnumerable<string>? ignoredRules = null)
    {
        try
        {
            return Read(yaml, ignoredRules);
        }
        catch (Exception crashed)
        {
            return new SpecReading(null, [Crashed(crashed)]);
        }
    }

    /// <summary>The linter's configuration of the repository, an AdditionalFiles item beside
    /// the spec: the build ignores the rules that `em lint` ignores.</summary>
    public const string ConfigurationFile = ".emlang.yaml";

    /// <summary>The rules the configuration tells the linter to ignore (`lint: ignore:`), read
    /// by the library's own reader of that file, the one the `em` CLI uses. Nothing is ignored
    /// when there is no configuration, when it names no rule, or when it cannot be read: a
    /// finding too many is seen, a finding too few is not.</summary>
    public static IReadOnlyList<string> IgnoredRules(string? configuration)
    {
        if (string.IsNullOrWhiteSpace(configuration))
            return [];
        try
        {
            return LintConfig.Parse(configuration!).Ignore;
        }
        catch (FormatException)
        {
            return [];
        }
    }

    /// <summary>The library refuses a text with an EmSyntaxException, and that is a finding
    /// like any other. Anything else it throws is a defect of the library: said as one error
    /// of the build with what was thrown, since a generator that dies says CS8785 and nothing
    /// about the spec.</summary>
    private static SpecFinding Crashed(Exception crashed) => new(
        SpecFinding.Unreadable,
        true,
        $"the Emlang library failed on this document ({crashed.GetType().Name}: {crashed.Message}); that is a defect of the library and not a finding about the spec, and nothing is generated from it",
        1,
        1);

    private static SpecReading Read(string yaml, IEnumerable<string>? ignoredRules)
    {
        EmDocument document;
        try
        {
            document = EmAst.Parse(yaml);
        }
        catch (EmSyntaxException refused)
        {
            return new SpecReading(null, [Unreadable(refused)]);
        }

        var findings = Linter.Lint(document, ignoredRules)
            .Where(issue => issue.Severity != LintSeverity.Info)
            .Select(Finding)
            .ToList();
        var spec = EmSpec.Of(document);
        findings.AddRange(Conventions(spec));
        return new SpecReading(spec, findings);
    }

    private static SpecFinding Finding(LintIssue issue) =>
        issue.Severity == LintSeverity.Error
            ? new SpecFinding(SpecFinding.LintError, true, $"{issue.Rule}: {issue.Message}", issue.Line, issue.Column)
            : new SpecFinding(SpecFinding.LintWarning, false, $"{issue.Rule}: {issue.Message}", issue.Line, issue.Column);

    /// <summary>Where the library says a text stops being a document: a refusal of the
    /// dialect's structure and a YAML syntax error alike carry their line and column.</summary>
    private static SpecFinding Unreadable(EmSyntaxException refused) =>
        new(SpecFinding.Unreadable, true, refused.Message, Math.Max(refused.Line, 1), Math.Max(refused.Column, 1));

    /// <summary>What the emitters assume and the dialect does not: one decision model per
    /// spec, and a `phase` prop on it. The generated decider tells absent from every other
    /// position by the phase, so a model without one could only be emitted unguarded. And no
    /// default on that prop: the empty state is the model in `absent`, and the generated state
    /// record starts its phase at the sentinel of that position (ADR 030).</summary>
    private static IEnumerable<SpecFinding> Conventions(EmSpec spec)
    {
        var states = spec.Elements.Where(e => e.Kind == 's').ToList();
        foreach (var second in states.Skip(1))
            yield return new SpecFinding(
                SpecFinding.Convention,
                true,
                $"this application generates one decider per spec: s: {second.Name} is a second decision model beside s: {states[0].Name}",
                second.Line,
                second.Column);
        if (!spec.Elements.Any(e => e.Kind == 'c'))
            yield break;
        foreach (var state in states.Where(s => s.Fields.All(f => f.Name != "phase")))
            yield return new SpecFinding(
                SpecFinding.Convention,
                true,
                $"s: {state.Name} has no `phase` prop: the generated decider dispatches on the phase, and this application has no convention for telling absent from present on a model without phases",
                state.Line,
                state.Column);
        foreach (var phase in states.SelectMany(s => s.Fields).Where(f => f.Name == "phase" && f.Default is not null))
            yield return new SpecFinding(
                SpecFinding.Convention,
                true,
                $"the `phase` prop has the default `{phase.Default}`: the empty state is the model in `absent`, which is no value of the phase enum, and the generated state starts at the sentinel of that position",
                phase.Line,
                phase.Column);
    }
}
