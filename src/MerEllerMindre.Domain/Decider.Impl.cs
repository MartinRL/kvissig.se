namespace MerEllerMindre.Domain;

/// <summary>
/// The Decider contains two pure, total, synchronous functions:
/// - Evolve: (State, Event) -> State
/// - Decide: (State, Command, GameContext) -> Result&lt;Event[]&gt;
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
/// What a body does guard is its own gates (ADR 023): who sends the command, which question
/// it names, and whether the question being played is finished. The decider refuses these
/// itself; it does not rely on the web shell never sending them.
/// A new e:/c: in the spec is a CS8795 compile error until its body is written here.
/// Business failures are values on the Result failure track, never thrown exceptions (ROP;
/// see ADR 006).
/// </summary>
public static partial class Decider
{
    /// <summary>
    /// Default question counts per pack size class — the host-form slider's starting value.
    /// Prod decks default to the full round; concept ("mini") packs to a short round.
    /// The host picks the actual count (MinRoundCount-MaxRoundCount) when opening the lobby.
    /// </summary>
    // ponytail: "mini"-slug marker picks the default; promote = rename without "mini" + grow
    // the pack to 1085, which auto-makes it a 21-question-default prod deck.
    public const int FullGameSize = 21;
    public const int MiniGameSize = 7;

    /// <summary>Smallest question count the host can pick (slider lower bound).</summary>
    public const int MinRoundCount = 4;

    /// <summary>Largest question count the host can pick (slider upper bound).</summary>
    public const int MaxRoundCount = 21;

    /// <summary>The host-form default for a pack: mini packs 7, prod decks 21.</summary>
    public static int DefaultRoundCount(string packId) =>
        packId.Contains("mini") ? MiniGameSize : FullGameSize;

    private static partial GameState EvolveLobbyOpened(GameState state, LobbyOpened e) =>
        state with
        {
            GameId = e.GameId,
            JoinCode = e.JoinCode,
            QuestionPackId = e.QuestionPackId,
            HostPlayerId = e.HostPlayerId,
            Players = [new Player(e.HostPlayerId, e.HostName, IsHost: true)],
            Questions = e.Questions.Select(q => new QuestionRound { Card = q }).ToList()
        };

    private static partial GameState EvolvePlayerJoined(GameState state, PlayerJoined e) =>
        state with
        {
            Players = [.. state.Players, new Player(e.PlayerId, e.PlayerName, IsHost: false)]
        };

    private static partial GameState EvolveGameStarted(GameState state, GameStarted e) =>
        state with
        {
            CurrentQuestionIndex = e.FirstQuestionIndex
        };

    /// <summary>Copy-on-write add: the per-player maps on QuestionRound are immutable snapshots.</summary>
    private static Dictionary<Guid, T> With<T>(IReadOnlyDictionary<Guid, T> map, Guid playerId, T value) =>
        new(map) { [playerId] = value };

    private static partial GameState EvolveDirectionSubmitted(GameState state, DirectionSubmitted e) =>
        state with
        {
            Questions = MapQuestion(state.Questions, e.QuestionIndex, q => q with
            {
                Directions = With(q.Directions, e.PlayerId, e.Direction)
            })
        };

    private static partial GameState EvolveQuestionDirectionRevealed(GameState state, QuestionDirectionRevealed e) =>
        state with
        {
            Questions = MapQuestion(state.Questions, e.QuestionIndex, q => q with
            {
                CorrectDirection = e.CorrectDirection
            })
        };

    private static partial GameState EvolveDirectionScored(GameState state, DirectionScored e) =>
        state with
        {
            Questions = MapQuestion(state.Questions, e.QuestionIndex, q => q with
            {
                DirectionScores = With(q.DirectionScores, e.PlayerId, e.BonusPoints)
            })
        };

    private static partial GameState EvolveDifferenceSubmitted(GameState state, DifferenceSubmitted e) =>
        state with
        {
            Questions = MapQuestion(state.Questions, e.QuestionIndex, q => q with
            {
                Differences = With(q.Differences, e.PlayerId, e.GuessedDifference)
            })
        };

    private static partial GameState EvolveQuestionDifferenceRevealed(GameState state, QuestionDifferenceRevealed e) =>
        state with
        {
            Questions = MapQuestion(state.Questions, e.QuestionIndex, q => q with
            {
                CorrectDifference = e.CorrectDifference,
                Scored = true
            })
        };

