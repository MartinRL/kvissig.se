namespace TankTillTusen.Domain.Tests;

/// <summary>
/// The seam of the generated random histories (Histories.g.cs, ADR 026): what
/// specs/tank-till-tusen.em.yaml cannot say. The context, the puzzles it deals, and a solution
/// that replays: drawn field by field from its type, a build is refused almost always, and no
/// round would ever be won.
///
/// The puzzles decide what the test can see. The application's generator deals six tal out of
/// 1..100 and a target in 101..999, always as many puzzles as it is asked for. The document
/// types a puzzle wider (`numbers: int (1..)[]`, `target: int (1..)`), and a context is free to
/// deal fewer:
///   as the generator deals them     tal out of its pool and a target below 1000 (five tal
///                                   here, not six: solving six once costs the suite a second)
///   not dealt by it, and the types allow it
///                                   two or three tal, tal above 100 (the product of two of
///                                   them does not fit an int), fewer puzzles than the round
///                                   count, no puzzle at all
/// One rule for a seam: a hook may add values the types cannot know; it may not remove values
/// the types allow.
/// </summary>
public static partial class HistorySeam
{
    private static readonly Puzzle[] Puzzles =
    [
        Solved([10, 10], 100),
        Solved([5, 20], 100),
        Solved([500, 300, 20], 800),
        Solved([100, 75, 25, 10, 9], 985),
        Solved([65536, 65536, 3], 131072),
    ];

    /// <summary>Every build the solver finds on a puzzle, one per value it reaches.</summary>
    private static readonly Solution[][] Builds = [.. Puzzles.Select(puzzle => Solver.Reachable(puzzle.Numbers).Values.ToArray())];

    public static partial TankContext Context(HistoryRun run) => new(
        NewGuid: run.NextId,
        Now: run.Now,
        GeneratePuzzles: (count, difficulty) => [.. Enumerable.Range(0, Dealt(run, count)).Select(i => run.Pick(Puzzles))]);

    /// <summary>A build that replays on the puzzle being played, 7 times in 10: the generator's
    /// own sample 1 time in 4 (an exact hit), else any value the solver reaches. The rest is
    /// left to the rules, field by field.</summary>
    static partial void DrawSubmitSolutionSolution(HistoryRun run, TankState state, ref Solution? value)
    {
        if (!state.InDeck(state.CurrentRoundIndex) || !run.Chance(70))
            return;
        var puzzle = state.Rounds[state.CurrentRoundIndex].Puzzle;
        value = run.Chance(25) ? puzzle.SampleSolution : run.Pick(Builds[Array.IndexOf(Puzzles, puzzle)]);
    }

    /// <summary>As many puzzles as asked 85 times in 100, two 10 times, none 5 times.</summary>
    private static int Dealt(HistoryRun run, int count) => run.Next(100) switch { < 85 => count, < 95 => 2, _ => 0 };

    private static Puzzle Solved(int[] numbers, int target) => new(numbers, target, Solver.Solve(numbers, target)!);
}
