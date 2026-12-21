using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using Emlang.Predicates;
using Microsoft.CodeAnalysis.CSharp;

namespace Emlang.CodeGen;

/// <summary>
/// A predicate of the dialect (`holds:` of an invariant) as a C# expression over the typed
/// state (ADR 028). One walk over the CHECKED tree the library hands over: every term is
/// typed and every name resolved, so the walk decides nothing, it only spells.
///
///   all x in xs [where w], p         xs[.Where(x => w)].All(x => p)
///   any x in xs [where w], p         xs[.Where(x => w)].Any(x => p)
///   x at i                           xs.Select((x, i) => (x, i)) ... xi.x, xi.i
///   (k, v) in m                      m.All(kv => p)                  kv.Key, kv.Value
///   all v in o, p  (an optional)     o is not { } v || p
///   any v in o, p                    o is { } v &amp;&amp; p
///   a implies b                      !a || b
///   a in xs, k in m, not in          xs.Contains(a), m.ContainsKey(k), !...
///   is set, is none, is empty        is not null, is null, .Count == 0
///   count(xs), count(x in xs where w)  xs.Count, xs.Count(x => w)
///   f(a), p                          s.F(a), s.P       a derived prop is a member of the state
///   an enum case                     Enum.Case
///
/// And beside it, when a state EXERCISES the predicate: when it is true there for a reason,
/// not for want of anything to speak about. DESIGN rules that an invariant no state of a run
/// exercised fails the run like a broken one. Followed inward:
///   all x in xs [where w], p         some x of xs (after w) exercises p
///   a implies b                      a holds and b is exercised
///   a and b                          both are
///   anything else                    whenever it is checked
/// So `(a implies b) and (not a implies c)` is exercised by no state: such a predicate is
/// written as two members of a `holds:` list, each with its own count.
///
/// Every name the expression introduces is its own in the whole expression: a pattern
/// variable lives in the lambda it stands in, and C# refuses a second one of that name there
/// and in every lambda inside. A binder that is taken gets a number (`q`, `q2`).
/// </summary>
public sealed class PredicateEmitter
{
    /// <summary>The parameter the emitted expression reads the state from.</summary>
    public const string Root = "s";

    // How tightly an emitted expression binds, as C# reads it: a looser one inside a tighter
    // place is written in parentheses.
    private const int Loosest = 0, Or = 1, And = 2, Relation = 3, Primary = 4;

    private readonly Dictionary<string, string> _bound = [];
    private readonly HashSet<string> _taken = [Root];

    private PredicateEmitter()
    {
    }

    /// <summary>The predicate as a C# bool over the state `s`.</summary>
    public static string Holds(Predicate predicate) => new PredicateEmitter().Write(predicate, Loosest);

    /// <summary>When a state exercises the predicate, as a C# bool over the state `s`;
    /// `true` for a predicate that is exercised whenever it is checked.</summary>
    public static string Exercised(Predicate predicate) => new PredicateEmitter().Exercise(predicate) ?? "true";

    // --- holds ---------------------------------------------------------------------------------

    private string Write(Predicate predicate, int level)
    {
        var (text, own) = predicate switch
        {
            ImpliesPredicate p => ($"!{Write(p.Premise, Primary)} || {Write(p.Conclusion, Or)}", Or),
            OrPredicate p => ($"{Write(p.Left, Or)} || {Write(p.Right, Or)}", Or),
            AndPredicate p => ($"{Write(p.Left, And)} && {Write(p.Right, And)}", And),
            NotPredicate p => ($"!{Write(p.Operand, Primary)}", Relation),
            QuantifiedPredicate { Over: CollectionKind.Optional } p => Entered(p),
            QuantifiedPredicate p => Quantified(p),
            ComparePredicate p => ($"{Write(p.Left)} {PredicateText.Of(p.Operator)} {Write(p.Right)}", Relation),
            MemberPredicate p => p.Negated ? ("!" + Member(p), Relation) : (Member(p), Primary),
            IsPredicate { Is: Presence.Set } p => ($"{Write(p.Subject)} is not null", Relation),
            IsPredicate { Is: Presence.None } p => ($"{Write(p.Subject)} is null", Relation),
            IsPredicate p => ($"{Write(p.Subject)}.Count == 0", Relation),
            TermPredicate p => (Write(p.Term), Primary),
            _ => throw new NotSupportedException($"a predicate of kind {predicate.GetType().Name} has no C#"),
        };
        return own < level ? $"({text})" : text;
    }

    /// <summary>A quantifier over a list or over the entries of a map.</summary>
    private (string Text, int Level) Quantified(QuantifiedPredicate p)
    {
        var (source, parameter) = Range(p);
        var body = Write(p.Body, Loosest);
        return ($"{source}.{(p.Quantifier == Quantifier.All ? "All" : "Any")}({parameter} => {body})", Primary);
    }

    /// <summary>What a quantifier ranges over, after its `where`, and the lambda parameter
    /// that stands for one element of it. The binder's names are bound from here on.</summary>
    private (string Source, string Parameter) Range(QuantifiedPredicate p)
    {
        var source = Write(p.In);
        string parameter;
        switch (p.Binder)
        {
            case EntryBinder entry:
                parameter = Fresh("kv");
                Bind(entry.Key, parameter + ".Key");
                Bind(entry.Value, parameter + ".Value");
                break;
            case ElementBinder { Index: { } index } element:
                var (item, position) = (Fresh(element.Name), Fresh(index));
                parameter = Fresh(element.Name + index);
                source += $".Select(({item}, {position}) => ({item}, {position}))";
                Bind(element.Name, $"{parameter}.{item}");
                Bind(index, $"{parameter}.{position}");
                break;
            case ElementBinder element:
                parameter = Fresh(element.Name);
                Bind(element.Name, parameter);
                break;
            default:
                throw new NotSupportedException($"a binder of kind {p.Binder.GetType().Name} has no C#");
        }
        if (p.Where is not null)
            source += $".Where({parameter} => {Write(p.Where, Loosest)})";
        return (source, parameter);
    }

