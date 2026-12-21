using System.Collections.Immutable;
using System.Diagnostics.CodeAnalysis;
using AwesomeAssertions;
using Emlang.CodeGen;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Microsoft.CodeAnalysis.Diagnostics;
using Microsoft.CodeAnalysis.Text;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// The two generators as the compiler runs them (ADR 025): a spec and the linter's
/// configuration come in as AdditionalFiles, generated sources and diagnostics go out. What a
/// broken spec says in the build output is decided here: the id, the severity, the message,
/// and the file and line of the SPEC it points at.
/// </summary>
public class GeneratorTests
{
    private const string SpecPath = "/repo/specs/blindbudet.em.yaml";

    private sealed class Text(string path, string content) : AdditionalText
    {
        public override string Path => path;

        public override SourceText GetText(CancellationToken cancellationToken = default) => SourceText.From(content);
    }

    private sealed class Options(IReadOnlyDictionary<string, string> values) : AnalyzerConfigOptions
    {
        public override bool TryGetValue(string key, [NotNullWhen(true)] out string? value) =>
            values.TryGetValue(key, out value);
    }

    /// <summary>What Directory.Build.props and a consuming csproj make visible to the compiler:
    /// the EmlangPrefix metadata on the spec, the RootNamespace and the EmlangEmit mode.</summary>
    private sealed class Provider(string mode) : AnalyzerConfigOptionsProvider
    {
        private static readonly Options None = new(new Dictionary<string, string>());

        public override AnalyzerConfigOptions GlobalOptions { get; } = new Options(new Dictionary<string, string>
        {
            ["build_property.RootNamespace"] = mode == "tests" ? "Blindbudet.Domain.Tests" : "Blindbudet.Domain",
            ["build_property.EmlangEmit"] = mode == "tests" ? "tests" : "",
        });

        public override AnalyzerConfigOptions GetOptions(SyntaxTree tree) => None;

        public override AnalyzerConfigOptions GetOptions(AdditionalText textFile) =>
            textFile.Path == SpecPath
                ? new Options(new Dictionary<string, string> { ["build_metadata.AdditionalFiles.EmlangPrefix"] = "Auction" })
                : None;
    }

    private static GeneratorDriverRunResult Run(string spec, string mode = "surface", bool configured = true)
    {
        var texts = new List<AdditionalText> { new Text(SpecPath, spec) };
        if (configured)
            texts.Add(new Text("/repo/" + SpecReading.ConfigurationFile, Fixture.LintConfiguration));
        return CSharpGeneratorDriver.Create(
                [new EmlangRecordsGenerator().AsSourceGenerator(), new EmlangTestsGenerator().AsSourceGenerator()],
                texts,
                new CSharpParseOptions(LanguageVersion.Preview),
                new Provider(mode))
            .RunGenerators(CSharpCompilation.Create("probe"), TestContext.Current.CancellationToken)
            .GetRunResult();
    }

    private static string Blindbudet => Fixture.Spec(Fixture.Blindbudet);

    private static IEnumerable<string> Files(GeneratorDriverRunResult result) =>
        result.Results.SelectMany(r => r.GeneratedSources).Select(s => s.HintName);

    [Fact]
    public void A_domain_project_gets_the_surface_the_decider_and_the_declarations_and_no_diagnostic()
    {
        var result = Run(Blindbudet);

        Files(result).Should().Equal(
            "Commands.g.cs", "Events.g.cs", "Errors.g.cs", "Decider.g.cs", "Types.g.cs", "State.g.cs", "Views.g.cs");
        result.Diagnostics.Should().BeEmpty();
    }

    [Fact]
    public void A_tests_project_gets_the_spec_tests_and_the_histories_and_no_diagnostic()
    {
        var result = Run(Blindbudet, mode: "tests");

        Files(result).Should().Equal("SpecTests.g.cs", "Histories.g.cs");
        result.Diagnostics.Should().BeEmpty();
    }

    /// <summary>In tests mode the target's namespace is the tests project's RootNamespace.</summary>
    [Fact]
    public void The_histories_the_generator_emits_are_what_the_emitter_returns()
    {
        var histories = Run(Blindbudet, mode: "tests").Results.SelectMany(r => r.GeneratedSources).Single(s => s.HintName == "Histories.g.cs");

        histories.SourceText.ToString().Should().Be(HistoriesEmitter.Emit(
            Fixture.Blindbudet with { Namespace = "Blindbudet.Domain.Tests" }, Fixture.Model(Fixture.Blindbudet)));
    }

    [Fact]
    public void What_the_generators_emit_is_what_the_emitters_return()
    {
        var spec = Fixture.Model(Fixture.Blindbudet);

        var decider = Run(Blindbudet).Results.SelectMany(r => r.GeneratedSources).Single(s => s.HintName == "Decider.g.cs");

        decider.SourceText.ToString().Should().Be(DeciderEmitter.Emit(Fixture.Blindbudet, spec));
    }

