using AwesomeAssertions;
using Emlang.CodeGen;
using Emlang.Linting;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// The tests-stratum rules: value materialization one by one (each a counted rule, like
/// CSharpTests), content spot-checks on the emitted tank text, and the coverage
/// invariant — every spec test becomes exactly one [Fact], all three games, and the only
/// other facts are the refused cells of the declared lifecycle (LifecycleFactsTests).
/// A value is read by the library (EmValues.Read, the reader the linter uses) and written as
/// C# by the emitter (TestsEmitter.Render): each row below goes through both.
/// </summary>
public class TestsEmitterTests
{
    /// <summary>The names the rows below are read against.</summary>
    private static readonly EmTypes Types = EmParser.Parse("""
        types:
          Direction: mer | mindre
          Difficulty: familj | klassisk | svår
          Solution: { answerIndex: int }
        slices:
          Board:
            - v: Nothing
        """).Types;

    private static EmType Declared(string annotation) => EmTypeSyntax.ParseProp(annotation, Types.Resolve, out _)!.Type;

    private static EmScalarValue Scalar(string raw) => new(raw, IsQuoted: false, IsNull: raw == "null", 1, 1);

    /// <summary>A scalar as a scenario writes it, read against the annotation by the library and
    /// written as C# by the emitter. Null: this application writes no C# for the reading.</summary>
    private static string? Rendered(string annotation, string raw, bool inThen = false) =>
        TestsEmitter.Render(EmValues.Read(Scalar(raw), Declared(annotation), Types, pins: inThen), Declared(annotation));

    [Theory]
    [InlineData("string", "Martin", "\"Martin\"")]
    [InlineData("int", "0", "0")]
    [InlineData("int (0..)", "-1", "-1")]
    [InlineData("bool", "true", "true")]
    [InlineData("int?", "null", "(int?)null")]
    [InlineData("int?", "20", "(int?)20")]
    [InlineData("int (1..)?", "20", "(int?)20")]
    [InlineData("decimal", "12.5", "12.5m")]
    [InlineData("decimal (0..)", "-5", "-5m")]
    [InlineData("byte", "42", "(byte)42")]
    [InlineData("byte (0..100)", "42", "(byte)42")]
    [InlineData("Difficulty", "klassisk", "Difficulty.Klassisk")]
    [InlineData("Guid", "gameId", "Fixtures.GameId")]
    [InlineData("DateTimeOffset", "openedAt", "Fixtures.OpenedAt")]
    [InlineData("Solution", "solHit", "Fixtures.SolHit")]
    public void Scalar_materializes_by_the_declared_type(string annotation, string raw, string expected) =>
        Rendered(annotation, raw).Should().Be(expected);

    /// <summary>The dialect: a bare word that is no literal names a fixture of the application,
    /// on any type but a string and an enum. A string takes every text as its value.</summary>
    [Theory]
    [InlineData("int", "deckSize", "Fixtures.DeckSize")]
    [InlineData("decimal (0..)", "bigBid", "Fixtures.BigBid")]
    [InlineData("bool", "yes", "Fixtures.Yes")]
    [InlineData("string", "unknown", "\"unknown\"")]
    [InlineData("string", "42", "\"42\"")]
    public void A_bare_word_that_is_no_literal_names_a_fixture_except_on_a_string(string annotation, string raw, string expected) =>
        Rendered(annotation, raw).Should().Be(expected);

    /// <summary>An optional is cast to its nullable type, so that the anonymous pin it stands
    /// in has the type of the member it is compared with.</summary>
    [Theory]
    [InlineData("Direction?", "mer", "(Direction?)Direction.Mer")]
    [InlineData("Direction?", "null", "(Direction?)null")]
    [InlineData("Solution?", "null", "(Solution?)null")]
    [InlineData("decimal?", "0", "(decimal?)0m")]
    public void An_optional_value_is_cast_to_its_nullable_type(string annotation, string raw, string expected) =>
        Rendered(annotation, raw).Should().Be(expected);

