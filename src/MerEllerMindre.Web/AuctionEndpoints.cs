using System.Globalization;
using Blindbudet.Domain;
using MerEllerMindre.Web.Components.Blindbudet;
using MerEllerMindre.Web.Infrastructure;
using MerEllerMindre.Web.Presentation;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.Http.HttpResults;
using Microsoft.AspNetCore.Mvc;
using AuctionOk = Blindbudet.Domain.Ok<Blindbudet.Domain.AuctionEvent[]>;

namespace MerEllerMindre.Web;

/// <summary>The DI services every auction handler needs, bound as one <c>[AsParameters]</c> arg.</summary>
public record AuctionDeps(
    AuctionApplicationService Svc,
    PlayerIdentity Identity,
    IAntiforgery Antiforgery,
    Xm.XmCatalog Xm);

/// <summary>Everything a screen fragment needs to render, so RenderState takes one argument.
/// Refusal is the dry run (ADR 024): what the decider would answer to a command on this state,
/// the name of the rejection or null, so that a surface draws a command the decider would
/// refuse now disabled with its reason, without repeating the decider's rule.</summary>
public record AuctionRenderContext(
    Xm.Experience Experience,
    AuctionState State,
    Guid? Viewer,
    string Token,
    string JoinUrl,
    Func<AuctionCommand, string?> Refusal,
    bool ShowJoinUrl = false)
{
    /// <summary>Who the viewer is and where the auction is, as the xm resolver is asked (ADR 027).</summary>
    public Xmlang.XmSituation At { get; } = AuctionSurfaces.Situation(Experience, State, Viewer);
}

/// <summary>
/// Blindbudet (sealed-bid auction) HTTP endpoints, mounted under /blindbudet — parallel to
/// MEM's /games GameEndpoints, sharing the same static-SSR + htmx-polling shell, PlayerIdentity
/// cookie and antiforgery. Screens are RazorComponentResult fragments swapped into #screen; the
/// create/join POSTs answer with HX-Redirect to the auction shell.
/// A posted command is executed only for a viewer the surfaces draw it to (AuctionSurfaces.MaySend:
/// the answer of the xm resolver, ADR 027): the host for start and next, a player for a bid. A refused post executes nothing
/// and answers like an accepted one, with the poster's own screen (xm: "a rejected command
/// re-presents the issuing surface"), as a post without an identity always did.
/// </summary>
public static class AuctionEndpoints
{
    public static void MapAuctionEndpoints(this WebApplication app)
    {
        app.MapGet("/blindbudet", GetCatalog);
        app.MapGet("/blindbudet/new/{packId}", GetNew);
        app.MapPost("/blindbudet", PostOpen);
        app.MapGet("/blindbudet/{code}/join", GetJoin);
        app.MapPost("/blindbudet/{code}/join", PostJoin);
        app.MapGet("/blindbudet/{code}", GetGame);
        app.MapGet("/blindbudet/{code}/state", GetState);
        app.MapPost("/blindbudet/{code}/start", PostStart);
        app.MapPost("/blindbudet/{code}/bid", PostBid);
        app.MapPost("/blindbudet/{code}/next", PostNext);
    }

    private static IResult GetCatalog(FileSystemAuctionPackCatalog catalog)
    {
        var packs = catalog.Packs
            .Select(p => new AuctionPackVm(p.PackId, p.Name, p.LotCount))
            .ToList();
        return new RazorComponentResult<AuctionCatalog>(new { Model = new AuctionCatalogVm(packs) });
    }

    private static IResult GetNew(string packId, FileSystemAuctionPackCatalog catalog, [AsParameters] AuctionDeps d, HttpContext http)
    {
        var spec = d.Xm.Blindbudet;
        if (catalog.Find(packId) is not { } pack)
            return Results.NotFound(Xm.Rejections.Copy(spec, nameof(AuctionPackNotFound)));

        var token = d.Antiforgery.GetAndStoreTokens(http).RequestToken!;
        // xm defaults contract: OpenAuction composes no view, so its form is transformer-defined.
        return new RazorComponentResult<Components.Xm.CommandDefaultPage>(new
        {
            Title = $"BlindBudet: {AuctionSurfaces.Label(spec, "OpenAuction")}",
            LogoA = "Blind",
            LogoB = "Budet",
            RolePill = AuctionSurfaces.Label(spec, "Värd"),
            Heading = AuctionSurfaces.Label(spec, "OpenAuction"),
            Sub = pack.Name,
            PostPath = "/blindbudet",
            Token = token,
            Hidden = (IReadOnlyDictionary<string, string>)new Dictionary<string, string> { ["packId"] = pack.PackId },
            InputName = "hostName",
            InputLabel = AuctionSurfaces.Label(spec, "OpenAuction", "hostName"),
            SubmitLabel = AuctionSurfaces.Label(spec, "OpenAuction"),
        });
    }

