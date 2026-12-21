using System.Text.Json;
using MerEllerMindre.Web.Components.TankTillTusen;
using MerEllerMindre.Web.Infrastructure;
using MerEllerMindre.Web.Presentation;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.Http.HttpResults;
using Microsoft.AspNetCore.Mvc;
using TankTillTusen.Domain;
using TankOk = TankTillTusen.Domain.Ok<TankTillTusen.Domain.TankEvent[]>;

namespace MerEllerMindre.Web;

/// <summary>The DI services every Tank handler needs, bound as one <c>[AsParameters]</c> arg.</summary>
public record TankDeps(
    TankApplicationService Svc,
    PlayerIdentity Identity,
    IAntiforgery Antiforgery,
    Xm.XmCatalog Xm);

/// <summary>Everything a screen fragment needs to render, so RenderState takes one argument.
/// Refusal is the dry run (ADR 024): what the decider would answer to a command on this state,
/// the name of the rejection or null, so that a surface draws a command the decider would
/// refuse now disabled with its reason, without repeating the decider's rule.</summary>
public record TankRenderContext(
    Xm.Experience Experience,
    TankState State,
    Guid? Viewer,
    string Token,
    string JoinUrl,
    DateTimeOffset Now,
    Func<TankCommand, string?> Refusal,
    bool ShowJoinUrl = false)
{
    /// <summary>Who the viewer is and where the game is, as the xm resolver is asked (ADR 027).</summary>
    public Xmlang.XmSituation At { get; } = TankSurfaces.Situation(Experience, State, Viewer);
}

/// <summary>
/// Tänk Till Tusen (Countdown-style number game) HTTP endpoints, mounted under /tank-till-tusen —
/// parallel to MEM's /games and Blindbudet's /blindbudet, sharing the same static-SSR + htmx-poll
/// shell, PlayerIdentity cookie and antiforgery. Screens are RazorComponentResult fragments; the
/// create/join POSTs answer with HX-Redirect. No pack catalog — puzzles are generated per game.
/// A posted command is executed only for a viewer the surfaces draw it to (TankSurfaces.MaySend:
/// the answer of the xm resolver, ADR 027): the host for start and next, a player for a solution. A refused post executes nothing
/// and answers like an accepted one, with the poster's own screen (xm: "a rejected command
/// re-presents the issuing surface"), as a post without an identity always did.
/// </summary>
public static class TankEndpoints
{
    public static void MapTankEndpoints(this WebApplication app)
    {
        app.MapGet("/tank-till-tusen", GetCatalog);
        app.MapGet("/tank-till-tusen/om-spelet", () => new RazorComponentResult<TankOmSpelet>());
        app.MapGet("/tank-till-tusen/new", GetNew);
        app.MapPost("/tank-till-tusen", PostOpen);
        app.MapGet("/tank-till-tusen/{code}/join", GetJoin);
        app.MapPost("/tank-till-tusen/{code}/join", PostJoin);
        app.MapGet("/tank-till-tusen/{code}", GetGame);
        app.MapGet("/tank-till-tusen/{code}/state", GetState);
        app.MapPost("/tank-till-tusen/{code}/start", PostStart);
        app.MapPost("/tank-till-tusen/{code}/solution", PostSolution);
        app.MapPost("/tank-till-tusen/{code}/next", PostNext);
    }

    private static IResult GetCatalog() => new RazorComponentResult<TankCatalog>();

    private static IResult GetNew(string? difficulty, IAntiforgery antiforgery, HttpContext http)
    {
        var token = antiforgery.GetAndStoreTokens(http).RequestToken!;
        return new RazorComponentResult<TankHostForm>(new { Model = new TankHostFormVm(token, ParseDifficulty(difficulty).ToString()) });
    }

    /// <summary>The host form's fields, bound as one <c>[FromForm]</c> arg. Init-properties, not
    /// constructor params: the form mapper treats every constructor parameter as required, and a
    /// hand-post without difficulty/roundCount should fall back to defaults rather than 400.</summary>
    public record OpenForm
    {
        public string HostName { get; init; } = "";
        public string? Difficulty { get; init; }
        public int? RoundCount { get; init; }
    }