    /// <summary>The three literals the one reader brought with it (Emlang 0.9.4): until then a
    /// Guid, a day or an instant written out in a scenario became the name of a fixture.</summary>
    [Theory]
    [InlineData("Guid", "3f2504e0-4f89-11d3-9a0c-0305e82c3301", "new Guid(\"3f2504e0-4f89-11d3-9a0c-0305e82c3301\")")]
    [InlineData("DateOnly", "2026-09-01", "new DateOnly(2026, 9, 1)")]
    [InlineData("DateOnly?", "2026-09-01", "(DateOnly?)new DateOnly(2026, 9, 1)")]
    [InlineData("DateTimeOffset", "2026-09-01T09:00:00Z", "new DateTimeOffset(2026, 9, 1, 9, 0, 0, TimeSpan.FromMinutes(0))")]
    [InlineData("DateTimeOffset", "2026-09-01T09:00:00.25+02:00", "new DateTimeOffset(2026, 9, 1, 9, 0, 0, TimeSpan.FromMinutes(120)).AddTicks(2500000)")]
    public void A_guid_a_day_and_an_instant_written_out_are_built_by_their_constructors(string annotation, string raw, string expected) =>
        Rendered(annotation, raw).Should().Be(expected);

    [Fact]
    public void A_list_is_an_array_of_its_items()
    {
        var type = Declared("int (1..)[]");
        string? Listed(params string[] items) =>
            TestsEmitter.Render(EmValues.Read(new EmListValue([.. items.Select(Scalar)], 1, 1), type, Types), type);

        Listed("10", "10").Should().Be("new int[] { 10, 10 }");
        Listed().Should().Be("new int[] { }");
        Listed("ten", "10").Should().Be("new int[] { Fixtures.Ten, 10 }");
    }

    /// <summary>What the emitter writes no C# for: what the library reads as no value (the
    /// linter's finding, `em-test-value-type`), and the pin of presence, which is asserted
    /// and not written. In a generated test each is one failing fact with the reason.</summary>
    [Fact]
    public void What_is_no_value_and_the_pin_of_presence_have_no_csharp()
    {
        Rendered("int", "12.5").Should().BeNull("not a whole number");
        Rendered("Difficulty", "omöjlig").Should().BeNull("no case of the enum");
        Rendered("bool", "null").Should().BeNull("only an optional can be none");
        Rendered("Guid", "minted", inThen: true).Should().BeNull("presence is asserted");
        Rendered("Guid", "minted").Should().Be("Fixtures.Minted", "outside a then the library reads a fixture; the emitter refuses that name (below)");
    }

    /// <summary>`minted` where nothing is pinned: the library reads the bare word as the name
    /// of a fixture there, and this application refuses it, as it always did.</summary>
    [Fact]
    public void Minted_outside_a_then_is_one_failing_test_with_the_reason()
    {
        var spec = Fixture.Edit(Fixture.Spec(Fixture.Blindbudet),
            "            props: { gameId: gameId, lotIndex: 0 }\n        then:\n          - e: Game / LotRevealed\n            props: { lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 90 }",
            "            props: { gameId: minted, lotIndex: 0 }\n        then:\n          - e: Game / LotRevealed\n            props: { lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 90 }");

        TestsEmitter.Emit(Fixture.Blindbudet, EmParser.Parse(spec))
            .Should().Contain("        // emlang: 'minted' on GameId is only valid in a then: pin");
    }

    [Theory]
    [InlineData("game can be created", "game_can_be_created")]
    [InlineData("current puzzle presented with tal, mål and progress", "current_puzzle_presented_with_tal_mål_and_progress")]
    [InlineData("1 leads", "_1_leads")]
    public void Method_names_collapse_non_alphanumeric_runs(string name, string expected) =>
        TestsEmitter.MethodName(name).Should().Be(expected);

    [Theory]
    [InlineData("Roster", "Roster")]
    [InlineData("Round scores", "RoundScores")]
    [InlineData("Outstanding solutions", "OutstandingSolutions")]
    public void Projection_methods_word_pascal_case_the_view_name(string view, string expected) =>
        TestsEmitter.ProjectionMethod(view).Should().Be(expected);

    /// <summary>In tests mode the generator passes the tests project's RootNamespace —
    /// mirrored here by suffixing .Tests onto the domain namespace.</summary>
    private static string Emitted(EmitTarget target) =>
        TestsEmitter.Emit(target with { Namespace = target.Namespace + ".Tests" }, Fixture.Model(target));

