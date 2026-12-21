namespace MerEllerMindre.Domain;

/// <summary>
/// Pure projections (GameState -> View): one per `v:` element of the spec. The Web shell folds
/// the event stream via Decider.Fold, then projects the view it needs to render. View data is
/// DERIVED, never stored; per-player ordering follows GameState.Players order. The view records
/// and their rows are generated from the spec (Views.g.cs from the `v:` elements, Types.g.cs
/// from `types:`: ADR 030); what is written here is how each is read off the state.
/// (Pack catalog is not a projection of the state: it is read off the CSV catalog, QuestionPack.Row.)
/// </summary>
public static class Projections
{
    public static RosterView Roster(GameState state) =>
        new(state.GameId, state.JoinCode, state.Players);

    public static QuestionCardView QuestionCard(GameState state)
    {
        var card = state.Questions[state.CurrentQuestionIndex].Card;
        return new QuestionCardView(
            state.GameId,
            state.CurrentQuestionIndex,
            state.Questions.Count,
            card.QuestionText,
            card.ItemA,
            card.ItemB);
    }

    public static GuessProgressView GuessProgress(GameState state)
    {
        var i = state.CurrentQuestionIndex;
        // Pending is derived from the ACTIVE stage: directions while stage 1 is open
        // (before the reveal), differences after.
        var (submittedSet, pending) = state.DirectionRevealed(i)
            ? (state.Questions[i].Differences.Keys, state.PendingDifferencePlayerIds(i))
            : (state.Questions[i].Directions.Keys, state.PendingDirectionPlayerIds(i));
        var submitted = state.Players
            .Where(p => submittedSet.Contains(p.PlayerId))
            .Select(p => p.PlayerId)
            .ToList();
        return new GuessProgressView(state.GameId, i, submitted, pending);
    }

    public static DirectionRevealView DirectionReveal(GameState state)
    {
        var i = state.CurrentQuestionIndex;
        var round = state.Questions[i];
        var playerDirections = state.Players
            .Select(p => new PlayerDirectionResult(
                p.PlayerId,
                round.Directions[p.PlayerId],
                round.CorrectDirection == round.Directions[p.PlayerId],
                round.DirectionScores[p.PlayerId],
                state.TotalScore(p.PlayerId) + round.DirectionScores[p.PlayerId]))
            .ToList();
        return new DirectionRevealView(state.GameId, i, round.CorrectDirection!.Value, playerDirections);
    }

    public static RoundScoresView RoundScores(GameState state)
    {
        var i = state.CurrentQuestionIndex;
        var round = state.Questions[i];
        var playerScores = state.Players
            .Select(p => new PlayerScore(p.PlayerId, round.RoundScores[p.PlayerId], RunningTotal(state, p.PlayerId, i)))
            .ToList();
        return new RoundScoresView(
            state.GameId,
            i,
            round.CorrectDirection!.Value,
            round.CorrectDifference!.Value,
            playerScores);
    }

    public static ScoreboardView Scoreboard(GameState state) =>
        new(state.GameId, state.FinalScoreboard, state.WinnerIds);

    public static OutstandingDirectionsView OutstandingDirections(GameState state)
    {
        var questions = state.Questions
            .Select((_, i) => new OutstandingDirection(i, state.PendingDirectionPlayerIds(i), state.AllDirectionsIn(i)))
            .ToList();
        return new OutstandingDirectionsView(state.GameId, questions);
    }

    public static OutstandingDifferencesView OutstandingDifferences(GameState state)
    {
        var questions = state.Questions
            .Select((_, i) => new OutstandingDifference(i, state.PendingDifferencePlayerIds(i), state.AllDifferencesIn(i), state.DirectionRevealed(i)))
            .ToList();
        return new OutstandingDifferencesView(state.GameId, questions);
    }

    public static GameProgressView GameProgress(GameState state) =>
        new(
            state.GameId,
            state.CurrentQuestionIndex,
            state.Questions.Count,
            state.Questions.Count(q => q.Scored),
            state.HasNextQuestion);

    /// <summary>Running total at round i: sum of a player's round scores over scored questions up to and including i.</summary>
    private static int RunningTotal(GameState state, Guid playerId, int upToIndex) =>
        state.Questions
            .Where((q, i) => q.Scored && i <= upToIndex)
            .Sum(q => q.RoundScores.TryGetValue(playerId, out var s) ? s : 0);
}
