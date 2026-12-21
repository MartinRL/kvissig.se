namespace MerEllerMindre.Domain;

/// <summary>
/// The hand-written part of GameState: its DERIVED members, the functions of the folded state
/// that a declaration cannot say. The record itself (its props, what each starts at, Initial)
/// is generated from the `s: Game` element of specs/mer-eller-mindre.em.yaml (State.g.cs), and the
/// enums and records it holds from the spec's `types:` (Types.g.cs): ADR 030.
///
/// GameState is derived by folding events through Evolve. Never stored directly — always
/// reconstructed from events. Progress/pending/totals are DERIVED (members below), not
/// stored, so questions + players are the single source of truth.
/// </summary>
public partial record GameState
{
    /// <summary>Players who have not yet submitted a direction for question i (stage 1).</summary>
    public IReadOnlyList<Guid> PendingDirectionPlayerIds(int i) =>
        Players
            .Where(p => !Questions[i].Directions.ContainsKey(p.PlayerId))
            .Select(p => p.PlayerId)
            .ToList();

    /// <summary>True once every player has submitted a direction for question i.</summary>
    public bool AllDirectionsIn(int i) => PendingDirectionPlayerIds(i).Count == 0;

    /// <summary>True once question i's direction has been revealed (stage 1 closed).</summary>
    public bool DirectionRevealed(int i) => Questions[i].CorrectDirection is not null;

    /// <summary>Players who have not yet submitted a difference for question i (stage 2).</summary>
    public IReadOnlyList<Guid> PendingDifferencePlayerIds(int i) =>
        Players
            .Where(p => !Questions[i].Differences.ContainsKey(p.PlayerId))
            .Select(p => p.PlayerId)
            .ToList();

    /// <summary>True once every player has submitted a difference for question i.</summary>
    public bool AllDifferencesIn(int i) => PendingDifferencePlayerIds(i).Count == 0;

    /// <summary>Whether i names a question of the deck.</summary>
    public bool InDeck(int i) => i >= 0 && i < Questions.Count;

    /// <summary>Whether i names the question being played. False for every i while there is no
    /// current question (the current index is -1 before the start).</summary>
    public bool IsCurrent(int i) => i == CurrentQuestionIndex && InDeck(i);

    /// <summary>Whether the current question has been scored. False while there is none.</summary>
    public bool CurrentQuestionScored => InDeck(CurrentQuestionIndex) && Questions[CurrentQuestionIndex].Scored;

    /// <summary>Whether another question follows the current one.</summary>
    public bool HasNextQuestion => CurrentQuestionIndex + 1 < Questions.Count;

    /// <summary>Running total: sum of a player's round scores over scored questions.</summary>
    public partial int TotalScore(Guid playerId) =>
        Questions
            .Where(q => q.Scored)
            .Sum(q => q.RoundScores.TryGetValue(playerId, out var s) ? s : 0);
}
