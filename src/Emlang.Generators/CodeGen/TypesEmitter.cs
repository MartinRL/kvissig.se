using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;

namespace Emlang.CodeGen;

/// <summary>
/// Emits the declarations the spec makes: the enums and records of `types:` (Types.g.cs), the
/// state record of the `s:` element (State.g.cs) and one record per view that has props
/// (Views.g.cs). ADR 030. A declaration is written once, in the spec; the C# is a build
/// artifact, so the two cannot differ. What a declaration cannot say (a derived member, a
/// factory, a parser) is hand-written in the other part of the partial.
///
/// The rules, each one a convention of this application and none of the document:
///   enum      the cases PascalCased, in the order written; the enum that types the state's
///             `phase` gets the sentinel of `absent` first (<see cref="EmitTarget.AbsentPhase"/>).
///   record    POSITIONAL when every default it has is a C# constant and the defaulted fields
///             come last: the fields are the parameters, in the order written. Otherwise
///             NOMINAL: init-only properties, `required` where the field has no default.
///             (C# decides the second half: `[]` and `{}` cannot be the default of a parameter,
///             and a parameter with a default cannot stand before one without.)
///   state     nominal, and nothing is required: a prop starts at its written default, or at
///             the zero of its type (the empty string, 0, false, none, `[]`, `{}`), and
///             `phase` at the sentinel. `Initial` is the empty state.
///   derived   a derived prop of the state element is DECLARED beside the props, as a partial
///             member: `totalScore: Guid playerId -> int` is `public partial int
///             TotalScore(Guid playerId);`, and one without parameters a partial property.
///             Its body is hand-written in the other part, and a missing one does not compile.
///   view      `v: Lot card` is the record LotCardView: the name of its projection method
///             (<see cref="TestsEmitter.ProjectionMethod"/>) plus View. A view without props
///             holds nothing and gets no record.
/// Every record is `partial`.
/// </summary>
public static class TypesEmitter
{
    public const string TypesFile = "Types.g.cs";
    public const string StateFile = "State.g.cs";
    public const string ViewsFile = "Views.g.cs";

    /// <summary>The enums and the records of `types:`, enums first, each in document order.</summary>
    public static string EmitTypes(EmitTarget target, EmSpec spec)
    {
        var phaseEnum = PhaseEnum(spec);
        return File(target, spec.Types.Enums
            .Select(declared => Enum(declared, declared.Name == phaseEnum ? target.AbsentPhase : null))
            .Concat(spec.Types.Records.Select(declared => Record(declared.Name, declared.Fields))));
    }

    /// <summary>The state record, or nothing for a spec without a state element.</summary>
    public static string? EmitState(EmitTarget target, EmSpec spec) =>
        spec.Elements.FirstOrDefault(e => e.Kind == 's') is { } state
            ? File(target, [State(target, state, PhaseEnum(spec), spec.Model(state.Name)?.Derived ?? [])])
            : null;

    /// <summary>One record per view that has props, or nothing when no view has any.</summary>
    public static string? EmitViews(EmitTarget target, EmSpec spec)
    {
        var views = spec.Elements.Where(e => e.Kind == 'v' && e.Fields.Count > 0).ToList();
        return views.Count == 0 ? null : File(target, views.Select(view => Record(ViewRecord(view.Name), view.Fields)));
    }

    /// <summary>Rule (names): the record of a view is its projection method plus View.</summary>
    public static string ViewRecord(string view) => TestsEmitter.ProjectionMethod(view) + "View";

    /// <summary>Rule (record kind): positional when C# can write every default as the default
    /// of a parameter, in the order the fields are written.</summary>
    public static bool IsPositional(IReadOnlyList<EmField> fields) =>
        fields.All(f => f.Default is not (EmEmptyListLiteral or EmEmptyMapLiteral))
        && !fields.SkipWhile(f => f.Default is null).Any(f => f.Default is null);

    /// <summary>One record declaration: a record of `types:`, or a view.</summary>
    public static string Record(string name, IReadOnlyList<EmField> fields)
    {
        var sb = new StringBuilder();
        if (IsPositional(fields))
        {
            sb.AppendLine($"public partial record {name}({string.Join(", ", fields.Select(Parameter))});");
            return sb.ToString();
        }
        sb.AppendLine($"public partial record {name}");
        sb.AppendLine("{");
        foreach (var field in fields)
            sb.AppendLine($"    {Property(field, field.Default is null, field.Default is { } written ? Literal(written, field.Type) : null)}");
        sb.AppendLine("}");
        return sb.ToString();
    }

    /// <summary>The enum that types the `phase` prop of the decision model, if it has one.</summary>
    private static string? PhaseEnum(EmSpec spec) =>
        spec.Models.Select(model => model.PhaseEnum).FirstOrDefault(named => named is not null);

    /// <summary>The header, then the declarations, an empty line before each.</summary>
    private static string File(EmitTarget target, IEnumerable<string> declarations)
    {
        var sb = new StringBuilder();
        sb.AppendLine($"// <auto-generated/> Generated by Emlang.Generators from {target.SpecFile}. Do not edit.");
        sb.AppendLine("#nullable enable");
        sb.AppendLine("using System;");
        sb.AppendLine("using System.Collections.Generic;");
        sb.AppendLine();
        sb.AppendLine($"namespace {target.Namespace};");
        foreach (var declaration in declarations)
        {
            sb.AppendLine();
            sb.Append(declaration);
        }
        return sb.ToString();
    }