    private static IResult PostOpen([FromForm] string packId, [FromForm] string hostName, [AsParameters] AuctionDeps d, HttpContext http)
    {
        if (d.Xm.BlindbudetExperience.Denial(Xm.Experience.Nowhere, nameof(OpenAuction)) is { } denial)
            return Results.BadRequest(denial);

        var result = d.Svc.Open(new OpenAuction(hostName, packId));
        if (result is not AuctionOk ok || ok.Value is not [AuctionOpened opened, ..])
            return Results.BadRequest(result is Err err ? Xm.Rejections.Copy(d.Xm.Blindbudet, err.Error.Value) : "Något gick fel.");

        d.Identity.SetPlayer(http, opened.GameId, opened.HostPlayerId);
        http.Response.Headers["HX-Redirect"] = $"/blindbudet/{opened.JoinCode:N}";
        return Results.Ok();
    }

    private static IResult GetJoin(string code, [AsParameters] AuctionDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Auktionen hittades inte.");

        // xm defaults contract: JoinAuction composes no view, so its form is transformer-defined.
        // The resolver says whether it is hers and whether the lifecycle takes it where the game
        // is: after the start it is drawn disabled, with the label of the rejection.
        var x = d.Xm.BlindbudetExperience;
        var at = AuctionSurfaces.Situation(x, state, d.Identity.GetPlayer(http, gameId));
        // Somebody who is in the auction already is not shown the form: she is sent to the auction.
        if (AuctionSurfaces.AlreadyIn(at, state) is { } hers)
            return Results.Redirect(hers);
        if (x.BareForm(at, nameof(JoinAuction)) is not { } form || form.Offer(AuctionSurfaces.JoinPath(state)) is not { } join)
            return Results.NotFound("Auktionen hittades inte.");

        var hostName = state.Players.FirstOrDefault(p => p.IsHost)?.Name ?? "";
        return new RazorComponentResult<Components.Xm.CommandDefaultPage>(new
        {
            Title = $"BlindBudet: {join.Label}",
            LogoA = "Blind",
            LogoB = "Budet",
            RolePill = join.Label,
            Heading = "Gå med i auktionen",
            Sub = $"{hostName} (värd)",
            PostPath = join.Route,
            Token = d.Antiforgery.GetAndStoreTokens(http).RequestToken!,
            InputName = "playerName",
            InputLabel = AuctionSurfaces.Label(x.Xm, "JoinAuction", "playerName"),
            SubmitLabel = join.Label,
            form.Surface,
            Command = join.Name,
            join.DisabledReason,
        });
    }

    private static IResult PostJoin(string code, [FromForm] string playerName, [AsParameters] AuctionDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Auktionen hittades inte.");

        var x = d.Xm.BlindbudetExperience;
        var at = AuctionSurfaces.Situation(x, state, d.Identity.GetPlayer(http, gameId));
        // Somebody who is in the auction already does not join it again: nothing is executed,
        // her identity stays what it is, and she is sent to the auction (AuctionSurfaces.AlreadyIn).
        if (AuctionSurfaces.AlreadyIn(at, state) is { } hers)
            return Xm.Routed.To(http, hers);
        if (x.Denial(at, nameof(JoinAuction)) is { } denial)
            return Results.BadRequest(denial);

        var result = d.Svc.Execute(gameId, new JoinAuction(state.JoinCode, playerName));
        if (result is not AuctionOk ok || ok.Value is not [PlayerJoined joined, ..])
            return Results.BadRequest(result is Err err ? Xm.Rejections.Copy(d.Xm.Blindbudet, err.Error.Value) : "Något gick fel.");

        d.Identity.SetPlayer(http, gameId, joined.PlayerId);
        http.Response.Headers["HX-Redirect"] = $"/blindbudet/{state.JoinCode:N}";
        return Results.Ok();
    }

