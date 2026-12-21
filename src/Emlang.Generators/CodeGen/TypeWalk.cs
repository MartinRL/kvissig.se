using System.Collections.Generic;
using System.Linq;

namespace Emlang.CodeGen;

/// <summary>
/// A scalar or an enum reachable from a typed root (the state, an event), with the C#
/// expression that yields every value of it: through a record's fields, an optional, the
/// items of a list and the values of a map. Path is the way there as the document writes it
/// (`lots.bids`); Field and Record name the field the value sits in (Record is null for a
/// prop of the root itself).
/// </summary>
internal sealed record Reach(string Path, string Values, EmType Leaf, string Field, string? Record)
{
    public EmRange? Range => (Leaf as EmScalarType)?.Range;

    public bool Is(EmScalar scalar) => Leaf is EmScalarType held && held.Scalar == scalar;
}

/// <summary>
/// Walks the types of the document to every leaf of a root. The history test reads three
/// things off the walk: the ranges that are laws on an event and on the state, the values the
/// state holds under a name (an id, a name, an amount to bid around), and nothing else.
/// </summary>
internal static class TypeWalk
{
    /// <summary>A record that holds itself would never end: the document's records do not,
    /// and the walk stops here if one ever does.</summary>
    private const int MaxDepth = 6;

    public static IEnumerable<Reach> Leaves(EmTypes types, IEnumerable<EmField> fields, string root) =>
        fields.Where(field => field.Type is not null).SelectMany(field => Walk(
            types,
            new Reach(field.Name, $"HistoryRun.One({root}.{CSharp.PascalCase(field.Name)})", field.Type!, field.Name, null),
            0));

    public static bool IsValueType(EmType? type) =>
        type is EmEnumType || type is EmScalarType scalar && scalar.Scalar != EmScalar.String;

    private static IEnumerable<Reach> Walk(EmTypes types, Reach at, int depth) => at.Leaf switch
    {
        EmScalarType or EmEnumType => [at],
        EmOptionalType optional => Walk(types, Step(at, Present(optional.Of), optional.Of), depth),
        EmListType list => Walk(types, Step(at, ".SelectMany(v => v)", list.Of), depth),
        EmMapType map => Walk(types, Step(at, ".SelectMany(v => v.Values)", map.Value), depth),
        EmRecordType named when depth < MaxDepth && types.Record(named.Name) is { } record =>
            record.Fields.Where(field => field.Type is not null).SelectMany(field => Walk(
                types,
                new Reach(
                    $"{at.Path}.{field.Name}",
                    $"{at.Values}.Select(v => v.{CSharp.PascalCase(field.Name)})",
                    field.Type!,
                    field.Name,
                    record.Name),
                depth + 1)),
        _ => [],
    };

    private static Reach Step(Reach at, string through, EmType to) => at with { Values = at.Values + through, Leaf = to };

    private static string Present(EmType of) => IsValueType(of)
        ? ".Where(v => v.HasValue).Select(v => v!.Value)"
        : ".Where(v => v is not null).Select(v => v!)";
}
