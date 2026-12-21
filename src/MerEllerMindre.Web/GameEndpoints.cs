using System.Globalization;
using MerEllerMindre.Domain;
using MerEllerMindre.Web.Components;
using MerEllerMindre.Web.Components.Screens;
using MerEllerMindre.Web.Infrastructure;
using MerEllerMindre.Web.Presentation;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.Http.HttpResults;
using Microsoft.AspNetCore.Mvc;
using DomainOk = MerEllerMindre.Domain.Ok<MerEllerMindre.Domain.GameEvent[]>;

namespace MerEllerMindre.Web;

/// <summary>
/// The DI services every game handler needs, bundled so handlers bind them with one
/// <c>[AsParameters]</c> parameter instead of five. ASP.NET resolves each member from DI.
/// </summary>
public record GameDeps(
    GameApplicationService Svc,
    PlayerIdentity Identity,
    LogoCatalog Logos,
    IAntiforgery Antiforgery,
    Xm.XmCatalog Xm);

/// <summary>Everything a screen fragment needs to render, so RenderState takes one argument.
/// Refusal is the dry run (ADR 024): what the decider would answer to a command on this state,
/// the name of the rejection or null, so that a surface draws a command the decider would
/// refuse now disabled with its reason, without repeating the decider's rule.</summary>
public record RenderContext(
    Xm.Experience Experience,
    GameState State,
    Guid? Viewer,
    string Token,
    string JoinUrl,
    Func<string, string?> ResolveLogo,
    Func<GameCommand, string?> Refusal,
    bool ShowJoinUrl = false)
{
    /// <summary>Who the viewer is and where the game is, as the xm resolver is asked (ADR 027).</summary>
    public Xmlang.XmSituation At { get; } = GameSurfaces.Situation(Experience, State, Viewer);
}

/// <summary>
/// All game HTTP endpoints. POSTs require the antiforgery token (htmx posts the hidden form
/// field); GET pages mint + store it. Player identity is a per-game encrypted cookie. Screens
/// are returned as RazorComponentResult fragments (static SSR) swapped into #screen by htmx;
/// the create/join POSTs answer with HX-Redirect to the lobby shell instead.
/// A posted command is executed only for a viewer the surfaces draw it to (GameSurfaces.MaySend:
/// the answer of the xm resolver, ADR 027): the host for start and next, a player for a direction or a difference. A refused post executes nothing
/// and answers like an accepted one, with the poster's own screen (xm: "a rejected command
/// re-presents the issuing surface"), as a post without an identity always did.
/// </summary>
public static class GameEndpoints
{
    // Web-only "new pack" markers: drop a slug here when its deck stops being new.
    static readonly HashSet<string> NewPacks = new(StringComparer.Ordinal)
        { "loggor-mini-1", "hundraser-mini", "elbil-mini", "fotboll-mini" };

    public static void MapGameEndpoints(this WebApplication app)
    {
        app.MapGet("/", GetCatalog);
        app.MapGet("/om-spelet", () => new RazorComponentResult<OmSpelet>());
        app.MapGet("/om-mig", () => new RazorComponentResult<OmMig>());
        app.MapGet("/spel-som-0-100", () => new RazorComponentResult<SpelSom0100>());
        app.MapGet("/lev-som-du-lar", () => new RazorComponentResult<LevSomDuLar>());
        app.MapGet("/fragespel-online", () => new RazorComponentResult<FragespelOnline>());
        app.MapGet("/spel-som-more-or-less", () => new RazorComponentResult<SpelSomMoreOrLess>());
        app.MapGet("/hund-fragesport-tillsammans", () => new RazorComponentResult<HundFragesport>());
        app.MapGet("/elbil-fragesport-tillsammans", () => new RazorComponentResult<ElbilFragesport>());
        app.MapGet("/fotboll-fragesport-tillsammans", () => new RazorComponentResult<FotbollFragesport>());
        app.MapGet("/404", () => new RazorComponentResult<Components.NotFound>());
        app.MapGet("/sitemap.xml", GetSitemap);
        app.MapGet("/games/new/{packId}", GetNewGame);
        app.MapPost("/games", PostGame);
        app.MapGet("/games/{code}/join", GetJoin);
        app.MapPost("/games/{code}/join", PostJoin);
        app.MapGet("/games/{code}", GetGame);
        app.MapGet("/games/{code}/state", GetState);
        app.MapPost("/games/{code}/start", PostStart);
        app.MapPost("/games/{code}/direction", PostDirection);
        app.MapGet("/games/{code}/difference", GetDifference);
        app.MapPost("/games/{code}/difference", PostDifference);
        app.MapPost("/games/{code}/next", PostNext);
    }

