namespace Blindbudet.Domain;

/// <summary>
/// The Decider contains two pure, total, synchronous functions:
/// - Evolve: (State, Event) -> State
/// - Decide: (State, Command, AuctionContext) -> Result&lt;Event[]&gt;
///
/// The exhaustive union switches are GENERATED from the emlang spec (Decider.g.cs, ADR 018),
/// and so is the lifecycle the spec declares (ADR 022): Decide refuses a command outside its
/// `during:` positions before a body here runs (the empty state answers the model's `absent:`
/// rejection, every other position the command's `otherwise:`), and Evolve sets the phase an
/// event `enters:` after the body here has folded the rest. This file holds the case BODIES
/// as partial-method implementations and nothing of the lifecycle: no guard on the empty
/// state or on the phase, and no phase assignment. A decide body returns the type of its own
/// slice (ADR 029): DecideX returns XDecision, a generated union of the rejections the slice
/// of X lists as x: steps and of Ok with the events that follow X there. Nothing else is a
/// case of it, so a lifecycle rejection, or a rejection or an event of another slice, does
/// not compile here; the generated guard widens the answer to the decider's Result.
/// What a body does guard is its own gates (ADR 023): who sends the command, which lot it
/// names, and whether the lot being played is finished. The decider refuses these itself; it
/// does not rely on the web shell never sending them.
/// A new e:/c: in the spec is a CS8795 compile error until its body is written here.
/// Business failures are values on the Result failure track, never thrown exceptions (ROP;
/// see ADR 006). Sister to
/// MEM's Decider — a second, independent Decider. HIGHEST total wins (the OPPOSITE of MEM).
/// </summary>
public static partial class Decider
{
    /// <summary>
    /// A "mini" (concept-scale) pack is a large pool of lots sampled down to this many per game
    /// — mirrors MEM's MiniGameSize. Prod-size auction decks (no "mini" marker) play in full.
    /// </summary>
    public const int MiniAuctionSize = 7;

    private static partial AuctionState EvolveAuctionOpened(AuctionState state, AuctionOpened e) =>
        state with
        {
            GameId = e.GameId,
            JoinCode = e.JoinCode,
            PackId = e.PackId,
            HostPlayerId = e.HostPlayerId,
            Players = [new Player(e.HostPlayerId, e.HostName, IsHost: true)],
            Lots = e.Lots.Select(l => new LotRound { Lot = l }).ToList()
        };

    private static partial AuctionState EvolvePlayerJoined(AuctionState state, PlayerJoined e) =>
        state with
        {
            Players = [.. state.Players, new Player(e.PlayerId, e.PlayerName, IsHost: false)]
        };

    private static partial AuctionState EvolveAuctionStarted(AuctionState state, AuctionStarted e) =>
        state with
        {
            CurrentLotIndex = e.FirstLotIndex
        };

    private static partial AuctionState EvolveBidPlaced(AuctionState state, BidPlaced e) =>
        state with
        {
            // Bids fold in event-log order (Dictionary preserves insertion order absent
            // removals — which never happen), so the earliest top bidder wins a tie.
            Lots = MapLot(state.Lots, e.LotIndex, l => l with
            {
                Bids = new Dictionary<Guid, decimal>(l.Bids) { [e.PlayerId] = e.Amount }
            })
        };

    private static partial AuctionState EvolveLotRevealed(AuctionState state, LotRevealed e) =>
        state with
        {
            Lots = MapLot(state.Lots, e.LotIndex, l => l with
            {
                TrueWorth = e.TrueWorth,
                WinnerIds = e.WinnerIds,
                PricePaid = e.PricePaid,
                Resolved = true
            })
        };

    private static partial AuctionState EvolveRoundScored(AuctionState state, RoundScored e) =>
        state with
        {
            Lots = MapLot(state.Lots, e.LotIndex, l => l with
            {
                Profits = new Dictionary<Guid, int>(l.Profits) { [e.PlayerId] = e.Profit }
            })
        };

    private static partial AuctionState EvolveNextLotStarted(AuctionState state, NextLotStarted e) =>
        state with
        {
            CurrentLotIndex = e.LotIndex
        };

    private static partial AuctionState EvolveAuctionEnded(AuctionState state, AuctionEnded e) =>
        state with
        {
            FinalScoreboard = e.FinalScoreboard,
            WinnerIds = e.WinnerIds
        };

