using AwesomeAssertions;
using Emlang.CodeGen;

namespace Emlang.Generators.Tests;

/// <summary>
/// The three kvissig game specs, FROZEN as fixtures: they update deliberately, never
/// automatically, when the source repo's specs change. The EmitTargets mirror what the
/// consuming projects declare as AdditionalFiles metadata (EmlangPrefix + RootNamespace).
/// </summary>
internal static class Fixture
{
    internal static readonly EmitTarget MerEllerMindre =
        new("MerEllerMindre.Domain", "Game", "mer-eller-mindre.em.yaml");

    internal static readonly EmitTarget Blindbudet =
        new("Blindbudet.Domain", "Auction", "blindbudet.em.yaml");

    internal static readonly EmitTarget TankTillTusen =
        new("TankTillTusen.Domain", "Tank", "tank-till-tusen.em.yaml");

    internal static readonly IReadOnlyList<EmitTarget> Games = [Blindbudet, MerEllerMindre, TankTillTusen];

    internal static EmitTarget Game(string prefix) => Games.Single(t => t.Prefix == prefix);

    internal static string Spec(EmitTarget target) =>
        File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "fixtures", target.SpecFile));

    /// <summary>The spec as the generator reads it: through the Emlang library, and nothing else.</summary>
    internal static EmSpec Model(EmitTarget target) => EmParser.Parse(Spec(target));

    /// <summary>The repository's `.emlang.yaml` as text (linked, never copied): what the six
    /// consuming projects hand the generator beside their spec.</summary>
    internal static string LintConfiguration =>
        File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "fixtures", SpecReading.ConfigurationFile));

    /// <summary>The rules the repository's configuration ignores, for the build as for `em lint`.</summary>
    internal static IReadOnlyList<string> IgnoredRules => SpecReading.IgnoredRules(LintConfiguration);

    /// <summary>The hand-written decide/evolve bodies of a game, as text (linked, never copied).</summary>
    internal static string Bodies(EmitTarget target) => HandWritten(target)["Decider.Impl.cs"];

    /// <summary>The hand-written sources of a Domain project, as text (linked, never copied),
    /// by file name: everything of the project that is not generated.</summary>
    internal static IReadOnlyDictionary<string, string> HandWritten(EmitTarget target) =>
        Directory.GetFiles(Path.Combine(AppContext.BaseDirectory, "domain", target.Namespace), "*.cs")
            .ToDictionary(path => Path.GetFileName(path), File.ReadAllText);

    /// <summary>The generator's own sources as text (linked, never copied), by file name.</summary>
    internal static IReadOnlyDictionary<string, string> GeneratorSources =>
        Directory.GetFiles(Path.Combine(AppContext.BaseDirectory, "generator"), "*.cs", SearchOption.AllDirectories)
            .ToDictionary(path => Path.GetFileName(path), File.ReadAllText);

    /// <summary>The 1-based line of the first occurrence of a text: where a finding about it stands.</summary>
    internal static int LineOf(string text, string marker)
    {
        var at = text.IndexOf(marker, StringComparison.Ordinal);
        at.Should().BeGreaterThanOrEqualTo(0, "the text holds '{0}'", marker);
        return text.Take(at).Count(ch => ch == '\n') + 1;
    }

    /// <summary>Replaces a text that stands exactly once: a mutation of a fixture that silently
    /// matched nothing would test the unmutated spec.</summary>
    internal static string Edit(string text, string written, string instead)
    {
        var first = text.IndexOf(written, StringComparison.Ordinal);
        first.Should().BeGreaterThanOrEqualTo(0, "the text holds '{0}'", written);
        text.IndexOf(written, first + 1, StringComparison.Ordinal).Should().Be(-1, "'{0}' stands once", written);
        return text.Replace(written, instead);
    }
}