    private static IResult GetCatalog(FileSystemQuestionPackCatalog catalog)
    {
        var packs = catalog.Packs
            .Select(p => new PackVm(p.PackId, p.Name, p.QuestionCount, NewPacks.Contains(p.PackId)))
            .OrderBy(p => p.PackId switch
            {
                "familj" => 0,
                "alla-aldrar" => 1,
                "mer-eller-mindre" => 2,
                _ => p.IsNew ? 3 : 4,
            })
            .ToList();
        return new RazorComponentResult<QuizCatalog>(new { Model = new CatalogVm(packs) });
    }

    private static IResult GetSitemap(FileSystemQuestionPackCatalog catalog, HttpContext http)
    {
        var root = $"{http.Request.Scheme}://{http.Request.Host}";
        var urls = new List<string> { "/", "/om-spelet", "/om-mig", "/spel-som-0-100", "/lev-som-du-lar", "/fragespel-online", "/spel-som-more-or-less", "/hund-fragesport-tillsammans", "/elbil-fragesport-tillsammans", "/fotboll-fragesport-tillsammans", "/tank-till-tusen", "/tank-till-tusen/om-spelet" };
        urls.AddRange(catalog.Packs.Select(p => $"/games/new/{p.PackId}"));
        var body = string.Concat(urls.Select(u =>
            $"<url><loc>{System.Security.SecurityElement.Escape(root + u)}</loc></url>"));
        var xml = $"""<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{body}</urlset>""";
        return Results.Text(xml, "application/xml");
    }

    private static IResult GetNewGame(string packId, FileSystemQuestionPackCatalog catalog, IAntiforgery antiforgery, HttpContext http)
    {
        if (catalog.Find(packId) is not { } pack)
            return Results.NotFound("Frågepaketet hittades inte.");

        var token = antiforgery.GetAndStoreTokens(http).RequestToken!;
        return new RazorComponentResult<HostForm>(new { Model = new HostFormVm(pack.PackId, pack.Name, token, Decider.DefaultRoundCount(pack.PackId)) });
    }

    /// <summary>The host form's fields, bound as one <c>[FromForm]</c> arg. Init-properties, not
    /// constructor params: the form mapper treats every constructor parameter as required, and a
    /// hand-post without roundCount should fall back to the pack default rather than 400.</summary>
    public record OpenForm
    {
        public string QuestionPackId { get; init; } = "";
        public string HostName { get; init; } = "";
        public int? RoundCount { get; init; }
    }

    private static IResult PostGame([FromForm] OpenForm form, [AsParameters] GameDeps d, HttpContext http)
    {
        if (d.Xm.MerEllerMindreExperience.Denial(Xm.Experience.Nowhere, nameof(OpenLobby)) is { } denial)
            return Results.BadRequest(denial);

        var result = d.Svc.Open(new OpenLobby(form.HostName, form.QuestionPackId, form.RoundCount ?? Decider.DefaultRoundCount(form.QuestionPackId)));
        if (result is not DomainOk ok || ok.Value is not [LobbyOpened opened, ..])
            return Results.BadRequest(result is Err err ? Xm.Rejections.Copy(d.Xm.MerEllerMindre, err.Error.Value) : "Något gick fel.");

        d.Identity.SetPlayer(http, opened.GameId, opened.HostPlayerId);
        http.Response.Headers["HX-Redirect"] = $"/games/{opened.JoinCode:N}";
        return Results.Ok();
    }

    private static IResult GetJoin(string code, [AsParameters] GameDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        // xm defaults contract: JoinGame composes no view, so its form is transformer-defined.
        // The resolver says whether it is hers and whether the lifecycle takes it where the game
        // is: after the start it is drawn disabled, with the label of the rejection.
        var x = d.Xm.MerEllerMindreExperience;
        var at = GameSurfaces.Situation(x, state, d.Identity.GetPlayer(http, gameId));
        // Somebody who is in the game already is not shown the form: she is sent to the game.
        if (GameSurfaces.AlreadyIn(at, state) is { } hers)
            return Results.Redirect(hers);
        if (x.BareForm(at, nameof(JoinGame)) is not { } form || form.Offer(GameSurfaces.JoinPath(state)) is not { } join)
            return Results.NotFound("Spelet hittades inte.");

        var hostName = state.Players.FirstOrDefault(p => p.IsHost)?.Name ?? "";
        return new RazorComponentResult<Components.Xm.CommandDefaultPage>(new
        {
            Title = $"Mer eller Mindre: {join.Label}",
            LogoA = "Mer eller ",
            LogoB = "Mindre",
            RolePill = join.Label,
            Heading = "Gå med i spelet",
            Sub = $"{hostName} (värd)",
            PostPath = join.Route,
            Token = d.Antiforgery.GetAndStoreTokens(http).RequestToken!,
            InputName = "playerName",
            InputLabel = GameSurfaces.Label(x.Xm, "JoinGame", "playerName"),
            SubmitLabel = join.Label,
            form.Surface,
            Command = join.Name,
            join.DisabledReason,
        });
    }

