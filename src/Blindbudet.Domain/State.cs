namespace Blindbudet.Domain;

/// <summary>
/// The hand-written part of AuctionState: its DERIVED members, the functions of the folded state
/// that a declaration cannot say. The record itself (its props, what each starts at, Initial)
/// is generated from the `s: Game` element of specs/blindbudet.em.yaml (State.g.cs), and the
/// enums and records it holds from the spec's `types:` (Types.g.cs): ADR 030.
///
/// AuctionState is derived by folding events through Evolve. Never stored directly — always
/// reconstructed from events. Progress/pending/totals are DERIVED (members below), not
/// stored, so lots + players are the single source of truth.
/// </summary>
public partial record AuctionState
{
    /// <summary>Players who have not yet bid on lot i.</summary>
    public IReadOnlyList<Guid> PendingBidPlayerIds(int i) =>
        Players
            .Where(p => !Lots[i].Bids.ContainsKey(p.PlayerId))
            .Select(p => p.PlayerId)
            .ToList();

    /// <summary>True once every player has bid on lot i.</summary>
    public bool AllBidsIn(int i) => PendingBidPlayerIds(i).Count == 0;

    /// <summary>Whether i names a lot of the deck.</summary>
    public bool InDeck(int i) => i >= 0 && i < Lots.Count;

    /// <summary>Whether i names the lot being played. False for every i while there is no
    /// current lot (the current index is -1 before the start).</summary>
    public bool IsCurrent(int i) => i == CurrentLotIndex && InDeck(i);

    /// <summary>Whether the id is that of a player of this auction.</summary>
    public bool IsPlayer(Guid playerId) => Players.Any(p => p.PlayerId == playerId);

    /// <summary>Whether i names a lot of the deck that has been revealed and scored.</summary>
    public bool IsResolved(int i) => InDeck(i) && Lots[i].Resolved;

    /// <summary>Whether the current lot has been revealed/scored. False while there is none.</summary>
    public bool CurrentLotResolved => IsResolved(CurrentLotIndex);

    /// <summary>Whether another lot follows the current one.</summary>
    public bool HasNextLot => CurrentLotIndex + 1 < Lots.Count;

    /// <summary>Running total: sum of a player's profits over resolved lots (signed).</summary>
    public partial int TotalScore(Guid playerId) =>
        Lots
            .Where(l => l.Resolved)
            .Sum(l => l.Profits.TryGetValue(playerId, out var s) ? s : 0);
}