    private static IResult PostOpen([FromForm] OpenForm form, [AsParameters] TankDeps d, HttpContext http)
    {
        if (d.Xm.TankTillTusenExperience.Denial(Xm.Experience.Nowhere, nameof(OpenLobby)) is { } denial)
            return Results.BadRequest(denial);

        var result = d.Svc.Open(new OpenLobby(form.HostName, ParseDifficulty(form.Difficulty), form.RoundCount ?? Decider.DefaultRoundCount));
        if (result is not TankOk ok || ok.Value is not [LobbyOpened opened, ..])
            return Results.BadRequest(result is Err err ? Xm.Rejections.Copy(d.Xm.TankTillTusen, err.Error.Value) : "Något gick fel.");

        d.Identity.SetPlayer(http, opened.GameId, opened.HostPlayerId);
        http.Response.Headers["HX-Redirect"] = $"/tank-till-tusen/{opened.JoinCode:N}";
        return Results.Ok();
    }

    private static IResult GetJoin(string code, [AsParameters] TankDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        // xm defaults contract: JoinGame composes no view, so its form is transformer-defined.
        // The resolver says whether it is hers and whether the lifecycle takes it where the game
        // is: after the start it is drawn disabled, with the label of the rejection.
        var x = d.Xm.TankTillTusenExperience;
        var at = TankSurfaces.Situation(x, state, d.Identity.GetPlayer(http, gameId));
        // Somebody who is in the game already is not shown the form: she is sent to the game.
        if (TankSurfaces.AlreadyIn(at, state) is { } hers)
            return Results.Redirect(hers);
        if (x.BareForm(at, nameof(JoinGame)) is not { } form || form.Offer(TankSurfaces.JoinPath(state)) is not { } join)
            return Results.NotFound("Spelet hittades inte.");

        var hostName = state.Players.FirstOrDefault(p => p.IsHost)?.Name ?? "";
        return new RazorComponentResult<Components.Xm.CommandDefaultPage>(new
        {
            Title = $"Tänk Till Tusen: {join.Label}",
            LogoA = "Tänk Till ",
            LogoB = "Tusen",
            RolePill = join.Label,
            Heading = "Gå med i spelet",
            Sub = $"{hostName} (värd)",
            PostPath = join.Route,
            Token = d.Antiforgery.GetAndStoreTokens(http).RequestToken!,
            InputName = "playerName",
            InputLabel = TankSurfaces.Label(x.Xm, "JoinGame", "playerName"),
            SubmitLabel = join.Label,
            form.Surface,
            Command = join.Name,
            join.DisabledReason,
        });
    }

    private static IResult PostJoin(string code, [FromForm] string playerName, [AsParameters] TankDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        var x = d.Xm.TankTillTusenExperience;
        var at = TankSurfaces.Situation(x, state, d.Identity.GetPlayer(http, gameId));
        // Somebody who is in the game already does not join it again: nothing is executed,
        // her identity stays what it is, and she is sent to the game (TankSurfaces.AlreadyIn).
        if (TankSurfaces.AlreadyIn(at, state) is { } hers)
            return Xm.Routed.To(http, hers);
        if (x.Denial(at, nameof(JoinGame)) is { } denial)
            return Results.BadRequest(denial);

        var result = d.Svc.Execute(gameId, new JoinGame(state.JoinCode, playerName));
        if (result is not TankOk ok || ok.Value is not [PlayerJoined joined, ..])
            return Results.BadRequest(result is Err err ? Xm.Rejections.Copy(d.Xm.TankTillTusen, err.Error.Value) : "Något gick fel.");

        d.Identity.SetPlayer(http, gameId, joined.PlayerId);
        http.Response.Headers["HX-Redirect"] = $"/tank-till-tusen/{state.JoinCode:N}";
        return Results.Ok();
    }

    private static IResult GetGame(string code, [AsParameters] TankDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");
        // The unidentified viewer: the shell is for somebody who is in the game. A viewer
        // without a persona is sent to the bare form of the command she may send (ADR 027).
        if (TankSurfaces.RoutedTo(d.Xm.TankTillTusenExperience, state, d.Identity.GetPlayer(http, gameId)) is { } form)
            return Results.Redirect(form);
        return new RazorComponentResult<TankShell>(new { JoinCode = state.JoinCode, ShowJoinUrl = http.Request.Query.ContainsKey("url") });
    }

