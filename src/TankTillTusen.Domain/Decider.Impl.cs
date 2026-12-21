namespace TankTillTusen.Domain;

/// <summary>
/// The Decider contains two pure, total, synchronous functions:
/// - Evolve: (State, Event) -> State
/// - Decide: (State, Command, TankContext) -> Result&lt;Event[]&gt;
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
/// What a body does guard is its own gates (ADR 023): who sends the command, which round it
/// names, and whether the round being played is finished. The decider refuses these itself;
/// it does not rely on the web shell never sending them.
/// A new e:/c: in the spec is a CS8795 compile error until its body is written here.
/// Business failures are values on the Result failure track, never thrown exceptions (ROP;
/// see ADR 006). A THIRD
/// Decider beside MEM's and BlindBudet's — independent. LOWEST total wins (like MEM,
/// OPPOSITE of BlindBudet).
/// </summary>
public static partial class Decider
{
    /// <summary>The hard per-round countdown: deadline = round.StartedAt + this many seconds.</summary>
    public const int CountdownSeconds = 60;

    /// <summary>
    /// Server-side grace after the visible deadline before DeadlinePassed/ReadyToScore trip.
    /// Covers the client clock's ceil-rounding + latency so the timeout auto-lock lands in
    /// time. The clock still SHOWS 60s (Deadline is unchanged).
    /// </summary>
    public const int GraceSeconds = 3;

    /// <summary>Default puzzle count — the host-form slider's starting value.</summary>
    public const int DefaultRoundCount = 7;

    /// <summary>Smallest puzzle count the host can pick (slider lower bound).</summary>
    public const int MinRoundCount = 4;

    /// <summary>Largest puzzle count the host can pick (slider upper bound).</summary>
    public const int MaxRoundCount = 21;

    private static partial TankState EvolveLobbyOpened(TankState state, LobbyOpened e) =>
        state with
        {
            GameId = e.GameId,
            JoinCode = e.JoinCode,
            HostPlayerId = e.HostPlayerId,
            Players = [new Player(e.HostPlayerId, e.HostName, IsHost: true)],
            Rounds = e.Puzzles.Select(p => new PuzzleRound { Puzzle = p }).ToList()
        };

    private static partial TankState EvolvePlayerJoined(TankState state, PlayerJoined e) =>
        state with
        {
            Players = [.. state.Players, new Player(e.PlayerId, e.PlayerName, IsHost: false)]
        };

    private static partial TankState EvolveGameStarted(TankState state, GameStarted e) =>
        state with
        {
            CurrentRoundIndex = e.FirstRoundIndex,
            Rounds = MapRound(state.Rounds, e.FirstRoundIndex, r => r with { StartedAt = e.StartedAt })
        };

    private static partial TankState EvolveSolutionSubmitted(TankState state, SolutionSubmitted e) =>
        state with
        {
            // Solutions fold in event-log order (Dictionary preserves insertion order absent
            // removals — which never happen).
            Rounds = MapRound(state.Rounds, e.RoundIndex, r => r with
            {
                Solutions = new Dictionary<Guid, Solution>(r.Solutions) { [e.PlayerId] = e.Solution }
            })
        };

    private static partial TankState EvolvePuzzleRevealed(TankState state, PuzzleRevealed e) =>
        state with
        {
            // Reveal fires once per round score → also the moment the round is marked scored.
            Rounds = MapRound(state.Rounds, e.RoundIndex, r => r with
            {
                SampleSolution = e.SampleSolution,
                Scored = true
            })
        };

    private static partial TankState EvolveRoundScored(TankState state, RoundScored e) =>
        state with
        {
            Rounds = MapRound(state.Rounds, e.RoundIndex, r => r with
            {
                ReachedValues = e.ReachedValue is { } v
                    ? new Dictionary<Guid, int>(r.ReachedValues) { [e.PlayerId] = v }
                    : r.ReachedValues,
                RoundScores = new Dictionary<Guid, int>(r.RoundScores) { [e.PlayerId] = e.RoundScore }
            })
        };

    private static partial TankState EvolveNextPuzzleStarted(TankState state, NextPuzzleStarted e) =>
        state with
        {
            CurrentRoundIndex = e.RoundIndex,
            Rounds = MapRound(state.Rounds, e.RoundIndex, r => r with { StartedAt = e.StartedAt })
        };

