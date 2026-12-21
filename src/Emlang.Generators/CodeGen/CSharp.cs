using System;

namespace Emlang.CodeGen;

/// <summary>
/// What the document's names and types become in THIS application's C#. The document is read
/// by the Emlang library and a type there is data (<see cref="EmType"/>); these rules are the
/// application's own convention (ADR 025), and the only place a type is spelled as C#.
/// </summary>
public static class CSharp
{
    /// <summary>Rule (names): a prop, a field or an enum case written camelCase is the member
    /// PascalCase.</summary>
    public static string PascalCase(string name) =>
        name.Length == 0 ? name : char.ToUpperInvariant(name[0]) + name.Substring(1);

    /// <summary>Rule (types): a scalar is the C# type of the same meaning and a range changes
    /// nothing; an enum or a record is its name; `T?` is `T?`; `T[]` is IReadOnlyList
    /// (constitution: collections); `map&lt;K, T&gt;` is IReadOnlyDictionary. An annotation that
    /// is not in the grammar has no type: the linter has said so, and `object` keeps the
    /// emitted text well-formed.</summary>
    public static string Type(EmType? type) => type switch
    {
        EmScalarType scalar => Scalar(scalar.Scalar),
        EmEnumType named => named.Name,
        EmRecordType named => named.Name,
        EmUnknownType named => named.Name,
        EmOptionalType optional => Type(optional.Of) + "?",
        EmListType list => $"IReadOnlyList<{Type(list.Of)}>",
        EmMapType map => $"IReadOnlyDictionary<{Type(map.Key)}, {Type(map.Value)}>",
        _ => "object",
    };

    private static string Scalar(EmScalar scalar) => scalar switch
    {
        EmScalar.Bool => "bool",
        EmScalar.Int => "int",
        EmScalar.Byte => "byte",
        EmScalar.Decimal => "decimal",
        EmScalar.String => "string",
        EmScalar.Guid => "Guid",
        EmScalar.DateTimeOffset => "DateTimeOffset",
        EmScalar.DateOnly => "DateOnly",
        _ => throw new ArgumentOutOfRangeException(nameof(scalar), scalar, "not a scalar of the type grammar"),
    };
}
