using AwesomeAssertions;
using Emlang.CodeGen;
using Emlang.Linting;
using Emlang.Predicates;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// A `holds:` of an invariant as C# (ADR 028): the emitted text pinned for every construct of
/// the predicate language, and beside it the text that says when a state exercises the
/// predicate. Each predicate is written into one small document and read back through the
/// library, so what the emitter is handed is the CHECKED tree, as in a build. That the texts
/// are C# is held twice: every one of them is compiled here against a hand-written state of
/// that document, and the three games compile and run their own.
/// </summary>
public class PredicateEmitterTests
{
    /// <summary>A model with one of everything a predicate can read: scalars, an enum, two
    /// optionals, a list of records (which hold a list, an optional and an enum), a map, and
    /// two derived props (one with a parameter).</summary>
    private const string Doc = """
        types:
          DocPhase: draft | sent
          Colour: red | green
          Line:
            id: Guid
            text: string
            amount: decimal
            paid: bool
            tags: string[]
            owner: Guid?
            colour: Colour
        slices:
          Send:
            steps:
              - a: Clerk /Form
              - c: SendDoc
                props: { docId: Guid }
                during: [absent, draft]
                otherwise: AlreadySent
              - e: Doc / DocSent
                props: { docId: Guid }
                enters: [draft, sent]
            tests:
              a doc is sent:
                given:
                  - s: Doc
                when:
                  - c: SendDoc
                then:
                  - e: Doc / DocSent
          Decision Model:
            steps:
              - s: Doc
                absent: DocNotFound
                props:
                  docId: Guid
                  phase: DocPhase
                  version: int
                  note: string
                  colour: Colour
                  limit: decimal?
                  approvedBy: Guid?
                  lines: Line[]
                  totals: map<Guid, int>
                derived:
                  total: int
                  score: Guid -> int
                invariants:
                  it:
                    holds: PREDICATE
        """;

    /// <summary>The state of <see cref="Doc"/> as this application would write it by hand: what
    /// the emitted expressions are compiled against.</summary>
    private const string State = """
        #nullable enable
        using System;
        using System.Collections.Generic;
        using System.Linq;

        public enum Colour { Red, Green }

        public record Line(Guid Id, string Text, decimal Amount, bool Paid, IReadOnlyList<string> Tags, Guid? Owner, Colour Colour);

        public record DocState(
            Guid DocId, int Version, string Note, Colour Colour, decimal? Limit, Guid? ApprovedBy,
            IReadOnlyList<Line> Lines, IReadOnlyDictionary<Guid, int> Totals)
        {
            public int Total => 0;

            public int Score(Guid id) => 0;
        }
        """;