    private static partial TankState EvolveGameEnded(TankState state, GameEnded e) =>
        state with
        {
            FinalScoreboard = e.FinalScoreboard,
            WinnerIds = e.WinnerIds
        };

    private static partial OpenLobbyDecision DecideOpenLobby(TankState state, OpenLobby command, TankContext context)
    {
        if (command.RoundCount is < MinRoundCount or > MaxRoundCount)
            return new RoundCountOutOfRange();

        // A game needs a puzzle to play. The application's generator deals as many as it is
        // asked for, but the decider knows its context and not that generator: a set with no
        // puzzle started, and then every command was refused for ever, "end" included.
        var puzzles = context.GeneratePuzzles(command.RoundCount, command.Difficulty);
        if (puzzles.Count == 0)
            return new PuzzleSetEmpty();

        var gameId = context.NewGuid();
        var hostPlayerId = context.NewGuid();
        var joinCode = context.NewGuid();

        return new Ok<OpenLobbyEvent[]>([
            new LobbyOpened(gameId, hostPlayerId, command.HostName, joinCode, command.Difficulty, puzzles, context.Now())
        ]);
    }

    private static partial JoinGameDecision DecideJoinGame(TankState state, JoinGame command, TankContext context)
    {
        if (state.Players.Any(p => p.Name == command.PlayerName))
            return new NameAlreadyTaken();

        var playerId = context.NewGuid();

        return new Ok<JoinGameEvent[]>([
            new PlayerJoined(state.GameId, playerId, command.PlayerName, context.Now())
        ]);
    }

    private static partial StartGameDecision DecideStartGame(TankState state, StartGame command, TankContext context)
    {
        if (state.Players.Count < 2)
            return new NotEnoughPlayers();

        return new Ok<StartGameEvent[]>([
            new GameStarted(state.GameId, state.HostPlayerId, FirstRoundIndex: 0, context.Now())
        ]);
    }

    private static partial SubmitSolutionDecision DecideSubmitSolution(TankState state, SubmitSolution command, TankContext context)
    {
        if (!state.IsPlayer(command.PlayerId))
            return new PlayerNotInGame();

        // The round gate (ADR 023) answers before AlreadySubmitted: a scored round is closed,
        // not "you submitted twice". A round that is already scored answers so wherever the
        // game has moved since; every other round than the one being played is refused, which
        // covers a later round and any index outside the set, so the set may be indexed with
        // the round named from here on. DeadlinePassed then guards a late build before we
        // spend effort replaying it.
        if (state.IsScored(command.RoundIndex))
            return new RoundAlreadyScored();

        if (!state.IsCurrent(command.RoundIndex))
            return new NotCurrentRound();

        var round = state.Rounds[command.RoundIndex];

        if (round.Solutions.ContainsKey(command.PlayerId))
            return new AlreadySubmitted();

        if (state.DeadlinePassed(command.RoundIndex, context.Now()))
            return new DeadlinePassed();

        // Trust boundary: re-validate the build by replay. Null = illegal (operand missing/reused,
        // ÷ uneven, result not > 0, answerIndex out of range).
        if (SolutionValidator.Validate(round.Puzzle, command.Solution) is null)
            return new InvalidSolution();

        return new Ok<SubmitSolutionEvent[]>([
            new SolutionSubmitted(state.GameId, command.PlayerId, command.RoundIndex, command.Solution, context.Now())
        ]);
    }

