using System.Text.RegularExpressions;
using AwesomeAssertions;
using Emlang.CodeGen;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// The slice is the type of a body (ADR 029; DESIGN, "Amendment after the proof"). A decide
/// body returns `{Command}Decision`: the rejections its slice lists as `x:` steps, or `Ok` of
/// the events that follow its command there. Pinned here: the emitted types and the widening,
/// and for the three games that no lifecycle rejection and nothing of another slice is a case
/// of a decision type. That returning one does not compile is the compiler's to say (the three
/// errors are in docs/adr/029 and in the results of the run); the types that make it so are
/// what this file holds.
/// </summary>
public class SliceTypeTests
{
    public static TheoryData<string> Games => [.. Fixture.Games.Select(game => game.Prefix)];

    private static string Emitted(string prefix)
    {
        var game = Fixture.Game(prefix);
        return DeciderEmitter.Emit(game, Fixture.Model(game));
    }

    private static string Lines(params string[] lines) => string.Join(Environment.NewLine, lines);

    /// <summary>The cases of a generated union, as its declaration lists them.</summary>
    private static IReadOnlyList<string> Cases(string text, string union)
    {
        var declared = Regex.Match(text, @"private union " + Regex.Escape(union) + @"\((?<cases>[^;]*)\);");
        declared.Success.Should().BeTrue("the skeleton declares {0}", union);
        return [.. Regex.Split(declared.Groups["cases"].Value, @",\s*(?![^<]*>)")];
    }

    [Fact]
    public void A_body_returns_the_decision_type_of_its_command()
    {
        var text = Emitted("Auction");

        text.Should().Contain("    private static partial PlaceBidDecision DecidePlaceBid(AuctionState state, PlaceBid command, AuctionContext context);");
        text.Should().NotContain("private static partial Result<", "no body returns the union of every rejection and every event any more");
    }

    [Fact]
    public void The_decision_type_is_the_slices_events_and_its_x_steps()
    {
        var text = Emitted("Auction");

        text.Should().Contain(Lines(
            "    private union PlaceBidEvent(BidPlaced);",
            "    private union PlaceBidDecision(Ok<PlaceBidEvent[]>, PlayerNotInAuction, BidNegative, LotAlreadyResolved, NotCurrentLot, AlreadyBid);"));
        text.Should().Contain(Lines(
            "    private union RevealLotEvent(LotRevealed, RoundScored);",
            "    private union RevealLotDecision(Ok<RevealLotEvent[]>, LotAlreadyResolved, NotCurrentLot, NotAllBidsIn);"));
    }

    [Fact]
    public void The_answer_of_a_body_is_widened_case_by_case_with_no_default_arm()
    {
        var text = Emitted("Auction");

        text.Should().Contain(Lines(
            "    private static Result<AuctionEvent[]> Widen(RevealLotDecision decision) =>",
            "        decision switch",
            "        {",
            "            Ok<RevealLotEvent[]> ok => new Ok<AuctionEvent[]>(Array.ConvertAll<RevealLotEvent, AuctionEvent>(ok.Value, Widen)),",
            "            LotAlreadyResolved x => new Err(x),",
            "            NotCurrentLot x => new Err(x),",
            "            NotAllBidsIn x => new Err(x),",
            "        };",
            "",
            "    private static AuctionEvent Widen(RevealLotEvent @event) =>",
            "        @event switch",
            "        {",
            "            LotRevealed e => e,",
            "            RoundScored e => e,",
            "        };"));
        text.Should().NotContain("_ =>");
    }

    [Fact]
    public void A_taken_position_calls_the_body_and_widens_its_answer() =>
        Emitted("Auction").Should().Contain(Lines(
            "    private static Result<AuctionEvent[]> GuardPlaceBid(AuctionState state, PlaceBid command, AuctionContext context) =>",
            "        state.Phase switch",
            "        {",
            "            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),",
            "            AuctionPhase.Lobby => new Err(new AuctionNotStarted()),",
            "            AuctionPhase.Started => Widen(DecidePlaceBid(state, command, context)),",
            "            AuctionPhase.Ended => new Err(new AuctionAlreadyEnded()),",
            "        };"));

    /// <summary>Rule 6 as a type: the rejections the lifecycle answers with (`absent:`,
    /// `otherwise:`) are a case of no decision type, so no body can return one.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void No_lifecycle_rejection_is_a_case_of_a_decision_type(string prefix)
    {
        var game = Fixture.Game(prefix);
        var spec = Fixture.Model(game);
        var text = DeciderEmitter.Emit(game, spec);
        var commands = spec.Elements.Where(element => element.Kind == 'c').Select(element => element.Name).ToList();
        var lifecycle = commands.SelectMany(GuardedModel.Of(spec)!.Refusals).Select(cell => cell.Value).Distinct().ToList();

        lifecycle.Should().HaveCount(5, "absent, already exists, already started, not started, already ended");
        foreach (var command in commands)
            Cases(text, DeciderEmitter.Decision(command)).Should().NotIntersectWith(lifecycle, "{0} answers its own slice", command);
    }

    /// <summary>A decision type is exactly its slice: `Ok` of the slice's event union, then
    /// the slice's `x:` steps in document order; the event union is the events after the
    /// command. So a rejection or an event of another slice is no case of it.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void A_decision_type_holds_its_own_slice_and_nothing_of_another(string prefix)
    {
        var game = Fixture.Game(prefix);
        var spec = Fixture.Model(game);
        var text = DeciderEmitter.Emit(game, spec);

        foreach (var command in spec.Elements.Where(element => element.Kind == 'c').Select(element => element.Name))
        {
            var slice = CommandSlice.Of(spec, command);
            Cases(text, DeciderEmitter.SliceEvent(command)).Should().Equal(slice.Events);
            Cases(text, DeciderEmitter.Decision(command)).Should().Equal(
                slice.Rejections.Prepend($"Ok<{DeciderEmitter.SliceEvent(command)}[]>"));
        }
    }

    [Theory]
    [InlineData("Auction", 7)]
    [InlineData("Game", 9)]
    [InlineData("Tank", 7)]
    public void Every_command_has_one_decision_type_and_they_are_private_to_the_decider(string prefix, int commands)
    {
        var text = Emitted(prefix);

        Regex.Matches(text, @"    private union \w+Decision\(").Should().HaveCount(commands);
        Regex.Matches(text, @"    private union \w+Event\(").Should().HaveCount(commands);
        text.Should().NotContain("public union", "the slice types are no part of the application's surface");
    }

    /// <summary>The reading of a slice that both generated files stand on: the events before
    /// the command, the events after it, and its `x:` steps.</summary>
    [Fact]
    public void A_slice_is_read_as_the_events_before_its_command_the_events_after_it_and_its_x_steps()
    {
        var reveal = CommandSlice.Of(Fixture.Model(Fixture.Blindbudet), "RevealLot");

        reveal.Before.Should().Equal("BidPlaced");
        reveal.Events.Should().Equal("LotRevealed", "RoundScored");
        reveal.Rejections.Should().Equal("LotAlreadyResolved", "NotCurrentLot", "NotAllBidsIn");
        CommandSlice.Of(Fixture.Model(Fixture.Blindbudet), "NoSuchCommand").Should().BeEquivalentTo(
            new CommandSlice([], [], []), "a command no slice holds has nothing to answer");
    }
}
