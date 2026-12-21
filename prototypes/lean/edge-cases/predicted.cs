#:project ../../../src/Blindbudet.Domain/Blindbudet.Domain.csproj
#:project ../../../src/MerEllerMindre.Domain/MerEllerMindre.Domain.csproj
#:project ../../../src/TankTillTusen.Domain/TankTillTusen.Domain.csproj

// Tests a prediction. docs/analysis/examples-to-laws/proposals/types-and-invariants.md, section 4.8,
// registered before anything was built which commands of the three real deciders still throw once
// the lifecycle guards of step 1 are in place, and claimed that nothing else does. Rows P* send the
// predicted inputs; rows X* send what the prediction says does NOT throw, plus a few inputs it never
// mentions. Read-only: it calls Decide and Evolve and prints one line per case. A case whose setup
// is refused by the decider prints "not reachable" and the rejection that stopped it. Run from the
// repository root:
//   dotnet run prototypes/lean/edge-cases/predicted.cs
using BB = Blindbudet.Domain;
using MEM = MerEllerMindre.Domain;
using TTT = TankTillTusen.Domain;

var minted = 0;
Guid NewId() => new(++minted, 0, 0, new byte[8]);
var stranger = new Guid(999999, 0, 0, new byte[8]);
var clock = DateTimeOffset.UnixEpoch;

void Probe(string id, string what, string predicted, Func<string> run)
{
    string observed;
    try { observed = run(); }
    catch (SetupRefused e) { observed = $"not reachable: {e.Message}"; }
    catch (Exception e) { observed = $"THROWS {e.GetType().Name}"; }
    Console.WriteLine($"{id} | {what} | predicted: {predicted} | observed: {observed}");
}

// --- BlindBudet ---------------------------------------------------------------------------------

string BShow(BB.Result<BB.AuctionEvent[]> r) =>
    r is BB.Ok<BB.AuctionEvent[]> ok ? $"accepted, {ok.Value.Length} event(s)"
    : r is BB.Err e ? $"rejected: {e.Error.Value?.GetType().Name}" : "?";

BB.AuctionState BApply(BB.AuctionState s, BB.AuctionCommand c, BB.AuctionContext ctx)
{
    var r = BB.Decider.Decide(s, c, ctx);
    if (r is not BB.Ok<BB.AuctionEvent[]> ok) throw new SetupRefused($"{c.Value?.GetType().Name} {BShow(r)}");
    foreach (var e in ok.Value) s = BB.Decider.Evolve(s, e);
    return s;
}

(BB.AuctionState S, BB.AuctionContext Ctx, Guid Host, Guid Guest) BStarted(params decimal[] worths)
{
    var pack = new BB.AuctionPack("p", "P", [.. worths.Select((w, i) => new BB.Lot($"L{i}", w, "m"))]);
    var ctx = new BB.AuctionContext(NewId, () => clock, _ => pack, _ => 0);
    var s = BApply(BB.AuctionState.Initial, new BB.OpenAuction("Host", "p"), ctx);
    s = BApply(s, new BB.JoinAuction(s.JoinCode, "Guest"), ctx);
    s = BApply(s, new BB.StartAuction(s.GameId), ctx);
    return (s, ctx, s.Players[0].PlayerId, s.Players[1].PlayerId);
}

BB.AuctionState BPlayLot(BB.AuctionState s, BB.AuctionContext ctx, Guid host, Guid guest)
{
    var i = s.CurrentLotIndex;
    s = BApply(s, new BB.PlaceBid(s.GameId, host, i, 10m), ctx);
    s = BApply(s, new BB.PlaceBid(s.GameId, guest, i, 20m), ctx);
    return BApply(s, new BB.RevealLot(s.GameId, i), ctx);
}

Probe("P-BB1", "BlindBudet PlaceBid, lot index 99 of a deck of 2", "throws", () =>
{ var (s, ctx, host, _) = BStarted(100m, 1000m); return BShow(BB.Decider.Decide(s, new BB.PlaceBid(s.GameId, host, 99, 10m), ctx)); });
Probe("P-BB2", "BlindBudet PlaceBid, lot index -1", "throws", () =>
{ var (s, ctx, host, _) = BStarted(100m, 1000m); return BShow(BB.Decider.Decide(s, new BB.PlaceBid(s.GameId, host, -1, 10m), ctx)); });
Probe("P-BB3", "BlindBudet RevealLot, lot index 99 of a deck of 2", "throws", () =>
{ var (s, ctx, _, _) = BStarted(100m, 1000m); return BShow(BB.Decider.Decide(s, new BB.RevealLot(s.GameId, 99), ctx)); });
Probe("P-BB4", "BlindBudet RevealLot, lot index -1", "throws", () =>
{ var (s, ctx, _, _) = BStarted(100m, 1000m); return BShow(BB.Decider.Decide(s, new BB.RevealLot(s.GameId, -1), ctx)); });

