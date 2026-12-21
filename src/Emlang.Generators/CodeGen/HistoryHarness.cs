using System.Linq;

namespace Emlang.CodeGen;

/// <summary>
/// The part of Histories.g.cs that is the same text for every model (ADR 026): the policy that
/// picks the next command, the assertions after every decision, the tally of a run, and the
/// report of a failure. It knows the model only through the tables and the typed glue that
/// HistoriesEmitter writes above it, and the application only through four type names.
/// </summary>
internal static class HistoryHarness
{
    public static string Of(EmitTarget target) => Indented(Template)
        .Replace("__State__", target.StateType)
        .Replace("__Command__", target.CommandUnion)
        .Replace("__Event__", target.EventUnion)
        .Replace("__Context__", target.ContextType);

    /// <summary>The harness is members of the generated class: one level in.</summary>
    private static string Indented(string text) =>
        string.Join("\n", text.Replace("\r\n", "\n").Split('\n').Select(line => line.Length == 0 ? line : "    " + line));

    private const string Template = """
    // ------------------------------------------------------------------------------------------
    // The harness. Everything above this line is read off the spec; everything below it is the
    // same text for every model.
    // ------------------------------------------------------------------------------------------

    /// <summary>The gate: the same commit gives the same histories on every machine.</summary>
    private const int GateSeed = 1;
    private const int GateHistories = 400;
    private const int DayHistories = 100;
    private const int MaxDecisions = 150;
    private const int DecisionsAfterTheEnd = 3;
    private const string Rerun = "dotnet test --filter \"FullyQualifiedName~Histories\"";

    private sealed record CommandFacts(
        string Name, bool Processor, string[] Triggers, string[] Emits, string[] Refusals, string?[] Row, bool[] Leaves);

    private sealed record RangeLaw(string Name, decimal? Min, decimal? Max)
    {
        public string Range => "(" + Bound(Min) + ".." + Bound(Max) + ")";

        public bool Holds(decimal value) => !(value < Min) && !(value > Max);

        private static string Bound(decimal? bound) => bound?.ToString(CultureInfo.InvariantCulture) ?? "";
    }

    /// <summary>One `holds:` of an invariant: its sentence, the predicate as the spec writes it,
    /// the positions it speaks of (none: every position), the derived props it stands on, and
    /// the two generated predicates over the state.</summary>
    private sealed record Invariant(
        string Sentence, string Text, string[] During, string[] Derived, Func<__State__, bool> Holds, Func<__State__, bool> Exercises);

    private sealed record Law(
        string Sentence,
        string Command,
        string[] During,
        Func<__State__, __Command__, __Event__[], __State__, bool> Holds,
        Func<__State__, __Command__, __Event__[], __State__, bool> Exercises);

    private sealed record Failure(string Assertion, string What, string Detail);

    private sealed record Decision(__Command__ Command, string? Rejection, string[]? Events, string? Failed)
    {
        /// <summary>A refused decision changes nothing: a failing history is printed without them.</summary>
        public bool Matters => Rejection is null || Failed is not null;

        public string Outcome =>
            Failed is not null ? "FAILED: " + Failed
            : Rejection is not null ? "refused: " + Rejection
            : "ok: " + string.Join(", ", Events!.GroupBy(name => name).Select(same => same.Count() == 1 ? same.Key : same.Count() + " " + same.Key));
    }

    private sealed class Kind
    {
        public int Count;
        public int Shortest = int.MaxValue;
        public string Entry = "";
    }

    private enum Turn
    {
        In,
        OutOfPosition,
        Out,
    }

    /// <summary>A position in which no command is taken: a history that reaches it is over.</summary>
    private static readonly bool[] Terminal =
        [.. Positions.Select((_, position) => Commands.All(command => command.Row[position] is not null))];

    private readonly ITestOutputHelper _output;

    public Histories(ITestOutputHelper output) => _output = output;

    [Fact(DisplayName = "histories: the fixed seed holds every assertion and takes every cell of the matrix")]
    public void The_fixed_seed_holds_every_assertion_and_takes_every_cell_of_the_matrix()
    {
        var seed = Setting("EM_SEED") ?? GateSeed;
        if (Setting("EM_HISTORY") is { } one)
        {
            Replay(seed, one);
            return;
        }
        var tally = Run(seed, Setting("EM_HISTORIES") ?? GateHistories);
        tally.RequireCoverage();
        Conclude(tally);
    }

    [Fact(DisplayName = "histories: the seed of the day holds every assertion")]
    public void The_seed_of_the_day_holds_every_assertion()
    {
        var today = int.Parse(DateTime.UtcNow.ToString("yyyyMMdd", CultureInfo.InvariantCulture), CultureInfo.InvariantCulture);
        Conclude(Run(Setting("EM_TODAY") ?? today, DayHistories));
    }

    private static int? Setting(string name) =>
        int.TryParse(Environment.GetEnvironmentVariable(name), NumberStyles.Integer, CultureInfo.InvariantCulture, out var value) ? value : null;

    private static Tally Run(int seed, int histories)
    {
        var tally = new Tally(seed);
        var clock = System.Diagnostics.Stopwatch.StartNew();
        for (var number = 1; number <= histories; number++)
            Play(tally, number, null);
        tally.Milliseconds = clock.ElapsedMilliseconds;
        return tally;
    }

    private void Conclude(Tally tally)
    {
        _output.WriteLine(tally.Numbers());
        if (tally.Kinds.Count > 0)
            Assert.Fail(tally.Report());
    }

    /// <summary>EM_SEED and EM_HISTORY: one history, printed whole (the refused decisions too).</summary>
    private void Replay(int seed, int number)
    {
        var tally = new Tally(seed);
        var whole = new StringBuilder();
        Play(tally, number, whole);
        _output.WriteLine(whole.ToString());
        if (tally.Kinds.Count > 0)
            Assert.Fail(whole + Environment.NewLine + tally.Report());
    }

    // --- One history --------------------------------------------------------------------------

    private static void Play(Tally tally, int number, StringBuilder? whole)
    {
        var history = new History(tally, number);
        var seen = new bool[Positions.Length];
        var (decisions, afterTheEnd, command) = (0, 0, -1);
        var position = Position(history.State);
        Failure? failure = null;
        while (failure is null && decisions < MaxDecisions)
        {
            position = Position(history.State);
            seen[position] = true;
            if (Terminal[position] && afterTheEnd++ == DecisionsAfterTheEnd)
                break;
            decisions++;
            history.Run.Tick();
            command = Choose(history.Run, position, history.Last);
            failure = history.Decide(command, position);
        }
        var where = failure is null ? "the whole history" : Commands[command].Name;
        if (failure is null)
        {
            position = Position(history.State);
            seen[position] = true;
            failure = history.Refold();
        }
        tally.Close(history, decisions, seen, failure, $"{where} in {Positions[position]}");
        whole?.AppendLine($"History {number} of seed {tally.Seed} [{Spec}], {decisions} decisions:")
            .Append(Lines(history, everything: true))
            .AppendLine("the state after it: " + Show(history.Run, history.State));
    }

    /// <summary>The policy. 80%: a command that is in turn (taken in this position, and a
    /// person's, or a processor's whose trigger event the last accepted decision emitted).
    /// 10%: a command out of position. 10%: a processor's command out of turn. A row that is
    /// empty here gives way to the next one that is not.</summary>
    private static int Choose(HistoryRun run, int position, string[] last)
    {
        var roll = run.Next(100);
        var wanted = roll < 80 ? Turn.In : roll < 90 ? Turn.OutOfPosition : Turn.Out;
        foreach (var turn in new[] { wanted, Turn.In, Turn.Out, Turn.OutOfPosition })
        {
            var total = 0;
            for (var i = 0; i < Commands.Length; i++)
                total += Weight(Commands[i], position, last, turn);
            if (total == 0)
                continue;
            var pick = run.Next(total);
            for (var i = 0; i < Commands.Length; i++)
                if ((pick -= Weight(Commands[i], position, last, turn)) < 0)
                    return i;
        }
        throw new InvalidOperationException("the model declares no command");
    }

    /// <summary>In turn a command weighs 3, and 1 if it leaves the position; in the other two
    /// rows every command weighs the same.</summary>
    private static int Weight(CommandFacts command, int position, string[] last, Turn turn)
    {
        var its = command.Row[position] is not null ? Turn.OutOfPosition
            : !command.Processor || Triggered(command, last) ? Turn.In
            : Turn.Out;
        return its != turn ? 0 : turn == Turn.In && !command.Leaves[position] ? 3 : 1;
    }

    private static bool Triggered(CommandFacts command, string[] last)
    {
        foreach (var trigger in command.Triggers)
            if (Array.IndexOf(last, trigger) >= 0)
                return true;
        return false;
    }

    /// <summary>One history: its own sources, the state so far, and every decision it took.</summary>
    private sealed class History
    {
        private readonly Tally _tally;
        private readonly __Context__ _context;
        private readonly LawBook _laws;
        private readonly List<__Event__> _events = [];

        public History(Tally tally, int number)
        {
            _tally = tally;
            Number = number;
            Run = new HistoryRun(tally.Seed, number);
            _context = HistorySeam.Context(Run);
            _laws = new LawBook(tally.LawValues);
        }

        public int Number { get; }

        public HistoryRun Run { get; }

        public List<Decision> Trace { get; } = [];

        public __State__ State { get; private set; } = __State__.Initial;

        /// <summary>The events of the last accepted decision: what a processor is in turn after.</summary>
        public string[] Last { get; private set; } = [];

        public Failure? Decide(int index, int position)
        {
            var command = HistorySeam.Draw(index, Run, State);
            var failure = Answer(index, position, command, out var rejection, out var events);
            Trace.Add(new Decision(command, rejection, events, failure?.What));
            return failure;
        }

        /// <summary>A8: Evolve depends on its two arguments and on nothing else.</summary>
        public Failure? Refold()
        {
            __State__ again;
            try
            {
                again = _events.Aggregate(__State__.Initial, Decider.Evolve);
            }
            catch (Exception thrown)
            {
                return new Failure("A8", "folding the history's events again threw " + thrown.GetType().Name, thrown.Message);
            }
            return Show(Run, again) == Show(Run, State)
                ? null
                : new Failure("A8", "the history's events, folded again from the empty state, give another state", "again: " + Show(Run, again));
        }

        private Failure? Answer(int index, int position, __Command__ command, out string? rejection, out string[]? events)
        {
            (rejection, events) = (null, null);
            var facts = Commands[index];
            Result<__Event__[]> result;
            try
            {
                result = Decider.Decide(State, command, _context);
            }
            catch (Exception thrown)
            {
                return new Failure("A1", "Decide threw " + thrown.GetType().Name, thrown.Message);
            }
            var second = HistorySeam.Second(Run, State, command, _context, result);
            if (result is Err err)
            {
                rejection = err.Error.Value?.GetType().Name ?? "(no rejection)";
                _tally.Refuse(index, position, rejection);
                return Refusal(facts, position, rejection) ?? Differs(second);
            }
            if (result is not Ok<__Event__[]> ok)
                return new Failure("A1", "Decide answered neither events nor a rejection", "");
            events = [.. ok.Value.Select(emitted => emitted.Value?.GetType().Name ?? "(no event)")];
            return Accept(facts, index, position, command, ok.Value, events) ?? Differs(second);
        }

        /// <summary>S. What the seam's Decided said of the decision, asked before its events were
        /// folded and reported after the decider's own answer was held to the declarations.</summary>
        private static Failure? Differs(string? difference) => difference is null
            ? null
            : new Failure("S", "the seam's second opinion differs from the decider's", difference);

        private static Failure? Refusal(CommandFacts facts, int position, string rejection)
        {
            if (facts.Row[position] is { } declared)
                return rejection == declared
                    ? null
                    : new Failure("A2", "refused outside its during with " + rejection, $"the lifecycle declares {declared} there (the guard is generated: this is about the generator)");
            if (rejection == Absent || Array.IndexOf(facts.Row, rejection) >= 0)
                return new Failure("A3", "the body answered the lifecycle rejection " + rejection, "inside a command's during only the generated guard may answer it");
            return Array.IndexOf(facts.Refusals, rejection) >= 0
                ? null
                : new Failure("A3", "refused with " + rejection, "which the command's slice does not list as an x: step");
        }

        private Failure? Accept(CommandFacts facts, int index, int position, __Command__ command, __Event__[] events, string[] names)
        {
            if (facts.Row[position] is { } refused)
                return new Failure("A2", "accepted outside its during", $"the lifecycle declares {refused} there (the guard is generated: this is about the generator)");
            if (events.Length == 0)
                return new Failure("A4", "accepted with no event", "an accepted decision emits at least one event");
            var before = State;
            for (var i = 0; i < events.Length; i++)
                if (Fold(facts, events[i], names[i]) is { } broken)
                    return broken;
            StateLaws(State, _laws);
            if (BrokenLaw() is { } law)
                return law;
            _tally.Accept(index, position);
            Last = names;
            HistorySeam.Remember(Run, command);
            return Hooks(facts, position, before, command, events);
        }

        private Failure? Fold(CommandFacts facts, __Event__ emitted, string name)
        {
            if (Array.IndexOf(facts.Emits, name) < 0)
                return new Failure("A4", "emitted " + name, "which its slice does not list after the command");
            var from = Position(State);
            try
            {
                State = Decider.Evolve(State, emitted);
            }
            catch (Exception thrown)
            {
                return new Failure("A5", $"Evolve threw {thrown.GetType().Name} on {name}", thrown.Message);
            }
            var to = Position(State);
            var enters = Enters.TryGetValue(name, out var declared) ? declared : [];
            if (enters.Length == 0 ? to != from : Array.IndexOf(enters, to) < 0)
                return new Failure("A6", $"{name} left the model in {Positions[to]}", enters.Length == 0
                    ? $"it declares no enters: and the model was in {Positions[from]}"
                    : "its enters: declares " + string.Join(" | ", enters.Select(entered => Positions[entered])));
            _events.Add(emitted);
            EventLaws(emitted.Value!, _laws);
            return BrokenLaw();
        }

        /// <summary>A7. An event is held to its laws when it is folded, the state when the
        /// decision is: the states between two events of one decision are seen by nobody.</summary>
        private Failure? BrokenLaw() => _laws.Broken is { } law
            ? new Failure("A7", "a range that is a law is broken, " + law.Name + " " + law.Range, _laws.Found)
            : null;

        /// <summary>The invariants on the state after the decision (all of its events folded: the
        /// states between two events of one decision are in between by design), then the laws
        /// of the command on the whole decision.</summary>
        private Failure? Hooks(CommandFacts facts, int position, __State__ before, __Command__ command, __Event__[] events)
        {
            var after = Positions[Position(State)];
            var started = System.Diagnostics.Stopwatch.GetTimestamp();
            Failure? broken = null;
            for (var i = 0; broken is null && i < Invariants.Length; i++)
                broken = Broken(i, after);
            _tally.InvariantTicks += System.Diagnostics.Stopwatch.GetTimestamp() - started;
            return broken ?? BrokenDecisionLaw(facts, position, before, command, events);
        }

        /// <summary>I. A predicate reads the state and nothing else, so it cannot throw; a
        /// derived prop is hand-written and can, and then the failure is under its name.</summary>
        private Failure? Broken(int index, string after)
        {
            var invariant = Invariants[index];
            if (invariant.During.Length > 0 && Array.IndexOf(invariant.During, after) < 0)
                return null;
            _tally.InvariantsChecked[index]++;
            try
            {
                if (!invariant.Holds(State))
                    return new Failure("invariant", $"\"{invariant.Sentence}\" is broken", Told(invariant));
                if (invariant.Exercises(State))
                    _tally.InvariantsExercised[index]++;
                return null;
            }
            catch (Exception thrown)
            {
                var reads = invariant.Derived.Length == 0 ? "" : " (it reads the derived " + string.Join(", ", invariant.Derived) + ", whose body is hand-written)";
                return new Failure("invariant", $"\"{invariant.Sentence}\" threw {thrown.GetType().Name}{reads}", thrown.Message + Environment.NewLine + "   " + Told(invariant));
            }
        }

        private string Told(Invariant invariant) =>
            "holds: " + invariant.Text + Environment.NewLine + "   the state after: " + Show(Run, State);

        private Failure? BrokenDecisionLaw(CommandFacts facts, int position, __State__ before, __Command__ command, __Event__[] events)
        {
            for (var i = 0; i < Laws.Length; i++)
            {
                var law = Laws[i];
                if (law.Command.Length > 0 && law.Command != facts.Name)
                    continue;
                if (law.During.Length > 0 && Array.IndexOf(law.During, Positions[position]) < 0)
                    continue;
                if (!law.Holds(before, command, events, State))
                    return new Failure("law", $"\"{law.Sentence}\" is broken", "the state after: " + Show(Run, State));
                if (law.Exercises(before, command, events, State))
                    _tally.LawsExercised[i]++;
            }
            return null;
        }
    }

    /// <summary>The range laws of one history: every value counted, the first broken one kept.</summary>
    private sealed class LawBook(long[] values)
    {
        public RangeLaw? Broken { get; private set; }

        public string Found { get; private set; } = "";

        public void Check(int law, IEnumerable<decimal> held)
        {
            foreach (var value in held)
            {
                values[law]++;
                if (Broken is not null || RangeLaws[law].Holds(value))
                    continue;
                Broken = RangeLaws[law];
                Found = "it holds " + Text(null!, value);
            }
        }
    }

    // --- A run: what it counted, what it found ------------------------------------------------

    private sealed class Tally(int seed)
    {
        private readonly int[,] _accepted = new int[Commands.Length, Positions.Length];
        private readonly int[,] _refused = new int[Commands.Length, Positions.Length];
        private readonly SortedDictionary<string, int> _rejections = new(StringComparer.Ordinal);
        private readonly int[] _reached = new int[Positions.Length];
        private readonly int[] _endedIn = new int[Positions.Length];
        private int _histories;
        private int _decisions;
        private int _acceptedAll;
        private int _refusedAll;
        private int _capped;

        public int Seed { get; } = seed;

        public SortedDictionary<string, Kind> Kinds { get; } = new(StringComparer.Ordinal);

        public long[] LawValues { get; } = new long[RangeLaws.Length];

        /// <summary>Per invariant: the states it was checked on (the position was one of its
        /// `during:`), and how many of them exercised it.</summary>
        public long[] InvariantsChecked { get; } = new long[Invariants.Length];

        public long[] InvariantsExercised { get; } = new long[Invariants.Length];

        /// <summary>The time the run spent evaluating invariants, in ticks of the stopwatch:
        /// reported, so that what a declared invariant costs a run is a number.</summary>
        public long InvariantTicks { get; set; }

        public int[] LawsExercised { get; } = new int[Laws.Length];

        public long Milliseconds { get; set; }

        public void Accept(int command, int position)
        {
            _accepted[command, position]++;
            _acceptedAll++;
        }

        public void Refuse(int command, int position, string rejection)
        {
            _refused[command, position]++;
            _refusedAll++;
            _rejections[rejection] = _rejections.TryGetValue(rejection, out var count) ? count + 1 : 1;
        }

        /// <summary>Failures are grouped by kind: the assertion, what happened, the command and
        /// the position. Of each kind the shortest history seen is kept, by accepted decisions.</summary>
        public void Close(History history, int decisions, bool[] seen, Failure? failure, string where)
        {
            _histories++;
            _decisions += decisions;
            var end = Position(history.State);
            _endedIn[end]++;
            if (decisions == MaxDecisions && !Terminal[end])
                _capped++;
            for (var position = 0; position < seen.Length; position++)
                if (seen[position])
                    _reached[position]++;
            if (failure is null)
                return;
            var title = $"{failure.Assertion} {failure.What}: {where}";
            if (!Kinds.TryGetValue(title, out var kind))
                Kinds[title] = kind = new Kind();
            kind.Count++;
            var length = history.Trace.Count(decision => decision.Matters);
            if (length >= kind.Shortest)
                return;
            kind.Shortest = length;
            kind.Entry = (failure.Detail.Length == 0 ? "" : "   " + failure.Detail + Environment.NewLine)
                + $"   the shortest is history {history.Number}, {length} decisions (the refused ones left out)" + Environment.NewLine
                + Lines(history, everything: false)
                + $"   replay: EM_SEED={Seed} EM_HISTORY={history.Number} {Rerun}" + Environment.NewLine;
        }

        /// <summary>Coverage is an assertion, not a statistic: a taken cell nothing accepted, a
        /// refused cell nothing sent, a rejection nothing answered, a law that saw no value and
        /// a hook nothing exercised each fail the run, with the same standing as a broken one.</summary>
        public void RequireCoverage()
        {
            for (var command = 0; command < Commands.Length; command++)
            {
                for (var position = 0; position < Positions.Length; position++)
                {
                    var (name, taken) = (Commands[command].Name, Commands[command].Row[position] is null);
                    if (taken && _accepted[command, position] == 0)
                        Missing($"C1 {name} is taken in {Positions[position]} and was never accepted there");
                    if (!taken && _refused[command, position] == 0)
                        Missing($"C2 {name} is refused in {Positions[position]} and was never sent there");
                }
            }
            foreach (var rejection in Declared())
                if (!_rejections.ContainsKey(rejection))
                    Missing($"C3 the rejection {rejection} is declared and was never answered");
            for (var law = 0; law < RangeLaws.Length; law++)
                if (LawValues[law] == 0)
                    Missing($"C4 the range law {RangeLaws[law].Name} {RangeLaws[law].Range} never saw a value");
            for (var i = 0; i < Invariants.Length; i++)
                if (InvariantsExercised[i] == 0)
                    Missing($"C5 invariant \"{Invariants[i].Sentence}\" was never exercised: checked on {InvariantsChecked[i]} states, and in none of them was there anything for it to be true of (holds: {Invariants[i].Text})");
            for (var i = 0; i < Laws.Length; i++)
                if (LawsExercised[i] == 0)
                    Missing($"law \"{Laws[i].Sentence}\" was never exercised");
        }

        public string Report()
        {
            var text = new StringBuilder();
            text.AppendLine($"Histories [{Spec}, s: {Model}], seed {Seed}: {Kinds.Count} kind(s) of failure in {_histories} histories ({_decisions} decisions)");
            var number = 0;
            foreach (var kind in Kinds)
            {
                text.AppendLine();
                text.AppendLine($"{++number}. {kind.Key}");
                if (kind.Value.Count > 0)
                    text.AppendLine($"   in {kind.Value.Count} of {_histories} histories");
                text.Append(kind.Value.Entry);
            }
            return text.ToString();
        }

        /// <summary>What a run did, reported and not asserted: how deep the histories go, every
        /// cell of the matrix with its counts, every rejection, every range law.</summary>
        public string Numbers()
        {
            var text = new StringBuilder();
            text.AppendLine($"Histories [{Spec}, s: {Model}], seed {Seed}: {_histories} histories, {_decisions} decisions, {_acceptedAll} accepted, {_refusedAll} refused, {Milliseconds} ms");
            text.AppendLine($"  a history: {Average(_decisions)} decisions, {Average(_acceptedAll)} accepted; {_capped} stopped by the cap of {MaxDecisions}");
            text.AppendLine("  reached:  " + Each(_reached));
            text.AppendLine("  ended in: " + Each(_endedIn));
            text.AppendLine("  cells, accepted/refused (* = taken):");
            var width = Commands.Max(command => command.Name.Length) + 2;
            text.AppendLine("    " + "".PadRight(width) + string.Concat(Positions.Select(position => position.PadRight(16))));
            for (var command = 0; command < Commands.Length; command++)
            {
                text.Append("    " + Commands[command].Name.PadRight(width));
                for (var position = 0; position < Positions.Length; position++)
                    text.Append(($"{_accepted[command, position]}/{_refused[command, position]}" + (Commands[command].Row[position] is null ? " *" : "")).PadRight(16));
                text.AppendLine();
            }
            var declared = Declared();
            text.AppendLine("  rejections: " + string.Join(", ", declared.Select(name => $"{name} {(_rejections.TryGetValue(name, out var count) ? count : 0)}")));
            text.AppendLine("  rejections never answered: " + Listed(declared.Where(name => !_rejections.ContainsKey(name))));
            text.AppendLine($"  range laws: {RangeLaws.Length} declared, {LawValues.Sum()} values checked");
            for (var law = 0; law < RangeLaws.Length; law++)
                text.AppendLine($"    {RangeLaws[law].Name} {RangeLaws[law].Range}: {LawValues[law]}");
            text.AppendLine($"  invariants: {Invariants.Length} declared ({Invariants.Count(invariant => invariant.Derived.Length > 0)} stand on a derived prop), {InvariantsChecked.Sum()} checks of a state, {InvariantsExercised.Sum()} of them on a state that exercised the invariant, {InvariantTicks * 1000 / System.Diagnostics.Stopwatch.Frequency} ms; decision laws: {Laws.Length} declared");
            for (var i = 0; i < Invariants.Length; i++)
                text.AppendLine($"    \"{Invariants[i].Sentence}\"{Where(Invariants[i])}: checked {InvariantsChecked[i]}, exercised {InvariantsExercised[i]}");
            return text.ToString();
        }

        /// <summary>Every rejection the document declares: the x: steps and the lifecycle's.</summary>
        private static List<string> Declared() =>
            [.. Commands.SelectMany(command => command.Refusals.Concat(command.Row.OfType<string>())).Distinct().OrderBy(name => name, StringComparer.Ordinal)];

        private static string Where(Invariant invariant) =>
            (invariant.During.Length == 0 ? "" : " during " + string.Join(", ", invariant.During))
            + (invariant.Derived.Length == 0 ? "" : " (derived: " + string.Join(", ", invariant.Derived) + ")");

        private void Missing(string what) =>
            Kinds[what] = new Kind { Entry = $"   in none of the {_histories} histories of seed {Seed}" + Environment.NewLine };

        private string Average(int total) =>
            (_histories == 0 ? 0 : (double)total / _histories).ToString("0.0", CultureInfo.InvariantCulture);

        private static string Each(int[] perPosition) =>
            string.Join(", ", Positions.Select((position, index) => $"{position} {perPosition[index]}"));

        private static string Listed(IEnumerable<string> names) =>
            string.Join(", ", names) is { Length: > 0 } some ? some : "none";
    }

    // --- How a history is written down --------------------------------------------------------

    private static string Lines(History history, bool everything)
    {
        var text = new StringBuilder();
        foreach (var decision in history.Trace)
            if (everything || decision.Matters)
                text.Append("     ").Append(Describe(history.Run, decision.Command).PadRight(76)).Append("  ").AppendLine(decision.Outcome);
        return text.ToString();
    }

    private static string Many(IEnumerable<string> items) => "[" + string.Join(", ", items) + "]";

    private static string Text(HistoryRun run, Guid value) => run.Name(value);

    private static string Text(HistoryRun run, string value) =>
        "\"" + (value.Length > 40 ? value.Substring(0, 12) + $"... ({value.Length} characters)" : value) + "\"";

    private static string Text(HistoryRun run, decimal value) => value.ToString(CultureInfo.InvariantCulture);

    private static string Text(HistoryRun run, int value) => value.ToString(CultureInfo.InvariantCulture);

    private static string Text(HistoryRun run, bool value) => value ? "true" : "false";

    private static string Text(HistoryRun run, DateTimeOffset value) => value.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture);

    private static string Text(HistoryRun run, DateOnly value) => value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    """;