    private static partial OpenAuctionDecision DecideOpenAuction(AuctionState state, OpenAuction command, AuctionContext context)
    {
        var pack = context.FindPack(command.PackId);
        if (pack is null)
            return new AuctionPackNotFound();

        // An auction needs a lot to play. The catalog's parser refuses a pack with no row, but
        // the decider knows its context and not the catalog: a deck with no lot started, and
        // then every command was refused for ever, "end" included.
        if (pack.Lots.Count == 0)
            return new AuctionPackEmpty();

        var gameId = context.NewGuid();
        var hostPlayerId = context.NewGuid();
        var joinCode = context.NewGuid();

        // "mini"-slug packs are a large pool sampled to a short round (mirrors MEM's mini marker).
        // ponytail: single-value lots have no bands to balance, so a plain shuffle + take — not
        // MEM's PickBalanced. Add a FullAuctionSize cap here when a prod-size auction deck ships.
        var lots = command.PackId.Contains("mini")
            ? SampleLots(pack.Lots, MiniAuctionSize, context.NextRandom)
            : pack.Lots;

        return new Ok<OpenAuctionEvent[]>([
            new AuctionOpened(gameId, hostPlayerId, command.HostName, joinCode, command.PackId, lots, context.Now())
        ]);
    }

    /// <summary>Fisher-Yates shuffle a copy of the pool, then take the first <paramref name="count"/>.</summary>
    private static IReadOnlyList<Lot> SampleLots(IReadOnlyList<Lot> pool, int count, Func<int, int> next)
    {
        if (pool.Count <= count)
            return pool;

        var copy = pool.ToList();
        for (var i = copy.Count - 1; i > 0; i--)
        {
            var j = next(i + 1);
            (copy[i], copy[j]) = (copy[j], copy[i]);
        }
        return copy.Take(count).ToList();
    }

    private static partial JoinAuctionDecision DecideJoinAuction(AuctionState state, JoinAuction command, AuctionContext context)
    {
        if (state.Players.Any(p => p.Name == command.PlayerName))
            return new NameAlreadyTaken();

        var playerId = context.NewGuid();

        return new Ok<JoinAuctionEvent[]>([
            new PlayerJoined(state.GameId, playerId, command.PlayerName, context.Now())
        ]);
    }

    private static partial StartAuctionDecision DecideStartAuction(AuctionState state, StartAuction command, AuctionContext context)
    {
        if (state.Players.Count < 2)
            return new NotEnoughPlayers();

        return new Ok<StartAuctionEvent[]>([
            new AuctionStarted(state.GameId, state.HostPlayerId, FirstLotIndex: 0, context.Now())
        ]);
    }

    private static partial PlaceBidDecision DecidePlaceBid(AuctionState state, PlaceBid command, AuctionContext context)
    {
        if (!state.IsPlayer(command.PlayerId))
            return new PlayerNotInAuction();

        if (command.Amount < 0)
            return new BidNegative();

        // The lot gate (ADR 023) answers before AlreadyBid: a resolved lot already holds the
        // winner's bid, so bidding on it is "closed", not "you bid twice". A lot that is
        // already resolved answers so wherever the auction has moved since; every other lot
        // than the one being played is refused, which covers a later lot and any index outside
        // the deck, so the deck may be indexed with the lot named from here on.
        if (state.IsResolved(command.LotIndex))
            return new LotAlreadyResolved();

        if (!state.IsCurrent(command.LotIndex))
            return new NotCurrentLot();

        if (state.Lots[command.LotIndex].Bids.ContainsKey(command.PlayerId))
            return new AlreadyBid();

        return new Ok<PlaceBidEvent[]>([
            new BidPlaced(state.GameId, command.PlayerId, command.LotIndex, command.Amount, context.Now())
        ]);
    }

