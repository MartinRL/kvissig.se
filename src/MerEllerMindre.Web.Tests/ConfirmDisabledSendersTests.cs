using System.Net;
using System.Text.RegularExpressions;
using AwesomeAssertions;
using MerEllerMindre.Web.Xm;
using Microsoft.AspNetCore.Mvc.Testing;
using Xmlang;
using Xunit;

namespace MerEllerMindre.Web.Tests;

/// <summary>
/// Three promises of the xm specification, held over HTTP in all three games (ADR 024):
/// <list type="bullet">
/// <item><c>confirm: true</c>: the viewer's assent is asked before the command is sent, with
/// the copy of the command's <c>$confirm</c> label;</item>
/// <item>a command the decider would refuse now is drawn disabled with the label of the
/// rejection, never hidden by state alone;</item>
/// <item>a command is executed only for a viewer it is drawn to: the host for start and next,
/// a player for an answer, nobody else.</item>
/// </list>
/// One HttpClient per participant = one phone. A stranger is a client that knows the join
/// link and nothing else: the join page hands her an antiforgery token like anybody's.
/// </summary>
public sealed class ConfirmDisabledSendersTests : IClassFixture<TestAppFactory>
{
    private static readonly XmCatalog Catalog = new(Path.Combine(AppContext.BaseDirectory, "specs"));

    private readonly TestAppFactory _factory;

    public ConfirmDisabledSendersTests(TestAppFactory factory) => _factory = factory;

    /// <summary>One answer a participant posts: the action under the game, and the form field.</summary>
    private sealed record Step(string Action, string Field, string Value);

    /// <summary>A game as these tests drive it: where it lives, how it is opened, the labels
    /// its start and next commands are drawn with, and what a round of answers is.</summary>
    private sealed record Game(
        XmSpec Xm,
        string Root,
        string HostForm,
        (string Key, string Value)[] Open,
        string Start,
        string StartLabel,
        string Confirm,
        string AnswerMarker,
        string NextLabel,
        string SecondRound,
        IReadOnlyList<Step> Round);

    // The stub puzzles of TestAppFactory: 0 × 1 is an exact hit. Operator wire order Add=0 .. Mul=2.
    private const string Hit = """{"steps":[{"leftIndex":0,"op":2,"rightIndex":1}],"answerIndex":2}""";

    private static Game Of(string spec) => spec switch
    {
        "blindbudet" => new(
            Catalog.Blindbudet, "/blindbudet", "/blindbudet/new/testauktion", [("packId", "testauktion")],
            "StartAuction", "Starta auktion", "Starta auktionen? Sedan kan ingen fler gå med.",
            "Lägg bud!", "Nästa budrunda", "Budrunda 2 / 2",
            [new("bid", "amount", "8000")]),
        "mer-eller-mindre" => new(
            Catalog.MerEllerMindre, "/games", "/games/new/alla-aldrar", [("questionPackId", "alla-aldrar")],
            "StartGame", "Starta omgång", "Starta omgången? Sedan kan ingen fler gå med.",
            "Vilken är mer?", "Nästa fråga", "Fråga 2 / 2",
            [new("direction", "direction", "Mer"), new("difference", "guessedDifference", "0.4")]),
        "tank-till-tusen" => new(
            Catalog.TankTillTusen, "/tank-till-tusen", "/tank-till-tusen/new", [("difficulty", "klassisk")],
            "StartGame", "Starta spel", "Starta spelet? Sedan kan ingen fler gå med.",
            "Lås svar!", "Nästa pussel", "Pussel 2 / 2",
            [new("solution", "solution", Hit)]),
        _ => throw new ArgumentOutOfRangeException(nameof(spec), spec, "not a game"),
    };

    public static TheoryData<string> Games => new("blindbudet", "mer-eller-mindre", "tank-till-tusen");

    private const string HostLobby = "Skanna för att gå med";
    private const string NotEnoughPlayers = "Det behövs minst 2 spelare.";

    // --- Driving a game over HTTP ---------------------------------------------------------------

