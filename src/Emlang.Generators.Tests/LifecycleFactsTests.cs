using AwesomeAssertions;
using Emlang.CodeGen;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// The declaration tests itself (ADR 022): SpecTests.g.cs carries one fact per refused cell of
/// the command-by-position matrix, calling the compiled Decide on a state in that position and
/// expecting the declared rejection. No scenario is needed for a refused cell, and none is
/// consumed by these facts.
/// </summary>
public class LifecycleFactsTests
{
    private static readonly EmitTarget Auction = new("Auction.Domain.Tests", "Auction", "auction.em.yaml");

    private static string Emitted(EmitTarget target, string yaml) =>
        TestsEmitter.Emit(target, EmParser.Parse(yaml));

    private static string Lines(params string[] lines) => string.Join(Environment.NewLine, lines);

    private static int Facts(string text)
    {
        const string token = "[Fact(DisplayName = \"lifecycle: ";
        var count = 0;
        for (var i = text.IndexOf(token, StringComparison.Ordinal);
             i >= 0;
             i = text.IndexOf(token, i + 1, StringComparison.Ordinal))
            count++;
        return count;
    }

    [Fact]
    public void A_refused_cell_becomes_a_fact_that_expects_the_declared_rejection() =>
        Emitted(Auction, LifecycleSpec.Auction).Should().Contain(Lines(
            "    [Fact(DisplayName = \"lifecycle: PlaceBid in lobby answers AuctionNotStarted\")]",
            "    public void lifecycle_PlaceBid_in_lobby()",
            "    {",
            "        var given = AuctionState.Initial with { Phase = AuctionPhase.Lobby };",
            "        var result = Decider.Decide(given, new PlaceBid(), Fixtures.Context);",
            "",
            "        if (result is not Err err)",
            "        {",
            "            Assert.Fail(\"expected Err (AuctionNotStarted), got Ok (events)\");",
            "            return;",
            "        }",
            "        (err.Error is AuctionNotStarted).Should().BeTrue(\"expected AuctionNotStarted\");",
            "    }"));

    [Fact]
    public void The_empty_state_is_a_position_like_any_other()
    {
        var text = Emitted(Auction, LifecycleSpec.Auction);

        text.Should().Contain("[Fact(DisplayName = \"lifecycle: StartAuction in absent answers AuctionNotFound\")]");
        text.Should().Contain("        var given = AuctionState.Initial with { Phase = AuctionPhase.NotCreated };");
    }

    [Fact]
    public void A_cell_of_a_mapping_expects_the_rejection_named_for_its_position()
    {
        var text = Emitted(Auction, LifecycleSpec.Auction);

        text.Should().Contain("[Fact(DisplayName = \"lifecycle: EndAuction in lobby answers AuctionNotStarted\")]");
        text.Should().Contain("[Fact(DisplayName = \"lifecycle: EndAuction in ended answers AuctionOver\")]");
        text.Should().NotContain("lifecycle: EndAuction in ended answers AuctionNotStarted");
    }

    [Fact]
    public void The_command_is_built_from_defaults_because_no_body_runs()
    {
        var text = Emitted(Auction, LifecycleSpec.Auction);

        text.Should().Contain("Decider.Decide(given, new OpenAuction(default!), Fixtures.Context);");
        text.Should().Contain("Decider.Decide(given, new StartAuction(), Fixtures.Context);");
    }

    [Fact]
    public void There_is_one_fact_per_refused_cell_and_none_for_a_taken_one()
    {
        var text = Emitted(Auction, LifecycleSpec.Auction);

        // OpenAuction 3, StartAuction 3, PlaceBid 3, TogglePause 2, Peek 0, EndAuction 3.
        Facts(text).Should().Be(14);
        text.Should().NotContain("lifecycle: Peek in ");
        text.Should().NotContain("lifecycle: PlaceBid in started");
        text.Should().NotContain("lifecycle: OpenAuction in absent");
    }

    [Fact]
    public void A_spec_that_declares_no_lifecycle_gets_no_lifecycle_fact() =>
        Facts(Emitted(Auction, """
            slices:
              Slice:
                - c: DoIt
                - e: Game / ItDone
            """)).Should().Be(0);

    [Theory]
    [InlineData("Auction", 21)]
    [InlineData("Game", 27)]
    [InlineData("Tank", 21)]
    public void Every_refused_cell_of_a_game_is_a_fact(string prefix, int refusedCells)
    {
        var target = Fixture.Game(prefix);

        Facts(Emitted(target with { Namespace = target.Namespace + ".Tests" }, Fixture.Spec(target)))
            .Should().Be(refusedCells);
    }
}