Probe("X-BB1", "BlindBudet PlaceBid on lot 1 while lot 0 is the current one", "no throw", () =>
{ var (s, ctx, host, _) = BStarted(100m, 1000m); return BShow(BB.Decider.Decide(s, new BB.PlaceBid(s.GameId, host, 1, 10m), ctx)); });
Probe("X-BB2", "BlindBudet PlaceBid by someone who never joined", "no throw", () =>
{ var (s, ctx, _, _) = BStarted(100m, 1000m); return BShow(BB.Decider.Decide(s, new BB.PlaceBid(s.GameId, stranger, 0, 10m), ctx)); });
Probe("X-BB3", "BlindBudet AskNextLot while the current lot is not revealed", "no throw", () =>
{ var (s, ctx, _, _) = BStarted(100m, 1000m); return BShow(BB.Decider.Decide(s, new BB.AskNextLot(s.GameId), ctx)); });
Probe("X-BB4", "BlindBudet EndAuction while no lot is revealed", "no throw", () =>
{ var (s, ctx, _, _) = BStarted(100m, 1000m); return BShow(BB.Decider.Decide(s, new BB.EndAuction(s.GameId), ctx)); });
Probe("X-BB5", "BlindBudet AskNextLot after the last lot is revealed", "no throw", () =>
{
    var (s, ctx, host, guest) = BStarted(100m);
    s = BPlayLot(s, ctx, host, guest);
    var r = BB.Decider.Decide(s, new BB.AskNextLot(s.GameId), ctx);
    return r is BB.Ok<BB.AuctionEvent[]> ok
        ? $"accepted; current lot index {BB.Decider.Evolve(s, ok.Value[0]).CurrentLotIndex} of a deck of {s.Lots.Count}"
        : BShow(r);
});
Probe("X-BB6", "BlindBudet PlaceBid on the current lot after AskNextLot ran past the last lot", "throws (an index outside the deck)", () =>
{
    var (s, ctx, host, guest) = BStarted(100m);
    s = BPlayLot(s, ctx, host, guest);
    s = BApply(s, new BB.AskNextLot(s.GameId), ctx);
    return BShow(BB.Decider.Decide(s, new BB.PlaceBid(s.GameId, host, s.CurrentLotIndex, 10m), ctx));
});
Probe("X-BB7", "BlindBudet EndAuction on an auction that has ended", "no throw", () =>
{
    var (s, ctx, host, guest) = BStarted(100m);
    s = BPlayLot(s, ctx, host, guest);
    s = BApply(s, new BB.EndAuction(s.GameId), ctx);
    return BShow(BB.Decider.Decide(s, new BB.EndAuction(s.GameId), ctx));
});
Probe("X-BB8", "BlindBudet PlaceBid on lot 0 of a pack with no lots", "not mentioned", () =>
{ var (s, ctx, host, _) = BStarted(); return BShow(BB.Decider.Decide(s, new BB.PlaceBid(s.GameId, host, 0, 10m), ctx)); });

// --- Mer eller Mindre ---------------------------------------------------------------------------

string MShow(MEM.Result<MEM.GameEvent[]> r) =>
    r is MEM.Ok<MEM.GameEvent[]> ok ? $"accepted, {ok.Value.Length} event(s)"
    : r is MEM.Err e ? $"rejected: {e.Error.Value?.GetType().Name}" : "?";

MEM.GameState MApply(MEM.GameState s, MEM.GameCommand c, MEM.GameContext ctx)
{
    var r = MEM.Decider.Decide(s, c, ctx);
    if (r is not MEM.Ok<MEM.GameEvent[]> ok) throw new SetupRefused($"{c.Value?.GetType().Name} {MShow(r)}");
    foreach (var e in ok.Value) s = MEM.Decider.Evolve(s, e);
    return s;
}