    private HttpClient NewClient() =>
        _factory.CreateClient(new WebApplicationFactoryClientOptions { AllowAutoRedirect = false });

    private static readonly Regex TokenRx =
        new("name=\"__RequestVerificationToken\"[^>]*value=\"([^\"]+)\"", RegexOptions.Compiled);

    private static async Task<string> TokenOn(HttpClient client, string page)
    {
        var match = TokenRx.Match(await client.GetStringAsync(page));
        match.Success.Should().BeTrue("{0} should carry an antiforgery token", page);
        return match.Groups[1].Value;
    }

    private static FormUrlEncodedContent Form(string token, params (string Key, string Value)[] fields) =>
        new(fields
            .Select(field => new KeyValuePair<string, string>(field.Key, field.Value))
            .Prepend(new("__RequestVerificationToken", token)));

    /// <summary>The host opens a game; the answer is the path of its shell, <c>/root/code</c>.</summary>
    private static async Task<string> Open(HttpClient host, Game game)
    {
        var opened = await host.PostAsync(game.Root,
            Form(await TokenOn(host, game.HostForm), [.. game.Open, ("hostName", "Martin")]));
        opened.StatusCode.Should().Be(HttpStatusCode.OK);
        return opened.Headers.GetValues("HX-Redirect").Single();
    }

    private static async Task Join(HttpClient player, string at, string name)
    {
        var joined = await player.PostAsync($"{at}/join", Form(await TokenOn(player, $"{at}/join"), ("playerName", name)));
        joined.StatusCode.Should().Be(HttpStatusCode.OK);
    }

    /// <summary>The screen a client is drawn now. HtmlDecode makes the oracle indifferent to
    /// how a character was encoded.</summary>
    private static async Task<string> Screen(HttpClient client, string at) =>
        WebUtility.HtmlDecode(await client.GetStringAsync($"{at}/state"));

    /// <summary>A page that hands every client an antiforgery token, whoever she is: a form
    /// that opens a game. A token is bound to the client, not to the page it was drawn on.
    /// (The join page hands one to anybody who is not in the game; somebody who is in it, it
    /// sends back to the game: ADR 027, amendment.)</summary>
    private const string AnyForm = "/tank-till-tusen/new";

    /// <summary>
    /// Post a command by hand, as anybody with the link can: the site gives every client an
    /// antiforgery token, whoever she is. The answer is the screen the poster got back.
    /// </summary>
    private static async Task<string> Post(HttpClient client, string at, string action, params (string Key, string Value)[] fields)
    {
        var answered = await client.PostAsync($"{at}/{action}", Form(await TokenOn(client, AnyForm), fields));
        answered.StatusCode.Should().Be(HttpStatusCode.OK, "a refused post answers like an accepted one: with the poster's own screen");
        return WebUtility.HtmlDecode(await answered.Content.ReadAsStringAsync());
    }

    private static Task<string> Post(HttpClient client, string at, Step step) =>
        Post(client, at, step.Action, (step.Field, step.Value));

    /// <summary>A lobby of two: the host Martin and the player Nils.</summary>
    private async Task<(HttpClient Host, HttpClient Player, string At)> Lobby(Game game)
    {
        var host = NewClient();
        var player = NewClient();
        var at = await Open(host, game);
        await Join(player, at, "Nils");
        return (host, player, at);
    }

    /// <summary>A started game whose first round is answered by both: the host is on the round
    /// results, with the command that advances.</summary>
    private async Task<(HttpClient Host, HttpClient Player, string At)> RoundResults(Game game)
    {
        var (host, player, at) = await Lobby(game);
        await Post(host, at, "start");
        foreach (var step in game.Round)
        {
            await Post(host, at, step);
            await Post(player, at, step);
        }
        (await Screen(host, at)).Should().Contain(game.NextLabel, "both have answered, so the round is revealed");
        return (host, player, at);
    }

    private static Regex Button(string label) =>
        new($"<button type=\"submit\" class=\"btn\"(?<attributes>[^>]*)>\\s*{Regex.Escape(label)}\\s*</button>");