    private static partial ScoreRoundDecision DecideScoreRound(TankState state, ScoreRound command, TankContext context)
    {
        // The same round gate as SubmitSolution: scored answers first, then not-current.
        if (state.IsScored(command.RoundIndex))
            return new RoundAlreadyScored();

        if (!state.IsCurrent(command.RoundIndex))
            return new NotCurrentRound();

        var round = state.Rounds[command.RoundIndex];

        if (!state.ReadyToScore(command.RoundIndex, context.Now()))
            return new NotReadyToScore();

        var target = round.Puzzle.Target;

        var events = new List<ScoreRoundEvent>
        {
            new PuzzleRevealed(state.GameId, command.RoundIndex, round.Puzzle.SampleSolution)
        };

        foreach (var player in state.Players)
        {
            // Replay the submission. A non-submitter has no reachedValue and scores the worst
            // (100 flat). A stored solution is already validated at submit, so replay yields a
            // value. Replayed per player, one lookup each, and no table keyed by id is built.
            // (Such a table threw for two players with one id. The context's contract rules
            // that out, an id it mints is new: ADR 023, the amendment of 2026-12-21.)
            var reached = round.Solutions.TryGetValue(player.PlayerId, out var solution)
                ? SolutionValidator.Validate(round.Puzzle, solution)
                : null;

            // Ren distans: "5 ifrån = 5 poäng", samma skala varje runda, cappad på 100.
            var roundScore = reached is { } value
                ? (value == target
                    ? -10                                   // exakt = perfektions-bonus (som MEM)
                    : Math.Min(Math.Abs(value - target), 100))
                : 100;

            var totalScore = state.TotalScore(player.PlayerId) + roundScore;

            events.Add(new RoundScored(state.GameId, command.RoundIndex, player.PlayerId, reached, roundScore, totalScore));
        }

        return new Ok<ScoreRoundEvent[]>([.. events]);
    }

    private static partial AskNextPuzzleDecision DecideAskNextPuzzle(TankState state, AskNextPuzzle command, TankContext context)
    {
        // The progression gate is the decider's own (ADR 023): the next puzzle follows a scored
        // round, and only while one is left. The shell's gear asks the same two questions first.
        if (!state.CurrentRoundScored)
            return new RoundNotScored();

        if (!state.HasNextPuzzle)
            return new NoNextPuzzle();

        return new Ok<AskNextPuzzleEvent[]>([
            new NextPuzzleStarted(state.GameId, state.HostPlayerId, state.CurrentRoundIndex + 1, context.Now())
        ]);
    }

    private static partial EndGameDecision DecideEndGame(TankState state, EndGame command, TankContext context)
    {
        // A game ends when no round is left to play: the current one is scored and none follows
        // it. Until then End is refused, so a scoreboard never misses a round.
        if (!state.CurrentRoundScored || state.HasNextPuzzle)
            return new RoundsRemain();

        var scoreboard = state.Players
            .Select(p => new ScoreboardEntry(p.PlayerId, p.Name, state.TotalScore(p.PlayerId)))
            .ToList();

        // LOWEST total wins — like MEM (OPPOSITE of BlindBudet). Ties share the win.
        var minTotal = scoreboard.Min(e => e.TotalScore);
        var winnerIds = scoreboard
            .Where(e => e.TotalScore == minTotal)
            .Select(e => e.PlayerId)
            .ToList();

        return new Ok<EndGameEvent[]>([
            new GameEnded(state.GameId, state.HostPlayerId, scoreboard, winnerIds, context.Now())
        ]);
    }

    /// <summary>
    /// Fold a sequence of events into final state.
    /// </summary>
    public static TankState Fold(IEnumerable<TankEvent> events) =>
        events.Aggregate(TankState.Initial, Evolve);

    private static IReadOnlyList<PuzzleRound> MapRound(
        IReadOnlyList<PuzzleRound> rounds,
        int index,
        Func<PuzzleRound, PuzzleRound> map) =>
        rounds.Select((r, i) => i == index ? map(r) : r).ToList();
}

/// <summary>
/// Context provides external dependencies to the Decider so it stays pure: a Guid generator, a
/// clock, and the puzzle-set generator (OpenLobby stamps a freshly generated set — the analog of
/// BlindBudet's FindPack, but the content is generated, not loaded from a CSV catalog).
/// </summary>
public record TankContext(
    Func<Guid> NewGuid,
    Func<DateTimeOffset> Now,
    Func<int, Difficulty, IReadOnlyList<Puzzle>> GeneratePuzzles
)
{
    public static TankContext Default => new(
        NewGuid: Guid.NewGuid,
        Now: () => DateTimeOffset.UtcNow,
        GeneratePuzzles: (count, difficulty) => PuzzleGenerator.GenerateSet(count, difficulty, Random.Shared.Next)
    );
}

/// <summary>
/// Railway-Oriented Result: an Ok track or an Err track (see ADR 006). Native C# 15 union.
///
/// ponytail: NOT MEM's or BlindBudet's Result — each union's Err is bound to that game's error
/// type. A 3-line sister union is the lazier correct choice over coupling the three games.
/// </summary>
public record Ok<T>(T Value);
public record Err(TankError Error);
public union Result<T>(Ok<T>, Err);
