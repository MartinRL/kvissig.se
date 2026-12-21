using AwesomeAssertions;
using Emlang.CodeGen;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// The application's rules for what a type of the document becomes in C#, checked one by
/// one. The annotation is parsed by the library's type grammar; the generator only maps the
/// type it is given, and a note the grammar does not know is no type at all.
/// </summary>
public class CSharpTests
{
    /// <summary>A type as the library parses an annotation, with `Direction` and
    /// `Difficulty` declared as enums and every other name as a record.</summary>
    internal static EmType? Parsed(string annotation) =>
        EmTypeSyntax.ParseProp(
            annotation,
            name => name is "Direction" or "Difficulty" ? new EmEnumType(name) : new EmRecordType(name),
            out _)?.Type;

    [Theory]
    [InlineData("string", "string")]
    [InlineData("bool", "bool")]
    [InlineData("Guid", "Guid")]
    [InlineData("DateTimeOffset", "DateTimeOffset")]
    [InlineData("DateOnly", "DateOnly")]
    [InlineData("int?", "int?")]
    [InlineData("string?", "string?")]
    [InlineData("Direction", "Direction")]
    [InlineData("Direction?", "Direction?")]
    [InlineData("Solution", "Solution")]
    [InlineData("Lot[]", "IReadOnlyList<Lot>")]
    [InlineData("Guid[]", "IReadOnlyList<Guid>")]
    [InlineData("map<Guid, Solution>", "IReadOnlyDictionary<Guid, Solution>")]
    public void A_type_maps_to_the_committed_csharp_type(string annotation, string expected) =>
        CSharp.Type(Parsed(annotation)).Should().Be(expected);

    /// <summary>A range says what a value may be, not what holds it: `int (4..21)` is an int.</summary>
    [Theory]
    [InlineData("int (4..21)", "int")]
    [InlineData("int (-1..) = -1", "int")]
    [InlineData("int (1..)?", "int?")]
    [InlineData("byte (0..100)", "byte")]
    [InlineData("byte (0..100)? = none", "byte?")]
    [InlineData("decimal (0..)", "decimal")]
    [InlineData("int (1..)[]", "IReadOnlyList<int>")]
    [InlineData("map<Guid, decimal (0..)> = {}", "IReadOnlyDictionary<Guid, decimal>")]
    public void A_range_and_a_default_change_nothing_about_the_csharp_type(string annotation, string expected) =>
        CSharp.Type(Parsed(annotation)).Should().Be(expected);

    /// <summary>The notes the specs carried before they were typed (ADR 025) are not in the
    /// grammar: the library gives no type for them, and the generator invents none.</summary>
    [Theory]
    [InlineData("Direction (mer|mindre)")]
    [InlineData("byte (0-100)")]
    [InlineData("IReadOnlyList<LotRound>")]
    public void A_note_outside_the_grammar_is_no_type(string annotation)
    {
        Parsed(annotation).Should().BeNull();
        CSharp.Type(Parsed(annotation)).Should().Be("object");
    }

    [Fact]
    public void Prop_names_are_pascal_cased() =>
        CSharp.PascalCase("guessedDifference").Should().Be("GuessedDifference");

    [Fact]
    public void An_enum_case_is_pascal_cased_whatever_its_alphabet() =>
        CSharp.PascalCase("svår").Should().Be("Svår");

    /// <summary>One reader (ADR 025): the generator walks no YAML of an em document. Since
    /// the library also reads its linter's configuration (Emlang 0.9.3), no file of the
    /// generator names a YAML reader at all, not even to ask where a syntax error stands.</summary>
    [Fact]
    public void No_file_of_the_generator_names_a_yaml_reader()
    {
        var sources = Fixture.GeneratorSources;

        sources.Should().ContainKeys("SpecReading.cs", "TestsEmitter.cs", "TypesEmitter.cs");
        sources.Where(source => source.Value.Contains("YamlDotNet") || source.Value.Contains("YamlStream") || source.Value.Contains("RepresentationModel"))
            .Select(source => source.Key)
            .Should().BeEmpty();
        sources.Keys.Should().NotContain(["SpecModel.cs", "TestModel.cs", "Lifecycle.cs", "LintConfig.cs"],
            "the readers the generator once had are gone");
    }
}
