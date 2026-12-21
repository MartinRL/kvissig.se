using AwesomeAssertions;
using Emlang.CodeGen;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Microsoft.CodeAnalysis.CSharp.Syntax;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// What generating the records does NOT make impossible (ADR 030). A record of the spec is
/// `partial`, so that a derived member can be hand-written in its other part; the same door
/// lets a stored member in: an init-only property or a field written by hand would be state
/// the spec does not declare, and nothing of the compiler objects. This is the one thing the
/// retired TypesConformanceTests held that generation does not: the members of a record that
/// HOLD something are exactly the fields the spec gives it. It is held here from the other
/// side, by reading the hand-written sources: the other part of a generated record computes,
/// and stores nothing.
/// </summary>
public class HandWrittenPartsTests
{
    public static TheoryData<string> Games => new(Fixture.Games.Select(game => game.Prefix));

    /// <summary>Every record the generator declares for a game: the records of `types:`, the
    /// state, and the views that have props.</summary>
    private static IReadOnlyList<string> Generated(EmitTarget game)
    {
        var spec = Fixture.Model(game);
        return [.. spec.Types.Records.Select(r => r.Name),
            game.StateType,
            .. spec.Elements.Where(e => e.Kind == 'v' && e.Fields.Count > 0).Select(v => TypesEmitter.ViewRecord(v.Name))];
    }

    /// <summary>The members of the named records that hold a value of their own, as
    /// `Record.Member`: an instance field, an auto-property, a property with an initializer.
    /// A computed property and a method hold nothing.</summary>
    internal static IReadOnlyList<string> StoredMembers(string source, IReadOnlyCollection<string> records) =>
        [.. CSharpSyntaxTree.ParseText(source, new CSharpParseOptions(LanguageVersion.Preview))
            .GetCompilationUnitRoot()
            .DescendantNodes()
            .OfType<RecordDeclarationSyntax>()
            .Where(record => records.Contains(record.Identifier.Text))
            .SelectMany(record => record.Members.SelectMany(Stored).Select(member => $"{record.Identifier.Text}.{member}"))];

    private static IEnumerable<string> Stored(MemberDeclarationSyntax member) => member switch
    {
        FieldDeclarationSyntax field when !IsStatic(field) => field.Declaration.Variables.Select(v => v.Identifier.Text),
        PropertyDeclarationSyntax property when !IsStatic(property) && IsStored(property) => [property.Identifier.Text],
        _ => [],
    };

    private static bool IsStatic(MemberDeclarationSyntax member) =>
        member.Modifiers.Any(m => m.IsKind(SyntaxKind.StaticKeyword) || m.IsKind(SyntaxKind.ConstKeyword));

    private static bool IsStored(PropertyDeclarationSyntax property) =>
        property.Initializer is not null
        || property.AccessorList is { } accessors && accessors.Accessors.Any(a => a.Body is null && a.ExpressionBody is null);

    [Theory]
    [MemberData(nameof(Games))]
    public void The_hand_written_part_of_a_generated_record_stores_nothing(string prefix)
    {
        var game = Fixture.Game(prefix);
        var generated = Generated(game);

        var stored = Fixture.HandWritten(game)
            .SelectMany(source => StoredMembers(source.Value, generated).Select(member => $"{source.Key}: {member}"))
            .ToList();

        stored.Should().BeEmpty(
            "a record of the spec holds exactly the fields the spec declares: a hand-written part may compute (a derived member) and may not store");
    }

    /// <summary>Not vacuous: each game's state has a hand-written part, with its derived
    /// members in it, and that part is where the test above looks.</summary>
    [Theory]
    [InlineData("Auction", "TotalScore", "HasNextLot")]
    [InlineData("Game", "TotalScore", "HasNextQuestion")]
    [InlineData("Tank", "TotalScore", "SolutionReplays")]
    public void The_state_of_each_game_has_a_hand_written_part_with_its_derived_members(string prefix, string method, string other)
    {
        var game = Fixture.Game(prefix);

        var part = CSharpSyntaxTree.ParseText(Fixture.HandWritten(game)["State.cs"], new CSharpParseOptions(LanguageVersion.Preview), cancellationToken: TestContext.Current.CancellationToken)
            .GetCompilationUnitRoot(TestContext.Current.CancellationToken)
            .DescendantNodes()
            .OfType<RecordDeclarationSyntax>()
            .Should().ContainSingle(record => record.Identifier.Text == game.StateType).Subject;

        part.Modifiers.Should().Contain(m => m.IsKind(SyntaxKind.PartialKeyword));
        part.ParameterList.Should().BeNull();
        var names = part.Members.Select(m => m switch
        {
            MethodDeclarationSyntax declared => declared.Identifier.Text,
            PropertyDeclarationSyntax declared => declared.Identifier.Text,
            _ => string.Empty,
        }).ToList();
        names.Should().Contain([method, other]);
    }

