namespace TankTillTusen.Domain;

/// <summary>
/// Pure projections (TankState -> View): one per `v:` element of the spec. The Web shell folds
/// the event stream via Decider.Fold, then projects the view it needs to render. View data is
/// DERIVED, never stored; per-player ordering follows TankState.Players order. The view records
/// and their rows are generated from the spec (Views.g.cs from the `v:` elements, Types.g.cs
/// from `types:`: ADR 030); what is written here is how each is read off the state.
/// (Difficulty catalog is not here: it is Web-only reference data, a single fixed v1 "Spela".)
/// </summary>
public static class Projections
{
    public static RosterView Roster(TankState state) =>
        new(state.GameId, state.JoinCode, state.Players);

    public static PuzzleView Puzzle(TankState state)
    {
        var i = state.CurrentRoundIndex;
        var puzzle = state.Rounds[i].Puzzle;
        return new PuzzleView(state.GameId, i, state.Rounds.Count, puzzle.Numbers, puzzle.Target, state.Deadline(i)!.Value);
    }

    public static SolutionProgressView SolutionProgress(TankState state)
    {
        var i = state.CurrentRoundIndex;
        var submitted = state.Players
            .Where(p => state.Rounds[i].Solutions.ContainsKey(p.PlayerId))
            .Select(p => p.PlayerId)
            .ToList();
        return new SolutionProgressView(state.GameId, i, submitted, state.PendingPlayerIds(i));
    }

    public static OutstandingSolutionsView OutstandingSolutions(TankState state)
    {
        var rounds = state.Rounds
            .Select((_, i) => new OutstandingSolution(i, state.PendingPlayerIds(i), state.AllSolutionsIn(i), state.Deadline(i)))
            .ToList();
        return new OutstandingSolutionsView(state.GameId, rounds);
    }

    public static RoundScoresView RoundScores(TankState state)
    {
        var i = state.CurrentRoundIndex;
        var round = state.Rounds[i];
        var playerResults = state.Players
            .Select(p => new PlayerResult(
                p.PlayerId,
                round.ReachedValues.TryGetValue(p.PlayerId, out var v) ? v : null,
                round.RoundScores[p.PlayerId],
                RunningTotal(state, p.PlayerId, i)))
            .ToList();
        return new RoundScoresView(state.GameId, i, round.Puzzle.Target, round.SampleSolution!, playerResults);
    }

    public static GameProgressView GameProgress(TankState state) =>
        new(
            state.GameId,
            state.CurrentRoundIndex,
            state.Rounds.Count,
            state.Rounds.Count(r => r.Scored),
            state.HasNextPuzzle);

    public static ScoreboardView Scoreboard(TankState state) =>
        new(state.GameId, state.FinalScoreboard, state.WinnerIds);

    /// <summary>Running total at round i: sum of a player's scores over scored rounds up to and including i.</summary>
    private static int RunningTotal(TankState state, Guid playerId, int upToIndex) =>
        state.Rounds
            .Where((r, i) => r.Scored && i <= upToIndex)
            .Sum(r => r.RoundScores.TryGetValue(playerId, out var s) ? s : 0);
}