    private static IResult GetState(string code, [AsParameters] TankDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, _))
            return Results.NotFound("Spelet hittades inte.");

        // Any poll (waiting screen / a stuck puzzle screen) closes an expired round server-side.
        d.Svc.RunScoreGear(gameId);
        return Rendered(d.Svc.Load(gameId), d.Identity.GetPlayer(http, gameId), d, http);
    }

    private static IResult PostStart(string code, [AsParameters] TankDeps d, HttpContext http) =>
        Sent(code, d, http, state => new StartGame(state.GameId));

    /// <summary>
    /// The shared shape of a command that needs no typed input: resolve the game → form the
    /// command on its state → execute it only for a viewer who may send it → re-render. A
    /// refused post executes nothing and gets the poster's own screen, like an accepted one.
    /// </summary>
    private static IResult Sent(string code, TankDeps d, HttpContext http, Func<TankState, TankCommand> form)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        var viewer = d.Identity.GetPlayer(http, gameId);
        var command = form(state);
        if (TankSurfaces.MaySend(d.Xm.TankTillTusenExperience, state, viewer, command))
            d.Svc.Execute(gameId, command);
        return Rendered(d.Svc.Load(gameId), viewer, d, http);
    }

    private static IResult PostSolution(string code, [FromForm] string solution, [AsParameters] TankDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Spelet hittades inte.");

        var viewer = d.Identity.GetPlayer(http, gameId);
        if (TankSurfaces.Sender(d.Xm.TankTillTusenExperience, state, viewer, nameof(SubmitSolution)) is { } playerId && Parse(solution) is { } parsed)
            d.Svc.Execute(gameId, new SubmitSolution(gameId, playerId, state.CurrentRoundIndex, parsed));

        // Whether the build was valid or the timer just expired: close the round if it's ready.
        d.Svc.RunScoreGear(gameId);
        return Rendered(d.Svc.Load(gameId), viewer, d, http);
    }

    // The command the round results drew for the host is the command that is sent: one
    // function (TankSurfaces.Next) picks AskNextPuzzle or EndGame for both.
    private static IResult PostNext(string code, [AsParameters] TankDeps d, HttpContext http) =>
        Sent(code, d, http, TankSurfaces.Next);

    /// <summary>Trust boundary: an unknown/missing nivå falls back to Klassisk (the v1 behavior).</summary>
    private static Difficulty ParseDifficulty(string? value) =>
        Enum.TryParse<Difficulty>(value, ignoreCase: true, out var difficulty) ? difficulty : Difficulty.Klassisk;

    /// <summary>Parse the client's posted build (JSON: steps[] + answerIndex). Null = malformed.</summary>
    private static Solution? Parse(string json)
    {
        try
        {
            var dto = JsonSerializer.Deserialize<SolutionDto>(json, JsonSerializerOptions.Web);
            if (dto?.Steps is null)
                return null; // malformed post — a real client post always has steps (possibly empty)
            var steps = dto.Steps.Select(s => new Step(s.LeftIndex, (Operator)s.Op, s.RightIndex)).ToList();
            return new Solution(steps, dto.AnswerIndex);
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private sealed record SolutionDto(IReadOnlyList<StepDto>? Steps, int AnswerIndex);
    private sealed record StepDto(int LeftIndex, int Op, int RightIndex);

    private static string AbsoluteJoinUrl(HttpContext http, Guid joinCode) =>
        $"{http.Request.Scheme}://{http.Request.Host}/tank-till-tusen/{joinCode:N}/join";

    private static IResult Rendered(TankState state, Guid? viewer, TankDeps d, HttpContext http)
    {
        var x = d.Xm.TankTillTusenExperience;
        if (TankSurfaces.RoutedTo(x, state, viewer) is { } form)
            return Xm.Routed.To(http, form);

        var c = new TankRenderContext(
            x, state, viewer,
            d.Antiforgery.GetAndStoreTokens(http).RequestToken!,
            AbsoluteJoinUrl(http, state.JoinCode),
            d.Svc.Now,
            command => d.Svc.Refusal(state, command),
            http.Request.Query.ContainsKey("url"));
        // The Pussel surface opts out of the xm renderer: the räknartejp puzzle builder is a
        // hand-written idiom (xm finding 5), built around the answer. It is for a viewer the
        // resolver renders the answer to; every other screen, and Pussel for a viewer the
        // answer is withheld from, is drawn by SurfaceRenderer.
        return TankSurfaces.Select(c.State, c.Viewer) == "Pussel" && x.Composed(c.At, "Pussel", nameof(SubmitSolution)) is { Drawn: true }
            ? new RazorComponentResult<PuzzleScreen>(new { Model = TankSurfaces.Puzzle(c.State, c.Now, c.Token) })
            : new RazorComponentResult<Components.Xm.SurfaceRenderer>(new { Model = TankSurfaces.Screen(c) });
    }

    private static (Guid GameId, TankState State)? Resolve(TankApplicationService svc, string code)
    {
        if (!Guid.TryParse(code, out var joinCode))
            return null;
        var gameId = svc.ResolveJoinCode(joinCode);
        return gameId is null ? null : (gameId.Value, svc.Load(gameId.Value));
    }
}
