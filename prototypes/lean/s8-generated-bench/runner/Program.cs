// S8, after S6: seeded, state-aware random histories played against tonight's BlindBudet decider (the copy
// under out/refsrc). Writes a header line (catalog, empty state), one JSON line per history, and
// a coverage table. DEFINITION.md section 4 specifies what this file generates.
// Usage: Runner <histories> <seed> <out.jsonl> <coverage.tsv> [probes]
using System.Diagnostics;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Text.Json.Serialization.Metadata;
using Blindbudet.Domain;

var (count, seed, probes) = (int.Parse(args[0]), int.Parse(args[1]), args.Length > 4);
var wall = Stopwatch.StartNew();
var (choosing, deciding, writing) = (new Stopwatch(), new Stopwatch(), new Stopwatch());

// Every stored property of the real records, by reflection: camelCase, ids and instants as
// numbers, dictionaries as lists of pairs in enumeration order, an unset value as null.
var json = new JsonSerializerOptions
{
    PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
    Converters = { new JsonStringEnumConverter(JsonNamingPolicy.CamelCase), new IdAsNumber(), new InstantAsTicks(), new Pairs<decimal>(), new Pairs<int>() },
    TypeInfoResolver = new DefaultJsonTypeInfoResolver { Modifiers = { StoredOnly } },
};
using var stream = File.Create(args[2]);
using var writer = new Utf8JsonWriter(stream, new JsonWriterOptions { Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping });
void Write<T>(string name, T value) { writer.WritePropertyName(name); JsonSerializer.Serialize(writer, value, json); }
void WriteTagged(object value) // {"<record name>": {its props}}
{
    writer.WriteStartObject();
    writer.WritePropertyName(value.GetType().Name);
    JsonSerializer.Serialize(writer, value, value.GetType(), json);
    writer.WriteEndObject();
}
void EndLine() { writer.Flush(); stream.WriteByte((byte)'\n'); writer.Reset(); }

AuctionPack Pack(string slug, params decimal[] worths) =>
    new(slug, slug, worths.Select((w, i) => new Lot($"{slug}#{i}", w, i % 2 == 0 ? "kr" : "m")).ToList());
List<AuctionPack> packs =
[
    Pack("duo", 100, 1000), Pack("trio", 200, 0, 7), Pack("quad", 40, 3, 600, 8), Pack("odd", 1, -5, 250, 1000000007),
    Pack("Mini-caps", 50, 60, 70, 80, 90, 100, 110, 120), Pack("mini-seven", 10, 20, 30, 40, 50, 60, 70),
    Pack("gemini-pool", 0, 15, 25, 35, 45, 55, 65, 75, 85, 95, 400, 999), Pack("void"),
];
if (probes) packs.Add(Pack("big", 1000000000000000000000000001m));
string[] names = ["Martin", "Åsa", "Bo", "🦊 Räven", "Cy", "Dee"];
string[] kinds =
[
    "wrong-phase", "stranger-bid", "bad-lot-index", "repeated-start", "negative-amount", "over-high-amount",
    "double-bid", "late-bid", "taken-name", "unknown-pack", "repeated-id", "foreign-id",
    "other-lot", "early-next", "late-next", "early-end",
];