    /// <summary>The predicate as written, as C#, and when a state exercises it.</summary>
    public static readonly TheoryData<string, string, string> Predicates = new()
    {
        // a comparison, and a chain (a conjunction of its comparisons)
        { "version >= 0", "s.Version >= 0", "true" },
        { "0 <= version < count(lines)", "0 <= s.Version && s.Version < s.Lines.Count", "true" },
        { "count(totals) == count(lines)", "s.Totals.Count == s.Lines.Count", "true" },

        // a quantifier over a list: `all` is exercised by an element, `any` whenever it is checked
        { "all l in lines, l.paid", "s.Lines.All(l => l.Paid)", "s.Lines.Any()" },
        { "any l in lines, l.paid", "s.Lines.Any(l => l.Paid)", "true" },
        { "all l in lines where l.paid, l.amount > 0",
            "s.Lines.Where(l => l.Paid).All(l => l.Amount > 0)",
            "s.Lines.Where(l => l.Paid).Any()" },

        // `at` binds the position
        { "all l at i in lines where i < version, l.paid",
            "s.Lines.Select((l, i) => (l, i)).Where(li => li.i < s.Version).All(li => li.l.Paid)",
            "s.Lines.Select((l, i) => (l, i)).Where(li => li.i < s.Version).Any()" },

        // the entries of a map: the key and the value, `_` ignores one
        { "all (k, v) in totals, v >= 0", "s.Totals.All(kv => kv.Value >= 0)", "s.Totals.Any()" },
        { "all (k, _) in totals, any l in lines, l.id == k",
            "s.Totals.All(kv => s.Lines.Any(l => l.Id == kv.Key))",
            "s.Totals.Any()" },
        { "any (k, v) in totals where v > 0, k == docId",
            "s.Totals.Where(kv => kv.Value > 0).Any(kv => kv.Key == s.DocId)",
            "true" },
        { "all (k, v) in totals, all (j, w) in totals, k == j implies v == w",
            "s.Totals.All(kv => s.Totals.All(kv2 => !(kv.Key == kv2.Key) || kv.Value == kv2.Value))",
            "s.Totals.Any(kv => s.Totals.Any(kv2 => kv.Key == kv2.Key))" },

        // an optional is a list of none or one: a pattern enters it
        { "all a in approvedBy, a == docId", "s.ApprovedBy is not { } a || a == s.DocId", "s.ApprovedBy is { } a" },
        { "any a in approvedBy, a == docId", "s.ApprovedBy is { } a && a == s.DocId", "true" },
        { "all x in limit where x > 0, x < 100", "s.Limit is not { } x || !(x > 0) || x < 100", "s.Limit is { } x && x > 0" },
        { "any x in limit where x > 0, x < 100", "s.Limit is { } x && x > 0 && x < 100", "true" },
        { "(all a in approvedBy, a == docId) and version > 0",
            "(s.ApprovedBy is not { } a || a == s.DocId) && s.Version > 0",
            "s.ApprovedBy is { } a" },
        { "all l in lines, all o in l.owner, o in totals",
            "s.Lines.All(l => l.Owner is not { } o || s.Totals.ContainsKey(o))",
            "s.Lines.Any(l => l.Owner is { } o)" },

        // implies, or, and, not
        { "version > 0 implies approvedBy is set", "!(s.Version > 0) || s.ApprovedBy is not null", "s.Version > 0" },
        { "(all l in lines, l.paid) implies version > 0", "!s.Lines.All(l => l.Paid) || s.Version > 0", "s.Lines.All(l => l.Paid)" },
        { "version > 0 implies (all l in lines, l.paid)", "!(s.Version > 0) || s.Lines.All(l => l.Paid)", "s.Version > 0 && s.Lines.Any()" },
        { "not (version == 0) and (note == \"x\" or colour == red)",
            "!(s.Version == 0) && (s.Note == \"x\" || s.Colour == Colour.Red)",
            "true" },
        { "all l in lines, (l.paid or l.amount > 0) implies l.owner is set",
            "s.Lines.All(l => !(l.Paid || l.Amount > 0) || l.Owner is not null)",
            "s.Lines.Any(l => (l.Paid || l.Amount > 0))" },

        // membership: an element of a list, a key of a map
        { "all l in lines, l.id in totals and l.text not in l.tags",
            "s.Lines.All(l => s.Totals.ContainsKey(l.Id) && !l.Tags.Contains(l.Text))",
            "s.Lines.Any()" },

        // is set, is none, is empty
        { "approvedBy is none and lines is empty and totals is empty",
            "s.ApprovedBy is null && s.Lines.Count == 0 && s.Totals.Count == 0",
            "true" },

        // count ... where
        { "all l in lines, count(m in lines where m.id == l.id) == 1",
            "s.Lines.All(l => s.Lines.Count(m => m.Id == l.Id) == 1)",
            "s.Lines.Any()" },

        // a derived prop is a member of the state: a property, or a method with its arguments
        { "total >= 0 and all l in lines, score(l.id) <= total",
            "s.Total >= 0 && s.Lines.All(l => s.Score(l.Id) <= s.Total)",
            "s.Lines.Any()" },

        // literals: a decimal, a negative number, a string, a bool; an enum case by its enum
        { "all x in limit, x >= 0.5 and x != -10", "s.Limit is not { } x || x >= 0.5m && x != -10", "s.Limit is { } x" },
        { "all l in lines, all t in l.tags, t != \"\"", "s.Lines.All(l => l.Tags.All(t => t != \"\"))", "s.Lines.Any(l => l.Tags.Any())" },
        { "(version == 0) == true", "(s.Version == 0) == true", "true" },
        { "all l in lines where l.colour == colour, l.colour != green",
            "s.Lines.Where(l => l.Colour == s.Colour).All(l => l.Colour != Colour.Green)",
            "s.Lines.Where(l => l.Colour == s.Colour).Any()" },

        // names: one that is taken gets a number, a C# keyword its @, and `s` is the state
        { "(all l in lines, l.paid) or (all l in lines, l.amount > 0)",
            "s.Lines.All(l => l.Paid) || s.Lines.All(l2 => l2.Amount > 0)",
            "true" },
        { "all event in lines, event.paid", "s.Lines.All(@event => @event.Paid)", "s.Lines.Any()" },
        { "all s in lines, s.paid", "s.Lines.All(s2 => s2.Paid)", "s.Lines.Any()" },

        // exercised, followed inward: both sides of an `and`, the premise of an `implies`
        { "(all l in lines, l.paid) and (version > 0 implies note == \"x\")",
            "s.Lines.All(l => l.Paid) && (!(s.Version > 0) || s.Note == \"x\")",
            "s.Lines.Any() && s.Version > 0" },
    };