    private static IResult PostJoin(string code, [FromForm] string playerName, [AsParameters] GameDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        var x = d.Xm.MerEllerMindreExperience;
        var at = GameSurfaces.Situation(x, state, d.Identity.GetPlayer(http, gameId));
        // Somebody who is in the game already does not join it again: nothing is executed,
        // her identity stays what it is, and she is sent to the game (GameSurfaces.AlreadyIn).
        if (GameSurfaces.AlreadyIn(at, state) is { } hers)
            return Xm.Routed.To(http, hers);
        if (x.Denial(at, nameof(JoinGame)) is { } denial)
            return Results.BadRequest(denial);

        var result = d.Svc.Execute(gameId, new JoinGame(state.JoinCode, playerName));
        if (result is not DomainOk ok || ok.Value is not [PlayerJoined joined, ..])
            return Results.BadRequest(result is Err err ? Xm.Rejections.Copy(d.Xm.MerEllerMindre, err.Error.Value) : "Något gick fel.");

        d.Identity.SetPlayer(http, gameId, joined.PlayerId);
        http.Response.Headers["HX-Redirect"] = $"/games/{state.JoinCode:N}";
        return Results.Ok();
    }

    private static IResult GetGame(string code, [AsParameters] GameDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");
        // The unidentified viewer: the shell is for somebody who is in the game. A viewer
        // without a persona is sent to the bare form of the command she may send (ADR 027).
        if (GameSurfaces.RoutedTo(d.Xm.MerEllerMindreExperience, state, d.Identity.GetPlayer(http, gameId)) is { } form)
            return Results.Redirect(form);
        return new RazorComponentResult<GameShell>(new { JoinCode = state.JoinCode, ShowJoinUrl = http.Request.Query.ContainsKey("url") });
    }

    private static IResult GetState(string code, [AsParameters] GameDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");
        return Rendered(state, d.Identity.GetPlayer(http, gameId), d, http);
    }

    private static IResult PostStart(string code, [AsParameters] GameDeps d, HttpContext http) =>
        Sent(code, d, http, state => new StartGame(state.GameId));