(MEM.GameState S, MEM.GameContext Ctx, Guid Host, Guid Guest) MStarted(params (decimal A, decimal B)[] cards)
{
    var pack = new MEM.QuestionPack("p", "P", [.. cards.Select((c, i) => new MEM.Question($"Q{i}", "A", "B", c.A, c.B, "y", "How many?"))]);
    var ctx = new MEM.GameContext(NewId, () => clock, _ => pack, _ => 0);
    var s = MApply(MEM.GameState.Initial, new MEM.OpenLobby("Host", "p", 4), ctx);
    s = MApply(s, new MEM.JoinGame(s.JoinCode, "Guest"), ctx);
    s = MApply(s, new MEM.StartGame(s.GameId), ctx);
    return (s, ctx, s.Players[0].PlayerId, s.Players[1].PlayerId);
}

MEM.GameState MAnswerBoth(MEM.GameState s, MEM.GameContext ctx, Guid host, Guid guest)
{
    var i = s.CurrentQuestionIndex;
    s = MApply(s, new MEM.SubmitDirection(s.GameId, host, MEM.Direction.Mer), ctx);
    s = MApply(s, new MEM.SubmitDirection(s.GameId, guest, MEM.Direction.Mer), ctx);
    s = MApply(s, new MEM.RevealDirection(s.GameId, i), ctx);
    s = MApply(s, new MEM.SubmitDifference(s.GameId, host, 5m), ctx);
    return MApply(s, new MEM.SubmitDifference(s.GameId, guest, 5m), ctx);
}

MEM.GameState MPlayQuestion(MEM.GameState s, MEM.GameContext ctx, Guid host, Guid guest)
{
    var i = s.CurrentQuestionIndex;
    return MApply(MAnswerBoth(s, ctx, host, guest), new MEM.ScoreDifference(s.GameId, i), ctx);
}

Probe("P-MEM1", "Mer eller Mindre RevealDirection, question index 99 of a deck of 2", "throws", () =>
{ var (s, ctx, _, _) = MStarted((30m, 20m), (10m, 40m)); return MShow(MEM.Decider.Decide(s, new MEM.RevealDirection(s.GameId, 99), ctx)); });
Probe("P-MEM2", "Mer eller Mindre ScoreDifference, question index 99 of a deck of 2", "throws", () =>
{ var (s, ctx, _, _) = MStarted((30m, 20m), (10m, 40m)); return MShow(MEM.Decider.Decide(s, new MEM.ScoreDifference(s.GameId, 99), ctx)); });
Probe("P-MEM3", "Mer eller Mindre SubmitDirection after AskNextQuestion ran past the last question", "throws", () =>
{
    var (s, ctx, host, guest) = MStarted((30m, 20m));
    s = MPlayQuestion(s, ctx, host, guest);
    s = MApply(s, new MEM.AskNextQuestion(s.GameId), ctx);
    return MShow(MEM.Decider.Decide(s, new MEM.SubmitDirection(s.GameId, host, MEM.Direction.Mer), ctx));
});
Probe("P-MEM4", "Mer eller Mindre SubmitDifference after AskNextQuestion ran past the last question", "throws", () =>
{
    var (s, ctx, host, guest) = MStarted((30m, 20m));
    s = MPlayQuestion(s, ctx, host, guest);
    s = MApply(s, new MEM.AskNextQuestion(s.GameId), ctx);
    return MShow(MEM.Decider.Decide(s, new MEM.SubmitDifference(s.GameId, host, 5m), ctx));
});

