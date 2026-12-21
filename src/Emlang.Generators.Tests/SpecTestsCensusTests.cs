using AwesomeAssertions;
using Emlang.CodeGen;
using Emlang.Linting;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// The `tests:` sections of the three FROZEN game specs as the library hands them to the
/// tests emitter: how many there are and of which shape (the library classifies a test, the
/// generator no longer does), and the two values the emitter treats specially.
/// </summary>
public class SpecTestsCensusTests
{
    private static IReadOnlyList<EmTest> Tests(EmitTarget game) =>
        [.. Fixture.Model(game).Tests().Select(test => test.Test)];

    private static int Count(EmitTarget game, EmTestKind kind) => Tests(game).Count(test => test.Kind() == kind);

    [Theory]
    [InlineData("Auction", 55, 40, 5, 10)]
    [InlineData("Game", 63, 45, 5, 13)]
    [InlineData("Tank", 59, 44, 5, 10)]
    public void A_game_has_this_census_of_scenarios(string prefix, int all, int decisions, int folds, int projections)
    {
        var game = Fixture.Game(prefix);

        Tests(game).Should().HaveCount(all);
        Count(game, EmTestKind.Decision).Should().Be(decisions, "decision tests: a when, and one given state");
        Count(game, EmTestKind.Fold).Should().Be(folds, "fold tests: given events, then one state");
        Count(game, EmTestKind.Projection).Should().Be(projections, "projection tests: given events, then one view");
        Count(game, EmTestKind.Other).Should().Be(0, "every test has one of the three shapes");
    }

    [Fact]
    public void The_three_games_hold_177_scenarios() =>
        Fixture.Games.Sum(game => Tests(game).Count).Should().Be(177);

    [Fact]
    public void A_decision_test_has_exactly_one_command() =>
        Fixture.Games.SelectMany(Tests).Where(test => test.Kind() == EmTestKind.Decision)
            .Should().OnlyContain(test => test.When.Count == 1);

    /// <summary>`minted` is a bare word the emitter turns into a presence check, and a YAML
    /// null is a null however it is written: both reach the emitter as the library read them.</summary>
    [Fact]
    public void A_minted_pin_and_a_null_pin_arrive_as_the_library_read_them()
    {
        var tests = Tests(Fixture.TankTillTusen);

        tests.Single(t => t.Name == "game can be created")
            .Then.Single().Props.Single(p => p.Key == "hostPlayerId")
            .Value.Should().BeOfType<EmScalarValue>().Which.Should().BeEquivalentTo(new { Text = "minted", IsQuoted = false, IsNull = false });
        tests.Single(t => t.Name == "a non-submitter scores the worst once the deadline passes")
            .Then.Last().Props.Single(p => p.Key == "reachedValue")
            .Value.Should().BeOfType<EmScalarValue>().Which.IsNull.Should().BeTrue();
    }

    /// <summary>The library would check an inline mapping against its record; this
    /// application's emitter builds none: a row is a fixture, by name.</summary>
    [Fact]
    public void No_test_value_of_a_game_is_an_inline_map()
    {
        static IEnumerable<EmValue> Flatten(EmValue value) =>
            value is EmListValue list ? list.Items.SelectMany(Flatten).Prepend(value) : [value];

        Fixture.Games.SelectMany(Tests)
            .SelectMany(t => t.Given.Concat(t.When).Concat(t.Then))
            .SelectMany(s => s.Props)
            .SelectMany(p => Flatten(p.Value))
            .Should().NotContain(v => v is EmMapValue, "tests reference fixtures, never build maps inline");
    }
}