    /// <summary>
    /// The shared shape of a command that needs no typed input: resolve the game → form the
    /// command on its state → execute it only for a viewer who may send it → re-render. A
    /// refused post executes nothing and gets the poster's own screen, like an accepted one.
    /// </summary>
    private static IResult Sent(string code, GameDeps d, HttpContext http, Func<GameState, GameCommand> form)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        var viewer = d.Identity.GetPlayer(http, gameId);
        var command = form(state);
        if (GameSurfaces.MaySend(d.Xm.MerEllerMindreExperience, state, viewer, command))
            d.Svc.Execute(gameId, command);
        return Rendered(d.Svc.Load(gameId), viewer, d, http);
    }

    /// <summary>One of the two answers to a question: the command it is, and how its form
    /// value is parsed and submitted for (gameId, playerId).</summary>
    private sealed record Guess(string Command, Action<Guid, Guid> Submit);

    /// <summary>The shared guess-post shape: resolve game → the viewer as its sender → submit →
    /// re-render. The two stages differ only in how the form value parses into a command + gear.</summary>
    private static IResult PostGuess(string code, GameDeps d, HttpContext http, Guess guess)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        var viewer = d.Identity.GetPlayer(http, gameId);
        if (GameSurfaces.Sender(d.Xm.MerEllerMindreExperience, state, viewer, guess.Command) is { } playerId)
            guess.Submit(gameId, playerId);
        return Rendered(d.Svc.Load(gameId), viewer, d, http);
    }

    private static IResult PostDirection(string code, [FromForm] string direction, [AsParameters] GameDeps d, HttpContext http) =>
        PostGuess(code, d, http, new Guess(nameof(SubmitDirection), (gameId, playerId) =>
        {
            if (!Enum.TryParse<Direction>(direction, out var dir))
                return;
            d.Svc.Execute(gameId, new SubmitDirection(gameId, playerId, dir));
            d.Svc.RunRevealDirectionGear(gameId);
        }));

    // Mellansteg → slider: render the stage-2 question once the direction is revealed, to a
    // viewer who may answer it. Anybody else gets her own screen for the state as it is.
    private static IResult GetDifference(string code, [AsParameters] GameDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        var viewer = d.Identity.GetPlayer(http, gameId);
        var x = d.Xm.MerEllerMindreExperience;
        if (!ReadyForDifference(state) || x.Composed(GameSurfaces.Situation(x, state, viewer), "Skillnadsfråga", nameof(SubmitDifference)) is not { Drawn: true })
            return Rendered(state, viewer, d, http);

        var token = d.Antiforgery.GetAndStoreTokens(http).RequestToken!;
        return new RazorComponentResult<QuestionScreen>(new { Model = GameSurfaces.Question(state, token, QuestionStage.Difference, d.Logos.UrlFor) });
    }

    // The stage-2 slider is only valid on a started game whose direction is revealed but not yet scored.
    private static bool ReadyForDifference(GameState state)
    {
        var i = state.CurrentQuestionIndex;
        return state.Phase == GamePhase.Started && state.DirectionRevealed(i) && !state.Questions[i].Scored;
    }

    private static IResult PostDifference(string code, [FromForm] string guessedDifference, [AsParameters] GameDeps d, HttpContext http) =>
        PostGuess(code, d, http, new Guess(nameof(SubmitDifference), (gameId, playerId) =>
        {
            if (!decimal.TryParse(guessedDifference, NumberStyles.Number, CultureInfo.InvariantCulture, out var diff))
                return;
            d.Svc.Execute(gameId, new SubmitDifference(gameId, playerId, diff));
            d.Svc.RunScoreDifferenceGear(gameId);
        }));

    // The command the round results drew for the host is the command that is sent: one
    // function (GameSurfaces.Next) picks AskNextQuestion or EndGame for both.
    private static IResult PostNext(string code, [AsParameters] GameDeps d, HttpContext http) =>
        Sent(code, d, http, GameSurfaces.Next);

    /// <summary>
    /// The absolute join URL the host's QR encodes. Behind fly's edge ForwardedHeaders makes
    /// Scheme=https and Host the public hostname, so the QR is scannable over the internet.
    /// </summary>
    private static string AbsoluteJoinUrl(HttpContext http, Guid joinCode) =>
        $"{http.Request.Scheme}://{http.Request.Host}/games/{joinCode:N}/join";

    private static IResult Rendered(GameState state, Guid? viewer, GameDeps d, HttpContext http)
    {
        var x = d.Xm.MerEllerMindreExperience;
        if (GameSurfaces.RoutedTo(x, state, viewer) is { } form)
            return Xm.Routed.To(http, form);

        var c = new RenderContext(
            x, state, viewer,
            d.Antiforgery.GetAndStoreTokens(http).RequestToken!,
            AbsoluteJoinUrl(http, state.JoinCode),
            d.Logos.UrlFor,
            command => d.Svc.Refusal(state, command),
            http.Request.Query.ContainsKey("url"));
        // Riktningsfråga + Riktningsavslöjande opt out of the xm renderer: the ▲/▼ picker and
        // the mellansteg tap-through are hand-written idioms (xm findings 5 + 8), built around
        // the answer. They are for a viewer the resolver renders the answer to (the tap-through
        // leads to Skillnadsfråga, so it is hers who is drawn the difference there); every other
        // screen, and these two for a viewer the answer is withheld from, is drawn by SurfaceRenderer.
        return GameSurfaces.Select(c.State, c.Viewer) switch
        {
            "Riktningsfråga" when x.Composed(c.At, "Riktningsfråga", nameof(SubmitDirection)) is { Drawn: true } => new RazorComponentResult<QuestionScreen>(new { Model = GameSurfaces.Question(c.State, c.Token, QuestionStage.Direction, c.ResolveLogo) }),
            "Riktningsavslöjande" when x.Composed(c.At, "Skillnadsfråga", nameof(SubmitDifference)) is { Drawn: true } => new RazorComponentResult<DirectionResultsScreen>(new { Model = GameSurfaces.DirectionResults(c.State, c.Viewer, c.ResolveLogo) }),
            _ => new RazorComponentResult<Components.Xm.SurfaceRenderer>(new { Model = GameSurfaces.Screen(c) }),
        };
    }

    private static (Guid GameId, GameState State)? Resolve(GameApplicationService svc, string code)
    {
        if (!Guid.TryParse(code, out var joinCode))
            return null;
        var gameId = svc.ResolveJoinCode(joinCode);
        return gameId is null ? null : (gameId.Value, svc.Load(gameId.Value));
    }
}