    [Fact]
    public void Tank_emits_the_expected_shapes()
    {
        var text = Emitted(Fixture.TankTillTusen);

        text.Should().StartWith("// <auto-generated/>");
        text.Should().Contain("namespace TankTillTusen.Domain.Tests;");
        text.Should().Contain("public class SpecTests");
        text.Should().Contain("public void game_can_be_created()");
        text.Should().Contain("TankState.Initial with");                       // given state
        text.Should().Contain("Difficulty.Klassisk");                          // enum of types:
        text.Should().Contain("Fixtures.SolHit");                              // fixture ref
        text.Should().Contain(".Should().NotBe(default(Guid));");              // minted pin
        text.Should().Contain("ReachedValue = (int?)null");                    // a YAML null on an optional
        text.Should().Contain("Numbers = new int[] { 10, 10 }");               // a list of a ranged scalar
        text.Should().Contain("Projections.Roster(Decider.Fold(new TankEvent[]"); // projection GT
        text.Should().Contain("(err.Error is GameNotFound).Should().BeTrue");  // error then
        text.Should().Contain("if (result is not Ok<TankEvent[]> ok)");        // concrete union check
        text.Should().Contain("o => o.WithStrictOrdering()");
    }

    [Theory]
    [InlineData("Auction")]
    [InlineData("Game")]
    [InlineData("Tank")]
    public void A_game_emits_no_rejected_tests(string prefix) =>
        Emitted(Fixture.Game(prefix)).Should().NotContain("// emlang:",
            "every scenario of a spec that lints maps cleanly");

    /// <summary>What the library's linter would refuse still becomes text, as ONE failing
    /// test with the reason: the emitter never throws.</summary>
    [Fact]
    public void A_scenario_the_emitter_cannot_map_becomes_one_failing_test_with_the_reason()
    {
        var spec = Fixture.Edit(Fixture.Spec(Fixture.Blindbudet),
            "props: { firstLotIndex: 0, startedAt: startedAt }",
            "props: { firstLotIndex: 0, startedAt: startedAt, startedBy: martinId }");

        var text = TestsEmitter.Emit(Fixture.Blindbudet, EmParser.Parse(spec));

        text.Should().Contain("        // emlang: prop 'StartedBy' (spec line ");
        text.Should().Contain("Assert.Fail(\"spec test 'auction can be started': prop 'StartedBy' (spec line ");
    }

    private static void EveryTestEmitsExactlyOneFact(EmitTarget target)
    {
        var spec = Fixture.Model(target);
        var tests = spec.Tests().ToList();
        var text = TestsEmitter.Emit(target, spec);

        tests.Should().NotBeEmpty();
        foreach (var test in tests)
            Count(text, $"[Fact(DisplayName = \"{test.Test.Name}\")]").Should().Be(1, "test '{0}'", test.Test.Name);
        Count(text, "[Fact(").Should().Be(tests.Count + RefusedCells(spec),
            "one fact per spec test, plus one per refused cell of the declared lifecycle");
    }

    private static int RefusedCells(EmSpec spec) =>
        GuardedModel.Of(spec) is { } guarded
            ? spec.Elements.Where(e => e.Kind == 'c').Sum(command => guarded.Refusals(command.Name).Count())
            : 0;

    private static int Count(string text, string token)
    {
        var count = 0;
        for (var i = text.IndexOf(token, StringComparison.Ordinal);
             i >= 0;
             i = text.IndexOf(token, i + 1, StringComparison.Ordinal))
            count++;
        return count;
    }

    [Fact]
    public void MerEllerMindre_every_spec_test_emits_exactly_one_fact() =>
        EveryTestEmitsExactlyOneFact(Fixture.MerEllerMindre);

    [Fact]
    public void Blindbudet_every_spec_test_emits_exactly_one_fact() =>
        EveryTestEmitsExactlyOneFact(Fixture.Blindbudet);

    [Fact]
    public void TankTillTusen_every_spec_test_emits_exactly_one_fact() =>
        EveryTestEmitsExactlyOneFact(Fixture.TankTillTusen);
}