    // --- 1. confirm: the viewer's assent before the command is sent --------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public void Only_the_start_command_is_composed_with_confirm(string spec)
    {
        var game = Of(spec);

        var confirmed = game.Xm.Surfaces
            .SelectMany(surface => surface.Compose)
            .Select(item => item.Command)
            .OfType<XmCommandItem>()
            .Where(command => command.IsConfirmed())
            .Select(command => command.Name);

        confirmed.Should().Equal([game.Start],
            "joining closes at the start, a consequence to others; next and end are once a round and lose nothing");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public void The_assent_copy_is_the_confirm_label_of_the_document(string spec)
    {
        var game = Of(spec);

        var copy = game.Xm.Labels[Rejections.Locale].Elements[game.Start].Confirm;

        copy.Should().Be(game.Confirm);
        copy.Should().NotContain("—", "it is Swedish site copy");
        copy.Should().NotContainEquivalentOf("gra" + "tis");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task The_host_is_asked_before_the_start_is_sent(string spec)
    {
        var game = Of(spec);
        var (host, _, at) = await Lobby(game);

        var lobby = await Screen(host, at);

        lobby.Should().Contain($"hx-post=\"{at}/start\"");
        lobby.Should().Contain($"hx-confirm=\"{game.Confirm}\"",
            "htmx asks with the platform's own confirmation before it issues the request");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task Next_is_sent_without_a_question(string spec)
    {
        var game = Of(spec);
        var (host, _, at) = await RoundResults(game);

        var results = await Screen(host, at);

        results.Should().Contain($"hx-post=\"{at}/next\"");
        results.Should().NotContain("hx-confirm", "a dialog on every round is what confirm must never become");
    }

    // --- 2. Disabled with its reason, never hidden ---------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task With_one_player_the_start_command_is_drawn_disabled_with_the_label_of_the_rejection(string spec)
    {
        var game = Of(spec);
        var host = NewClient();
        var at = await Open(host, game);

        var lobby = await Screen(host, at);

        var button = Button(game.StartLabel).Match(lobby);
        button.Success.Should().BeTrue("the command is drawn, not hidden: {0}", game.StartLabel);
        button.Groups["attributes"].Value.Should().Contain("disabled");
        lobby.Should().Contain(NotEnoughPlayers);
        NotEnoughPlayers.Should().Be(Rejections.Copy(game.Xm, "NotEnoughPlayers"),
            "the reason is the label of the rejection the decider answers, not a text of the presentation");
        lobby.Should().NotContain("Behöver minst 2 spelare", "the footer that explained the missing button is gone");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task With_two_players_the_start_command_is_drawn_enabled_and_without_a_reason(string spec)
    {
        var game = Of(spec);
        var (host, _, at) = await Lobby(game);

        var lobby = await Screen(host, at);

        var button = Button(game.StartLabel).Match(lobby);
        button.Success.Should().BeTrue();
        button.Groups["attributes"].Value.Should().NotContain("disabled");
        lobby.Should().NotContain(NotEnoughPlayers);
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_disabled_start_posted_by_hand_starts_nothing(string spec)
    {
        var game = Of(spec);
        var host = NewClient();
        var at = await Open(host, game);

        var answered = await Post(host, at, "start");

        answered.Should().Contain(HostLobby);
        (await Screen(host, at)).Should().Contain(HostLobby);
    }

    // --- 3. Only who may send it can send it: start --------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_stranger_cannot_start_the_game(string spec)
    {
        var game = Of(spec);
        var (host, _, at) = await Lobby(game);

        var answered = await Post(NewClient(), at, "start");

        answered.Should().NotContain("hx-post", "a stranger is drawn no command");
        (await Screen(host, at)).Should().Contain(HostLobby, "nobody but the host starts the game");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_player_who_is_not_the_host_cannot_start_the_game(string spec)
    {
        var game = Of(spec);
        var (host, player, at) = await Lobby(game);

        var answered = await Post(player, at, "start");

        answered.Should().Contain("Du är med!", "a refused post re-presents the poster's own screen");
        answered.Should().NotContain("hx-post");
        (await Screen(host, at)).Should().Contain(HostLobby, "nobody but the host starts the game");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task The_host_starts_the_game(string spec)
    {
        var game = Of(spec);
        var (host, player, at) = await Lobby(game);

        var answered = await Post(host, at, "start");

        answered.Should().Contain(game.AnswerMarker);
        (await Screen(player, at)).Should().Contain(game.AnswerMarker);
    }

    // --- 3. Only who may send it can send it: next ---------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_stranger_cannot_advance_the_game(string spec)
    {
        var game = Of(spec);
        var (host, _, at) = await RoundResults(game);

        var answered = await Post(NewClient(), at, "next");

        answered.Should().NotContain("hx-post", "a stranger is drawn no command");
        var results = await Screen(host, at);
        results.Should().Contain(game.NextLabel, "the round results stand until the host goes on");
        results.Should().NotContain(game.SecondRound);
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_player_who_is_not_the_host_cannot_advance_the_game(string spec)
    {
        var game = Of(spec);
        var (host, player, at) = await RoundResults(game);

        var answered = await Post(player, at, "next");

        answered.Should().NotContain("hx-post", "the player's round results carry no command");
        answered.Should().NotContain(game.SecondRound);
        (await Screen(host, at)).Should().Contain(game.NextLabel, "the round results stand until the host goes on");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task The_host_advances_the_game(string spec)
    {
        var game = Of(spec);
        var (host, player, at) = await RoundResults(game);

        var answered = await Post(host, at, "next");

        answered.Should().Contain(game.SecondRound);
        (await Screen(player, at)).Should().Contain(game.SecondRound);
    }

    // --- 3. Only who may send it can send it: an answer ----------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_stranger_at_a_started_game_is_drawn_no_command(string spec)
    {
        var game = Of(spec);
        var (host, _, at) = await Lobby(game);
        await Post(host, at, "start");

        var seen = await Screen(NewClient(), at);

        seen.Should().NotContain("hx-post", "she has no identity to answer with, so the answer form is withheld");
        seen.Should().NotContain(game.AnswerMarker);
        seen.Should().Contain("1 / 2", "she still sees the round that is being played");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_strangers_answer_is_not_executed(string spec)
    {
        var game = Of(spec);
        var (host, player, at) = await Lobby(game);
        await Post(host, at, "start");
        var stranger = NewClient();

        foreach (var step in game.Round)
            (await Post(stranger, at, step)).Should().NotContain("hx-post");

        (await Screen(player, at)).Should().Contain(game.AnswerMarker, "the round is where it was");
        (await Post(host, at, game.Round[0])).Should().Contain("1 av 2 klara", "only the host's own answer counts");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_players_answer_is_executed(string spec)
    {
        var game = Of(spec);
        var (host, player, at) = await Lobby(game);
        await Post(host, at, "start");

        var answered = await Post(player, at, game.Round[0]);

        answered.Should().Contain(game.Xm.Labels[Rejections.Locale].Elements["Väntan"].Self);
        answered.Should().Contain("1 av 2 klara");
    }

    /// <summary>Mer eller Mindre hands out its second answer form by a GET of its own (the
    /// tap-through from the reveal), so the form has a second door.</summary>
    [Fact]
    public async Task A_stranger_is_not_handed_the_difference_form()
    {
        var game = Of("mer-eller-mindre");
        var (host, player, at) = await Lobby(game);
        await Post(host, at, "start");
        await Post(host, at, game.Round[0]);
        await Post(player, at, game.Round[0]);

        var forPlayer = WebUtility.HtmlDecode(await player.GetStringAsync($"{at}/difference"));
        var forStranger = WebUtility.HtmlDecode(await NewClient().GetStringAsync($"{at}/difference"));

        forPlayer.Should().Contain($"hx-post=\"{at}/difference\"");
        forStranger.Should().NotContain("hx-post");
    }
}
