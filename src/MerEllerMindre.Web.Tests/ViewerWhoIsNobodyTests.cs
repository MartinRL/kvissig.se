using System.Net;
using AwesomeAssertions;
using Xmlang;
using Xunit;

namespace MerEllerMindre.Web.Tests;

/// <summary>
/// The viewer the application has no persona for (ADR 027): a client that knows the link of a
/// game and has neither opened nor joined it. By the specification she lacks an identity, not
/// a role: she sees the surfaces that are for nobody in particular, a command is rendered to
/// her only if it can be sent without an identity, and at a game she is routed to the bare
/// form of the first such command the game takes where it is. In the three games that command
/// is the join.
///
/// Each test asks the resolver first and then holds the running application to its answer,
/// over HTTP. S is the stranger; M is the host Martin, N the player Nils.
/// </summary>
public sealed class ViewerWhoIsNobodyTests : IClassFixture<TestAppFactory>
{
    private readonly TestAppFactory _factory;

    public ViewerWhoIsNobodyTests(TestAppFactory factory) => _factory = factory;

    public static TheoryData<string> Games => new("blindbudet", "tank-till-tusen", "mer-eller-mindre");

    private async Task<(PlayedGame Game, Table Table)> At(string spec, Func<PlayedGame, string> script)
    {
        var game = PlayedGame.Of(spec);
        return (game, await new Table(_factory, game).Play(script(game)));
    }

    private static async Task<string> Body(HttpResponseMessage answered) =>
        WebUtility.HtmlDecode(await answered.Content.ReadAsStringAsync());