    private static partial GameState EvolveDifferenceScored(GameState state, DifferenceScored e) =>
        state with
        {
            Questions = MapQuestion(state.Questions, e.QuestionIndex, q => q with
            {
                RoundScores = With(q.RoundScores, e.PlayerId, e.RoundScore)
            })
        };

    private static partial GameState EvolveNextQuestionStarted(GameState state, NextQuestionStarted e) =>
        state with
        {
            CurrentQuestionIndex = e.QuestionIndex
        };

    private static partial GameState EvolveGameEnded(GameState state, GameEnded e) =>
        state with
        {
            FinalScoreboard = e.FinalScoreboard,
            WinnerIds = e.WinnerIds
        };

    private static partial OpenLobbyDecision DecideOpenLobby(GameState state, OpenLobby command, GameContext context)
    {
        if (command.RoundCount is < MinRoundCount or > MaxRoundCount)
            return new RoundCountOutOfRange();

        var pack = context.FindPack(command.QuestionPackId);
        if (pack is null)
            return new QuestionPackNotFound();

        // A game needs a question to play. The catalog's parser refuses a pack with no row, but
        // the decider knows its context and not the catalog: a deck with no card could start,
        // and every answer then indexed it.
        if (pack.Questions.Count == 0)
            return new QuestionPackEmpty();

        var gameId = context.NewGuid();
        var hostPlayerId = context.NewGuid();
        var joinCode = context.NewGuid();

        var questions = QuestionSelection.PickBalanced(pack.Questions, command.RoundCount, context.NextRandom);

        return new Ok<OpenLobbyEvent[]>([
            new LobbyOpened(gameId, hostPlayerId, command.HostName, joinCode, command.QuestionPackId, questions, context.Now())
        ]);
    }

    private static partial JoinGameDecision DecideJoinGame(GameState state, JoinGame command, GameContext context)
    {
        if (state.Players.Any(p => p.Name == command.PlayerName))
            return new NameAlreadyTaken();

        var playerId = context.NewGuid();

        return new Ok<JoinGameEvent[]>([
            new PlayerJoined(state.GameId, playerId, command.PlayerName, context.Now())
        ]);
    }

    private static partial StartGameDecision DecideStartGame(GameState state, StartGame command, GameContext context)
    {
        if (state.Players.Count < 2)
            return new NotEnoughPlayers();

        return new Ok<StartGameEvent[]>([
            new GameStarted(state.GameId, state.HostPlayerId, FirstQuestionIndex: 0, context.Now())
        ]);
    }

    private static partial SubmitDirectionDecision DecideSubmitDirection(GameState state, SubmitDirection command, GameContext context)
    {
        if (!state.Players.Any(p => p.PlayerId == command.PlayerId))
            return new PlayerNotInGame();

        if (state.Questions[state.CurrentQuestionIndex].Directions.ContainsKey(command.PlayerId))
            return new AlreadySubmittedDirection();

        return new Ok<SubmitDirectionEvent[]>([
            new DirectionSubmitted(state.GameId, command.PlayerId, state.CurrentQuestionIndex, command.Direction, context.Now())
        ]);
    }

    private static partial RevealDirectionDecision DecideRevealDirection(GameState state, RevealDirection command, GameContext context)
    {
        // The gate of a command that names a question (ADR 023). A question already revealed
        // answers so wherever the game has moved since; every other question than the one being
        // played is refused, which covers a later question and any index outside the deck.
        if (state.InDeck(command.QuestionIndex) && state.DirectionRevealed(command.QuestionIndex))
            return new DirectionAlreadyRevealed();

        if (!state.IsCurrent(command.QuestionIndex))
            return new NotCurrentQuestion();

        if (!state.AllDirectionsIn(command.QuestionIndex))
            return new NotAllDirectionsIn();

        var round = state.Questions[command.QuestionIndex];
        var correctDirection = round.Card.ValueA >= round.Card.ValueB ? Direction.Mer : Direction.Mindre;

        var events = new List<RevealDirectionEvent>
        {
            new QuestionDirectionRevealed(state.GameId, command.QuestionIndex, correctDirection)
        };

        foreach (var player in state.Players)
        {
            var guessed = round.Directions[player.PlayerId];
            var directionCorrect = guessed == correctDirection;
            var bonus = directionCorrect ? -10 : 0;

            events.Add(new DirectionScored(
                state.GameId,
                command.QuestionIndex,
                player.PlayerId,
                guessed,
                directionCorrect,
                bonus));
        }

        return new Ok<RevealDirectionEvent[]>([.. events]);
    }