Probe("X-MEM1", "Mer eller Mindre RevealDirection for question 1 while question 0 is the current one", "no throw", () =>
{ var (s, ctx, _, _) = MStarted((30m, 20m), (10m, 40m)); return MShow(MEM.Decider.Decide(s, new MEM.RevealDirection(s.GameId, 1), ctx)); });
Probe("X-MEM2", "Mer eller Mindre AskNextQuestion while the current question is not scored", "no throw", () =>
{ var (s, ctx, _, _) = MStarted((30m, 20m), (10m, 40m)); return MShow(MEM.Decider.Decide(s, new MEM.AskNextQuestion(s.GameId), ctx)); });
Probe("X-MEM3", "Mer eller Mindre EndGame while no question is scored", "no throw", () =>
{ var (s, ctx, _, _) = MStarted((30m, 20m), (10m, 40m)); return MShow(MEM.Decider.Decide(s, new MEM.EndGame(s.GameId), ctx)); });
Probe("X-MEM4", "Mer eller Mindre SubmitDirection by someone who never joined", "no throw", () =>
{ var (s, ctx, _, _) = MStarted((30m, 20m), (10m, 40m)); return MShow(MEM.Decider.Decide(s, new MEM.SubmitDirection(s.GameId, stranger, MEM.Direction.Mer), ctx)); });
Probe("X-MEM5", "Mer eller Mindre EndGame on a game that has ended", "no throw", () =>
{
    var (s, ctx, host, guest) = MStarted((30m, 20m));
    s = MPlayQuestion(s, ctx, host, guest);
    s = MApply(s, new MEM.EndGame(s.GameId), ctx);
    return MShow(MEM.Decider.Decide(s, new MEM.EndGame(s.GameId), ctx));
});
Probe("X-MEM6", "Mer eller Mindre SubmitDirection in a game opened on a pack with no questions", "not mentioned", () =>
{ var (s, ctx, host, _) = MStarted(); return MShow(MEM.Decider.Decide(s, new MEM.SubmitDirection(s.GameId, host, MEM.Direction.Mer), ctx)); });
Probe("X-MEM7", "Mer eller Mindre ScoreDifference on a card whose values are decimal.MaxValue and -1", "not mentioned", () =>
{
    var (s, ctx, host, guest) = MStarted((decimal.MaxValue, -1m));
    s = MAnswerBoth(s, ctx, host, guest);
    return MShow(MEM.Decider.Decide(s, new MEM.ScoreDifference(s.GameId, 0), ctx));
});

// --- Tänk Till Tusen ----------------------------------------------------------------------------

string TShow(TTT.Result<TTT.TankEvent[]> r) =>
    r is TTT.Ok<TTT.TankEvent[]> ok ? $"accepted, {ok.Value.Length} event(s)"
    : r is TTT.Err e ? $"rejected: {e.Error.Value?.GetType().Name}" : "?";

TTT.TankState TApply(TTT.TankState s, TTT.TankCommand c, TTT.TankContext ctx)
{
    var r = TTT.Decider.Decide(s, c, ctx);
    if (r is not TTT.Ok<TTT.TankEvent[]> ok) throw new SetupRefused($"{c.Value?.GetType().Name} {TShow(r)}");
    foreach (var e in ok.Value) s = TTT.Decider.Evolve(s, e);
    return s;
}

// Every puzzle is [10, 10] with target 100; "hit" multiplies the two (100), "miss" adds them (20).
var hit = new TTT.Solution([new TTT.Step(0, TTT.Operator.Mul, 1)], 2);
var miss = new TTT.Solution([new TTT.Step(0, TTT.Operator.Add, 1)], 2);

(TTT.TankState S, TTT.TankContext Ctx, Guid Host, Guid Guest) TStarted(int puzzles)
{
    IReadOnlyList<TTT.Puzzle> set = [.. Enumerable.Range(0, puzzles).Select(_ => new TTT.Puzzle([10, 10], 100, hit))];
    var ctx = new TTT.TankContext(NewId, () => clock, (_, _) => set);
    var s = TApply(TTT.TankState.Initial, new TTT.OpenLobby("Host", TTT.Difficulty.Klassisk, 4), ctx);
    s = TApply(s, new TTT.JoinGame(s.JoinCode, "Guest"), ctx);
    s = TApply(s, new TTT.StartGame(s.GameId), ctx);
    return (s, ctx, s.Players[0].PlayerId, s.Players[1].PlayerId);
}

TTT.TankState TPlayRound(TTT.TankState s, TTT.TankContext ctx, Guid host, Guid guest)
{
    var i = s.CurrentRoundIndex;
    s = TApply(s, new TTT.SubmitSolution(s.GameId, host, i, hit), ctx);
    s = TApply(s, new TTT.SubmitSolution(s.GameId, guest, i, miss), ctx);
    return TApply(s, new TTT.ScoreRound(s.GameId, i), ctx);
}

