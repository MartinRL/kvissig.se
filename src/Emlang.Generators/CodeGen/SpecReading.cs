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
    public static SpecReading Of(string yaml, IEnumerable<string>? ignoredRules = null) =>
        Guarded(() => Read(yaml, ignoredRules));

    /// <summary>A reading, or the one finding that says the library threw while it was made
    /// (<see cref="Crashed"/>). No document is known to make it throw; the day one does, the
    /// build says which and nothing else dies.</summary>
    public static SpecReading Guarded(Func<SpecReading> read)
    {
        try
        {
            return read();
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
        if (!findings.Any(finding => finding.IsError))
            findings.AddRange(Undeclared(spec));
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
    /// position by the phase, so a model without one could only be emitted unguarded. And a
    /// derived prop that takes arguments names them: the generated state record declares the
    /// member (ADR 030), and a member needs the names of its parameters.</summary>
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
        foreach (var derived in spec.Models.SelectMany(model => model.Derived).Where(d => d.Signature is { Parameters.Count: > 0, Names: null }))
            yield return new SpecFinding(
                SpecFinding.Convention,
                true,
                $"derived prop '{derived.Name}' does not name its parameters (`{derived.Signature}`): the generated state record declares the member, and a member needs them. Write `T1 name1, ..., Tn nameN -> T`",
                derived.Line,
                derived.Column);
        if (!spec.Elements.Any(e => e.Kind == 'c'))
            yield break;
        foreach (var state in states.Where(s => s.Fields.All(f => f.Name != "phase")))
            yield return new SpecFinding(
                SpecFinding.Convention,
                true,
                $"s: {state.Name} has no `phase` prop: the generated decider dispatches on the phase, and this application has no convention for telling absent from present on a model without phases",
                state.Line,
                state.Column);
    }

    /// <summary>A command the document answers in no way in some position: neither taken nor
    /// refused there. The linter says so first (`em-lifecycle-missing`, an error), and this is
    /// asked only of a document the linter passed: it speaks where the configuration ignores
    /// that rule, and the generated guard would have an arm with nothing to write in it.</summary>
    private static IEnumerable<SpecFinding> Undeclared(EmSpec spec)
    {
        if (GuardedModel.Of(spec) is not { } guarded)
            yield break;
        foreach (var command in spec.Elements.Where(e => e.Kind == 'c'))
            if (guarded.Undeclared(command.Name) is { Count: > 0 } positions)
                yield return new SpecFinding(
                    SpecFinding.Convention,
                    true,
                    $"c: {command.Name} is neither taken nor refused in {string.Join(", ", positions)}: the generated decider guards every command in every position, and this application has no convention for a position the lifecycle leaves undeclared",
                    command.Line,
                    command.Column);
    }
}
