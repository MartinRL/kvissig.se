using System.Net;
using System.Reflection;
using System.Text.Json;
using System.Text.RegularExpressions;
using AwesomeAssertions;
using Emlang;
using MerEllerMindre.Web.Xm;
using Microsoft.AspNetCore.Mvc.Testing;
using Xmlang;
using Xunit;

namespace MerEllerMindre.Web.Tests;

/// <summary>
/// The copy of a rejection is a label of the game's Experience Model, keyed by the rejection's
/// name (ADR 023). Each game used to hold an exhaustive C# switch from rejection to Swedish
/// text, and the compiler held the exhaustiveness. These tests hold it now: every rejection an
/// Event Model declares (its x: steps and every name in absent: and otherwise:) has a label,
/// the declared names are exactly the cases of the decider's error union, the catalog refuses
/// to start without one of them, and a refused POST really answers with the label.
/// </summary>
public sealed class RejectionLabelTests : IClassFixture<TestAppFactory>
{
    private static readonly string Specs = Path.Combine(AppContext.BaseDirectory, "specs");
    private static readonly XmCatalog Catalog = new(Specs);

    private readonly TestAppFactory _factory;

    public RejectionLabelTests(TestAppFactory factory) => _factory = factory;

    /// <summary>A game by the name of its spec pair: its labels, its Event Model as the Emlang
    /// library parsed it, the union its decider answers with, and how many rejections that is.</summary>
    private sealed record Game(XmSpec Xm, EmSpec Em, Type ErrorUnion, int Rejections);

    private static Game Of(string spec) => spec switch
    {
        "blindbudet" => new(Catalog.Blindbudet, Catalog.BlindbudetModel, typeof(Blindbudet.Domain.AuctionError), 18),
        "mer-eller-mindre" => new(Catalog.MerEllerMindre, Catalog.MerEllerMindreModel, typeof(MerEllerMindre.Domain.GameError), 23),
        "tank-till-tusen" => new(Catalog.TankTillTusen, Catalog.TankTillTusenModel, typeof(TankTillTusen.Domain.TankError), 19),
        _ => throw new ArgumentOutOfRangeException(nameof(spec), spec, "not a game"),
    };

    public static TheoryData<string> Games => new("blindbudet", "mer-eller-mindre", "tank-till-tusen");

    private static IReadOnlyList<string> Declared(string spec) => Rejections.Declared(Of(spec).Em);

    // --- What an Event Model declares ---------------------------------------------------------

