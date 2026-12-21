using AwesomeAssertions;
using Emlang.CodeGen;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// What the generated test of random histories reads off a spec (ADR 026), fact by fact: whose
/// a command is and after which events it is in turn, what it may emit and answer, where it is
/// taken and where it leaves, how each prop is drawn, and which ranges are laws. That the
/// emitted text compiles and holds is the business of the three games' Tests projects, which
/// run it; here the derivation is pinned, on the three FROZEN game specs and on one small
/// document that writes the shapes the games do not have.
/// </summary>
public class HistoriesEmitterTests
{
    /// <summary>A document with what the three games lack: a command taken in two positions
    /// and in `absent`, an event that enters a list, an `expectedX` prop, an id the state does
    /// not hold, an instant, a day, a bool, a byte, an optional, and a record built by its
    /// members (a default of `[]`).</summary>
    private const string Doc = """
        types:
          DocPhase: draft | sent
          Line: { text: string, amount: decimal }
          Bundle:
            lines: Line[] = []
            tag: string
        slices:
          Send:
            steps:
              - a: Clerk /Form
              - c: SendDoc
                props:
                  docId: Guid
                  actorId: Guid
                  expectedVersion: int
                  dueAt: DateTimeOffset
                  day: DateOnly
                  urgent: bool
                  weight: byte (0..100)
                  note: string?
                  bundle: Bundle
                during: [absent, draft]
                otherwise: AlreadySent
              - x: BundleEmpty
              - e: Doc / DocSent
                props:
                  docId: Guid
                  weight: byte (0..100)
                enters: [draft, sent]
            tests:
              a doc is sent:
                given:
                  - s: Doc
                when:
                  - c: SendDoc
                then:
                  - e: Doc / DocSent
          Decision Model:
            steps:
              - s: Doc
                absent: DocNotFound
                props:
                  docId: Guid
                  phase: DocPhase
                  version: int
        """;

    private static readonly EmitTarget DocTarget = new("Doc.Domain.Tests", "Doc", "doc.em.yaml");

    private static HistoryModel Model(string prefix) => HistoryModel.Of(Fixture.Model(Fixture.Game(prefix)))!;

    private static HistoryCommand Command(string prefix, string name) => Model(prefix).Commands.Single(c => c.Name == name);

    private static string Emitted(EmitTarget game) =>
        HistoriesEmitter.Emit(game with { Namespace = game.Namespace + ".Tests" }, Fixture.Model(game));

    private static int Count(string text, string token)
    {
        var count = 0;
        for (var i = text.IndexOf(token, StringComparison.Ordinal); i >= 0; i = text.IndexOf(token, i + 1, StringComparison.Ordinal))
            count++;
        return count;
    }

    // --- Whose a command is, and when it is in turn --------------------------------------------

    [Theory]
    [InlineData("Auction", "OpenAuction", false, "")]
    [InlineData("Auction", "JoinAuction", false, "")]
    [InlineData("Auction", "PlaceBid", false, "")]
    [InlineData("Auction", "RevealLot", true, "BidPlaced")]
    [InlineData("Auction", "AskNextLot", false, "")]
    [InlineData("Auction", "EndAuction", false, "")]
    [InlineData("Game", "SubmitDirection", false, "")]
    [InlineData("Game", "SubmitDifference", false, "")]
    [InlineData("Game", "RevealDirection", true, "DirectionSubmitted")]
    [InlineData("Game", "ScoreDifference", true, "DifferenceSubmitted")]
    [InlineData("Game", "AskNextQuestion", false, "")]
    [InlineData("Game", "EndGame", false, "")]
    [InlineData("Tank", "SubmitSolution", false, "")]
    [InlineData("Tank", "ScoreRound", true, "SolutionSubmitted")]
    [InlineData("Tank", "AskNextPuzzle", false, "")]
    [InlineData("Tank", "EndGame", false, "")]
    /// <summary>Next and end are the host's since ADR 031 (the specs had them as processors
    /// in turn after the reveal): a person's command is in turn whenever it is taken, so the
    /// gears left are the reveal and the scoring.</summary>
    public void A_processors_command_is_in_turn_after_the_events_its_slice_lists_before_it(
        string prefix, string command, bool processors, string triggers)
    {
        var facts = Command(prefix, command);

        facts.IsProcessors.Should().Be(processors, "the initiator of its slice is {0}", processors ? "auto:" : "a:");
        string.Join(",", facts.Triggers).Should().Be(triggers);
    }

