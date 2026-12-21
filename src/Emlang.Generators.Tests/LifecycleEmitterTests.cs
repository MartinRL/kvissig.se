using AwesomeAssertions;
using Emlang.CodeGen;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// What the declared lifecycle becomes in Decider.g.cs: one guard per command that dispatches
/// on the position before the hand-written body (absent, then the phase, then the body), the
/// phase assignment after the body of an event with a single `enters:`, the phase pinned
/// after the body of an event with none, and the rejections declared by naming in the error
/// union. The lifecycle is the library's reading of the keys (ADR 025): keys that do not add
/// up are findings of its linter (SpecReadingTests), never text of the emitter. Then the three
/// games: their declared matrix pinned row by row, and what the type of a body does not hold
/// (no body reads or assigns the phase) read off the hand-written bodies.
/// </summary>
public class LifecycleEmitterTests
{
    private static readonly EmitTarget Auction = new("Auction.Domain", "Auction", "auction.em.yaml");

    private static string Emitted(string yaml = LifecycleSpec.Auction) =>
        DeciderEmitter.Emit(Auction, EmParser.Parse(yaml));

    private static string Lines(params string[] lines) => string.Join(Environment.NewLine, lines);

    private static int Count(string text, string token)
    {
        var count = 0;
        for (var i = text.IndexOf(token, StringComparison.Ordinal);
             i >= 0;
             i = text.IndexOf(token, i + 1, StringComparison.Ordinal))
            count++;
        return count;
    }

    // --- Guards -------------------------------------------------------------------------

    [Fact]
    public void A_guard_dispatches_on_the_position_before_the_body() =>
        Emitted().Should().Contain(Lines(
            "    private static Result<AuctionEvent[]> GuardPlaceBid(AuctionState state, PlaceBid command, AuctionContext context) =>",
            "        state.Phase switch",
            "        {",
            "            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),",
            "            AuctionPhase.Lobby => new Err(new AuctionNotStarted()),",
            "            AuctionPhase.Started => Widen(DecidePlaceBid(state, command, context)),",
            "            AuctionPhase.Ended => new Err(new AuctionNotStarted()),",
            "        };"));

    [Fact]
    public void A_creating_command_is_taken_in_absent_and_refused_once_the_model_exists() =>
        Emitted().Should().Contain(Lines(
            "        state.Phase switch",
            "        {",
            "            AuctionPhase.NotCreated => Widen(DecideOpenAuction(state, command, context)),",
            "            AuctionPhase.Lobby => new Err(new AuctionAlreadyExists()),",
            "            AuctionPhase.Started => new Err(new AuctionAlreadyExists()),",
            "            AuctionPhase.Ended => new Err(new AuctionAlreadyExists()),",
            "        };"));

    [Fact]
    public void A_mapping_answers_each_refused_phase_by_its_own_name() =>
        Emitted().Should().Contain(Lines(
            "    private static Result<AuctionEvent[]> GuardEndAuction(AuctionState state, EndAuction command, AuctionContext context) =>",
            "        state.Phase switch",
            "        {",
            "            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),",
            "            AuctionPhase.Lobby => new Err(new AuctionNotStarted()),",
            "            AuctionPhase.Started => Widen(DecideEndAuction(state, command, context)),",
            "            AuctionPhase.Ended => new Err(new AuctionOver()),",
            "        };"));

    [Fact]
    public void A_list_of_positions_takes_the_command_in_each_of_them() =>
        Emitted().Should().Contain(Lines(
            "            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),",
            "            AuctionPhase.Lobby => Widen(DecideTogglePause(state, command, context)),",
            "            AuctionPhase.Started => Widen(DecideTogglePause(state, command, context)),",
            "            AuctionPhase.Ended => new Err(new AuctionOver()),"));

    [Fact]
    public void A_command_taken_everywhere_still_lists_every_position() =>
        Emitted().Should().Contain(Lines(
            "            AuctionPhase.NotCreated => Widen(DecidePeek(state, command, context)),",
            "            AuctionPhase.Lobby => Widen(DecidePeek(state, command, context)),",
            "            AuctionPhase.Started => Widen(DecidePeek(state, command, context)),",
            "            AuctionPhase.Ended => Widen(DecidePeek(state, command, context)),"));

    [Fact]
    public void Decide_reaches_a_body_only_through_its_guard()
    {
        var text = Emitted();

        foreach (var command in new[] { "OpenAuction", "StartAuction", "PlaceBid", "TogglePause", "Peek", "EndAuction" })
        {
            text.Should().Contain($"            {command} c => Guard{command}(state, c, context),");
            text.Should().NotContain($"c => Decide{command}(");
        }
    }