    private static partial SubmitDifferenceDecision DecideSubmitDifference(GameState state, SubmitDifference command, GameContext context)
    {
        if (!state.Players.Any(p => p.PlayerId == command.PlayerId))
            return new PlayerNotInGame();

        if (!state.DirectionRevealed(state.CurrentQuestionIndex))
            return new DirectionNotRevealed();

        if (state.Questions[state.CurrentQuestionIndex].Differences.ContainsKey(command.PlayerId))
            return new AlreadySubmittedDifference();

        if (command.GuessedDifference < 0)
            return new DifferenceOutOfRange();

        return new Ok<SubmitDifferenceEvent[]>([
            new DifferenceSubmitted(state.GameId, command.PlayerId, state.CurrentQuestionIndex, command.GuessedDifference, context.Now())
        ]);
    }

    /// <summary>
    /// Normalizes a raw difference into the 0-100 scale used for scoring, clamped at 100.
    /// Shared by the facit and per-guess normalization so the results screen can show the
    /// same integer the scoring used.
    /// </summary>
    public static byte NormalizeDifference(decimal value, decimal mx) =>
        // Total by construction: the division only runs for 0 < value < mx, so the quotient is
        // below 1 and cannot overflow. A guess is an unbounded decimal from the form, and
        // value / mx * 100 overflowed decimal for a huge one.
        mx <= 0 || value <= 0 ? (byte)0
        : value >= mx ? (byte)100
        : (byte)Math.Round(value / mx * 100, MidpointRounding.AwayFromZero);

    /// <summary>
    /// How far apart two card values are, |a - b|, total: two values of opposite sign whose
    /// distance does not fit a decimal give decimal.MaxValue. Such a distance is beyond any
    /// max(a, b), so it normalizes to 100 like every distance at or above it. The plain
    /// Math.Abs(a - b) threw OverflowException for decimal.MaxValue and -1, once when the
    /// question was scored and once when a round was picked from the pack.
    /// </summary>
    public static decimal Distance(decimal a, decimal b)
    {
        var (high, low) = a >= b ? (a, b) : (b, a);
        return low < 0 && high > decimal.MaxValue + low ? decimal.MaxValue : high - low;
    }

    private static partial ScoreDifferenceDecision DecideScoreDifference(GameState state, ScoreDifference command, GameContext context)
    {
        // The same gate as RevealDirection: scored answers first, then not-current.
        if (state.InDeck(command.QuestionIndex) && state.Questions[command.QuestionIndex].Scored)
            return new QuestionAlreadyScored();

        if (!state.IsCurrent(command.QuestionIndex))
            return new NotCurrentQuestion();

        if (!state.AllDifferencesIn(command.QuestionIndex))
            return new NotAllDifferencesIn();

        var round = state.Questions[command.QuestionIndex];
        var a = round.Card.ValueA;
        var b = round.Card.ValueB;
        var mx = Math.Max(a, b);

        var correctDifference = NormalizeDifference(Distance(a, b), mx);

        var events = new List<ScoreDifferenceEvent>
        {
            new QuestionDifferenceRevealed(state.GameId, command.QuestionIndex, correctDifference)
        };

        foreach (var player in state.Players)
        {
            var guessedDifference = round.Differences[player.PlayerId];
            var normalized = NormalizeDifference(guessedDifference, mx);
            var differencePoints = (byte)Math.Abs(normalized - correctDifference);
            var bonus = round.DirectionScores.TryGetValue(player.PlayerId, out var b1) ? b1 : 0;
            var roundScore = differencePoints + bonus;
            var totalScore = state.TotalScore(player.PlayerId) + roundScore;

            events.Add(new DifferenceScored(
                state.GameId,
                command.QuestionIndex,
                player.PlayerId,
                guessedDifference,
                normalized,
                differencePoints,
                roundScore,
                totalScore));
        }

        return new Ok<ScoreDifferenceEvent[]>([.. events]);
    }