    [Fact]
    public void A_command_may_emit_the_events_and_answer_the_rejections_its_slice_lists()
    {
        var reveal = Command("Auction", "RevealLot");

        reveal.Emits.Should().Equal("LotRevealed", "RoundScored");
        reveal.Refusals.Should().Equal("LotAlreadyResolved", "NotCurrentLot", "NotAllBidsIn");
    }

    [Fact]
    public void A_row_holds_the_lifecycles_rejection_per_position_and_nothing_where_the_command_is_taken()
    {
        Model("Auction").Positions.Should().Equal("absent", "lobby", "started", "ended");
        Command("Auction", "PlaceBid").Row.Should().Equal("AuctionNotFound", "AuctionNotStarted", null, "AuctionAlreadyEnded");
        Command("Auction", "OpenAuction").Row.Should().Equal(null, "AuctionAlreadyExists", "AuctionAlreadyExists", "AuctionAlreadyExists");
    }

    [Theory]
    [InlineData("Auction", "OpenAuction", "absent")]
    [InlineData("Auction", "StartAuction", "lobby")]
    [InlineData("Auction", "EndAuction", "started")]
    [InlineData("Auction", "PlaceBid", "")]
    [InlineData("Auction", "AskNextLot", "")]
    [InlineData("Game", "EndGame", "started")]
    [InlineData("Tank", "ScoreRound", "")]
    public void A_command_leaves_a_position_when_one_of_its_events_enters_another(string prefix, string command, string leaves)
    {
        var model = Model(prefix);
        var facts = model.Commands.Single(c => c.Name == command);

        string.Join(",", model.Positions.Where((_, i) => facts.Leaves[i])).Should().Be(leaves);
    }

    [Theory]
    [InlineData("Auction", 7, 8)]
    [InlineData("Game", 9, 11)]
    [InlineData("Tank", 7, 8)]
    public void Every_command_and_event_of_a_game_is_in_its_model(string prefix, int commands, int events)
    {
        Model(prefix).Commands.Should().HaveCount(commands);
        Model(prefix).Events.Should().HaveCount(events);
    }

    // --- The invariants of the state element (ADR 028) ------------------------------------------

    /// <summary>A sentence is one invariant; a `holds:` list is a conjunction whose members are
    /// checked, counted and reported one by one, so a game has more entries than sentences.</summary>
    [Theory]
    [InlineData("Auction", 24, 36, 4)]
    [InlineData("Game", 20, 30, 3)]
    [InlineData("Tank", 21, 30, 4)]
    public void A_game_declares_this_many_invariants_and_each_holds_is_an_entry(string prefix, int sentences, int entries, int onADerivedProp)
    {
        var model = Model(prefix);
        var invariants = HistoryInvariants.Of(model);

        model.Invariants.Should().HaveCount(sentences);
        invariants.Should().HaveCount(entries);
        invariants.Count(invariant => invariant.Derived.Count > 0).Should().Be(onADerivedProp, "these stand on a hand-written derived prop");
        invariants.Should().OnlyContain(invariant => invariant.Problem == null, "every predicate of the games has C#");
        invariants.Select(invariant => invariant.Method).Should().OnlyHaveUniqueItems();
    }