    /// <summary>The declarations of the spec (ADR 030) reach the compilation as the emitter
    /// returns them: the enums and records of `types:`, the state, the views.</summary>
    [Fact]
    public void The_declarations_the_generator_emits_are_what_the_emitter_returns()
    {
        var spec = Fixture.Model(Fixture.Blindbudet);

        var sources = Run(Blindbudet).Results.SelectMany(r => r.GeneratedSources).ToDictionary(s => s.HintName, s => s.SourceText.ToString());

        sources[TypesEmitter.TypesFile].Should().Be(TypesEmitter.EmitTypes(Fixture.Blindbudet, spec));
        sources[TypesEmitter.StateFile].Should().Be(TypesEmitter.EmitState(Fixture.Blindbudet, spec));
        sources[TypesEmitter.ViewsFile].Should().Be(TypesEmitter.EmitViews(Fixture.Blindbudet, spec));
    }

    [Theory]
    [InlineData("surface")]
    [InlineData("tests")]
    public void A_lint_error_is_a_compiler_error_on_the_line_of_the_spec(string mode)
    {
        var spec = Fixture.Edit(Blindbudet, "          lots: Lot[] ", "          lots: Lott[] ");

        var diagnostic = Run(spec, mode).Diagnostics.Should().ContainSingle().Subject;

        diagnostic.Id.Should().Be("EM0002");
        diagnostic.Severity.Should().Be(DiagnosticSeverity.Error);
        diagnostic.GetMessage().Should().Be(
            "em-type-unknown: prop 'lots' of event 'AuctionOpened' names the type 'Lott', which `types:` does not declare");
        var place = diagnostic.Location.GetLineSpan();
        place.Path.Should().Be(SpecPath);
        (place.StartLinePosition.Line + 1).Should().Be(Fixture.LineOf(spec, "lots: Lott[]"));
        (place.StartLinePosition.Character + 1).Should().Be(11, "the column of the prop");
    }

    /// <summary>The model exists, so the sources are still emitted: the one error in the
    /// output is the finding, not the hundred that the missing types would cause.</summary>
    [Fact]
    public void A_spec_that_does_not_lint_still_gets_its_sources()
    {
        var spec = Fixture.Edit(Blindbudet, "        during: absent\n", "");

        var result = Run(spec);

        Files(result).Should().HaveCount(7);
        result.Diagnostics.Should().Contain(d => d.Id == "EM0002" && d.GetMessage().StartsWith("em-lifecycle-missing: "));
    }

    [Fact]
    public void A_text_that_is_no_emlang_document_is_one_error_and_no_source()
    {
        var spec = Fixture.Edit(Blindbudet, "\n      - c: OpenAuction\n", "\n      - c: OpenAuction: [\n");

        var result = Run(spec);

        Files(result).Should().BeEmpty();
        var diagnostic = result.Diagnostics.Should().ContainSingle().Subject;
        diagnostic.Id.Should().Be("EM0001");
        diagnostic.Severity.Should().Be(DiagnosticSeverity.Error);
        diagnostic.Location.GetLineSpan().Path.Should().Be(SpecPath);
    }

    /// <summary>The build says what `em lint` says: with the repository's `.emlang.yaml` among
    /// the AdditionalFiles its one ignored rule is silent, without it the rule warns.</summary>
    [Fact]
    public void A_lint_warning_is_a_compiler_warning_unless_the_configuration_ignores_its_rule()
    {
        Run(Blindbudet, configured: true).Diagnostics.Should().BeEmpty();

        var warnings = Run(Blindbudet, configured: false).Diagnostics;

        warnings.Should().HaveCount(7);
        warnings.Should().OnlyContain(d =>
            d.Id == "EM0003" && d.Severity == DiagnosticSeverity.Warning
            && d.GetMessage().StartsWith("em-view-prop-untraced: ")
            && d.Location.GetLineSpan().Path == SpecPath);
    }

    [Fact]
    public void A_spec_without_the_prefix_metadata_does_not_take_part()
    {
        var result = CSharpGeneratorDriver.Create(
                [new EmlangRecordsGenerator().AsSourceGenerator()],
                ImmutableArray.Create<AdditionalText>(new Text("/repo/specs/other.em.yaml", Blindbudet)),
                new CSharpParseOptions(LanguageVersion.Preview),
                new Provider("surface"))
            .RunGenerators(CSharpCompilation.Create("probe"), TestContext.Current.CancellationToken)
            .GetRunResult();

        Files(result).Should().BeEmpty();
        result.Diagnostics.Should().BeEmpty();
    }
}