    private static partial AskNextQuestionDecision DecideAskNextQuestion(GameState state, AskNextQuestion command, GameContext context)
    {
        // The progression gate is the decider's own (ADR 023): the next question follows a
        // scored one, and only while one is left. The shell's gear asks the same two questions
        // first. Without it the current index left the deck and the next submission threw.
        if (!state.CurrentQuestionScored)
            return new QuestionNotScored();

        if (!state.HasNextQuestion)
            return new NoNextQuestion();

        return new Ok<AskNextQuestionEvent[]>([
            new NextQuestionStarted(state.GameId, state.HostPlayerId, state.CurrentQuestionIndex + 1)
        ]);
    }

    private static partial EndGameDecision DecideEndGame(GameState state, EndGame command, GameContext context)
    {
        // A game ends when no question is left to play: the current one is scored and none
        // follows it. Until then End is refused, so a scoreboard never misses a question.
        if (!state.CurrentQuestionScored || state.HasNextQuestion)
            return new QuestionsRemain();

        var scoreboard = state.Players
            .Select(p => new ScoreboardEntry(p.PlayerId, p.Name, state.TotalScore(p.PlayerId)))
            .ToList();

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
    public static GameState Fold(IEnumerable<GameEvent> events) =>
        events.Aggregate(GameState.Initial, Evolve);

    private static IReadOnlyList<QuestionRound> MapQuestion(
        IReadOnlyList<QuestionRound> questions,
        int index,
        Func<QuestionRound, QuestionRound> map) =>
        questions.Select((q, i) => i == index ? map(q) : q).ToList();
}

/// <summary>
/// Context provides external dependencies to the Decider so it stays pure: a Guid
/// generator, a clock, and the question-pack resolver (OpenLobby resolves the chosen
/// pack via FindPack).
/// </summary>
public record GameContext(
    Func<Guid> NewGuid,
    Func<DateTimeOffset> Now,
    Func<string, QuestionPack?> FindPack,
    Func<int, int> NextRandom
)
{
    public static GameContext Default => new(
        NewGuid: Guid.NewGuid,
        Now: () => DateTimeOffset.UtcNow,
        FindPack: _ => null,
        NextRandom: Random.Shared.Next
    );
}

/// <summary>
/// Picks a difficulty-band-balanced subset of question cards for a single game. Balance is
/// on the difficulty band (band = NormalizeDifference(|A-B|, max(A,B)), the same math
/// ScoreDifference uses) PLUS each item (itemA/itemB) appears at most once per game PLUS each
/// topic (questionText category) appears at most ceil(count / distinct-topics) times so one
/// category can't dominate a round; all best-effort, falls back on repetition only if the pool
/// can't supply enough distinct cards. Final order is shuffled so bands don't cluster. Pure: RNG is injected as `next`
/// (an exclusive-upper-bound generator, like Random.Next(n)).
/// </summary>
public static class QuestionSelection
{
    // Target band distribution from specs/question-style-guide.md:
    // [0-20]=15%, (20-60]=40%, (60-85]=30%, (85-100]=15%.
    private static readonly int[] BandWeights = [15, 40, 30, 15];

    public static IReadOnlyList<Question> PickBalanced(
        IReadOnlyList<Question> pool, int count, Func<int, int> next)
    {
        // ponytail: small pool = use all, as-is (keeps the current 10-card pack and the
        // 2-card test fixtures byte-identical until the pool exceeds count).
        if (pool.Count <= count)
            return pool;

        var bands = BucketIntoBands(pool);
        var quotas = Apportion(count, BandWeights);
        var picker = new BandPicker(count, TopicCap(pool, count));

        // Per band, take up to its quota (item-distinct + under the topic cap); anything
        // not taken (over quota or guard-rejected) drops into leftover for the fill passes.
        var leftover = new List<Question>();
        for (var b = 0; b < bands.Length; b++)
        {
            Shuffle(bands[b], next);
            var taken = 0;
            foreach (var q in bands[b])
            {
                if (taken < quotas[b] && picker.TryTake(q)) taken++;
                else leftover.Add(q);
            }
        }

        Shuffle(leftover, next);
        picker.Fill(leftover); // fill band deficits, still item-distinct

        // ponytail: item-distinct is best-effort. If the pool can't yield `count` item-distinct
        // cards (never hits the live pack) — fill without the guard so the game isn't short.
        picker.TopUp(leftover);

        // Shuffle the final selection so bands don't cluster in play order.
        Shuffle(picker.Picked, next);
        return picker.Picked;
    }

