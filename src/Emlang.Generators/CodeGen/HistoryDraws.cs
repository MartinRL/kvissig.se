using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;

namespace Emlang.CodeGen;

/// <summary>
/// How a history draws the props of a command (ADR 026), each from its declared type and
/// from its name matched against the typed state. The first rule that applies:
///   0  the seam set a value (a hook per command prop, HistorySeam)
///   2  `expectedX`, and the state has a numeric `x`       mostly the state's, else one off
///   3  the state has a prop of that name and type         mostly the state's, else a stranger
///   4  a Guid, and a record the state holds has a field
///      of that name (`playerId` in `players`)             one the state holds, a stranger, a stale one
///   5  a Guid, otherwise                                  one of three fixed ids per name
///   6  `xIndex`, and the state has `currentXIndex`        mostly the current one, else an edge
///   7  a number with a range                              mostly inside, else an edge of the range
///   8  a number without one                               small, else an edge of the type
///   9  a decimal                                          built on a decimal the state holds
///  10  a string `rF`, and the state holds a record R with
///      a string field f (`playerName`, `Player.name`)     a taken one, the pool, an edge
///  11  a string, otherwise                                the pool, an edge
///  12  an enum, a bool                                    uniform
///  13  an instant, a day                                  around the history's clock, an edge
///  14  a record, a list, an optional                      field by field; 0 to 3 items; sometimes none
/// These are the ids a COMMAND carries, and rules 3 to 5 go on sending one that is not new (a
/// stranger's, a stale one). The ids the CONTEXT mints are HistoryRun.NextId: each one new, by
/// the contract the deciders trust their context for (ADR 023).
/// The shares live in HistoryRun (the emitted helper): this class only picks the rule.
/// Rules 2 and 3 are about a command's own props; a field of a record takes the others.
/// </summary>
internal sealed class HistoryDraws
{
    private const int MaxDepth = 4;

    private readonly HistoryModel _model;
    private readonly EmitTarget _target;
    private readonly IReadOnlyList<Reach> _held;
    private readonly SortedDictionary<string, string> _helpers = new(StringComparer.Ordinal);

    public HistoryDraws(HistoryModel model, EmitTarget target)
    {
        _model = model;
        _target = target;
        _held = [.. TypeWalk.Leaves(model.Types, model.State.Fields, "state")];
    }

    /// <summary>The seam's generated half: the required context, one optional hook per command
    /// prop, the optional hook for a second opinion on every decision, the draw of every command
    /// by the rules above, and what the state holds by name.</summary>
    public void Emit(StringBuilder sb)
    {
        var draws = new StringBuilder();
        foreach (var command in _model.Commands)
            EmitDraw(draws, command);

        sb.AppendLine("/// <summary>");
        sb.AppendLine("/// What the spec cannot say about a history, and how each command is drawn from what it does");
        sb.AppendLine("/// say (ADR 026). The hand-written half of this class is the SEAM: Context is required (a");
        sb.AppendLine("/// compile error while it is missing), and a Draw hook may set the value of one command prop");
        sb.AppendLine("/// the types cannot describe how to make well. A hook that leaves its value unset leaves the");
        sb.AppendLine("/// prop to the rules. One rule for the seam: a hook may ADD values the types cannot know; it");
        sb.AppendLine("/// may not REMOVE values the types allow.");
        sb.AppendLine("/// </summary>");
        sb.AppendLine("public static partial class HistorySeam");
        sb.AppendLine("{");
        sb.AppendLine($"    public static partial {_target.ContextType} Context(HistoryRun run);");
        sb.AppendLine();
        foreach (var command in _model.Commands)
            foreach (var prop in Hooked(command))
                sb.AppendLine($"    static partial void {Hook(command, prop)}(HistoryRun run, {_target.StateType} state, ref {CSharp.Type(prop.Type)}? value);");
        sb.AppendLine();
        EmitSecondOpinion(sb);
        sb.AppendLine($"    internal static {_target.CommandUnion} Draw(int command, HistoryRun run, {_target.StateType} state) => command switch");
        sb.AppendLine("    {");
        for (var i = 0; i < _model.Commands.Count; i++)
            sb.AppendLine($"        {i} => New{_model.Commands[i].Name}(run, state),");
        sb.AppendLine("        _ => throw new ArgumentOutOfRangeException(nameof(command), command, \"not a command of the model\"),");
        sb.AppendLine("    };");
        sb.AppendLine();
        sb.Append(draws);
        EmitRemember(sb);
        foreach (var helper in _helpers.Values)
            sb.AppendLine(helper);
        sb.AppendLine("}");
    }