    [Fact]
    public void Every_guard_lists_every_member_of_the_phase_enum_and_no_default_arm()
    {
        var text = Emitted();

        foreach (var member in new[] { "NotCreated", "Lobby", "Started", "Ended" })
            Count(text, $"            AuctionPhase.{member} => ").Should().Be(6, "one arm per command for {0}", member);
        text.Should().NotContain("_ =>", "the dispatch has no default arm");
        Count(text, "#pragma warning disable CS8524").Should().Be(1);
        Count(text, "#pragma warning restore CS8524").Should().Be(1);
    }

    /// <summary>The phase enum is the one `types:` declares for the `phase` prop: its name is
    /// read off the type, and no note beside it is.</summary>
    [Fact]
    public void The_guards_name_the_enum_that_types_the_phase_prop()
    {
        var text = Emitted(LifecycleSpec.Auction.Replace("AuctionPhase", "SalePhase"));

        Count(text, "            SalePhase.NotCreated => ").Should().Be(6);
        text.Should().NotContain("AuctionPhase.");
    }

    // --- Phase folding ------------------------------------------------------------------

    [Fact]
    public void An_event_with_one_enters_is_given_that_phase_after_its_body()
    {
        var text = Emitted();

        text.Should().Contain("            AuctionOpened e => EvolveAuctionOpened(state, e) with { Phase = AuctionPhase.Lobby },");
        text.Should().Contain("            AuctionStarted e => EvolveAuctionStarted(state, e) with { Phase = AuctionPhase.Started },");
        text.Should().Contain("            AuctionEnded e => EvolveAuctionEnded(state, e) with { Phase = AuctionPhase.Ended },");
    }

    /// <summary>DESIGN, amendment 2: "no enters: the phase stays as it is" holds by
    /// construction. The generated Evolve gives the state the phase it had before the event,
    /// after the hand-written body has run, so a body that assigned the phase is overruled.</summary>
    [Fact]
    public void An_event_with_no_enters_is_given_the_phase_it_had_before()
    {
        var text = Emitted();

        text.Should().Contain("            BidPlaced e => EvolveBidPlaced(state, e) with { Phase = state.Phase },");
        text.Should().Contain("            Peeked e => EvolvePeeked(state, e) with { Phase = state.Phase },");
    }

    [Fact]
    public void An_event_that_enters_a_list_is_left_to_its_body_which_picks() =>
        Emitted().Should().Contain("            PauseToggled e => EvolvePauseToggled(state, e),");

    [Fact]
    public void Every_event_is_given_a_phase_by_generated_code_except_the_one_that_enters_a_list()
    {
        var text = Emitted();

        Count(text, " with { Phase = AuctionPhase.").Should().Be(3, "opened, started, ended");
        Count(text, " with { Phase = state.Phase },").Should().Be(2, "BidPlaced and Peeked");
        Count(text, "(state, e),").Should().Be(1, "PauseToggled enters one of two phases");
    }

    // --- Vocabulary ---------------------------------------------------------------------

    [Fact]
    public void A_rejection_declared_by_naming_is_a_record_and_a_member_of_the_union()
    {
        var text = SurfaceEmitter.Emit(Auction, EmParser.Parse(LifecycleSpec.Auction), 'x');

        text.Should().Contain("public record AuctionAlreadyExists;");
        text.Should().Contain("public record AuctionNotFound;");
        Count(text, "public record AuctionNotStarted;").Should().Be(1, "named by two commands");
        text.Should().Contain(
            "public union AuctionError(AuctionPackNotFound, NotEnoughPlayers, AuctionAlreadyExists, AuctionAlreadyStarted, AuctionNotStarted, AuctionOver, AuctionNotFound);");
    }

    // --- No lifecycle -------------------------------------------------------------------

    [Fact]
    public void A_spec_that_declares_no_lifecycle_keeps_the_bare_skeleton()
    {
        var text = DeciderEmitter.Emit(Auction, EmParser.Parse("""
            slices:
              Slice:
                - c: DoIt
                - e: Game / ItDone
            """));

        text.Should().Contain("            DoIt c => Widen(DecideDoIt(state, c, context)),");
        text.Should().Contain("            ItDone e => EvolveItDone(state, e),");
        text.Should().NotContain("Guard");
        text.Should().NotContain("#pragma");
    }