    private static List<Question>[] BucketIntoBands(IReadOnlyList<Question> pool)
    {
        var bands = new List<Question>[BandWeights.Length];
        for (var b = 0; b < bands.Length; b++)
            bands[b] = [];
        foreach (var q in pool)
            bands[BandOf(q)].Add(q);
        return bands;
    }

    // At most ceil(count / distinct-topics) cards per topic, so no category dominates a round.
    private static int TopicCap(IReadOnlyList<Question> pool, int count)
    {
        var distinctTopics = pool.Select(q => q.QuestionText)
            .Distinct(StringComparer.OrdinalIgnoreCase).Count();
        return (int)Math.Ceiling((double)count / Math.Max(1, distinctTopics));
    }

    /// <summary>
    /// The mutable selection state that the three pick passes share: the chosen cards plus the
    /// item- and topic-distinctness bookkeeping. Kept together so no pass leaks the guards.
    /// </summary>
    private sealed class BandPicker(int count, int topicCap)
    {
        public List<Question> Picked { get; } = [];
        private readonly HashSet<Question> _seen = [];
        private readonly HashSet<string> _usedItems = new(StringComparer.OrdinalIgnoreCase);
        private readonly Dictionary<string, int> _topicCounts = new(StringComparer.OrdinalIgnoreCase);

        private bool Full => Picked.Count >= count;

        // Guarded take: only if both items are unused and the topic is under its cap.
        public bool TryTake(Question q)
        {
            if (_usedItems.Contains(q.ItemA) || _usedItems.Contains(q.ItemB)) return false;
            if (_topicCounts.GetValueOrDefault(q.QuestionText) >= topicCap) return false;
            _usedItems.Add(q.ItemA);
            _usedItems.Add(q.ItemB);
            _topicCounts[q.QuestionText] = _topicCounts.GetValueOrDefault(q.QuestionText) + 1;
            Add(q);
            return true;
        }

        // Fill any deficit from the pool, still item-distinct, stopping once full.
        public void Fill(IEnumerable<Question> pool)
        {
            foreach (var q in pool)
            {
                if (Full) return;
                TryTake(q);
            }
        }

        // Last resort: take any not-yet-picked card, ignoring the item/topic guards.
        public void TopUp(IEnumerable<Question> pool)
        {
            foreach (var q in pool)
            {
                if (Full) return;
                Add(q);
            }
        }

        private void Add(Question q)
        {
            if (_seen.Add(q))
                Picked.Add(q);
        }
    }

    private static int BandOf(Question q)
    {
        var norm = Decider.NormalizeDifference(Decider.Distance(q.ValueA, q.ValueB), Math.Max(q.ValueA, q.ValueB));
        return norm switch
        {
            <= 20 => 0,
            <= 60 => 1,
            <= 85 => 2,
            _ => 3
        };
    }

    // Largest-remainder apportionment of `count` seats over the integer weights.
    private static int[] Apportion(int count, int[] weights)
    {
        var totalWeight = weights.Sum();
        var quotas = new int[weights.Length];
        var remainders = new decimal[weights.Length];
        var assigned = 0;
        for (var i = 0; i < weights.Length; i++)
        {
            var exact = (decimal)count * weights[i] / totalWeight;
            quotas[i] = (int)Math.Floor(exact);
            remainders[i] = exact - quotas[i];
            assigned += quotas[i];
        }

        foreach (var i in Enumerable.Range(0, weights.Length).OrderByDescending(i => remainders[i]))
        {
            if (assigned >= count)
                break;
            quotas[i]++;
            assigned++;
        }

        return quotas;
    }

    private static void Shuffle<T>(IList<T> list, Func<int, int> next)
    {
        for (var i = list.Count - 1; i > 0; i--)
        {
            var j = next(i + 1);
            (list[i], list[j]) = (list[j], list[i]);
        }
    }
}

/// <summary>
/// Railway-Oriented Result: an Ok track or an Err track (see ADR 006).
/// Represented as a native C# 15 union type (LangVersion preview, .NET 11).
/// Callers pattern-match the cases exhaustively (no default arm).
/// </summary>
public record Ok<T>(T Value);
public record Err(GameError Error);
public union Result<T>(Ok<T>, Err);