    private static string Enum(EmEnum declared, string? sentinel)
    {
        var sb = new StringBuilder();
        sb.AppendLine($"public enum {declared.Name}");
        sb.AppendLine("{");
        if (sentinel is not null)
            sb.AppendLine($"    {sentinel},");
        foreach (var named in declared.Cases)
            sb.AppendLine($"    {CSharp.PascalCase(named)},");
        sb.AppendLine("}");
        return sb.ToString();
    }

    /// <summary>Rule (derived): the declaration of a derived prop, a partial member whose
    /// body is hand-written. A method when it takes arguments, named as the document names
    /// them; a get-only property when it takes none (a predicate reads it as one). Null when
    /// the document gives nothing to declare: a signature that is not in the grammar (the
    /// linter's finding) or parameters without names (EM0004, <see cref="SpecReading"/>).</summary>
    public static string? Derived(EmDerived derived) => derived.Signature switch
    {
        { Parameters.Count: 0 } property =>
            $"public partial {CSharp.Type(property.Result)} {CSharp.PascalCase(derived.Name)} {{ get; }}",
        { Names: { } names } method =>
            $"public partial {CSharp.Type(method.Result)} {CSharp.PascalCase(derived.Name)}({string.Join(", ", method.Parameters.Select((type, i) => $"{CSharp.Type(type)} {names[i]}"))});",
        _ => null,
    };

    private static string State(EmitTarget target, EmElement state, string? phaseEnum, IReadOnlyList<EmDerived> derived)
    {
        var sb = new StringBuilder();
        sb.AppendLine($"public partial record {target.StateType}");
        sb.AppendLine("{");
        foreach (var prop in state.Fields)
            sb.AppendLine($"    {Property(prop, required: false, Start(target, prop, phaseEnum))}");
        sb.AppendLine();
        sb.AppendLine("    /// <summary>The empty state: the model in the `absent` position.</summary>");
        sb.AppendLine($"    public static {target.StateType} Initial => new();");
        var declared = derived.Select(Derived).OfType<string>().ToList();
        if (declared.Count > 0)
        {
            sb.AppendLine();
            sb.AppendLine("    // The derived props of the spec (`derived:`): functions of the state a predicate may read.");
            sb.AppendLine("    // Declared here, each with its body hand-written in the other part of this record: a");
            sb.AppendLine("    // derived prop without one does not compile.");
            foreach (var member in declared)
                sb.AppendLine($"    {member}");
        }
        sb.AppendLine("}");
        return sb.ToString();
    }

    private static string Parameter(EmField field) =>
        $"{CSharp.Type(field.Type)} {CSharp.PascalCase(field.Name)}"
        + (field.Default is { } written ? $" = {Literal(written, field.Type)}" : string.Empty);

    private static string Property(EmField field, bool required, string? start) =>
        $"public {(required ? "required " : string.Empty)}{CSharp.Type(field.Type)} {CSharp.PascalCase(field.Name)} {{ get; init; }}"
        + (start is null ? string.Empty : $" = {start};");

    /// <summary>What a state prop holds in the empty state: the sentinel for the phase, the
    /// written default, or the zero of the type where C# would not give it by itself (a
    /// string, a list and a map would start as null).</summary>
    private static string? Start(EmitTarget target, EmField prop, string? phaseEnum) => prop switch
    {
        { Type: EmEnumType named } when named.Name == phaseEnum => $"{named.Name}.{target.AbsentPhase}",
        { Default: { } written } => Literal(written, prop.Type),
        { Type: EmScalarType { Scalar: EmScalar.String } } => TestsEmitter.Quote(string.Empty),
        { Type: EmListType } => "[]",
        { Type: EmMapType map } => EmptyMap(map),
        _ => null,
    };

    /// <summary>A literal of the document as C# writes it, for the type it stands on.</summary>
    private static string Literal(EmLiteral literal, EmType? type) => literal switch
    {
        EmNoneLiteral => "null",
        EmBoolLiteral truth => truth.Value ? "true" : "false",
        EmNumberLiteral number => number.Value.ToString(CultureInfo.InvariantCulture) + (Held(type) is EmScalarType { Scalar: EmScalar.Decimal } ? "m" : string.Empty),
        EmStringLiteral text => TestsEmitter.Quote(text.Value),
        EmEnumLiteral named => $"{CSharp.Type(Held(type))}.{CSharp.PascalCase(named.Case)}",
        EmEmptyListLiteral => "[]",
        EmEmptyMapLiteral when type is EmMapType map => EmptyMap(map),
        _ => "default!",
    };

    private static EmType? Held(EmType? type) => type is EmOptionalType optional ? optional.Of : type;

    private static string EmptyMap(EmMapType map) => $"new Dictionary<{CSharp.Type(map.Key)}, {CSharp.Type(map.Value)}>()";
}