    private static IResult GetGame(string code, [AsParameters] AuctionDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Auktionen hittades inte.");
        // The unidentified viewer: the shell is for somebody who is in the game. A viewer
        // without a persona is sent to the bare form of the command she may send (ADR 027).
        if (AuctionSurfaces.RoutedTo(d.Xm.BlindbudetExperience, state, d.Identity.GetPlayer(http, gameId)) is { } form)
            return Results.Redirect(form);
        return new RazorComponentResult<AuctionShell>(new { JoinCode = state.JoinCode, ShowJoinUrl = http.Request.Query.ContainsKey("url") });
    }

    private static IResult GetState(string code, [AsParameters] AuctionDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Auktionen hittades inte.");
        return Rendered(state, d.Identity.GetPlayer(http, gameId), d, http);
    }

    private static IResult PostStart(string code, [AsParameters] AuctionDeps d, HttpContext http) =>
        Sent(code, d, http, state => new StartAuction(state.GameId));

    /// <summary>
    /// The shared shape of a command that needs no typed input: resolve the auction → form the
    /// command on its state → execute it only for a viewer who may send it → re-render. A
    /// refused post executes nothing and gets the poster's own screen, like an accepted one.
    /// </summary>
    private static IResult Sent(string code, AuctionDeps d, HttpContext http, Func<AuctionState, AuctionCommand> form)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Auktionen hittades inte.");

        var viewer = d.Identity.GetPlayer(http, gameId);
        var command = form(state);
        if (AuctionSurfaces.MaySend(d.Xm.BlindbudetExperience, state, viewer, command))
            d.Svc.Execute(gameId, command);
        return Rendered(d.Svc.Load(gameId), viewer, d, http);
    }

    private static IResult PostBid(string code, [FromForm] string amount, [AsParameters] AuctionDeps d, HttpContext http)
    {
        if (Resolve(d.Svc, code) is not var (gameId, state))
            return Results.NotFound("Auktionen hittades inte.");

        var viewer = d.Identity.GetPlayer(http, gameId);
        if (AuctionSurfaces.Sender(d.Xm.BlindbudetExperience, state, viewer, nameof(PlaceBid)) is { } playerId && decimal.TryParse(amount, NumberStyles.Number, CultureInfo.InvariantCulture, out var bid))
        {
            d.Svc.Execute(gameId, new PlaceBid(gameId, playerId, state.CurrentLotIndex, bid));
            d.Svc.RunRevealGear(gameId);
        }
        return Rendered(d.Svc.Load(gameId), viewer, d, http);
    }

    // The command the round results drew for the host is the command that is sent: one
    // function (AuctionSurfaces.Next) picks AskNextLot or EndAuction for both.
    private static IResult PostNext(string code, [AsParameters] AuctionDeps d, HttpContext http) =>
        Sent(code, d, http, AuctionSurfaces.Next);

    private static string AbsoluteJoinUrl(HttpContext http, Guid joinCode) =>
        $"{http.Request.Scheme}://{http.Request.Host}/blindbudet/{joinCode:N}/join";

    private static IResult Rendered(AuctionState state, Guid? viewer, AuctionDeps d, HttpContext http)
    {
        var x = d.Xm.BlindbudetExperience;
        if (AuctionSurfaces.RoutedTo(x, state, viewer) is { } form)
            return Xm.Routed.To(http, form);

        var context = new AuctionRenderContext(
            x, state, viewer,
            d.Antiforgery.GetAndStoreTokens(http).RequestToken!,
            AbsoluteJoinUrl(http, state.JoinCode),
            command => d.Svc.Refusal(state, command),
            http.Request.Query.ContainsKey("url"));
        return new RazorComponentResult<Components.Xm.SurfaceRenderer>(new { Model = AuctionSurfaces.Screen(context) });
    }

    private static (Guid GameId, AuctionState State)? Resolve(AuctionApplicationService svc, string code)
    {
        if (!Guid.TryParse(code, out var joinCode))
            return null;
        var gameId = svc.ResolveJoinCode(joinCode);
        return gameId is null ? null : (gameId.Value, svc.Load(gameId.Value));
    }
}