Probe("P-TTT1", "Tänk Till Tusen SubmitSolution, round index 99 of a set of 2", "throws", () =>
{ var (s, ctx, host, _) = TStarted(2); return TShow(TTT.Decider.Decide(s, new TTT.SubmitSolution(s.GameId, host, 99, hit), ctx)); });
Probe("P-TTT2", "Tänk Till Tusen SubmitSolution, round index -1", "throws", () =>
{ var (s, ctx, host, _) = TStarted(2); return TShow(TTT.Decider.Decide(s, new TTT.SubmitSolution(s.GameId, host, -1, hit), ctx)); });
Probe("P-TTT3", "Tänk Till Tusen ScoreRound, round index 99 of a set of 2", "throws", () =>
{ var (s, ctx, _, _) = TStarted(2); return TShow(TTT.Decider.Decide(s, new TTT.ScoreRound(s.GameId, 99), ctx)); });
Probe("P-TTT4", "Tänk Till Tusen ScoreRound, round index -1", "throws", () =>
{ var (s, ctx, _, _) = TStarted(2); return TShow(TTT.Decider.Decide(s, new TTT.ScoreRound(s.GameId, -1), ctx)); });

Probe("X-TTT1", "Tänk Till Tusen SubmitSolution for round 1 while round 0 is the current one", "no throw", () =>
{ var (s, ctx, host, _) = TStarted(2); return TShow(TTT.Decider.Decide(s, new TTT.SubmitSolution(s.GameId, host, 1, hit), ctx)); });
Probe("X-TTT2", "Tänk Till Tusen SubmitSolution by someone who never joined", "no throw", () =>
{ var (s, ctx, _, _) = TStarted(2); return TShow(TTT.Decider.Decide(s, new TTT.SubmitSolution(s.GameId, stranger, 0, hit), ctx)); });
Probe("X-TTT3", "Tänk Till Tusen AskNextPuzzle while the current round is not scored", "no throw", () =>
{ var (s, ctx, _, _) = TStarted(2); return TShow(TTT.Decider.Decide(s, new TTT.AskNextPuzzle(s.GameId), ctx)); });
Probe("X-TTT4", "Tänk Till Tusen EndGame while no round is scored", "no throw", () =>
{ var (s, ctx, _, _) = TStarted(2); return TShow(TTT.Decider.Decide(s, new TTT.EndGame(s.GameId), ctx)); });
Probe("X-TTT5", "Tänk Till Tusen AskNextPuzzle after the last round is scored", "no throw", () =>
{
    var (s, ctx, host, guest) = TStarted(1);
    s = TPlayRound(s, ctx, host, guest);
    var r = TTT.Decider.Decide(s, new TTT.AskNextPuzzle(s.GameId), ctx);
    return r is TTT.Ok<TTT.TankEvent[]> ok
        ? $"accepted; current round index {TTT.Decider.Evolve(s, ok.Value[0]).CurrentRoundIndex} of a set of {s.Rounds.Count}"
        : TShow(r);
});
Probe("X-TTT6", "Tänk Till Tusen SubmitSolution on the current round after AskNextPuzzle ran past the last round", "throws (an index outside the set)", () =>
{
    var (s, ctx, host, guest) = TStarted(1);
    s = TPlayRound(s, ctx, host, guest);
    s = TApply(s, new TTT.AskNextPuzzle(s.GameId), ctx);
    return TShow(TTT.Decider.Decide(s, new TTT.SubmitSolution(s.GameId, host, s.CurrentRoundIndex, hit), ctx));
});
Probe("X-TTT7", "Tänk Till Tusen EndGame on a game that has ended", "no throw", () =>
{
    var (s, ctx, host, guest) = TStarted(1);
    s = TPlayRound(s, ctx, host, guest);
    s = TApply(s, new TTT.EndGame(s.GameId), ctx);
    return TShow(TTT.Decider.Decide(s, new TTT.EndGame(s.GameId), ctx));
});
Probe("X-TTT8", "Tänk Till Tusen SubmitSolution whose answer index is int.MaxValue and whose step indexes are -1 and int.MaxValue", "no throw", () =>
{
    var (s, ctx, host, _) = TStarted(2);
    var odd = new TTT.Solution([new TTT.Step(-1, TTT.Operator.Mul, int.MaxValue)], int.MaxValue);
    return TShow(TTT.Decider.Decide(s, new TTT.SubmitSolution(s.GameId, host, 0, odd), ctx));
});
Probe("X-TTT9", "Tänk Till Tusen SubmitSolution on round 0 of a game opened on a set with no puzzles", "not mentioned", () =>
{ var (s, ctx, host, _) = TStarted(0); return TShow(TTT.Decider.Decide(s, new TTT.SubmitSolution(s.GameId, host, 0, hit), ctx)); });

/// <summary>A command of a setup was refused: the case cannot be reached any more.</summary>
sealed class SetupRefused(string message) : Exception(message);