    private static string Document(string predicate) => Doc.Replace("PREDICATE", predicate);

    private static Predicate Checked(string predicate, params string[] reported)
    {
        var text = Document(predicate);
        Linter.Lint(EmAst.Parse(text)).Where(issue => issue.Rule.StartsWith("em-invariant")).Select(issue => issue.Rule)
            .Should().Equal(reported, "`{0}` is a predicate of the dialect, and types on the document", predicate);
        var holds = EmParser.Parse(text).Model("Doc")!.Invariants.Single().Holds.Single();
        holds.Predicate.Should().NotBeNull("`{0}` parses", predicate);
        return holds.Predicate!;
    }

    [Theory]
    [MemberData(nameof(Predicates))]
    public void A_predicate_is_this_C_sharp_and_a_state_exercises_it_when(string predicate, string holds, string exercised)
    {
        var tree = Checked(predicate);

        PredicateEmitter.Holds(tree).Should().Be(holds);
        PredicateEmitter.Exercised(tree).Should().Be(exercised);
    }

    /// <summary>`(a implies b) and (not a implies c)` holds of every state and is exercised by
    /// none: the two halves want opposite states. The predicate is written as two members of a
    /// `holds:` list, each with its own count. The linter says so before anything runs
    /// (`em-invariant-never-exercised`, a warning, Emlang 0.9.4: the one finding this document
    /// has), and the emitted text says the same in C#: a condition no state meets. A run that
    /// got that far would still fail as "never exercised" (C5).</summary>
    [Fact]
    public void A_conjunction_of_two_opposite_implications_is_exercised_by_no_state()
    {
        var tree = Checked("(version > 0 implies note == \"x\") and (not (version > 0) implies note == \"y\")", "em-invariant-never-exercised");

        PredicateEmitter.Holds(tree).Should().Be("(!(s.Version > 0) || s.Note == \"x\") && (!(!(s.Version > 0)) || s.Note == \"y\")");
        PredicateEmitter.Exercised(tree).Should().Be("s.Version > 0 && !(s.Version > 0)");
    }

    /// <summary>Every text pinned above is C#: compiled together, as the bodies of methods over
    /// the hand-written state. A pattern variable declared twice, a lambda parameter that hides
    /// one, a wrong precedence around `is`: each would be an error here.</summary>
    [Fact]
    public void Every_emitted_expression_compiles_against_the_state()
    {
        var methods = Predicates.Select((row, index) =>
        {
            var tree = Checked((string)row.Data.Item1);
            return $"    public static bool Holds{index}(DocState s) => {PredicateEmitter.Holds(tree)};\n"
                + $"    public static bool Exercised{index}(DocState s) => {PredicateEmitter.Exercised(tree)};\n";
        });
        var source = State + "\npublic static class Emitted\n{\n" + string.Concat(methods) + "}\n";

        Errors(source).Should().BeEmpty();
    }

    /// <summary>The compiler's own verdict on a piece of C#, against the platform this test runs on.</summary>
    private static IReadOnlyList<string> Errors(string source)
    {
        var platform = ((string)AppContext.GetData("TRUSTED_PLATFORM_ASSEMBLIES")!).Split(Path.PathSeparator);
        var compilation = CSharpCompilation.Create(
            "Emitted",
            [CSharpSyntaxTree.ParseText(source, new CSharpParseOptions(LanguageVersion.Latest))],
            platform.Select(path => MetadataReference.CreateFromFile(path)),
            new CSharpCompilationOptions(OutputKind.DynamicallyLinkedLibrary));
        return [.. compilation.GetDiagnostics().Where(found => found.Severity == DiagnosticSeverity.Error).Select(found => found.ToString())];
    }

    /// <summary>The same compiler, asked about the two things C# refuses and the emitter
    /// therefore avoids: so that the test above cannot pass for a compiler that lets them by.</summary>
    [Theory]
    [InlineData("s.Lines.All(l => l.Paid) || s.Lines.All(l => l.Owner is not { } l || true)", "CS0136")]
    [InlineData("(s.ApprovedBy is not { } a || true) && (s.Limit is not { } a || true)", "CS0128")]
    public void The_compiler_refuses_a_name_that_is_declared_twice_in_one_expression(string expression, string error)
    {
        var source = State + "\npublic static class Emitted\n{\n    public static bool Holds(DocState s) => " + expression + ";\n}\n";

        Errors(source).Should().Contain(found => found.Contains(error));
    }
}