    private static partial RevealLotDecision DecideRevealLot(AuctionState state, RevealLot command, AuctionContext context)
    {
        // The same lot gate as PlaceBid: resolved answers first, then not-current.
        if (state.IsResolved(command.LotIndex))
            return new LotAlreadyResolved();

        if (!state.IsCurrent(command.LotIndex))
            return new NotCurrentLot();

        if (!state.AllBidsIn(command.LotIndex))
            return new NotAllBidsIn();

        var round = state.Lots[command.LotIndex];
        var trueWorth = round.Lot.TrueWorth;

        // 0-100-artad regel: överbud (bud > santVärde) diskas — 0 poäng, aldrig vinnare, aldrig
        // negativt. Bland de giltiga buden (≤ santVärde) vinner det högsta; DELAD vinst → alla
        // på det budet vinner (Players-ordning = stabil, ingen tiebreak). Alla bjöd över → ingen
        // vinnare. Vinnarpoäng: exakt (bud == santVärde) → platt 10; annars vinst-% av santVärde.
        var validBids = round.Bids.Where(kv => kv.Value <= trueWorth).ToList();
        IReadOnlyList<Guid> winnerIds;
        decimal winningBid;
        if (validBids.Count == 0)
        {
            winnerIds = [];
            winningBid = 0m;
        }
        else
        {
            winningBid = validBids.Max(kv => kv.Value);
            winnerIds = state.Players
                .Where(p => round.Bids.TryGetValue(p.PlayerId, out var b) && b == winningBid)
                .Select(p => p.PlayerId)
                .ToList();
        }

        var winnerProfit = winnerIds.Count == 0
            ? 0
            : winningBid == trueWorth
                ? 10
                : (int)Math.Round((trueWorth - winningBid) / trueWorth * 100m, MidpointRounding.AwayFromZero);

        var events = new List<RevealLotEvent>
        {
            new LotRevealed(state.GameId, command.LotIndex, trueWorth, winnerIds, winningBid)
        };

        foreach (var player in state.Players)
        {
            var profit = winnerIds.Contains(player.PlayerId) ? winnerProfit : 0;
            var totalScore = state.TotalScore(player.PlayerId) + profit;

            events.Add(new RoundScored(state.GameId, command.LotIndex, player.PlayerId, profit, totalScore));
        }

        return new Ok<RevealLotEvent[]>([.. events]);
    }

    private static partial AskNextLotDecision DecideAskNextLot(AuctionState state, AskNextLot command, AuctionContext context)
    {
        // The progression gate is the decider's own (ADR 023): the next lot follows a finished
        // one, and only while one is left. The shell's gear asks the same two questions first.
        if (!state.CurrentLotResolved)
            return new LotNotResolved();

        if (!state.HasNextLot)
            return new NoNextLot();

        return new Ok<AskNextLotEvent[]>([
            new NextLotStarted(state.GameId, state.HostPlayerId, state.CurrentLotIndex + 1)
        ]);
    }

    private static partial EndAuctionDecision DecideEndAuction(AuctionState state, EndAuction command, AuctionContext context)
    {
        // An auction ends when no lot is left to play: the current one is revealed and none
        // follows it. Until then End is refused, so a scoreboard never misses a lot.
        if (!state.CurrentLotResolved || state.HasNextLot)
            return new LotsRemain();

        var scoreboard = state.Players
            .Select(p => new ScoreboardEntry(p.PlayerId, p.Name, state.TotalScore(p.PlayerId)))
            .ToList();

        // HIGHEST total wins — the OPPOSITE of MEM (lowest). Ties share the win.
        var maxTotal = scoreboard.Max(e => e.TotalScore);
        var winnerIds = scoreboard
            .Where(e => e.TotalScore == maxTotal)
            .Select(e => e.PlayerId)
            .ToList();

        return new Ok<EndAuctionEvent[]>([
            new AuctionEnded(state.GameId, state.HostPlayerId, scoreboard, winnerIds, context.Now())
        ]);
    }

    /// <summary>
    /// Fold a sequence of events into final state.
    /// </summary>
    public static AuctionState Fold(IEnumerable<AuctionEvent> events) =>
        events.Aggregate(AuctionState.Initial, Evolve);

    private static IReadOnlyList<LotRound> MapLot(
        IReadOnlyList<LotRound> lots,
        int index,
        Func<LotRound, LotRound> map) =>
        lots.Select((l, i) => i == index ? map(l) : l).ToList();
}

/// <summary>
/// Context provides external dependencies to the Decider so it stays pure: a Guid generator,
/// a clock, and the lot-pack resolver (OpenAuction resolves the chosen pack via FindPack).
/// Mirrors MEM's GameContext form (a sister, not the same type).
/// </summary>
public record AuctionContext(
    Func<Guid> NewGuid,
    Func<DateTimeOffset> Now,
    Func<string, AuctionPack?> FindPack,
    Func<int, int> NextRandom
)
{
    public static AuctionContext Default => new(
        NewGuid: Guid.NewGuid,
        Now: () => DateTimeOffset.UtcNow,
        FindPack: _ => null,
        NextRandom: Random.Shared.Next
    );
}

/// <summary>
/// Railway-Oriented Result: an Ok track or an Err track (see ADR 006). Native C# 15 union.
///
/// ponytail: NOT MEM's Result — that union's Err is bound to GameError. Reusing it would
/// require Blindbudet errors to be GameErrors (couples the two games) or a shared error-base
/// extraction touching MEM (forbidden). A 3-line sister union is the lazier correct choice.
/// </summary>
public record Ok<T>(T Value);
public record Err(AuctionError Error);
public union Result<T>(Ok<T>, Err);