    /// <summary>The seam for a second decider, a recorder or a differential test: one optional
    /// hook that is told every decision, and may say that it disagrees. The harness asks
    /// through Second, which also turns a hook that throws into a difference.</summary>
    private void EmitSecondOpinion(StringBuilder sb)
    {
        var decision = $"HistoryRun run, {_target.StateType} before, {_target.CommandUnion} command, {_target.ContextType} context, Result<{_target.EventUnion}[]> result";
        sb.AppendLine("    /// <summary>A second opinion on a decision (optional). Called after every decision the decider");
        sb.AppendLine("    /// returned from, with what it was asked (the state before, the command, the context this");
        sb.AppendLine("    /// history was given by Context) and what it answered. A recorder writes the decision down;");
        sb.AppendLine("    /// a second decider or a differential test says in <paramref name=\"difference\"/> how its own");
        sb.AppendLine("    /// answer differs, and the history fails with that text, printed whole with its replay");
        sb.AppendLine("    /// numbers. A seam that does not write it pays nothing: the call is compiled away.</summary>");
        sb.AppendLine($"    static partial void Decided({decision}, ref string? difference);");
        sb.AppendLine();
        sb.AppendLine($"    internal static string? Second({decision})");
        sb.AppendLine("    {");
        sb.AppendLine("        string? difference = null;");
        sb.AppendLine("        try");
        sb.AppendLine("        {");
        sb.AppendLine("            Decided(run, before, command, context, result, ref difference);");
        sb.AppendLine("        }");
        sb.AppendLine("        catch (Exception thrown)");
        sb.AppendLine("        {");
        sb.AppendLine("            difference = \"Decided threw \" + thrown.GetType().Name + \": \" + thrown.Message;");
        sb.AppendLine("        }");
        sb.AppendLine("        return difference;");
        sb.AppendLine("    }");
        sb.AppendLine();
    }

    /// <summary>The expression that draws one prop of a command when the seam has not set it.</summary>
    public string Rule(HistoryCommand command, EmField prop) =>
        Expected(prop) ?? Twin(prop) ?? Value(prop.Name, prop.Type, 0);

    private static IEnumerable<EmField> Hooked(HistoryCommand command) =>
        command.Element.Fields.Where(prop => prop.Type is not null and not EmOptionalType);

    private static string Hook(HistoryCommand command, EmField prop) =>
        $"Draw{command.Name}{CSharp.PascalCase(prop.Name)}";

    private void EmitDraw(StringBuilder sb, HistoryCommand command)
    {
        sb.AppendLine($"    private static {command.Name} New{command.Name}(HistoryRun run, {_target.StateType} state)");
        sb.AppendLine("    {");
        foreach (var prop in Hooked(command))
        {
            sb.AppendLine($"        {CSharp.Type(prop.Type)}? set{CSharp.PascalCase(prop.Name)} = null;");
            sb.AppendLine($"        {Hook(command, prop)}(run, state, ref set{CSharp.PascalCase(prop.Name)});");
        }
        var arguments = command.Element.Fields.Select(prop => prop.Type is null or EmOptionalType
            ? Rule(command, prop)
            : $"set{CSharp.PascalCase(prop.Name)} ?? {Rule(command, prop)}");
        sb.AppendLine($"        return new {command.Name}(");
        sb.AppendLine(string.Join("," + HistoriesEmitter.NewLine, arguments.Select(argument => "            " + argument)) + ");");
        sb.AppendLine("    }");
        sb.AppendLine();
    }