    /// <summary>Every derived prop the spec declares under `derived:` is declared by the
    /// generator as a partial member of the state (State.g.cs), and its body is here, as the
    /// implementing part: the members of the hand-written part that are marked `partial` are
    /// exactly the derived props, by their PascalCase names. The compiler holds each pair (a
    /// declaration without a body is CS8795, a body without a declaration CS0759:
    /// TypesEmitterTests); this says where the bodies are, and that no other member claims to
    /// be declared by the spec.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void The_partial_members_of_the_hand_written_state_are_exactly_the_derived_props_of_the_spec(string prefix)
    {
        var game = Fixture.Game(prefix);
        var derived = Fixture.Model(game).Models.SelectMany(model => model.Derived).Select(d => CSharp.PascalCase(d.Name)).ToList();

        var bodies = CSharpSyntaxTree.ParseText(Fixture.HandWritten(game)["State.cs"], new CSharpParseOptions(LanguageVersion.Preview), cancellationToken: TestContext.Current.CancellationToken)
            .GetCompilationUnitRoot(TestContext.Current.CancellationToken)
            .DescendantNodes()
            .OfType<MemberDeclarationSyntax>()
            .Where(member => member is not TypeDeclarationSyntax && member.Modifiers.Any(m => m.IsKind(SyntaxKind.PartialKeyword)))
            .Select(member => member switch
            {
                MethodDeclarationSyntax declared => declared.Identifier.Text,
                PropertyDeclarationSyntax declared => declared.Identifier.Text,
                _ => member.ToString(),
            })
            .ToList();

        derived.Should().NotBeEmpty();
        bodies.Should().BeEquivalentTo(derived);
    }

    /// <summary>The reading itself: what counts as stored, and what does not.</summary>
    [Fact]
    public void A_field_an_auto_property_and_an_initialized_property_are_stored_and_a_computed_member_is_not()
    {
        const string source = """
            public partial record Game
            {
                private int hidden;
                public int Count { get; init; }
                public string Note { get; } = "";
                public int Cached { get => hidden; }
                public bool HasNext => Count > 0;
                public int Total(int i) => i;
                public static Game Initial => new();
                private static readonly int[] Pool = [1, 2];
                private const int Limit = 3;
            }
            public partial record Other { public int Extra { get; init; } }
            """;

        StoredMembers(source, ["Game"]).Should().Equal("Game.hidden", "Game.Count", "Game.Note");
    }

    /// <summary>The views a game declares with props and does not project from its state: the
    /// catalog, which is read off the packs (AuctionPack.Row, QuestionPack.Row).</summary>
    private static readonly IReadOnlyList<string> NotProjectedFromTheState = ["PackCatalog"];

    /// <summary>Generating the record of a view does not make its projection return it. Every
    /// view the state is projected into has a public method of Projections named after it,
    /// and that method returns the generated record: `v: Lot card` is LotCardView, returned by
    /// Projections.LotCard. Projections has no other public method.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void Every_projection_returns_the_generated_record_of_its_view(string prefix)
    {
        var game = Fixture.Game(prefix);
        var views = Fixture.Model(game).Elements
            .Where(e => e.Kind == 'v' && e.Fields.Count > 0)
            .Select(v => TestsEmitter.ProjectionMethod(v.Name))
            .Except(NotProjectedFromTheState)
            .ToList();

        var projections = CSharpSyntaxTree.ParseText(Fixture.HandWritten(game)["Projections.cs"], new CSharpParseOptions(LanguageVersion.Preview), cancellationToken: TestContext.Current.CancellationToken)
            .GetCompilationUnitRoot(TestContext.Current.CancellationToken)
            .DescendantNodes()
            .OfType<MethodDeclarationSyntax>()
            .Where(method => method.Modifiers.Any(m => m.IsKind(SyntaxKind.PublicKeyword)))
            .ToDictionary(method => method.Identifier.Text, method => method.ReturnType.ToString());

        views.Should().NotBeEmpty();
        projections.Should().BeEquivalentTo(
            views.ToDictionary(view => view, view => view + "View"),
            "Projections has one public method per view the state is projected into, and it returns the record generated for that view");
    }
}