    [Fact]
    public void A_member_of_a_holds_list_is_named_by_the_sentence_and_its_place()
    {
        var host = HistoryInvariants.Of(Model("Auction")).Where(invariant => invariant.Sentence.StartsWith("there is exactly one host")).ToList();

        host.Select(invariant => invariant.Sentence).Should().Equal(
            "there is exactly one host, and it is the host player (1 of 2)",
            "there is exactly one host, and it is the host player (2 of 2)");
        host.Select(invariant => invariant.Method).Should().Equal(
            "ThereIsExactlyOneHostAndItIsTheHostPlayer1",
            "ThereIsExactlyOneHostAndItIsTheHostPlayer2");
        host[1].Text.Should().Be("all p in players where p.isHost, p.playerId == hostPlayerId");
        host[1].Holds.Should().Be("s.Players.Where(p => p.IsHost).All(p => p.PlayerId == s.HostPlayerId)");
        host[1].Exercised.Should().Be("s.Players.Where(p => p.IsHost).Any()");
    }

    [Fact]
    public void An_invariant_speaks_of_the_positions_of_its_during_and_names_the_derived_props_it_stands_on()
    {
        var invariants = HistoryInvariants.Of(Model("Auction"));

        invariants.Single(invariant => invariant.Sentence == "every bidder is a player").During.Should().BeEmpty("no during: every position but absent");
        invariants.Single(invariant => invariant.Sentence == "the lobby has no current lot").During.Should().Equal("lobby");
        var total = invariants.Single(invariant => invariant.Sentence == "a total is never negative");
        total.Derived.Should().Equal("totalScore");
        total.Holds.Should().Be("s.Players.All(p => s.TotalScore(p.PlayerId) >= 0)", "a derived prop is a member of the state record");
    }

    [Theory]
    [InlineData("every bidder is a player", "EveryBidderIsAPlayer")]
    [InlineData("there is exactly one host, and it is the host player", "ThereIsExactlyOneHostAndItIsTheHostPlayer")]
    [InlineData("a round score is -10 or within 1..100", "ARoundScoreIs10OrWithin1100")]
    [InlineData("100 is the worst", "Invariant100IsTheWorst")]
    [InlineData("värden är en spelare", "VärdenÄrEnSpelare")]
    public void A_sentence_is_a_method_name_by_its_words(string sentence, string method) =>
        HistoryInvariants.MethodName(sentence).Should().Be(method);

    // --- How a prop is drawn: one row a rule ---------------------------------------------------

    [Theory]
    [InlineData("Auction", "OpenAuction", "hostName", "run.Text([])")]
    [InlineData("Auction", "OpenAuction", "packId", "(run.Chance(92) ? state.PackId : run.Text([]))")]
    [InlineData("Auction", "JoinAuction", "joinCode", "(run.Chance(92) ? state.JoinCode : run.Stranger())")]
    [InlineData("Auction", "JoinAuction", "playerName", "run.Text(TextsPlayerName(state))")]
    [InlineData("Auction", "PlaceBid", "gameId", "(run.Chance(92) ? state.GameId : run.Stranger())")]
    [InlineData("Auction", "PlaceBid", "playerId", "run.Id(\"playerId\", IdsPlayerId(state))")]
    [InlineData("Auction", "PlaceBid", "lotIndex", "run.Index(state.CurrentLotIndex, Lengths(state))")]
    [InlineData("Auction", "PlaceBid", "amount", "run.Decimal(0m, null, Decimals(state))")]
    [InlineData("Game", "OpenLobby", "roundCount", "run.Int(4, 21)")]
    [InlineData("Game", "SubmitDirection", "direction", "run.Pick(AllDirection)")]
    [InlineData("Game", "SubmitDifference", "guessedDifference", "run.Decimal(0m, null, Decimals(state))")]
    [InlineData("Game", "RevealDirection", "questionIndex", "run.Index(state.CurrentQuestionIndex, Lengths(state))")]
    [InlineData("Tank", "OpenLobby", "difficulty", "run.Pick(AllDifficulty)")]
    [InlineData("Tank", "SubmitSolution", "roundIndex", "run.Index(state.CurrentRoundIndex, Lengths(state))")]
    [InlineData("Tank", "SubmitSolution", "solution",
        "new Solution(run.Some(() => new Step(run.Int(0, null), run.Pick(AllOperator), run.Int(0, null))), run.Int(0, null))")]
    public void A_prop_of_a_game_is_drawn_by_its_type_and_its_name_against_the_state(
        string prefix, string command, string prop, string expected)
    {
        var game = Fixture.Game(prefix);

        HistoriesEmitter.DrawOf(game, Fixture.Model(game), command, prop).Should().Be(expected);
    }