    public const string Run = """
    /// <summary>
    /// The sources of one history (ADR 026): one random source seeded from the pair (seed,
    /// history number), ids minted from a counter (each one new, ADR 023), and a clock of its
    /// own. Nothing here reads the wall clock, Guid.NewGuid or the hash of a string, so the
    /// same two numbers give the same history on every machine. The Draw rules of HistorySeam
    /// hold the shares of each rule here; a seam's Context hands NextId, Now and Next to the
    /// decider.
    /// </summary>
    public sealed class HistoryRun
    {
        private static readonly string[] Names = ["Martin", "Åsa", "Bo", "🦊 Räven", "Cy", "Dee"];
        private static readonly DateTimeOffset Start = new(2026, 1, 1, 12, 0, 0, TimeSpan.Zero);

        private readonly Random _random;
        private int _minted;
        private readonly Dictionary<string, Guid> _carried = [];
        private DateTimeOffset _clock = Start;
        private int _strangers;

        public HistoryRun(int seed, int history) => _random = new Random(unchecked(seed * 7919 + history));

        public static IEnumerable<T> One<T>(T value)
        {
            yield return value;
        }

        /// <summary>A number below the bound, like Random.Next(bound): the random source a context hands on.</summary>
        public int Next(int bound) => _random.Next(bound);

        public bool Chance(int percent) => _random.Next(100) < percent;

        public T Pick<T>(IReadOnlyList<T> items) => items[_random.Next(items.Count)];

        /// <summary>The history's clock. It moves between decisions (Tick), never while one is taken.</summary>
        public DateTimeOffset Now() => _clock;

        /// <summary>The id source of the context: the next id of the counter, and never one it
        /// has handed out before. An id the context mints is new: that is the whole contract of
        /// an id generator, the deciders trust their context for it (ADR 023), and an invariant
        /// such as "player ids are unique" stands on it. An id that is not new still reaches a
        /// decider, in a command: a stranger's and a stale one (Stranger, FixedId, Id).</summary>
        public Guid NextId() => new(++_minted, 0, 0, new byte[8]);

        /// <summary>An id nothing in the history knows.</summary>
        public Guid Stranger() => new(++_strangers, 1, 0, new byte[8]);

        /// <summary>Rule 5: one of three fixed ids per prop name.</summary>
        public Guid FixedId(string prop) => new((prop.Sum(letter => letter) % 1000 * 3) + _random.Next(3), 2, 0, new byte[8]);

        /// <summary>Rule 4: 85% an id the state holds under that name, 10% a stranger, 5% the id
        /// the last accepted command carried there.</summary>
        public Guid Id(string prop, IReadOnlyList<Guid> held)
        {
            var roll = _random.Next(100);
            if (roll < 85 && held.Count > 0)
                return Pick(held);
            return roll >= 95 && _carried.TryGetValue(prop, out var stale) ? stale : Stranger();
        }

        public void Carry(string prop, Guid id) => _carried[prop] = id;

        /// <summary>Rule 6: 75% the current index, else an edge: around it, around the length of
        /// every list of the state, and the ends of the type.</summary>
        public int Index(int current, IReadOnlyList<int> lengths)
        {
            if (Chance(75))
                return current;
            var edges = new List<long> { -1, 0, current - 1L, current + 1L, int.MinValue, int.MaxValue };
            foreach (var length in lengths)
            {
                edges.Add(length);
                edges.Add(length + 1L);
            }
            return Whole(Pick(edges));
        }

        /// <summary>Rules 7 and 8. With a range: 75% inside it (ten wide where an end is open),
        /// else an edge of the range or of the type. Without: 75% within 0..10.</summary>
        public int Int(int? lo, int? hi)
        {
            if (lo is null && hi is null)
                return Chance(75) ? _random.Next(11) : Pick(new[] { -1, int.MinValue, int.MaxValue });
            var (from, to) = (lo ?? hi!.Value - 10L, hi ?? lo!.Value + 10L);
            if (Chance(75))
                return Whole(_random.NextInt64(from, to + 1));
            var edges = new List<long> { 0, -1, int.MinValue, int.MaxValue };
            if (lo is { } low)
                edges.AddRange([low - 1L, low]);
            if (hi is { } high)
                edges.AddRange([high, high + 1L]);
            return Whole(Pick(edges));
        }

        public byte Byte(int? lo, int? hi) =>
            (byte)(Chance(75) ? _random.Next(lo ?? 0, (hi ?? 255) + 1) : Pick(new[] { lo ?? 0, hi ?? 255, 0, 255 }));

        /// <summary>Rules 7 and 9. 55% built on a decimal the state holds (itself, one off, half,
        /// double, a fraction of it), 20% inside the range with two decimals, 25% an edge: of
        /// the range, around zero, and the ends of the type.</summary>
        public decimal Decimal(decimal? lo, decimal? hi, IReadOnlyList<decimal> held)
        {
            var roll = _random.Next(100);
            if (roll < 55 && held.Count > 0)
                return Around(Pick(held));
            if (roll < 75)
                return Math.Min((lo ?? 0m) + _random.Next(100_001) / 100m, hi ?? decimal.MaxValue);
            var edges = new List<decimal> { 0m, -1m, -0.01m, 0.01m, 1_000_000_000_000_000m, decimal.MaxValue, decimal.MinValue };
            if (lo is { } low)
                edges.AddRange([low - 1m, low]);
            if (hi is { } high)
                edges.AddRange([high, high + 1m]);
            return Pick(edges);
        }

        /// <summary>Rules 10 and 11: a text the state holds under that name (30%, when it holds
        /// one), else the pool of six, and 1 time in 10 (in 5 without the state) an edge.</summary>
        public string Text(IReadOnlyList<string> held)
        {
            var roll = _random.Next(100);
            if (roll < 30 && held.Count > 0)
                return Pick(held);
            return roll < (held.Count > 0 ? 90 : 80) ? Pick(Names) : Pick(new[] { "", " ", new string('x', 300) });
        }

        /// <summary>Rule 13.</summary>
        public DateTimeOffset Instant() =>
            Chance(90) ? _clock.AddDays(Pick(new[] { -1, 0, 1, 30 })) : Chance(50) ? DateTimeOffset.MinValue : DateTimeOffset.MaxValue;

        public DateOnly Day() =>
            Chance(90) ? DateOnly.FromDateTime(_clock.UtcDateTime).AddDays(Pick(new[] { -1, 0, 1, 30 })) : Chance(50) ? DateOnly.MinValue : DateOnly.MaxValue;

        /// <summary>Rule 14: none 1 time in 10, else one to three.</summary>
        public List<T> Some<T>(Func<T> draw)
        {
            var items = new List<T>();
            for (var left = Chance(10) ? 0 : 1 + _random.Next(3); left > 0; left--)
                items.Add(draw());
            return items;
        }

        /// <summary>Between two decisions the clock moves a second; 1 time in 10 two minutes;
        /// 1 time in 20 not at all.</summary>
        public void Tick()
        {
            var roll = _random.Next(100);
            _clock = roll < 5 ? _clock : roll < 15 ? _clock.AddMinutes(2) : _clock.AddSeconds(1);
        }

        /// <summary>An id as a report writes it: #n is the n-th id the history minted.</summary>
        public string Name(Guid id)
        {
            var bytes = id.ToByteArray();
            var (number, kind) = (BitConverter.ToInt32(bytes, 0), BitConverter.ToInt16(bytes, 4));
            return id == Guid.Empty ? "(no id)"
                : kind == 0 && number >= 1 && number <= _minted ? "#" + number
                : kind == 1 ? "stranger#" + number
                : kind == 2 ? "fixed#" + number
                : id.ToString();
        }

        private decimal Around(decimal held)
        {
            try
            {
                return _random.Next(7) switch
                {
                    0 => held,
                    1 => held - 1,
                    2 => held + 1,
                    3 => held / 2,
                    4 => 2 * held + 5,
                    5 => held + 0.5m,
                    _ => held / 100 * _random.Next(101),
                };
            }
            catch (OverflowException)
            {
                return held;
            }
        }

        private static int Whole(long value) => (int)Math.Max(int.MinValue, Math.Min(int.MaxValue, value));
    }

    """;
}