    /// <summary>What an accepted command carried, by prop name: the stale id of rule 4.</summary>
    private void EmitRemember(StringBuilder sb)
    {
        sb.AppendLine($"    internal static void Remember(HistoryRun run, {_target.CommandUnion} command)");
        sb.AppendLine("    {");
        sb.AppendLine("        switch (command.Value)");
        sb.AppendLine("        {");
        foreach (var command in _model.Commands)
        {
            var ids = command.Element.Fields.Where(prop => prop.Type is EmScalarType { Scalar: EmScalar.Guid }).ToList();
            if (ids.Count == 0)
                continue;
            sb.AppendLine($"            case {command.Name} c:");
            foreach (var id in ids)
                sb.AppendLine($"                run.Carry({Quote(id.Name)}, c.{CSharp.PascalCase(id.Name)});");
            sb.AppendLine("                break;");
        }
        sb.AppendLine("            default:");
        sb.AppendLine("                break;");
        sb.AppendLine("        }");
        sb.AppendLine("    }");
        sb.AppendLine();
    }

    // --- Rules 2 and 3: the command's prop against the state's --------------------------------

    private string? Expected(EmField prop)
    {
        const string prefix = "expected";
        if (!prop.Name.StartsWith(prefix, StringComparison.Ordinal) || prop.Name.Length == prefix.Length)
            return null;
        var name = Camel(prop.Name.Substring(prefix.Length));
        var member = $"state.{CSharp.PascalCase(name)}";
        return StateProp(name, prop.Type) is { Type: EmScalarType { Scalar: EmScalar.Int or EmScalar.Decimal } }
            ? $"(run.Chance(90) ? {member} : {member} + (run.Chance(50) ? 1 : -1))"
            : null;
    }

    private string? Twin(EmField prop) =>
        StateProp(prop.Name, prop.Type) is null
            ? null
            : $"(run.Chance(92) ? state.{CSharp.PascalCase(prop.Name)} : {Stranger(prop)})";

    private string Stranger(EmField prop) =>
        prop.Type is EmScalarType { Scalar: EmScalar.Guid } ? "run.Stranger()" : Value(prop.Name, prop.Type, 0);

    private EmField? StateProp(string name, EmType? type) =>
        _model.State.Fields.FirstOrDefault(field => field.Name == name && CSharp.Type(field.Type) == CSharp.Type(type));

    // --- Rules 4 to 14: by type, and by name against what the state holds ---------------------

    private string Value(string name, EmType? type, int depth) => type switch
    {
        EmScalarType scalar => Scalar(name, scalar),
        EmEnumType named => $"run.Pick({Cases(named)})",
        EmOptionalType optional => $"(run.Chance(20) ? ({CSharp.Type(optional)})null : {Value(name, optional.Of, depth)})",
        EmListType list => $"run.Some(() => {Value(name, list.Of, depth)})",
        EmRecordType named when depth < MaxDepth && _model.Types.Record(named.Name) is { } record => Record(record, depth),
        _ => "default!",
    };

    private string Scalar(string name, EmScalarType scalar) => scalar.Scalar switch
    {
        EmScalar.Guid => Id(name),
        EmScalar.Int => Index(name) ?? $"run.Int({Whole(scalar.Range?.Min)}, {Whole(scalar.Range?.Max)})",
        EmScalar.Byte => $"run.Byte({Whole(scalar.Range?.Min)}, {Whole(scalar.Range?.Max)})",
        EmScalar.Decimal => $"run.Decimal({Money(scalar.Range?.Min)}, {Money(scalar.Range?.Max)}, {Held("Decimals", "decimal", _held.Where(reach => reach.Is(EmScalar.Decimal)))})",
        EmScalar.String => Text(name),
        EmScalar.Bool => "run.Chance(50)",
        EmScalar.DateTimeOffset => "run.Instant()",
        EmScalar.DateOnly => "run.Day()",
        _ => "default!",
    };