    [Theory]
    [InlineData("docId", "(run.Chance(92) ? state.DocId : run.Stranger())")]
    [InlineData("actorId", "run.FixedId(\"actorId\")")]
    [InlineData("expectedVersion", "(run.Chance(90) ? state.Version : state.Version + (run.Chance(50) ? 1 : -1))")]
    [InlineData("dueAt", "run.Instant()")]
    [InlineData("day", "run.Day()")]
    [InlineData("urgent", "run.Chance(50)")]
    [InlineData("weight", "run.Byte(0, 100)")]
    [InlineData("note", "(run.Chance(20) ? (string?)null : run.Text([]))")]
    [InlineData("bundle",
        "new Bundle { Lines = run.Some(() => new Line(run.Text([]), run.Decimal(null, null, Decimals(state)))), Tag = run.Text([]) }")]
    public void A_prop_is_drawn_by_the_first_rule_that_applies(string prop, string expected) =>
        HistoriesEmitter.DrawOf(DocTarget, EmParser.Parse(Doc), "SendDoc", prop).Should().Be(expected);

    // --- Which ranges are laws -----------------------------------------------------------------

    [Theory]
    [InlineData("Auction", 15)]
    [InlineData("Game", 20)]
    [InlineData("Tank", 32)]
    public void A_range_on_an_event_or_on_the_state_is_a_law_and_a_range_on_a_command_is_not(string prefix, int laws)
    {
        var model = Model(prefix);
        var events = model.Events.Select(e => e.Name).ToList();

        var found = HistoriesEmitter.Laws(model);

        found.Should().HaveCount(laws);
        found.Should().OnlyContain(law => law.Name.StartsWith("state.") || events.Contains(law.Name.Split('.')[0]));
    }

    [Fact]
    public void A_law_reaches_through_records_lists_maps_and_optionals()
    {
        var names = HistoriesEmitter.Laws(Model("Auction")).Select(law => law.Name).ToList();

        names.Should().Contain("RoundScored.profit", "a prop of an event");
        names.Should().Contain("AuctionEnded.finalScoreboard.totalScore", "a field of a record in a list an event holds");
        names.Should().Contain("state.lots.bids", "the values of a map in a record the state holds");
        names.Should().Contain("state.lots.pricePaid", "an optional");

        var profits = HistoriesEmitter.Laws(Model("Auction")).Single(law => law.Name == "state.lots.profits");
        (profits.Range.Min, profits.Range.Max).Should().Be((0m, 100m));
        profits.Values.Should().Be("HistoryRun.One(state.Lots).SelectMany(v => v).Select(v => v.Profits).SelectMany(v => v.Values)");
    }

    // --- The emitted text ----------------------------------------------------------------------

    [Theory]
    [InlineData("Auction", "AuctionContext", 13)]
    [InlineData("Game", "GameContext", 18)]
    [InlineData("Tank", "TankContext", 14)]
    public void The_seam_is_a_required_context_and_one_optional_hook_per_command_prop(string prefix, string context, int hooks)
    {
        var text = Emitted(Fixture.Game(prefix));

        text.Should().StartWith("// <auto-generated/>");
        text.Should().Contain("public static partial class HistorySeam");
        text.Should().Contain($"    public static partial {context} Context(HistoryRun run);");
        Count(text, "    static partial void Draw").Should().Be(hooks);
        text.Should().Contain("public sealed class Histories");
        text.Should().Contain("public sealed class HistoryRun");
    }

