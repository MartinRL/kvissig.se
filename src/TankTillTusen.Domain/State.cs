namespace TankTillTusen.Domain;

/// <summary>
/// The hand-written part of TankState: its DERIVED members, the functions of the folded state
/// that a declaration cannot say. The record itself (its props, what each starts at, Initial)
/// is generated from the `s: Game` element of specs/tank-till-tusen.em.yaml (State.g.cs), and the
/// enums and records it holds from the spec's `types:` (Types.g.cs): ADR 030.
///
/// TankState is derived by folding events through Evolve. Never stored directly — always
/// reconstructed from events. Progress/pending/totals are DERIVED (members below), not
/// stored, so rounds + players are the single source of truth.
/// </summary>
public partial record TankState
{
    /// <summary>Players who have not yet submitted a solution for round i.</summary>
    public IReadOnlyList<Guid> PendingPlayerIds(int i) =>
        Players
            .Where(p => !Rounds[i].Solutions.ContainsKey(p.PlayerId))
            .Select(p => p.PlayerId)
            .ToList();

    /// <summary>True once every player has submitted for round i.</summary>
    public bool AllSolutionsIn(int i) => PendingPlayerIds(i).Count == 0;

    /// <summary>The hard deadline for round i (startedAt + 60s), or null before it starts.</summary>
    public DateTimeOffset? Deadline(int i) =>
        Rounds[i].StartedAt is { } startedAt
            ? startedAt.AddSeconds(Decider.CountdownSeconds)
            : null;

    /// <summary>
    /// True once now is at/past round i's deadline + grace (the round must have started).
    /// The grace lets the client's timeout auto-lock (ceil-rounded clock + latency) land;
    /// the visible clock still counts down to the ungraced Deadline.
    /// </summary>
    public bool DeadlinePassed(int i, DateTimeOffset now) =>
        Deadline(i) is { } deadline && now >= deadline.AddSeconds(Decider.GraceSeconds);

    /// <summary>The score gear's gate: every solution is in OR the clock has run out.</summary>
    public bool ReadyToScore(int i, DateTimeOffset now) =>
        AllSolutionsIn(i) || DeadlinePassed(i, now);

    /// <summary>Whether i names a round of the set.</summary>
    public bool InDeck(int i) => i >= 0 && i < Rounds.Count;

    /// <summary>Whether i names the round being played. False for every i while there is no
    /// current round (the current index is -1 before the start).</summary>
    public bool IsCurrent(int i) => i == CurrentRoundIndex && InDeck(i);

    /// <summary>Whether the id is that of a player of this game.</summary>
    public bool IsPlayer(Guid playerId) => Players.Any(p => p.PlayerId == playerId);

    /// <summary>Whether i names a round of the set that has been scored.</summary>
    public bool IsScored(int i) => InDeck(i) && Rounds[i].Scored;

    /// <summary>Whether the current round has been scored. False while there is none.</summary>
    public bool CurrentRoundScored => IsScored(CurrentRoundIndex);

    /// <summary>Whether another round follows the current one.</summary>
    public bool HasNextPuzzle => CurrentRoundIndex + 1 < Rounds.Count;

    /// <summary>Running total: sum of a player's round scores over scored rounds.</summary>
    public partial int TotalScore(Guid playerId) =>
        Rounds
            .Where(r => r.Scored)
            .Sum(r => r.RoundScores.TryGetValue(playerId, out var s) ? s : 0);

    /// <summary>Whether the solution a player holds for round i replays to a value on that
    /// round's puzzle. Declared in the spec as a derived prop (`solutionReplays`) for the
    /// invariant that every stored solution does: the decider reads it nowhere.</summary>
    public partial bool SolutionReplays(int i, Guid playerId) =>
        InDeck(i)
        && Rounds[i].Solutions.TryGetValue(playerId, out var solution)
        && SolutionValidator.Validate(Rounds[i].Puzzle, solution) is not null;
}
