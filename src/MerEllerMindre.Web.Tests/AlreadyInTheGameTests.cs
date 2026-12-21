using System.Net;
using AwesomeAssertions;
using Xmlang;
using Xunit;

namespace MerEllerMindre.Web.Tests;

/// <summary>
/// A client that already is somebody at a game does not join it again (ADR 027, amendment).
///
/// The join carries a name and no identity: the shell mints the player's id and keeps it in the
/// client's cookie for the game. So a second join from the same phone was a second player, and
/// the cookie then named her. A host who posted the join form of her own game under another
/// name stopped being its host on that phone: she was drawn the player's lobby, the game had
/// two players, and nobody could start it. A player who did the same left her first seat
/// behind: a player nobody answers for, so no round of the game could ever be closed.
///
/// Neither model can refuse it (the documents render her the form: she holds the player role),
/// so the shell does: it routes a command to its stream (ADR 023), and it is the one who knows
/// that this client is already in. She is sent to the game, with the redirect the application
/// uses everywhere: <c>302</c> for the page, <c>HX-Redirect</c> for the form's post. Nothing
/// is appended to the stream.
///
/// M is the host Martin, N the player Nils, S a stranger.
/// </summary>
public sealed class AlreadyInTheGameTests : IClassFixture<TestAppFactory>
{
    private readonly TestAppFactory _factory;

    public AlreadyInTheGameTests(TestAppFactory factory) => _factory = factory;

    public static TheoryData<string> Games => new("blindbudet", "tank-till-tusen", "mer-eller-mindre");

    private async Task<(PlayedGame Game, Table Table)> At(string spec, Func<PlayedGame, string> script)
    {
        var game = PlayedGame.Of(spec);
        return (game, await new Table(_factory, game).Play(script(game)));
    }

    private static async Task IsSentToTheGame(Table table, HttpResponseMessage answered)
    {
        answered.StatusCode.Should().Be(HttpStatusCode.OK);
        answered.Headers.GetValues("HX-Redirect").Should().Equal(table.At);
        (await answered.Content.ReadAsStringAsync()).Should().BeEmpty("nothing is drawn on the way");
    }

    // --- The host ---------------------------------------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_host_who_posts_the_join_form_of_her_own_game_is_still_its_host(string spec)
    {
        var (game, table) = await At(spec, g => $"{g.Open} M");

        var answered = await table.Post("M", "join", ("playerName", "Eva"));

        await IsSentToTheGame(table, answered);
        table.Facts().Players.Should().Equal([("Martin", true)], "nothing was appended: the game has the one player it had");
        (await table.Sees("M")).Surface.Should().Be("LobbyVärd", "the same phone is still the host's");

        // And so the game can still be started, by her.
        await table.Play($"{game.Join} N, {game.Start} M");
        table.Facts().Phase.Should().Be("Started");
        (await table.Sees("M")).Surface.Should().Be(game.Card);
    }

    // --- A player ---------------------------------------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task A_player_who_posts_the_join_form_again_is_still_the_one_player_she_was(string spec)
    {
        var (game, table) = await At(spec, g => g.Lobby);

        var answered = await table.Post("N", "join", ("playerName", "Eva"));

        await IsSentToTheGame(table, answered);
        table.Facts().Players.Should().Equal([("Martin", true), ("Nils", false)], "nothing was appended");
        (await table.Sees("N")).Surface.Should().Be("LobbySpelare");

        // And so a round can still be closed: no seat is left behind that nobody answers for.
        await table.Play($"{game.Start} M, {game.Round}");
        (await table.Sees("N")).Surface.Should().Be("RundresultatSpelare");
        (await table.Sees("M")).Surface.Should().Be("RundresultatVärd");
    }

    // --- The join page ----------------------------------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public async Task The_join_page_sends_somebody_who_is_in_the_game_to_the_game(string spec)
    {
        var (game, table) = await At(spec, g => g.Lobby);

        foreach (var who in new[] { "M", "N" })
        {
            var page = await table.Get(who, "/join");
            page.StatusCode.Should().Be(HttpStatusCode.Redirect, "{0} is in the game: the form is not for her", Table.Name(who));
            page.Headers.Location!.OriginalString.Should().Be(table.At);
        }

        (await table.Sees("S", "/join")).Commands
            .Should().Equal([new DrawnCommand(game.Join, Disabled: false, Reason: null)], "a stranger is still drawn the form");
    }

    [Theory]
    [MemberData(nameof(Games))]
    public async Task After_the_start_she_is_sent_to_the_game_all_the_same(string spec)
    {
        var (_, table) = await At(spec, g => g.Started);

        foreach (var who in new[] { "M", "N" })
        {
            var page = await table.Get(who, "/join");
            page.StatusCode.Should().Be(HttpStatusCode.Redirect, "she is not shown a disabled form of a game she is in");
            page.Headers.Location!.OriginalString.Should().Be(table.At);
            await IsSentToTheGame(table, await table.Post(who, "join", ("playerName", "Eva")));
        }

        table.Facts().Players.Should().Equal([("Martin", true), ("Nils", false)]);
        (await table.Post("S", "join", ("playerName", "Eva"))).StatusCode
            .Should().Be(HttpStatusCode.BadRequest, "a stranger's join is still answered by the lifecycle");
    }

    // --- What the resolver says -------------------------------------------------------------------

    /// <summary>
    /// The shell's refusal is not derived from the documents, and it does not contradict them:
    /// it is narrower. The resolver gives the host and a player the bare form of the join as a
    /// surface they have (they hold the player role and no surface of theirs composes the
    /// command), rendered, and taken by the lifecycle in a lobby. It never puts them ON it:
    /// they are on their lobby. A persona is a set of roles, and "has joined THIS game" is a
    /// fact of the instance that neither model holds; the shell holds it, in the cookie. Pinned
    /// here so that the day the Event Model says who joins (the join carries an identity), or
    /// the resolver stops giving a persona the bare form at an instance she is in, this test
    /// says that the shell's own rule can go.
    /// </summary>
    [Theory]
    [MemberData(nameof(Games))]
    public async Task The_resolver_gives_her_the_join_form_and_never_puts_her_on_it(string spec)
    {
        var (game, table) = await At(spec, g => g.Lobby);

        foreach (var (who, lobby) in new[] { ("M", "LobbyVärd"), ("N", "LobbySpelare") })
        {
            var resolved = table.Resolved(who);
            var form = resolved.Surfaces.Single(surface => surface.Kind == XmSurfaceKind.BareForm);
            form.Name.Should().Be(game.SliceOf(game.Join));
            form.Commands.Should().ContainSingle().Which.Should().Match<XmResolvedCommand>(
                c => c.Command == game.Join && c.Rendered && c.Enablement is XmEnablement.Taken, "the lobby is in view, and it takes a join");
            (resolved.Current?.Name).Should().Be(lobby, "the form is one she has, not where she is");
            resolved.Routed.Should().BeNull("a persona is routed nowhere");
        }
    }
}