    /// <summary>The seam for a second decider, a recorder or a differential test. The
    /// generated half of the seam declares one optional hook; the harness asks it once per
    /// decision, after the decider has answered and before any event is folded (so `State` is
    /// still the state the decider was asked on), and reports what it says after the decider's
    /// own answer has been held to the declarations. A seam that does not write the hook is
    /// unchanged: the three games' seams do not, and their histories are what they were.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void The_seam_has_one_optional_hook_that_is_told_every_decision_and_may_differ(string prefix)
    {
        var game = Fixture.Game(prefix);
        var text = Emitted(game);
        var decision = $"HistoryRun run, {game.StateType} before, {game.CommandUnion} command, {game.ContextType} context, Result<{game.EventUnion}[]> result";

        text.Should().Contain($"    static partial void Decided({decision}, ref string? difference);");
        text.Should().Contain($"    internal static string? Second({decision})");
        Count(text, " Decided(").Should().Be(2, "declared once, and called once, by Second");
        Count(text, "HistorySeam.Second(").Should().Be(1, "the harness asks once per decision");

        var asked = text.IndexOf("                result = Decider.Decide(State, command, _context);", StringComparison.Ordinal);
        var told = text.IndexOf("            var second = HistorySeam.Second(Run, State, command, _context, result);", StringComparison.Ordinal);
        var folded = text.IndexOf("                State = Decider.Evolve(State, emitted);", StringComparison.Ordinal);
        asked.Should().BeGreaterThan(0);
        told.Should().BeGreaterThan(asked, "the seam is told what the decider answered");
        folded.Should().BeGreaterThan(0);
        text.Should().Contain("                return Refusal(facts, position, rejection) ?? Differs(second);");
        text.Should().Contain("            return Accept(facts, index, position, command, ok.Value, events) ?? Differs(second);");
        text.Should().Contain("            : new Failure(\"S\", \"the seam's second opinion differs from the decider's\", difference);");
        text.Should().Contain("            difference = \"Decided threw \" + thrown.GetType().Name + \": \" + thrown.Message;");
    }

    public static TheoryData<string> Games => new(Fixture.Games.Select(game => game.Prefix));

    [Fact]
    public void An_optional_prop_has_no_hook_and_every_other_prop_has_one()
    {
        var text = HistoriesEmitter.Emit(DocTarget, EmParser.Parse(Doc));

        text.Should().Contain("static partial void DrawSendDocDocId(HistoryRun run, DocState state, ref Guid? value);");
        text.Should().Contain("static partial void DrawSendDocBundle(HistoryRun run, DocState state, ref Bundle? value);");
        text.Should().NotContain("DrawSendDocNote(");
    }

    [Fact]
    public void The_tables_say_what_the_document_declares()
    {
        var text = HistoriesEmitter.Emit(DocTarget, EmParser.Parse(Doc));

        text.Should().Contain("private static readonly string[] Positions = [\"absent\", \"draft\", \"sent\"];");
        text.Should().Contain("new(\"SendDoc\", Processor: false, Triggers: [],");
        text.Should().Contain("Emits: [\"DocSent\"], Refusals: [\"BundleEmpty\"],");
        text.Should().Contain("Row: [null, null, \"AlreadySent\"],");
        text.Should().Contain("Leaves: [true, false, false]),", "an event that may stay in draft does not count as leaving it");
        text.Should().Contain("[\"DocSent\"] = [1, 2],", "an event that enters a list: the body picks, the test holds it to the list");
        text.Should().Contain("new(\"DocSent.weight\", 0m, 100m),");
        text.Should().Contain("DocPhase.NotCreated => 0,");
    }

    /// <summary>Below its marker the file knows the model only through the tables above it and
    /// the application through four type names: it is one text for the three games.</summary>
    [Fact]
    public void The_harness_is_the_same_text_for_every_model()
    {
        static string Harness(EmitTarget game)
        {
            var text = Emitted(game);
            var from = text.IndexOf("    // The harness.", StringComparison.Ordinal);
            var to = text.IndexOf("public sealed class HistoryRun", StringComparison.Ordinal);
            from.Should().BeGreaterThan(0);
            to.Should().BeGreaterThan(from);
            return text.Substring(from, to - from)
                .Replace(game.StateType, "STATE").Replace(game.CommandUnion, "COMMAND")
                .Replace(game.EventUnion, "EVENT").Replace(game.ContextType, "CONTEXT");
        }

        Harness(Fixture.MerEllerMindre).Should().Be(Harness(Fixture.Blindbudet));
        Harness(Fixture.TankTillTusen).Should().Be(Harness(Fixture.Blindbudet));
    }

