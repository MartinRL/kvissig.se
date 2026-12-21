namespace Blindbudet.Domain;

/// <summary>
/// Pure projections (AuctionState -> View): one per `v:` element of the spec. The Web shell folds
/// the event stream via Decider.Fold, then projects the view it needs to render. View data is
/// DERIVED, never stored; per-player ordering follows AuctionState.Players order. The view records
/// and their rows are generated from the spec (Views.g.cs from the `v:` elements, Types.g.cs
/// from `types:`: ADR 030); what is written here is how each is read off the state.
/// (Pack catalog is not a projection of the state: it is read off the CSV catalog, AuctionPack.Row.)
/// </summary>
public static class Projections
{
    public static RosterView Roster(AuctionState state) =>
        new(state.GameId, state.JoinCode, state.Players);

    public static LotCardView LotCard(AuctionState state)
    {
        var i = state.CurrentLotIndex;
        var lot = state.Lots[i].Lot;
        return new LotCardView(state.GameId, i, state.Lots.Count, lot.Description, lot.Unit);
    }

    public static BidProgressView BidProgress(AuctionState state)
    {
        var i = state.CurrentLotIndex;
        var submitted = state.Players
            .Where(p => state.Lots[i].Bids.ContainsKey(p.PlayerId))
            .Select(p => p.PlayerId)
            .ToList();
        return new BidProgressView(state.GameId, i, submitted, state.PendingBidPlayerIds(i));
    }

    public static OutstandingBidsView OutstandingBids(AuctionState state)
    {
        var lots = state.Lots
            .Select((_, i) => new OutstandingBid(i, state.PendingBidPlayerIds(i), state.AllBidsIn(i)))
            .ToList();
        return new OutstandingBidsView(state.GameId, lots);
    }

    public static RoundScoresView RoundScores(AuctionState state)
    {
        var i = state.CurrentLotIndex;
        var round = state.Lots[i];
        var playerProfits = state.Players
            .Select(p => new PlayerProfit(p.PlayerId, round.Profits[p.PlayerId], RunningTotal(state, p.PlayerId, i)))
            .ToList();
        return new RoundScoresView(
            state.GameId,
            i,
            round.TrueWorth!.Value,
            round.WinnerIds,
            round.PricePaid!.Value,
            playerProfits);
    }

    public static AuctionProgressView AuctionProgress(AuctionState state) =>
        new(
            state.GameId,
            state.CurrentLotIndex,
            state.Lots.Count,
            state.Lots.Count(l => l.Resolved),
            state.HasNextLot);

    public static ScoreboardView Scoreboard(AuctionState state) =>
        new(state.GameId, state.FinalScoreboard, state.WinnerIds);

    /// <summary>Running total at lot i: sum of a player's profits over resolved lots up to and including i.</summary>
    private static int RunningTotal(AuctionState state, Guid playerId, int upToIndex) =>
        state.Lots
            .Where((l, i) => l.Resolved && i <= upToIndex)
            .Sum(l => l.Profits.TryGetValue(playerId, out var s) ? s : 0);
}