// The context: everything it hands out during one decision is recorded.
var rng = new Random(seed);
var (guids, times, draws) = (new List<Guid>(), new List<DateTimeOffset>(), new List<int[]>());
Guid? repeatedId = null;
var badDraw = false;
var clock = new DateTimeOffset(2026, 12, 19, 0, 0, 0, TimeSpan.Zero);
Guid FreshId() => new(rng.Next(1, int.MaxValue), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
var context = new AuctionContext(
    NewGuid: () => { var id = repeatedId ?? FreshId(); repeatedId = null; guids.Add(id); return id; },
    Now: () => { clock = clock.AddTicks(rng.Next(1, 1000)); times.Add(clock); return clock; },
    FindPack: slug => packs.FirstOrDefault(p => p.PackId == slug),
    NextRandom: bound => { var draw = badDraw ? bound : rng.Next(bound); draws.Add([bound, draw]); return draw; });

var cover = new SortedDictionary<string, int>(StringComparer.Ordinal);
void Count(string key) => cover[key] = cover.GetValueOrDefault(key) + 1;

// One history's moving parts.
var state = AuctionState.Initial;
var pack = packs[0];
var target = 2;
var (decisions, accepted, reachedStarted, reachedEnded, fullEnd) = (0, 0, false, false, false);

bool InDeck(int i) => i >= 0 && i < state.Lots.Count;
decimal Worth(int i) => InDeck(i) ? state.Lots[i].Lot.TrueWorth : 100m;
Guid AnyPlayer() => state.Players[rng.Next(state.Players.Count)].PlayerId;
Guid Bidder(int lot)
{
    var pending = InDeck(lot) ? state.PendingBidPlayerIds(lot) : [];
    if (pending.Count > 0) return pending[rng.Next(pending.Count)];
    return state.Players.Count > 0 ? AnyPlayer() : FreshId();
}
decimal Amount(int lot)
{
    var w = Worth(lot);
    var bids = InDeck(lot) ? state.Lots[lot].Bids.Values.ToList() : [];
    var amount = rng.Next(8) switch
    {
        0 => w,
        1 => w - 1,
        2 => w + 1,
        3 => 0m,
        4 => Math.Floor(w * rng.Next(201) / 200),
        5 => bids.Count > 0 ? bids[rng.Next(bids.Count)] : Math.Floor(w / 2),
        6 => 2 * w + 5,
        _ => rng.Next(1001),
    };
    return Math.Max(amount, 0m);
}

AuctionCommand InPlace(Guid game, Guid code)
{
    if (state.Phase == AuctionPhase.NotCreated) return new OpenAuction(names[0], pack.PackId);
    if (state.Phase == AuctionPhase.Lobby)
        return state.Players.Count < target ? new JoinAuction(code, names[state.Players.Count]) : new StartAuction(game);
    var i = state.CurrentLotIndex;
    if (!InDeck(i)) return new EndAuction(game);
    if (state.Lots[i].Resolved) return state.HasNextLot ? new AskNextLot(game) : new EndAuction(game);
    return state.AllBidsIn(i) ? new RevealLot(game, i) : new PlaceBid(game, Bidder(i), i, Amount(i));
}

AuctionCommand? OutOfPlace(string kind)
{
    var (game, code, phase) = (state.GameId, state.JoinCode, state.Phase);
    var cur = InDeck(state.CurrentLotIndex) ? state.CurrentLotIndex : 0;
    AuctionCommand Bid(int lot, decimal amount) => new PlaceBid(game, Bidder(lot), lot, amount);
    AuctionCommand Open() => new OpenAuction(names[0], pack.PackId);
    switch (kind)
    {
        case "wrong-phase":
            AuctionCommand[] list = phase switch
            {
                AuctionPhase.NotCreated => [new JoinAuction(code, "Zed"), new StartAuction(game), Bid(0, Amount(0)), new RevealLot(game, 0), new AskNextLot(game), new EndAuction(game)],
                AuctionPhase.Lobby => [Bid(0, Amount(0)), Bid(state.CurrentLotIndex, Amount(0)), new RevealLot(game, 0), new AskNextLot(game), new EndAuction(game), Open(), new StartAuction(game)],
                AuctionPhase.Started => [new JoinAuction(code, "Zed"), Open(), new EndAuction(game), new AskNextLot(game), new RevealLot(game, cur)],
                _ => [new JoinAuction(code, "Zed"), Bid(cur, Amount(cur)), new RevealLot(game, cur), new AskNextLot(game), new EndAuction(game), Open()],
            };
            return list[rng.Next(list.Length)];
        case "stranger-bid":
            return new PlaceBid(game, FreshId(), cur, Amount(cur));
        case "bad-lot-index":
            var size = state.Lots.Count;
            int[] indexes = [-1, size, size + 1];
            var index = indexes[rng.Next(indexes.Length)];
            if (rng.Next(2) == 0) return Bid(index, Amount(index));
            return new RevealLot(game, index);
        case "other-lot": // a lot of the deck that is not the one being played
            var others = Enumerable.Range(0, state.Lots.Count).Where(i => i != state.CurrentLotIndex).ToList();
            if (others.Count == 0) return null;
            var other = others[rng.Next(others.Count)];
            if (rng.Next(2) == 0) return Bid(other, Amount(other));
            return new RevealLot(game, other);
        case "early-next":
            if (phase != AuctionPhase.Started || state.CurrentLotResolved) return null;
            return new AskNextLot(game);
        case "late-next":
            if (phase != AuctionPhase.Started || !state.CurrentLotResolved || state.HasNextLot) return null;
            return new AskNextLot(game);
        case "early-end":
            if (phase != AuctionPhase.Started || (state.CurrentLotResolved && !state.HasNextLot)) return null;
            return new EndAuction(game);
        case "repeated-start":
            if (phase < AuctionPhase.Started) return null;
            return new StartAuction(game);
        case "negative-amount":
            return Bid(cur, rng.Next(2) == 0 ? -1 : -1000);
        case "over-high-amount":
            return Bid(cur, rng.Next(2) == 0 ? 1000 * Math.Abs(Worth(cur)) + 1 : 1_000_000_000_000_000m);
        case "double-bid":
            var done = InDeck(cur) ? state.Lots[cur].Bids.Keys.ToList() : [];
            if (done.Count == 0) return null;
            return new PlaceBid(game, done[rng.Next(done.Count)], cur, Amount(cur));
        case "late-bid":
            var resolved = Enumerable.Range(0, state.Lots.Count).Where(i => state.Lots[i].Resolved).ToList();
            if (resolved.Count == 0 || state.Players.Count == 0) return null;
            var late = resolved[rng.Next(resolved.Count)];
            return new PlaceBid(game, AnyPlayer(), late, Amount(late));
        case "taken-name":
            if (state.Players.Count == 0) return null;
            return new JoinAuction(code, state.Players[rng.Next(state.Players.Count)].Name);
        case "unknown-pack":
            return new OpenAuction(names[0], "no-such-pack");
        case "repeated-id":
            if (phase != AuctionPhase.Lobby) return null;
            repeatedId = AnyPlayer();
            return new JoinAuction(code, names[Math.Min(state.Players.Count, names.Length - 1)]);
        default: // foreign-id
            if (phase == AuctionPhase.NotCreated) return null;
            return InPlace(FreshId(), FreshId());
    }
}

// What a decision exercised, read from the command and the state it met (not from the intent).
IEnumerable<string> Exercised(AuctionState s, object command, string tag)
{
    var expected = command switch
    {
        OpenAuction => AuctionPhase.NotCreated,
        JoinAuction or StartAuction => AuctionPhase.Lobby,
        _ => AuctionPhase.Started,
    };
    if (s.Phase != expected) yield return "command out of its phase";
    if (command is StartAuction && s.Phase >= AuctionPhase.Started) yield return "repeated start";
    if (tag == "repeated-id") yield return "id source repeats a player's id (by intent)";
    if (command is OpenAuction open && packs.All(p => p.PackId != open.PackId)) yield return "unknown pack";
    if (command is JoinAuction join && s.Players.Any(p => p.Name == join.PlayerName)) yield return "name already taken";
    var addressed = command switch
    {
        JoinAuction c => c.JoinCode == s.JoinCode,
        StartAuction c => c.GameId == s.GameId,
        PlaceBid c => c.GameId == s.GameId,
        RevealLot c => c.GameId == s.GameId,
        AskNextLot c => c.GameId == s.GameId,
        EndAuction c => c.GameId == s.GameId,
        _ => true,
    };
    if (!addressed) yield return "game id or join code of another auction";
    if (command is AskNextLot && s.Phase == AuctionPhase.Started && !s.CurrentLotResolved) yield return "next before the current lot is resolved";
    if (command is AskNextLot && s.Phase == AuctionPhase.Started && s.CurrentLotResolved && !s.HasNextLot) yield return "next after the last lot";
    if (command is EndAuction && s.Phase == AuctionPhase.Started && (!s.CurrentLotResolved || s.HasNextLot)) yield return "end with lots remaining";
    if (s.Phase == AuctionPhase.Started && s.Lots.Count == 0) yield return "started auction with an empty deck";
    var bid = command as PlaceBid;
    if (bid is not null && s.Players.All(p => p.PlayerId != bid.PlayerId)) yield return "bidder not in the roster (stranger)";
    if (bid is not null && bid.Amount < 0) yield return "amount below 0";
    if (bid is not null && bid.Amount >= 1_000_000_000_000_000m) yield return "amount of 10^15";
    if ((bid?.LotIndex ?? (command as RevealLot)?.LotIndex) is not { } lot) yield break;
    if (lot < 0 || lot >= s.Lots.Count) { yield return "lot index outside the deck"; yield break; }
    var (round, worth) = (s.Lots[lot], s.Lots[lot].Lot.TrueWorth);
    if (lot != s.CurrentLotIndex) yield return "lot index in the deck but not the current lot";
    if (worth == 0) yield return "lot worth 0";
    if (worth < 0) yield return "lot worth less than 0";
    if (round.Resolved) yield return "lot already resolved";
    if (bid is null && s.Players.Any(p => !round.Bids.ContainsKey(p.PlayerId))) yield return "reveal with bids pending";
    if (bid is not null && round.Bids.ContainsKey(bid.PlayerId)) yield return "bidder already bid on the lot";
    if (bid is not null && bid.Amount > worth) yield return "amount above the worth (overbid)";
    if (bid is not null && worth != 0 && bid.Amount / 1000 > Math.Abs(worth)) yield return "amount above 1000 times the worth";
}

// Which of S2's difference points an accepted reveal touches (rounding, bid order, shared wins).
void CountReveal(AuctionState before, LotRevealed reveal)
{
    var (round, worth, bid, winners) = (before.Lots[reveal.LotIndex], reveal.TrueWorth, reveal.PricePaid, reveal.WinnerIds.Count);
    var twice = worth == 0 ? 0 : (worth - bid) * 200 / worth; // twice the percentage: odd means a half
    Count("reveal\tscoring\t" + (winners == 0 ? "no winner" : bid == worth ? "exact bid, flat 10"
        : twice != Math.Floor(twice) ? "percentage neither whole nor half" : twice % 2 != 0 ? "percentage on a half" : "percentage whole"));
    var players = before.Players.Select(p => p.PlayerId).Distinct().ToList();
    var reordered = !round.Bids.Keys.Where(players.Contains).SequenceEqual(players);
    Count("reveal\twinners\t" + (winners > 1 ? "shared win" : winners == 1 ? "one winner" : "none") + (reordered ? ", bid order differs from player order" : ", bid order is player order"));
    if (worth == 0 && winners > 0) Count("reveal\tworth 0\twon by a bid of 0");
    if (round.Bids.Count > players.Count) Count("reveal\tstranger\ta stranger's bid in the lot");
}

void Step(AuctionCommand command, string tag)
{
    guids.Clear(); times.Clear(); draws.Clear();
    var before = state;
    AuctionEvent[]? events = null;
    string? rejection = null, thrown = null;
    deciding.Start();
    try
    {
        var decided = Decider.Decide(state, command, context);
        if (decided is Ok<AuctionEvent[]> ok)
        {
            foreach (var e in ok.Value) state = Decider.Evolve(state, e);
            events = ok.Value;
        }
        else if (decided is Err err) rejection = err.Error.Value!.GetType().Name;
    }
    catch (Exception e) { state = before; thrown = e.GetType().Name; }
    deciding.Stop();
    repeatedId = null;
    decisions++;

    writing.Start();
    writer.WriteStartObject();
    writer.WritePropertyName("cmd");
    WriteTagged(command.Value!);
    writer.WriteString("tag", tag);
    Write("guids", guids);
    Write("now", times);
    Write("draws", draws);
    writer.WriteStartObject("res");
    if (thrown is not null) writer.WriteString("thrown", thrown);
    else if (rejection is not null) writer.WriteString("rejected", rejection);
    else
    {
        writer.WriteStartArray("ok");
        foreach (var e in events!) WriteTagged(e.Value!);
        writer.WriteEndArray();
    }
    writer.WriteEndObject();
    if (events is not null) Write("state", state);
    writer.WriteEndObject();
    writing.Stop();

    var (name, outcome) = (command.Value!.GetType().Name, thrown is not null ? "thrown" : rejection is not null ? "rejected" : "accepted");
    Count($"cell\t{name}\t{before.Phase}\t{outcome}");
    if (events is null) Count($"detail\t{name}\t{before.Phase}\t{outcome}\t{rejection ?? thrown}");
    Count($"intent\t{tag}\t{outcome}");
    foreach (var kind in Exercised(before, command.Value!, tag)) Count($"exercised\t{kind}\t{outcome}");
    Count($"context\tids minted in a decision\t{guids.Count}");
    if (draws.Count > 0) Count($"context\trandom draws in a decision\t{draws.Count}");
    if (times.Count > 1) Count("context\tclock read more than once in a decision");
    if (events is not null && events[0].Value is LotRevealed reveal) CountReveal(before, reveal);
    if (events is not null) accepted++;
    reachedStarted |= state.Phase == AuctionPhase.Started;
    reachedEnded |= state.Phase == AuctionPhase.Ended;
    fullEnd |= events is not null && name == "EndAuction" && before.Phase == AuctionPhase.Started && before.Lots.All(l => l.Resolved);
}

void Begin(int h)
{
    rng = new Random(seed + h);
    state = AuctionState.Initial;
    (decisions, accepted, reachedStarted, reachedEnded, fullEnd, badDraw) = (0, 0, false, false, false, false);
    writer.WriteStartObject();
    writer.WriteNumber("h", h);
    writer.WriteStartArray("steps");
}

void End()
{
    writing.Start();
    writer.WriteEndArray();
    writer.WriteEndObject();
    EndLine();
    writing.Stop();
    string Bucket(int n) => $"{n / 10 * 10:000}-{n / 10 * 10 + 9:000}";
    Count($"history\tdecisions\t{Bucket(decisions)}");
    Count($"history\taccepted decisions\t{Bucket(accepted)}");
    Count($"history\tfinal phase\t{state.Phase}");
    Count($"history\tlots resolved at the end\t{state.Lots.Count(l => l.Resolved)}");
    Count($"history\tplayers at the end\t{state.Players.Count}");
    Count($"history\tpack\t{pack.PackId}");
    if (reachedStarted) Count("history\treached\tstarted");
    if (reachedEnded) Count("history\treached\tended");
    if (fullEnd) Count("history\treached\tended in place: EndAuction accepted in started with every lot resolved");
}

writer.WriteStartObject();
writer.WriteNumber("seed", seed);
Write("packs", packs);
Write("initial", AuctionState.Initial);
writer.WriteEndObject();
EndLine();

for (var h = 1; h <= count && !probes; h++)
{
    Begin(h);
    target = rng.Next(2, 6);
    var roll = rng.Next(100);
    pack = roll < 78 ? packs[rng.Next(4)] : roll < 98 ? packs[4 + rng.Next(3)] : packs[7];
    while (decisions < 150)
    {
        choosing.Start();
        var over = state.Phase == AuctionPhase.Ended;
        var stuck = state.Phase == AuctionPhase.Started && state.Lots.Count == 0;
        var stop = over ? rng.Next(2) == 0 : stuck && rng.Next(4) == 0;
        var tag = stop ? "" : over || rng.Next(100) < 25 ? kinds[rng.Next(kinds.Length)] : "in-place";
        var command = stop || tag == "in-place" ? null : OutOfPlace(tag);
        if (command is null) tag = "in-place";
        command ??= InPlace(state.GameId, state.JoinCode);
        choosing.Stop();
        if (stop) break;
        Step(command.Value, tag);
    }
    End();
}

if (probes)
{
    // Probe 1 (DEFINITION section 3): a random source that breaks its contract.
    Begin(1);
    badDraw = true;
    Step(new OpenAuction(names[0], "gemini-pool"), "probe: draw out of range");
    End();
    // Probe 2: a 28-digit worth, and a bid whose exact percentage is just below a half.
    Begin(2);
    Step(new OpenAuction(names[0], "big"), "probe: 28-digit worth");
    Step(new JoinAuction(state.JoinCode, names[1]), "probe");
    Step(new StartAuction(state.GameId), "probe");
    Step(new PlaceBid(state.GameId, state.Players[0].PlayerId, 0, 995000000000000000000000001m), "probe");
    Step(new PlaceBid(state.GameId, state.Players[1].PlayerId, 0, 0m), "probe");
    Step(new RevealLot(state.GameId, 0), "probe");
    End();
    // Probe 3 (added after step 5): a taken name sent to a started auction, which the generator never sends.
    Begin(3);
    Step(new OpenAuction(names[0], "duo"), "probe: taken name after the start");
    Step(new JoinAuction(state.JoinCode, names[1]), "probe");
    Step(new StartAuction(state.GameId), "probe");
    Step(new JoinAuction(state.JoinCode, names[0]), "probe");
    End();
}

File.WriteAllLines(args[3], cover.Select(kv => $"{kv.Key}\t{kv.Value}"));
var cells = cover.Where(kv => kv.Key.StartsWith("cell\t")).ToList();
int Total(string outcome) => cells.Where(kv => kv.Key.EndsWith(outcome)).Sum(kv => kv.Value);
Console.WriteLine($"{(probes ? 3 : count)} histories, seed {seed}: {cells.Sum(kv => kv.Value)} decisions ({Total("accepted")} accepted, {Total("rejected")} rejected, {Total("thrown")} thrown)");
Console.WriteLine($"time: choosing commands {choosing.ElapsedMilliseconds} ms, Decide and Evolve {deciding.ElapsedMilliseconds} ms, serialising and writing {writing.ElapsedMilliseconds} ms, whole process {wall.ElapsedMilliseconds} ms");

static void StoredOnly(JsonTypeInfo info)
{
    for (var i = info.Properties.Count - 1; i >= 0; i--)
        if (info.Properties[i].Set is null) info.Properties.RemoveAt(i);
}

sealed class IdAsNumber : JsonConverter<Guid>
{
    public override Guid Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions options) => throw new NotSupportedException();
    public override void Write(Utf8JsonWriter writer, Guid value, JsonSerializerOptions options) => WriteId(writer, value);

    // The 128 bits as one unsigned number (little-endian), so any id is a distinct Lean Nat.
    public static void WriteId(Utf8JsonWriter writer, Guid value)
    {
        Span<byte> bytes = stackalloc byte[16];
        value.TryWriteBytes(bytes);
        var (low, high) = (BitConverter.ToUInt64(bytes), BitConverter.ToUInt64(bytes[8..]));
        if (high == 0) writer.WriteNumberValue(low);
        else writer.WriteRawValue(new UInt128(high, low).ToString());
    }
}

sealed class InstantAsTicks : JsonConverter<DateTimeOffset>
{
    public override DateTimeOffset Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions options) => throw new NotSupportedException();
    public override void Write(Utf8JsonWriter writer, DateTimeOffset value, JsonSerializerOptions options) => writer.WriteNumberValue(value.UtcTicks);
}

sealed class Pairs<TValue> : JsonConverter<IReadOnlyDictionary<Guid, TValue>>
{
    public override IReadOnlyDictionary<Guid, TValue> Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions options) => throw new NotSupportedException();
    public override void Write(Utf8JsonWriter writer, IReadOnlyDictionary<Guid, TValue> value, JsonSerializerOptions options)
    {
        writer.WriteStartArray();
        foreach (var (key, item) in value)
        {
            writer.WriteStartArray();
            IdAsNumber.WriteId(writer, key);
            writer.WriteNumberValue(Convert.ToDecimal(item));
            writer.WriteEndArray();
        }
        writer.WriteEndArray();
    }
}