    // --- The id source of a history (ADR 023, the amendment of 2026-12-21) ----------------------

    /// <summary>An id the context mints is new: the deciders trust their context for it, and the
    /// specs' "player ids are unique" stands on it. So the id source of a history is a counter
    /// and nothing else. The emitted class is compiled here and asked: five thousand ids of one
    /// history, whatever else the history draws in between, and no two alike; none of them is a
    /// stranger's or a fixed id either. A report still names the n-th one `#n`.</summary>
    [Theory]
    [InlineData(1, 1)]
    [InlineData(1, 400)]
    [InlineData(20261221, 7)]
    public void The_id_source_of_a_history_never_hands_out_an_id_twice(int seed, int history)
    {
        var type = EmittedRun.Value;
        var run = Activator.CreateInstance(type, seed, history)!;
        T Ask<T>(string method, params object[] arguments) => (T)type.GetMethod(method)!.Invoke(run, arguments)!;

        var (minted, others) = (new List<Guid>(), new List<Guid>());
        for (var i = 0; i < 5_000; i++)
        {
            minted.Add(Ask<Guid>("NextId"));
            others.Add(Ask<Guid>("Stranger"));
            others.Add(Ask<Guid>("FixedId", "playerId"));   // a draw from the random source in between
        }

        minted.Should().OnlyHaveUniqueItems("an id the context mints is new");
        minted.Should().NotIntersectWith(others, "a stranger's id and a fixed id are nobody's");
        Ask<string>("Name", minted[41]).Should().Be("#42");
    }

    /// <summary>What stays: an id that is not new still reaches a decider, in a command. Rule 4
    /// sends one the state holds, a stranger's, or the stale one the last accepted command
    /// carried under that name; the id source itself draws nothing from the random source.</summary>
    [Fact]
    public void A_command_still_carries_a_strangers_id_and_a_stale_one_and_the_id_source_draws_nothing()
    {
        var text = Emitted(Fixture.Blindbudet);

        text.Should().Contain("public Guid NextId() => new(++_minted, 0, 0, new byte[8]);");
        text.Should().Contain("return roll >= 95 && _carried.TryGetValue(prop, out var stale) ? stale : Stranger();");
        text.Should().Contain("run.Id(\"playerId\", IdsPlayerId(state))");
        text.Should().NotContain("Pick(_minted)");
    }

    /// <summary>The emitted HistoryRun as a type: compiled against the platform this test runs on.</summary>
    private static readonly Lazy<Type> EmittedRun = new(() =>
    {
        var text = Emitted(Fixture.Blindbudet);
        var source = "using System;\nusing System.Collections.Generic;\nusing System.Linq;\n"
            + text.Substring(text.IndexOf("public sealed class HistoryRun", StringComparison.Ordinal));
        var platform = ((string)AppContext.GetData("TRUSTED_PLATFORM_ASSEMBLIES")!).Split(Path.PathSeparator);
        var compilation = CSharpCompilation.Create(
            "EmittedRun",
            [CSharpSyntaxTree.ParseText(source, new CSharpParseOptions(LanguageVersion.Latest))],
            platform.Select(path => MetadataReference.CreateFromFile(path)),
            new CSharpCompilationOptions(OutputKind.DynamicallyLinkedLibrary, nullableContextOptions: NullableContextOptions.Enable));
        using var image = new MemoryStream();
        var emitted = compilation.Emit(image);
        emitted.Success.Should().BeTrue(string.Join(Environment.NewLine, emitted.Diagnostics));
        return System.Reflection.Assembly.Load(image.ToArray()).GetType("HistoryRun", throwOnError: true)!;
    });