    /// <summary>The emitter judges nothing. What is wrong with a spec is said once, by the
    /// linter, as a diagnostic on the spec's own line (GeneratorTests): the generated text
    /// carries no `#error` whatever it is given.</summary>
    [Theory]
    [InlineData("{ lobby: AuctionNotStarted, ended: AuctionOver }", "{ lobby: AuctionNotStarted }")]
    [InlineData("enters: ended", "enters: finished")]
    [InlineData("absent: AuctionNotFound", "absent: [A, B]")]
    public void The_emitter_writes_no_error_directive_for_keys_that_do_not_add_up(string written, string instead)
    {
        var broken = Fixture.Edit(LifecycleSpec.Auction, written, instead);

        Emitted(broken).Should().NotContain("#error");
        LifecycleErrors(broken).Except(LifecycleErrors(LifecycleSpec.Auction))
            .Should().NotBeEmpty("the mutation brings a finding the fixture does not have of its own");
    }

    /// <summary>The errors of the linter's lifecycle rules, as text. The fixture has one of its
    /// own (Peek is taken in absent and declares no phase to start in), so a mutation is held
    /// to bringing another.</summary>
    private static IReadOnlyList<string> LifecycleErrors(string yaml) =>
        [.. SpecReading.Of(yaml).Findings.Where(f => f.IsError && f.Message.StartsWith("em-lifecycle-")).Select(f => f.Message)];

    /// <summary>The library answers a cell in three ways (EmAnswer, Emlang 0.9.4): taken,
    /// refused, or undeclared. Until then "undeclared" arrived as the null that meant "taken",
    /// and the guard would have called the body there. Now the arm throws, and never runs: the
    /// linter refuses the document, and SpecReading does where the linter is told not to.</summary>
    [Fact]
    public void A_position_the_document_leaves_undeclared_is_an_arm_that_throws_and_never_the_body()
    {
        var broken = Fixture.Edit(LifecycleSpec.Auction, "{ lobby: AuctionNotStarted, ended: AuctionOver }", "{ lobby: AuctionNotStarted }");

        Emitted(broken).Should().Contain(Lines(
            "            AuctionPhase.Started => Widen(DecideEndAuction(state, command, context)),",
            "            AuctionPhase.Ended => throw new InvalidOperationException(\"the spec declares no answer to EndAuction in this position\"),"));
        GuardedModel.Of(EmParser.Parse(broken))!.Undeclared("EndAuction").Should().Equal("ended");
        GuardedModel.Of(EmParser.Parse(LifecycleSpec.Auction))!.Undeclared("EndAuction").Should().BeEmpty();
    }

    // --- The three games ----------------------------------------------------------------

    private static GuardedModel Guarded(EmitTarget target) => GuardedModel.Of(Fixture.Model(target))!;

    private static IReadOnlyList<string> Commands(EmitTarget target) =>
        [.. Fixture.Model(target).Elements.Where(e => e.Kind == 'c').Select(e => e.Name)];

    private static IEnumerable<string> Matrix(EmitTarget target)
    {
        var lifecycle = Guarded(target).Lifecycle;
        return Commands(target).Select(command =>
            $"{command}: " + string.Join(" ", lifecycle.Row(command).Select(cell => $"{cell.Key}={cell.Value}")));
    }

    [Fact]
    public void Blindbudet_declares_this_command_by_position_matrix() =>
        Matrix(Fixture.Blindbudet).Should().Equal(
            "OpenAuction: absent=taken lobby=AuctionAlreadyExists started=AuctionAlreadyExists ended=AuctionAlreadyExists",
            "JoinAuction: absent=AuctionNotFound lobby=taken started=AuctionAlreadyStarted ended=AuctionAlreadyEnded",
            "StartAuction: absent=AuctionNotFound lobby=taken started=AuctionAlreadyStarted ended=AuctionAlreadyEnded",
            "PlaceBid: absent=AuctionNotFound lobby=AuctionNotStarted started=taken ended=AuctionAlreadyEnded",
            "RevealLot: absent=AuctionNotFound lobby=AuctionNotStarted started=taken ended=AuctionAlreadyEnded",
            "AskNextLot: absent=AuctionNotFound lobby=AuctionNotStarted started=taken ended=AuctionAlreadyEnded",
            "EndAuction: absent=AuctionNotFound lobby=AuctionNotStarted started=taken ended=AuctionAlreadyEnded");

    [Fact]
    public void MerEllerMindre_declares_this_command_by_position_matrix() =>
        Matrix(Fixture.MerEllerMindre).Should().Equal(
            "OpenLobby: absent=taken lobby=GameAlreadyExists started=GameAlreadyExists ended=GameAlreadyExists",
            "JoinGame: absent=GameNotFound lobby=taken started=GameAlreadyStarted ended=GameAlreadyEnded",
            "StartGame: absent=GameNotFound lobby=taken started=GameAlreadyStarted ended=GameAlreadyEnded",
            "SubmitDirection: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded",
            "SubmitDifference: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded",
            "RevealDirection: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded",
            "ScoreDifference: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded",
            "AskNextQuestion: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded",
            "EndGame: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded");

