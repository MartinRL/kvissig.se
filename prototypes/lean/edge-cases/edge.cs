#:project ../../../src/Blindbudet.Domain/Blindbudet.Domain.csproj
#:project ../../../src/MerEllerMindre.Domain/MerEllerMindre.Domain.csproj

// Runs, against the real deciders, the inputs a reader of the decide bodies said no test pins.
// Read-only: it calls Decide and Evolve and prints what happens. Run from the repository root:
//   dotnet run prototypes/lean/edge-cases/edge.cs
using BB = Blindbudet.Domain;
using MEM = MerEllerMindre.Domain;

var pack = new BB.AuctionPack("p", "P", [new BB.Lot("A", 100m, "m"), new BB.Lot("B", 1000m, "m")]);
var n = 0;
var ctx = new BB.AuctionContext(() => new Guid(++n, 0, 0, new byte[8]), () => DateTimeOffset.UnixEpoch, _ => pack, _ => 0);
var stranger = new Guid(999, 0, 0, new byte[8]);

void Case(string name, Func<string> run)
{
    try { Console.WriteLine($"{name}: {run()}"); }
    catch (Exception e) when (e.GetType() == typeof(Exception)) { Console.WriteLine($"{name}: {e.Message}"); }
    catch (Exception e) { Console.WriteLine($"{name}: THROWS {e.GetType().Name}: {e.Message}"); }
}

string Show(BB.Result<BB.AuctionEvent[]> r) =>
    r is BB.Ok<BB.AuctionEvent[]> ok ? $"accepted, {ok.Value.Length} event(s)"
    : r is BB.Err e ? $"rejected: {e.Error.Value?.GetType().Name}" : "?";

BB.AuctionState Apply(BB.AuctionState s, BB.AuctionCommand c)
{
    var r = BB.Decider.Decide(s, c, ctx);
    if (r is BB.Ok<BB.AuctionEvent[]> ok) { foreach (var e in ok.Value) s = BB.Decider.Evolve(s, e); return s; }
    throw new Exception(Show(r));
}

var s0 = BB.AuctionState.Initial;
Case("BB1 EndAuction on the initial state (no players)", () => Show(BB.Decider.Decide(s0, new BB.EndAuction(Guid.Empty), ctx)));

var s = Apply(s0, new BB.OpenAuction("Host", "p"));
s = Apply(s, new BB.JoinAuction(s.JoinCode, "Guest"));
s = Apply(s, new BB.StartAuction(s.GameId));
var host = s.Players[0].PlayerId;
var guest = s.Players[1].PlayerId;

s = Apply(s, new BB.PlaceBid(s.GameId, host, 0, 50m));
s = Apply(s, new BB.PlaceBid(s.GameId, guest, 0, 60m));
Case("BB2 PlaceBid 90 on a lot worth 100 by someone who never joined", () => { s = Apply(s, new BB.PlaceBid(s.GameId, stranger, 0, 90m)); return "accepted"; });
Case("BB3 RevealLot after it (players bid 50 and 60)", () =>
{
    s = Apply(s, new BB.RevealLot(s.GameId, 0));
    var l = s.Lots[0];
    return $"winners={l.WinnerIds.Count} pricePaid={l.PricePaid} profits=[{string.Join(",", l.Profits.Values)}]";
});
Case("BB4 RevealLot with lot index 99", () => Show(BB.Decider.Decide(s, new BB.RevealLot(s.GameId, 99), ctx)));

s = Apply(s, new BB.AskNextLot(s.GameId));
s = Apply(s, new BB.PlaceBid(s.GameId, host, 1, 996m));
s = Apply(s, new BB.PlaceBid(s.GameId, guest, 1, 500m));
Case("BB5 winning bid 996 on a lot worth 1000", () =>
{
    s = Apply(s, new BB.RevealLot(s.GameId, 1));
    var l = s.Lots[1];
    return $"winners={l.WinnerIds.Count} profits=[{string.Join(",", l.Profits.Values)}]";
});
Case("BB6 AskNextLot after the last lot", () =>
{
    var t = Apply(s, new BB.AskNextLot(s.GameId));
    return $"accepted; currentLotIndex={t.CurrentLotIndex} with {t.Lots.Count} lots";
});
s = Apply(s, new BB.EndAuction(s.GameId));
Case("BB7 StartAuction on an ended auction", () =>
{
    var t = Apply(s, new BB.StartAuction(s.GameId));
    return $"accepted; phase {s.Phase} -> {t.Phase}, currentLotIndex {s.CurrentLotIndex} -> {t.CurrentLotIndex}";
});