    /// <summary>The dialect has no key for a decision law, so the second hook of
    /// the harness is emitted empty; a spec without invariants gets an empty table too.</summary>
    [Fact]
    public void The_hook_for_decision_laws_is_there_and_empty_and_so_is_the_table_of_a_spec_without_invariants()
    {
        var games = Emitted(Fixture.Blindbudet);
        var doc = HistoriesEmitter.Emit(DocTarget, EmParser.Parse(Doc));

        games.Should().Contain("private static readonly Law[] Laws = [];");
        games.Should().Contain("Func<AuctionState, AuctionCommand, AuctionEvent[], AuctionState, bool> Holds");
        doc.Should().Contain(Lines(
            "    private static readonly Invariant[] Invariants =",
            "    [",
            "    ];"));
    }

    /// <summary>Each `holds:` becomes one row of the table and two methods: the predicate, and
    /// when a state exercises it. The row carries the sentence and the predicate as written,
    /// which is what a failure prints.</summary>
    [Fact]
    public void An_invariant_is_a_row_of_the_table_and_two_predicates_over_the_state()
    {
        var text = HistoriesEmitter.Emit(DocTarget, EmParser.Parse(Doc + """

                        invariants:
                          a version is never below zero:
                            holds: version >= 0
                          a sent doc has a version:
                            during: sent
                            holds:
                              - version > 0
                              - version > 0 implies
                                  version < 1000
                """));

        text.Should().Contain(Lines(
            "        new(\"a version is never below zero\",",
            "            \"version >= 0\",",
            "            During: [], Derived: [], AVersionIsNeverBelowZero, AVersionIsNeverBelowZeroExercised),",
            "        new(\"a sent doc has a version (1 of 2)\",",
            "            \"version > 0\",",
            "            During: [\"sent\"], Derived: [], ASentDocHasAVersion1, ASentDocHasAVersion1Exercised),",
            "        new(\"a sent doc has a version (2 of 2)\",",
            "            \"version > 0 implies version < 1000\",",
            "            During: [\"sent\"], Derived: [], ASentDocHasAVersion2, ASentDocHasAVersion2Exercised),"));
        text.Should().Contain(Lines(
            "    private static bool AVersionIsNeverBelowZero(DocState s) =>",
            "        s.Version >= 0;",
            "",
            "    private static bool AVersionIsNeverBelowZeroExercised(DocState s) =>",
            "        true;"));
        text.Should().Contain(Lines(
            "    private static bool ASentDocHasAVersion2(DocState s) =>",
            "        !(s.Version > 0) || s.Version < 1000;",
            "",
            "    private static bool ASentDocHasAVersion2Exercised(DocState s) =>",
            "        s.Version > 0;"));
        text.Should().NotContain("#error");
    }

    /// <summary>The harness checks an invariant after every accepted decision, in the positions
    /// of its `during:`, and holds the run to having exercised each one.</summary>
    [Fact]
    public void The_harness_checks_every_invariant_after_a_decision_and_requires_each_to_have_been_exercised()
    {
        var text = Emitted(Fixture.Blindbudet);

        text.Should().Contain("if (invariant.During.Length > 0 && Array.IndexOf(invariant.During, after) < 0)");
        text.Should().Contain("return new Failure(\"invariant\", $\"\\\"{invariant.Sentence}\\\" is broken\", Told(invariant));");
        text.Should().Contain("if (InvariantsExercised[i] == 0)");
        text.Should().Contain("Missing($\"C5 invariant \\\"{Invariants[i].Sentence}\\\" was never exercised");
    }

    private static string Lines(params string[] lines) => string.Join(Environment.NewLine, lines);

    [Fact]
    public void A_spec_without_a_decision_model_gets_no_histories()
    {
        var spec = EmParser.Parse("""
            slices:
              Catalog:
                - v: Pack catalog
            """);

        HistoryModel.Of(spec).Should().BeNull();
        HistoriesEmitter.Emit(DocTarget, spec).Should().BeEmpty();
    }
}