    /// <summary>A quantifier over an optional, which is a list of none or one: a pattern
    /// enters it. `all` is true of none, `any` is false of none.</summary>
    private (string Text, int Level) Entered(QuantifiedPredicate p)
    {
        var (subject, name) = Pattern(p);
        if (p.Quantifier == Quantifier.All)
        {
            var unless = p.Where is null ? "" : $" || !{Write(p.Where, Primary)}";
            return ($"{subject} is not {{ }} {name}{unless} || {Write(p.Body, Or)}", Or);
        }
        var when = p.Where is null ? "" : $" && {Write(p.Where, And)}";
        return ($"{subject} is {{ }} {name}{when} && {Write(p.Body, And)}", And);
    }

    private (string Subject, string Name) Pattern(QuantifiedPredicate p)
    {
        if (p.Binder is not ElementBinder { Index: null } element)
            throw new NotSupportedException("an optional is entered with one name: `all v in o, ...`");
        var subject = Write(p.In);
        var name = Fresh(element.Name);
        Bind(element.Name, name);
        return (subject, name);
    }

    private string Member(MemberPredicate p) => p.Over switch
    {
        CollectionKind.List => $"{Write(p.In)}.Contains({Write(p.Item)})",
        CollectionKind.Map => $"{Write(p.In)}.ContainsKey({Write(p.Item)})",
        _ => throw new NotSupportedException("`in` asks a list for an element or a map for a key"),
    };

    private string Write(Term term) => term switch
    {
        LiteralTerm { Value: EmNumberLiteral number } => number.Value.ToString(CultureInfo.InvariantCulture) + (number.IsInteger ? "" : "m"),
        LiteralTerm { Value: EmBoolLiteral truth } => truth.Value ? "true" : "false",
        LiteralTerm { Value: EmStringLiteral text } => SymbolDisplay.FormatLiteral(text.Value, quote: true),
        EnumCaseTerm enumCase => $"{enumCase.Enum}.{CSharp.PascalCase(enumCase.Case)}",
        NameTerm { Kind: NameKind.Variable } name => _bound.TryGetValue(name.Name, out var bound) ? bound : Identifier(name.Name),
        NameTerm { Kind: NameKind.Prop or NameKind.Derived } name => $"{Root}.{CSharp.PascalCase(name.Name)}",
        CallTerm { On: null } call => $"{Root}.{CSharp.PascalCase(call.Name)}({string.Join(", ", call.Arguments.Select(Write))})",
        FieldTerm field => $"{Write(field.Of)}.{CSharp.PascalCase(field.Field)}",
        CountTerm count => $"{Write(count.Of)}.Count",
        CountWhereTerm count => CountWhere(count),
        GroupTerm group => $"({Write(group.Predicate, Loosest)})",
        _ => throw new NotSupportedException($"`{term}` has no C# in an invariant: it reads the state and nothing else"),
    };

    private string CountWhere(CountWhereTerm count)
    {
        var source = Write(count.In);
        var name = Fresh(count.Variable);
        Bind(count.Variable, name);
        return $"{source}.Count({name} => {Write(count.Where, Loosest)})";
    }

    // --- exercised -----------------------------------------------------------------------------

    /// <summary>Null: exercised whenever it is checked.</summary>
    private string? Exercise(Predicate predicate) => predicate switch
    {
        QuantifiedPredicate { Quantifier: Quantifier.All, Over: CollectionKind.Optional } p => ExerciseEntered(p),
        QuantifiedPredicate { Quantifier: Quantifier.All } p => ExerciseAll(p),
        ImpliesPredicate p => Both(Write(p.Premise, And), Exercise(p.Conclusion)),
        AndPredicate p => Both(Exercise(p.Left), Exercise(p.Right)),
        _ => null,
    };

    private string ExerciseAll(QuantifiedPredicate p)
    {
        var (source, parameter) = Range(p);
        return Exercise(p.Body) is { } body ? $"{source}.Any({parameter} => {body})" : $"{source}.Any()";
    }

    private string ExerciseEntered(QuantifiedPredicate p)
    {
        var (subject, name) = Pattern(p);
        var entered = $"{subject} is {{ }} {name}";
        if (p.Where is not null)
            entered += $" && {Write(p.Where, And)}";
        return Both(entered, Exercise(p.Body))!;
    }

    /// <summary>The conjunction of two conditions of which either may be "always". Neither
    /// needs parentheses: a condition is a call (`xs.Any(...)`), a pattern that enters an
    /// optional (a conjunction already), or a premise written to stand under `&amp;&amp;`.</summary>
    private static string? Both(string? left, string? right) =>
        left is null ? right : right is null ? left : $"{left} && {right}";

    // --- names ---------------------------------------------------------------------------------

    private void Bind(string? name, string expression)
    {
        if (name is not null)
            _bound[name] = expression;
    }

    /// <summary>A C# name nothing in the expression has yet: the wanted one, or it numbered.</summary>
    private string Fresh(string wanted)
    {
        var name = Identifier(wanted);
        for (var number = 2; !_taken.Add(name); number++)
            name = Identifier(wanted) + number.ToString(CultureInfo.InvariantCulture);
        return name;
    }

    private static string Identifier(string name) =>
        SyntaxFacts.GetKeywordKind(name) != SyntaxKind.None || SyntaxFacts.GetContextualKeywordKind(name) != SyntaxKind.None
            ? "@" + name
            : name;
}