Case("MEM1 NormalizeDifference(1e27, 0.5)", () => MEM.Decider.NormalizeDifference(1e27m, 0.5m).ToString());
Case("MEM2 EndGame on the initial state (no players)", () =>
{
    var r = MEM.Decider.Decide(MEM.GameState.Initial, new MEM.EndGame(Guid.Empty), MEM.GameContext.Default);
    return r is MEM.Ok<MEM.GameEvent[]> ok ? $"accepted, {ok.Value.Length} event(s)" : "rejected";
});

// Inputs the web shell lets through (read from the endpoints): any joined player may post a bid in
// any phase, anyone with the join code may post start in any phase, and a difference guess is an
// unbounded decimal.
var b = Apply(BB.AuctionState.Initial, new BB.OpenAuction("Host", "p"));
var bh = b.Players[0].PlayerId;
Case("BB8 PlaceBid by the host while still in the lobby", () => Show(BB.Decider.Decide(b, new BB.PlaceBid(b.GameId, bh, b.CurrentLotIndex, 10m), ctx)));
b = Apply(b, new BB.JoinAuction(b.JoinCode, "Guest"));
var bg = b.Players[1].PlayerId;
b = Apply(b, new BB.StartAuction(b.GameId));
b = Apply(b, new BB.PlaceBid(b.GameId, bh, 0, 50m));
b = Apply(b, new BB.PlaceBid(b.GameId, bg, 0, 60m));
b = Apply(b, new BB.RevealLot(b.GameId, 0));
b = Apply(b, new BB.AskNextLot(b.GameId));
Case("BB9 StartAuction again in the middle of a started auction", () =>
{
    var t = Apply(b, new BB.StartAuction(b.GameId));
    return $"accepted; currentLotIndex {b.CurrentLotIndex} -> {t.CurrentLotIndex}, and lot {t.CurrentLotIndex} is resolved={t.Lots[t.CurrentLotIndex].Resolved}";
});

var qs = Enumerable.Range(0, 4).Select(i => new MEM.Question($"Q{i}", "A", "B", 30m, 20m, "y", "How many?")).ToList();
var mpack = new MEM.QuestionPack("p", "P", qs);
var m = 1000;
var mctx = new MEM.GameContext(() => new Guid(++m, 0, 0, new byte[8]), () => DateTimeOffset.UnixEpoch, _ => mpack, _ => 0);
MEM.GameState MApply(MEM.GameState st, MEM.GameCommand c)
{
    var r = MEM.Decider.Decide(st, c, mctx);
    if (r is MEM.Ok<MEM.GameEvent[]> ok) { foreach (var e in ok.Value) st = MEM.Decider.Evolve(st, e); return st; }
    throw new Exception(r is MEM.Err er ? $"rejected: {er.Error.Value?.GetType().Name}" : "?");
}
var g = MEM.GameState.Initial;
var mh = Guid.Empty;
var mg = Guid.Empty;
Case("MEM3 setup: open, join, start, both directions, reveal (card values 30 and 20)", () =>
{
    g = MApply(g, new MEM.OpenLobby("Host", "p", 4));
    g = MApply(g, new MEM.JoinGame(g.JoinCode, "Guest"));
    g = MApply(g, new MEM.StartGame(g.GameId));
    mh = g.Players[0].PlayerId;
    mg = g.Players[1].PlayerId;
    g = MApply(g, new MEM.SubmitDirection(g.GameId, mh, MEM.Direction.Mer));
    g = MApply(g, new MEM.SubmitDirection(g.GameId, mg, MEM.Direction.Mer));
    if (!g.DirectionRevealed(g.CurrentQuestionIndex)) g = MApply(g, new MEM.RevealDirection(g.GameId, 0));
    return $"ok, question {g.CurrentQuestionIndex}, direction revealed={g.DirectionRevealed(g.CurrentQuestionIndex)}";
});
Case("MEM4 SubmitDifference with a guess of 7e28", () => { g = MApply(g, new MEM.SubmitDifference(g.GameId, mh, 70000000000000000000000000000m)); return "accepted"; });
Case("MEM5 the other player guesses 5", () => { g = MApply(g, new MEM.SubmitDifference(g.GameId, mg, 5m)); return "accepted"; });
Case("MEM6 ScoreDifference for that question", () => { g = MApply(g, new MEM.ScoreDifference(g.GameId, 0)); return "accepted"; });