    [Fact]
    public void TankTillTusen_declares_this_command_by_position_matrix() =>
        Matrix(Fixture.TankTillTusen).Should().Equal(
            "OpenLobby: absent=taken lobby=GameAlreadyExists started=GameAlreadyExists ended=GameAlreadyExists",
            "JoinGame: absent=GameNotFound lobby=taken started=GameAlreadyStarted ended=GameAlreadyEnded",
            "StartGame: absent=GameNotFound lobby=taken started=GameAlreadyStarted ended=GameAlreadyEnded",
            "SubmitSolution: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded",
            "ScoreRound: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded",
            "AskNextPuzzle: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded",
            "EndGame: absent=GameNotFound lobby=GameNotStarted started=taken ended=GameAlreadyEnded");

    public static TheoryData<string> Games => new(Fixture.Games.Select(game => game.Prefix));

    /// <summary>Every command of a game is of its one decision model: the library found a
    /// decision test for each, so each has a row and a guard.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void Every_command_of_a_game_is_of_its_decision_model(string prefix)
    {
        var target = Fixture.Game(prefix);

        Guarded(target).Lifecycle.Commands.Select(c => c.Command).Should().Equal(Commands(target));
    }

    [Theory]
    [MemberData(nameof(Games))]
    public void The_phase_moving_events_of_a_game_enter_lobby_started_and_ended(string prefix)
    {
        var lifecycle = Guarded(Fixture.Game(prefix)).Lifecycle;

        lifecycle.Events.Select(e => lifecycle.Entered(e.Event)).OfType<string>()
            .Should().BeEquivalentTo("lobby", "started", "ended");
    }

    /// <summary>Amendment 2 on the three games: an event either enters one phase or is pinned
    /// to the phase before it. None enters a list, so no body has a say on the phase.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void Every_event_of_a_game_enters_a_phase_or_is_pinned_to_the_one_before(string prefix)
    {
        var target = Fixture.Game(prefix);
        var spec = Fixture.Model(target);
        var guarded = Guarded(target);
        var text = DeciderEmitter.Emit(target, spec);
        var events = spec.Elements.Where(e => e.Kind == 'e').Select(e => e.Name).ToList();

        guarded.Lifecycle.Events.Should().NotContain(e => e.Enters.Count > 1);
        foreach (var e in events.Where(e => guarded.Lifecycle.Entered(e) is null))
            text.Should().Contain($"            {e} e => Evolve{e}(state, e) with {{ Phase = state.Phase }},");
        Count(text, " with { Phase = state.Phase },").Should().Be(events.Count - 3);
        Count(text, $" with {{ Phase = {guarded.PhaseEnum}.").Should().Be(3);
    }

    /// <summary>"Too late" has its own name (DESIGN, amendment 1): a command refused because
    /// the game is over answers the game's already-ended rejection, never "not started" or
    /// "already started". Creating is the exception: it is refused because the game exists.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void A_command_refused_in_the_ended_phase_says_the_game_has_ended(string prefix)
    {
        var target = Fixture.Game(prefix);
        var lifecycle = Guarded(target).Lifecycle;
        var commands = Commands(target);
        string? Refused(string command, string position) => (lifecycle.Answer(command, position) as EmAnswer.Refused)?.Rejection;
        var ended = commands.Select(command => Refused(command, "ended")).ToList();

        ended[0].Should().EndWith("AlreadyExists");
        ended.Skip(1).Should().OnlyContain(rejection => rejection!.EndsWith("AlreadyEnded"));
        commands.SelectMany(command => new[] { Refused(command, "lobby"), Refused(command, "started") })
            .Should().NotContain(rejection => rejection != null && rejection.EndsWith("AlreadyEnded"));
    }

    /// <summary>What the type of a body does not hold (ADR 029 made rule 6 a type: a body
    /// cannot return a lifecycle rejection, so that is no longer read off the text). A body can
    /// still READ the phase and refuse with a rejection of its own slice, which would be a
    /// second, hidden lifecycle; and an assignment of the phase, though the generated Evolve
    /// overrules it, would say the opposite of what happens. Both are read as text off the
    /// bodies, the way the architecture tests read them.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void No_hand_written_body_reads_or_assigns_the_phase(string prefix)
    {
        var target = Fixture.Game(prefix);
        var bodies = Fixture.Bodies(target);

        bodies.Should().NotContain($"state.{target.PhaseProperty}", "the position is dispatched on before the body runs");
        bodies.Should().NotContain($"{target.PhaseProperty} = ", "the phase an event enters is assigned by the generated Evolve");
    }
}