    // --- A lobby: she is routed to the join form ------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task At_a_lobby_she_is_routed_to_the_join_form(string spec)
    {
        var (game, table) = await At(spec, g => g.Lobby);

        var resolved = table.Resolved("S");
        var form = resolved.Surfaces.Single(surface => surface.Name == resolved.Current);
        form.Kind.Should().Be(XmSurfaceKind.BareForm, "the lobby surfaces are for the host and for a player, and she is neither");
        form.Commands.Should().ContainSingle().Which.Should().Match<XmResolvedCommand>(c => c.Command == game.Join && c.Rendered);

        var shell = await table.Get("S", "");
        shell.StatusCode.Should().Be(HttpStatusCode.Redirect, "the page she asked for is not hers: she is sent to the form that is");
        shell.Headers.Location!.OriginalString.Should().Be($"{table.At}/join");

        var screen = await table.Get("S");
        screen.StatusCode.Should().Be(HttpStatusCode.OK);
        screen.Headers.GetValues("HX-Redirect").Should().Equal($"{table.At}/join");
        var body = await Body(screen);
        body.Should().NotContain("Du är med", "she has not joined");
        body.Should().NotContain("data-surface", "no surface that is for a persona is drawn to her");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task At_a_lobby_the_join_form_is_drawn_enabled(string spec)
    {
        var (game, table) = await At(spec, g => g.Lobby);

        XmResolver.Enablement(game.Em, game.Join, game.Position("Lobby")).Should().BeOfType<XmEnablement.Taken>();

        var page = await table.Sees("S", "/join");
        page.Surface.Should().Be(game.SliceOf(game.Join), "a bare form is named by its slice");
        page.Commands.Should().Equal(new DrawnCommand(game.Join, Disabled: false, Reason: null));
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_stranger_whose_start_is_refused_is_not_told_she_has_joined(string spec)
    {
        var (_, table) = await At(spec, g => g.Lobby);

        var answered = await table.Post("S", "start");

        answered.StatusCode.Should().Be(HttpStatusCode.OK, "a refused post answers like an accepted one: with where the poster is");
        answered.Headers.GetValues("HX-Redirect").Should().Equal($"{table.At}/join");
        (await Body(answered)).Should().NotContain("Du är med");
        (await table.Sees("M")).Surface.Should().Be("LobbyVärd", "nobody but the host starts the game");
    }

    // --- A started game: the round, and no command ----------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task At_a_started_game_she_is_drawn_the_round_and_no_command(string spec)
    {
        var (game, table) = await At(spec, g => g.Started);

        var resolved = table.Resolved("S");
        resolved.Current.Should().Be(game.Card, "joining is over, and the card is for nobody in particular");
        resolved.Surfaces.Single(surface => surface.Name == game.Card).Commands
            .Should().OnlyContain(command => !command.Rendered, "an answer carries the identity of a player, and she has none");

        var seen = await table.Sees("S");
        seen.Surface.Should().Be(resolved.Current);
        seen.Commands.Should().BeEmpty();
        (await table.Get("S", "")).StatusCode.Should().Be(HttpStatusCode.OK, "she is not routed anywhere: she watches");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task At_a_started_game_the_join_form_is_drawn_disabled_with_the_reason(string spec)
    {
        var (game, table) = await At(spec, g => g.Started);

        await TheJoinIsRefused(game, table, "Started");
    }

    // --- An ended game: the final standings -----------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task At_an_ended_game_she_is_drawn_the_final_standings(string spec)
    {
        var (game, table) = await At(spec, g => g.Ended);

        var resolved = table.Resolved("S");
        resolved.Current.Should().Be("Slutställning");

        var seen = await table.Sees("S");
        seen.Surface.Should().Be(resolved.Current);
        seen.Commands.Should().BeEmpty();
        await TheJoinIsRefused(game, table, "Ended");
    }

    /// <summary>The join form as the lifecycle refuses it: drawn, disabled, with the label of
    /// the rejection the Event Model declares for that phase; and a join posted by hand is
    /// answered with the same label and joins nobody.</summary>
    private static async Task TheJoinIsRefused(PlayedGame game, Table table, string phase)
    {
        var refused = XmResolver.Enablement(game.Em, game.Join, game.Position(phase))
            .Should().BeOfType<XmEnablement.Refused>().Subject;
        var reason = game.Label(refused.Rejection!);

        var page = await table.Sees("S", "/join");
        page.Commands.Should().Equal(new DrawnCommand(game.Join, Disabled: true, Reason: reason));

        var answered = await table.Post("S", "join", ("playerName", "Eva"));
        answered.StatusCode.Should().Be(HttpStatusCode.BadRequest);
        (await Body(answered)).Should().Contain(reason);
        table.Facts().Players.Should().HaveCount(2);
    }

    // --- A started game, while the others answer: she keeps the round ---------------------------

    /// <summary>
    /// Once a player has answered, the one who answered is on <c>Väntan</c>, whose heading
    /// tells the viewer that she has answered. The documents say that surface is for the host
    /// and for a player, the two who can have answered, so the resolver does not give it to a
    /// viewer without a persona, and no answer she cannot send moves her off the round. Until
    /// the documents said so the surface was for nobody in particular, the resolver's answer
    /// for her was that heading (the "Du är med!" of the lobby over again), and this case was
    /// pinned as a difference (K6, section 6). Now the two agree: she keeps the round.
    /// </summary>
    [Theory]
    [InlineData("blindbudet", "Ditt bud är lagt ✓")]
    [InlineData("tank-till-tusen", "Ditt svar är låst ✓")]
    [InlineData("mer-eller-mindre", "Du har gissat ✓")]
    public async Task After_an_answer_she_keeps_the_round_and_is_not_told_she_has_answered(string spec, string heading)
    {
        var (game, table) = await At(spec, g => $"{g.Started}, {g.Answer} N");

        game.Label("Väntan").Should().Be(heading, "the heading addresses somebody who has answered");
        game.Xm.Surfaces.Single(surface => surface.Name == "Väntan").For
            .Should().BeEquivalentTo(["Värd", "Spelare"], "so the documents give it to the two who can have answered");

        var resolved = table.Resolved("S");
        resolved.Surfaces.Should().NotContain(surface => surface.Name == "Väntan");
        resolved.Current.Should().Be(game.Card, "an answer that is not hers does not move her");

        var html = await (await table.Get("S")).Content.ReadAsStringAsync();
        WebUtility.HtmlDecode(html).Should().NotContain(heading);
        var seen = Drawn.Of(html);
        seen.Surface.Should().Be(resolved.Current);
        seen.Commands.Should().BeEmpty();
        (await table.Sees("N")).Surface.Should().Be("Väntan", "the one who answered is told so");
    }

    // --- Whatever has happened: the resolver's answer, except at the round results --------------

    /// <summary>The moments at which a stranger can open the link of a game that has started:
    /// every kind of history, named by the last thing that happened, with the script that
    /// makes it happen. The round results are not among them: they are the one difference left
    /// (below). The two-stage round of Mer eller Mindre adds the reveal and the difference.</summary>
    private static IReadOnlyDictionary<string, string> Moments(PlayedGame g)
    {
        var next = $"{g.RoundResults}, {g.Next} M";
        var moments = new Dictionary<string, string>
        {
            ["the round is open"] = g.Started,
            ["a player has answered"] = $"{g.Started}, {g.Answer} N",
            ["the host has answered"] = $"{g.Started}, {g.Answer} M",
            ["the next round is open"] = next,
            ["a player has answered in the next round"] = $"{next}, {g.Answer} N",
            ["the game has ended"] = g.Ended,
        };
        if (g.Answers.Count > 1)
        {
            var revealed = $"{g.Started}, SubmitDirection M, SubmitDirection N, RevealDirection";
            moments["the direction is revealed"] = revealed;
            moments["a player has sized the difference"] = $"{revealed}, SubmitDifference N";
        }
        return moments;
    }

    public static TheoryData<string, string> EveryMoment()
    {
        var data = new TheoryData<string, string>();
        foreach (var spec in PlayedGame.Specs)
            foreach (var what in Moments(PlayedGame.Of(spec)).Keys)
                data.Add(spec, what);
        return data;
    }

    [Theory]
    [MemberData(nameof(EveryMoment))]
    public async Task Whatever_has_happened_she_is_drawn_what_the_resolver_resolves(string spec, string what)
    {
        var (game, table) = await At(spec, g => Moments(g)[what]);

        var resolved = table.Resolved("S");
        var seen = await table.Sees("S");

        seen.Surface.Should().Be(resolved.Current, "{0}", what);
        seen.Commands.Should().BeEmpty("a command that carries an identity is withheld from her");
        resolved.Surfaces.SelectMany(surface => surface.Commands).Where(command => command.Rendered)
            .Select(command => command.Command).Should().BeSubsetOf([game.Open, game.Join], "she can open a game and join one, and nothing else");
        game.Xm.Surfaces.Single(surface => surface.Name == seen.Surface).For
            .Should().BeEmpty("she is drawn a surface that is for nobody in particular");
    }

    // --- The round results: the one difference left, and the owner's to settle -------------------

    /// <summary>
    /// When a round is scored the resolver leaves her where she was: on the card of the round
    /// (in Mer eller Mindre on the reveal of the direction, the last surface a slice without an
    /// actor moved her to). The round results are for the host and for a player, no surface
    /// for nobody in particular composes them, so the scoring moves her nowhere. The
    /// application draws her the player's round results instead, a surface that is
    /// <c>for: [Spelare]</c>: the one place she is still shown a surface that is for a persona.
    ///
    /// Neither answer is plainly right. The resolver's is a round that is over, drawn as if it
    /// were open, while everybody at the table reads the result. The application's is a surface
    /// the documents give to somebody else, with a footer that addresses a player. What a
    /// spectator sees here, and whether there is such a thing as a spectator, is the owner's to
    /// say (K8, the decision), so the application is left as it was and the difference is pinned.
    /// </summary>
    [Theory]
    [InlineData("blindbudet", "Budgivning")]
    [InlineData("tank-till-tusen", "Pussel")]
    [InlineData("mer-eller-mindre", "Riktningsavslöjande")]
    public async Task At_round_results_she_is_still_drawn_the_players_round_results(string spec, string resolves)
    {
        foreach (var script in new Func<PlayedGame, string>[] { g => g.RoundResults, g => g.LastRoundResults })
        {
            var (game, table) = await At(spec, script);

            var resolved = table.Resolved("S");
            resolved.Current.Should().Be(resolves, "nothing she has composes the round results, so the scoring does not move her");
            resolved.Surfaces.Should().NotContain(surface => surface.Name == "RundresultatSpelare" || surface.Name == "Väntan");

            var seen = await table.Sees("S");
            seen.Surface.Should().Be("RundresultatSpelare", "left as it was");
            seen.Commands.Should().BeEmpty();
            game.Xm.Surfaces.Single(surface => surface.Name == seen.Surface).For.Should().Equal("Spelare");
        }
    }
}