    [Fact]
    public void A_rejection_is_declared_by_a_step_or_by_being_named_in_a_lifecycle_key()
    {
        var names = Rejections.Declared(EmParser.Parse("""
            slices:
              Open:
                steps:
                  - c: Open
                    during: absent
                    otherwise: AlreadyExists
                  - x: PackNotFound
                  - e: Game / Opened
                    enters: lobby
                tests:
                  it opens:
                    given:
                      - s: Game
                    when:
                      - c: Open
                    then:
                      - e: Game / Opened
              Bid:
                steps:
                  - c: Bid
                    during: lobby
                    otherwise: { started: AlreadyStarted, ended: AlreadyEnded }
                  - x: PackNotFound
                  - x: NotAPlayer
                  - e: Game / BidPlaced
                tests:
                  it bids:
                    given:
                      - s: Game
                        props: { phase: lobby }
                    when:
                      - c: Bid
                    then:
                      - e: Game / BidPlaced
              Model:
                steps:
                  - s: Game
                    absent: NotFound
                    props:
                      phase: Phase (lobby|started|ended)
            """));

        names.Should().BeEquivalentTo(
            ["PackNotFound", "NotAPlayer", "NotFound", "AlreadyExists", "AlreadyStarted", "AlreadyEnded"],
            "two x: steps (one written twice), the model's absent:, one otherwise: as a name and one as a mapping");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public void Every_rejection_the_event_model_declares_has_a_label(string spec)
    {
        var game = Of(spec);
        var declared = Declared(spec);

        declared.Should().HaveCount(game.Rejections, "the x: steps, and every name in absent: and otherwise:");
        Rejections.Unlabelled(game.Xm, game.Em).Should().BeEmpty();
        foreach (var rejection in declared)
            Rejections.Copy(game.Xm, rejection).Should().NotBeNullOrWhiteSpace(
                "{0} is what a refused command answers with", rejection);
    }

    /// <summary>The union is generated from the same document by the repository's own
    /// generator, which still reads the YAML itself; the names here come from the Emlang
    /// library. The two lists agree unless the two readers take `x:`, `absent:` or `otherwise:`
    /// differently, and a rejection the decider can return that the library does not report
    /// would be a missing label nobody checks for.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void The_declared_rejections_are_exactly_the_cases_of_the_deciders_error_union(string spec)
    {
        var cases = Cases(Of(spec).ErrorUnion).Select(type => type.Name).ToList();

        cases.Should().BeEquivalentTo(Declared(spec));
    }

    [Theory]
    [MemberData(nameof(Games))]
    public void A_rejection_the_decider_returns_resolves_to_its_label_by_the_name_of_its_type(string spec)
    {
        var game = Of(spec);

        foreach (var type in Cases(game.ErrorUnion))
        {
            var rejection = Activator.CreateInstance(type)!;
            Rejections.Copy(game.Xm, rejection).Should().Be(Rejections.Copy(game.Xm, type.Name));
        }
    }

    /// <summary>The case types of a C# union: it has one public constructor per case.</summary>
    private static IReadOnlyList<Type> Cases(Type union)
    {
        var cases = union.GetConstructors(BindingFlags.Public | BindingFlags.Instance)
            .Select(constructor => constructor.GetParameters())
            .Where(parameters => parameters.Length == 1)
            .Select(parameters => parameters[0].ParameterType)
            .ToList();
        cases.Should().NotBeEmpty("{0} is expected to be a union with a constructor per case", union.Name);
        return cases;
    }

    // --- The copy itself ----------------------------------------------------------------------

    /// <summary>The owner's rules for Swedish site copy (CLAUDE.md): no em dash, never the
    /// forbidden price word, and a BlindBudet lot is a "budrunda", never a "lott". The price
    /// word is spelled in two halves here because it may not appear in src either.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void The_copy_of_a_rejection_follows_the_rules_for_swedish_site_copy(string spec)
    {
        foreach (var rejection in Declared(spec))
        {
            var text = Rejections.Copy(Of(spec).Xm, rejection);

            text.Should().NotContain("—", "{0} is Swedish site copy", rejection);
            text.Should().NotContainEquivalentOf("gra" + "tis");
            if (spec == "blindbudet")
                text.Should().NotContainEquivalentOf("lott", "a BlindBudet lot is a budrunda in Swedish copy");
        }
    }

    // --- At start-up --------------------------------------------------------------------------

    [Theory]
    [InlineData("blindbudet", "LotsRemain")]              // a gate of a hand-written body
    [InlineData("mer-eller-mindre", "GameAlreadyEnded")]  // a lifecycle rejection, named in otherwise:
    [InlineData("tank-till-tusen", "GameNotFound")]       // the model's absent: rejection
    public void The_catalog_refuses_to_start_when_a_declared_rejection_has_no_label(string spec, string rejection)
    {
        var directory = Directory.CreateTempSubdirectory("xm-unlabelled").FullName;
        try
        {
            foreach (var file in Directory.GetFiles(Specs))
                File.Copy(file, Path.Combine(directory, Path.GetFileName(file)));
            var document = Path.Combine(directory, spec + ".xm.yaml");
            var lines = File.ReadAllLines(document);
            var label = $"    {rejection}: ";
            lines.Count(line => line.StartsWith(label, StringComparison.Ordinal)).Should().Be(1);
            File.WriteAllLines(document, lines.Where(line => !line.StartsWith(label, StringComparison.Ordinal)));

            var start = () => new XmCatalog(directory);

            start.Should().Throw<InvalidOperationException>()
                .WithMessage($"{spec}.xm.yaml has no 'sv' label for {rejection}:*");
        }
        finally
        {
            Directory.Delete(directory, recursive: true);
        }
    }

    // --- Over HTTP ----------------------------------------------------------------------------

    private static readonly Regex TokenRx =
        new("name=\"__RequestVerificationToken\"[^>]*value=\"([^\"]+)\"", RegexOptions.Compiled);

    private static async Task<FormUrlEncodedContent> Form(HttpClient client, string page, params (string Key, string Value)[] fields)
    {
        var match = TokenRx.Match(await client.GetStringAsync(page));
        match.Success.Should().BeTrue("{0} should carry an antiforgery token", page);
        return new FormUrlEncodedContent(fields
            .Select(field => new KeyValuePair<string, string>(field.Key, field.Value))
            .Prepend(new("__RequestVerificationToken", match.Groups[1].Value)));
    }

    private HttpClient NewClient() =>
        _factory.CreateClient(new WebApplicationFactoryClientOptions { AllowAutoRedirect = false });

    /// <summary>The one refusal a player can meet in ordinary play without a hand-written
    /// POST: joining under a name that is taken. The answer is the label, through the lookup.</summary>
    [Theory]
    [InlineData("blindbudet", "/blindbudet/new/testauktion", "/blindbudet", "packId", "testauktion")]
    [InlineData("mer-eller-mindre", "/games/new/alla-aldrar", "/games", "questionPackId", "alla-aldrar")]
    [InlineData("tank-till-tusen", "/tank-till-tusen/new", "/tank-till-tusen", "difficulty", "klassisk")]
    public async Task A_refused_join_answers_with_the_label_of_its_rejection(
        string spec, string hostForm, string games, string packField, string pack)
    {
        var host = NewClient();
        var opened = await host.PostAsync(games, await Form(host, hostForm, (packField, pack), ("hostName", "Martin")));
        opened.StatusCode.Should().Be(HttpStatusCode.OK);
        var joinForm = opened.Headers.GetValues("HX-Redirect").Single() + "/join";

        var player = NewClient();
        var refused = await player.PostAsync(joinForm, await Form(player, joinForm, ("playerName", "Martin")));

        refused.StatusCode.Should().Be(HttpStatusCode.BadRequest);
        JsonSerializer.Deserialize<string>(await refused.Content.ReadAsStringAsync())
            .Should().Be(Rejections.Copy(Of(spec).Xm, "NameAlreadyTaken"))
            .And.Be("Namnet är upptaget.");
    }
}