    /// <summary>Rule 4, else rule 5.</summary>
    private string Id(string name)
    {
        var known = _held.Where(reach => reach.Is(EmScalar.Guid) && reach.Record is not null && reach.Field == name).ToList();
        return known.Count == 0
            ? $"run.FixedId({Quote(name)})"
            : $"run.Id({Quote(name)}, {Held("Ids" + CSharp.PascalCase(name), "Guid", known)})";
    }

    /// <summary>Rule 6: null when the prop is no `xIndex` the state has a `currentXIndex` for.</summary>
    private string? Index(string name)
    {
        var current = "current" + CSharp.PascalCase(name);
        if (!name.EndsWith("Index", StringComparison.Ordinal)
            || !_model.State.Fields.Any(field => field.Name == current && field.Type is EmScalarType { Scalar: EmScalar.Int }))
            return null;
        var lists = _model.State.Fields.Where(field => field.Type is EmListType).Select(field => $"state.{CSharp.PascalCase(field.Name)}.Count");
        _helpers["Lengths"] = $"    internal static int[] Lengths({_target.StateType} state) => [{string.Join(", ", lists)}];";
        return $"run.Index(state.{CSharp.PascalCase(current)}, Lengths(state))";
    }

    /// <summary>Rule 10, else rule 11.</summary>
    private string Text(string name)
    {
        var taken = _held
            .Where(reach => reach.Is(EmScalar.String) && reach.Record is not null && Camel(reach.Record) + CSharp.PascalCase(reach.Field) == name)
            .ToList();
        return taken.Count == 0
            ? "run.Text([])"
            : $"run.Text({Held("Texts" + CSharp.PascalCase(name), "string", taken)})";
    }

    /// <summary>Rule 14. A nominal record is built by its members, a positional one by
    /// position: the kind the generated record has, by the one rule that decides it
    /// (<see cref="TypesEmitter.IsPositional"/>, ADR 030).</summary>
    private string Record(EmRecord record, int depth)
    {
        var values = record.Fields.Select(field => (field.Name, Value: Value(field.Name, field.Type, depth + 1))).ToList();
        return TypesEmitter.IsPositional(record.Fields)
            ? $"new {record.Name}({string.Join(", ", values.Select(v => v.Value))})"
            : $"new {record.Name} {{ {string.Join(", ", values.Select(v => $"{CSharp.PascalCase(v.Name)} = {v.Value}"))} }}";
    }

    private string Cases(EmEnumType named)
    {
        var cases = _model.Types.CasesOf(named).Select(@case => $"{named.Name}.{CSharp.PascalCase(@case)}");
        _helpers["All" + named.Name] = $"    internal static readonly {named.Name}[] All{named.Name} = [{string.Join(", ", cases)}];";
        return "All" + named.Name;
    }

    /// <summary>Every value the state holds at the given places, as one list.</summary>
    private string Held(string helper, string type, IEnumerable<Reach> places)
    {
        _helpers[helper] = $"    internal static List<{type}> {helper}({_target.StateType} state) => [{string.Join(", ", places.Select(place => ".. " + place.Values))}];";
        return helper + "(state)";
    }

    private static string Whole(decimal? bound) =>
        bound is { } value ? ((long)value).ToString(CultureInfo.InvariantCulture) : "null";

    private static string Money(decimal? bound) =>
        bound is { } value ? value.ToString(CultureInfo.InvariantCulture) + "m" : "null";

    private static string Camel(string name) =>
        name.Length == 0 ? name : char.ToLowerInvariant(name[0]) + name.Substring(1);

    private static string Quote(string text) => "\"" + text.Replace("\\", "\\\\").Replace("\"", "\\\"") + "\"";
}
