#:project ../../../src/Blindbudet.Domain/Blindbudet.Domain.csproj

// A probe, not a test suite: random command histories against the real BlindBudet decider, with no
// library. It asks what a generated "totality and invariants" test would see. Seeded, so it repeats.
// Run from the repository root:  dotnet run prototypes/lean/edge-cases/fuzz.cs
using BB = Blindbudet.Domain;

const int Histories = 10000;
const int Steps = 40;

var pack = new BB.AuctionPack("p", "P", [new BB.Lot("A", 100m, "m"), new BB.Lot("B", 1000m, "m"), new BB.Lot("C", 0m, "m")]);
var rng = new Random(20261219);
var guids = 0;
var ctx = new BB.AuctionContext(() => new Guid(++guids, 0, 0, new byte[8]), () => DateTimeOffset.UnixEpoch, _ => pack, n => rng.Next(n));
var stranger = new Guid(999999, 0, 0, new byte[8]);
decimal[] amounts = [-1m, 0m, 50m, 100m, 150m, 996m, 1000m];
string[] names = ["Ada", "Bo", "Cy"];

var findings = new Dictionary<string, (int Count, int First, int AtStep, string Example)>();
void Note(string kind, int history, List<string> trace)
{
    findings[kind] = findings.TryGetValue(kind, out var f)
        ? (f.Count + 1, f.First, f.AtStep, f.Example)
        : (1, history, trace.Count, string.Join(" > ", trace));
}

Guid PickPlayer(BB.AuctionState s) =>
    s.Players.Count == 0 || rng.Next(10) == 0 ? stranger : s.Players[rng.Next(s.Players.Count)].PlayerId;
int PickLot(BB.AuctionState s) => rng.Next(5) == 0 ? rng.Next(-1, s.Lots.Count + 2) : s.CurrentLotIndex;

BB.AuctionCommand Next(BB.AuctionState s) => rng.Next(7) switch
{
    0 => new BB.OpenAuction("Host", "p"),
    1 => new BB.JoinAuction(s.JoinCode, names[rng.Next(names.Length)]),
    2 => new BB.StartAuction(s.GameId),
    3 => new BB.PlaceBid(s.GameId, PickPlayer(s), PickLot(s), amounts[rng.Next(amounts.Length)]),
    4 => new BB.RevealLot(s.GameId, PickLot(s)),
    5 => new BB.AskNextLot(s.GameId),
    _ => new BB.EndAuction(s.GameId),
};

// The invariants a reader would write down first. Returns the first one broken, or null.
string? Broken(BB.AuctionState before, BB.AuctionState s, string name)
{
    if (s.Phase < before.Phase) return $"phase goes backward, {before.Phase} -> {s.Phase}, on {name}";
    if (s.Phase == BB.AuctionPhase.Started && (s.CurrentLotIndex < 0 || s.CurrentLotIndex >= s.Lots.Count))
        return $"current lot index outside the deck after {name}";
    foreach (var l in s.Lots)
    {
        if (l.Bids.Keys.Any(k => s.Players.All(p => p.PlayerId != k))) return "a bid held for someone who is not a player";
        if (l.Bids.Values.Any(b => b < 0)) return "a negative bid in state";
        if (!l.Resolved) continue;
        if (l.Profits.Values.Any(p => p < 0 || p > 100)) return "a profit outside 0..100";
        if (l.WinnerIds.Count == 0 && l.PricePaid is > 0) return "no winner, yet a price paid above 0";
    }
    return null;
}

var accepted = 0;
var rejected = 0;
var clean = 0;
for (var h = 1; h <= Histories; h++)
{
    var s = BB.AuctionState.Initial;
    var trace = new List<string>();
    var ok = true;
    for (var i = 0; i < Steps && ok; i++)
    {
        var cmd = Next(s);
        var name = cmd.Value!.GetType().Name;
        trace.Add(name);
        BB.Result<BB.AuctionEvent[]> r;
        try { r = BB.Decider.Decide(s, cmd, ctx); }
        catch (Exception e) { Note($"Decide throws {e.GetType().Name} on {name} in phase {s.Phase}", h, trace); ok = false; continue; }
        if (r is not BB.Ok<BB.AuctionEvent[]> good) { rejected++; continue; }
        accepted++;
        var before = s;
        try { foreach (var e in good.Value) s = BB.Decider.Evolve(s, e); }
        catch (Exception e) { Note($"Evolve throws {e.GetType().Name} after {name}", h, trace); ok = false; continue; }
        if (Broken(before, s, name) is { } what) { Note(what, h, trace); ok = false; }
    }
    if (ok) clean++;
}

Console.WriteLine($"{Histories} histories of up to {Steps} commands: {accepted} accepted, {rejected} rejected, {clean} histories with nothing to report");
foreach (var (kind, f) in findings.OrderBy(kv => kv.Value.First).ThenBy(kv => kv.Key))
    Console.WriteLine($"- {kind}: {f.Count} histories, first is history {f.First} at step {f.AtStep}: {(f.Example.Length > 150 ? "..." + f.Example[^150..] : f.Example)}");
