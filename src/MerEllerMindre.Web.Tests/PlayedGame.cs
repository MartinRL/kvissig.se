using System.Net;
using System.Text.RegularExpressions;
using AwesomeAssertions;
using Emlang;
using MerEllerMindre.Web.Infrastructure;
using MerEllerMindre.Web.Xm;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using Xmlang;

namespace MerEllerMindre.Web.Tests;

/// <summary>One command as a rendered fragment draws it: read off the form that carries
/// <c>data-command</c>, its submit button, and the reason tied to it when it is disabled.</summary>
internal sealed record DrawnCommand(string Name, bool Disabled, string? Reason);

/// <summary>
/// What a rendered fragment shows, read through the two data attributes and nothing else:
/// <c>data-surface</c> on the wrapper says which surface it is, and every form that carries
/// <c>data-command</c> is a command drawn to the viewer. The four hand-written screens carry
/// the same two attributes, so a test reads what is rendered and not what a function says.
/// </summary>
internal sealed record Drawn(string? Surface, IReadOnlyList<DrawnCommand> Commands)
{
    private static readonly Regex SurfaceRx = new("data-surface=\"([^\"]+)\"", RegexOptions.Compiled);
    private static readonly Regex FormRx =
        new("<form\\b[^>]*\\bdata-command=\"([^\"]+)\"[^>]*>(.*?)</form>", RegexOptions.Compiled | RegexOptions.Singleline);
    private static readonly Regex DisabledRx = new("<button\\b[^>]*\\sdisabled[\\s>=]", RegexOptions.Compiled);

    public static Drawn Of(string html)
    {
        var decoded = WebUtility.HtmlDecode(html);
        var surfaces = SurfaceRx.Matches(decoded).Select(match => match.Groups[1].Value).Distinct().ToList();
        surfaces.Count.Should().BeLessThanOrEqualTo(1, "a fragment is one surface");
        return new Drawn(surfaces.SingleOrDefault(), [.. FormRx.Matches(decoded).Select(form => Command(decoded, form))]);
    }

    private static DrawnCommand Command(string decoded, Match form)
    {
        var name = form.Groups[1].Value;
        var reason = Regex.Match(decoded, $"id=\"why-not-{Regex.Escape(name)}\"[^>]*>([^<]*)<");
        return new DrawnCommand(name, DisabledRx.IsMatch(form.Groups[2].Value), reason.Success ? reason.Groups[1].Value.Trim() : null);
    }
}

/// <summary>What a test reads off the domain state of a game: its phase, and who is in it.</summary>
internal sealed record Facts(string Phase, IReadOnlyList<(string Name, bool IsHost)> Players);

/// <summary>
/// One of the three games as a test plays it over HTTP: where it lives, how it is opened, the
/// commands of its Event Model by what they do, how an answer is posted, and how its domain
/// state is read. The stub decks of <see cref="TestAppFactory"/> make every game two rounds.
/// </summary>
internal sealed record PlayedGame(
    string Spec,
    XmSpec Xm,
    EmSpec Em,
    string Root,
    string HostForm,
    (string Key, string Value)[] OpenFields,
    string Open,
    string Join,
    string Start,
    string Next,
    string End,
    string Card,
    IReadOnlyDictionary<string, (string Action, string Field, string Value)> Answers,
    Func<IServiceProvider, Guid, Facts> Read)
{
    private static readonly XmCatalog Catalog = new(Path.Combine(AppContext.BaseDirectory, "specs"));

    // The stub puzzles of TestAppFactory: 0 × 1 is an exact hit. Operator wire order Add=0 .. Mul=2.
    private const string Hit = """{"steps":[{"leftIndex":0,"op":2,"rightIndex":1}],"answerIndex":2}""";

    public static IReadOnlyList<string> Specs { get; } = ["blindbudet", "tank-till-tusen", "mer-eller-mindre"];

    public static PlayedGame Of(string spec) => spec switch
    {
        "blindbudet" => new(
            spec, Catalog.Blindbudet, Catalog.BlindbudetModel,
            "/blindbudet", "/blindbudet/new/testauktion", [("packId", "testauktion")],
            "OpenAuction", "JoinAuction", "StartAuction", "AskNextLot", "EndAuction", "Budgivning",
            new Dictionary<string, (string, string, string)> { ["PlaceBid"] = ("bid", "amount", "8000") },
            (services, code) =>
            {
                var service = services.GetRequiredService<AuctionApplicationService>();
                var state = service.Load(service.ResolveJoinCode(code)!.Value);
                return new Facts(state.Phase.ToString(), [.. state.Players.Select(p => (p.Name, p.IsHost))]);
            }),
        "tank-till-tusen" => new(
            spec, Catalog.TankTillTusen, Catalog.TankTillTusenModel,
            "/tank-till-tusen", "/tank-till-tusen/new", [("difficulty", "klassisk")],
            "OpenLobby", "JoinGame", "StartGame", "AskNextPuzzle", "EndGame", "Pussel",
            new Dictionary<string, (string, string, string)> { ["SubmitSolution"] = ("solution", "solution", Hit) },
            (services, code) =>
            {
                var service = services.GetRequiredService<TankApplicationService>();
                var state = service.Load(service.ResolveJoinCode(code)!.Value);
                return new Facts(state.Phase.ToString(), [.. state.Players.Select(p => (p.Name, p.IsHost))]);
            }),
        "mer-eller-mindre" => new(
            spec, Catalog.MerEllerMindre, Catalog.MerEllerMindreModel,
            "/games", "/games/new/alla-aldrar", [("questionPackId", "alla-aldrar")],
            "OpenLobby", "JoinGame", "StartGame", "AskNextQuestion", "EndGame", "Riktningsfråga",
            new Dictionary<string, (string, string, string)>
            {
                ["SubmitDirection"] = ("direction", "direction", "Mer"),
                ["SubmitDifference"] = ("difference", "guessedDifference", "0.4"),
            },
            (services, code) =>
            {
                var service = services.GetRequiredService<GameApplicationService>();
                var state = service.Load(service.ResolveJoinCode(code)!.Value);
                return new Facts(state.Phase.ToString(), [.. state.Players.Select(p => (p.Name, p.IsHost))]);
            }),
        _ => throw new ArgumentOutOfRangeException(nameof(spec), spec, "not a game"),
    };

    /// <summary>The acts of one round between the host M and the player N, in the order they
    /// happen: each answer by both, and the gear the last one fires. Mer eller Mindre has the
    /// two-stage round.</summary>
    public string Round => Spec switch
    {
        "blindbudet" => "PlaceBid M, PlaceBid N, RevealLot",
        "tank-till-tusen" => "SubmitSolution M, SubmitSolution N, ScoreRound",
        _ => "SubmitDirection M, SubmitDirection N, RevealDirection, SubmitDifference M, SubmitDifference N, ScoreDifference",
    };

    /// <summary>The first answer of a round: the command a player is drawn when it begins.</summary>
    public string Answer => Answers.Keys.First();

    public string Lobby => $"{Open} M, {Join} N";

    public string Started => $"{Lobby}, {Start} M";

    public string RoundResults => $"{Started}, {Round}";

    public string LastRoundResults => $"{RoundResults}, {Next} M, {Round}";

    public string Ended => $"{LastRoundResults}, {End} M";

    /// <summary>The slice a command belongs to, as the Event Model names it.</summary>
    public string SliceOf(string command) =>
        Em.Chains.First(chain => chain.Commands.FirstOrDefault()?.Name == command).Slice;

    /// <summary>The role of the person who sends a command, as the Event Model writes it.</summary>
    public string RoleOf(string command) => Em.InitiatorsOf(command).First(initiator => initiator.IsActor()).Role;

    /// <summary>A phase of the domain state as a position: the sentinel of the generated enum
    /// is <c>absent</c>, every other member is the phase of that name.</summary>
    public XmPosition Position(string phase) => phase == "NotCreated"
        ? new XmPosition.Absent()
        : XmResolver.Positions(Em).OfType<XmPosition.In>()
            .Single(position => string.Equals(position.Phase, phase, StringComparison.OrdinalIgnoreCase));

    public string Label(string element) => XmLabels.Of(Xm, Rejections.Locale, element);
}

/// <summary>
/// A game in progress: one HttpClient per participant = one phone. M is the host Martin, N and
/// O are the players Nils and Olle; any other letter is a client that never joins, a viewer
/// who knows the link and nothing else. A script is a list of acts, "Command Who", in the
/// order they happen. An act without a sender is a gear's: nobody posts it (the last answer's
/// post fired it), and it is in the script because it is in the history of the game.
/// </summary>
internal sealed class Table(TestAppFactory factory, PlayedGame game)
{
    private static readonly Regex TokenRx =
        new("name=\"__RequestVerificationToken\"[^>]*value=\"([^\"]+)\"", RegexOptions.Compiled);

    private readonly Dictionary<string, HttpClient> clients = [];

    /// <summary>The path of the game's shell, <c>/root/code</c>.</summary>
    public string At { get; private set; } = "";

    /// <summary>Every act so far: the command, and who sent it (null: a gear).</summary>
    public List<(string Command, string? Who)> Acts { get; } = [];

    public static string Name(string who) => who switch { "M" => "Martin", "N" => "Nils", "O" => "Olle", _ => who };

    public HttpClient Client(string who) => clients.TryGetValue(who, out var client)
        ? client
        : clients[who] = factory.CreateClient(new WebApplicationFactoryClientOptions { AllowAutoRedirect = false });

    public async Task<Table> Play(string script)
    {
        foreach (var act in script.Split(',', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries))
        {
            var parts = act.Split(' ');
            var (command, who) = (parts[0], parts.Length > 1 ? parts[1] : null);
            if (who is not null)
                (await Send(command, who)).StatusCode.Should().Be(HttpStatusCode.OK, "{0} by {1}", command, who);
            Acts.Add((command, who));
        }
        return this;
    }

    private async Task<HttpResponseMessage> Send(string command, string who)
    {
        if (command == game.Open)
        {
            var opened = await Client(who).PostAsync(game.Root,
                Form(await TokenOn(Client(who), game.HostForm), [.. game.OpenFields, ("hostName", Name(who))]));
            At = opened.Headers.GetValues("HX-Redirect").Single();
            return opened;
        }
        if (command == game.Join)
            return await Post(who, "join", ("playerName", Name(who)));
        if (command == game.Start)
            return await Post(who, "start");
        if (command == game.Next || command == game.End)
            return await Post(who, "next");
        var (action, field, value) = game.Answers[command];
        return await Post(who, action, (field, value));
    }

    /// <summary>Post by hand, as anybody with the link can. The antiforgery token is taken off
    /// the page that opens a game: it hands every client one, whoever she is, and a token is
    /// bound to the client and not to the page it was drawn on. (The join page hands one to
    /// anybody who is not in the game; somebody who is, it sends back to the game.)</summary>
    public async Task<HttpResponseMessage> Post(string who, string action, params (string Key, string Value)[] fields) =>
        await Client(who).PostAsync($"{At}/{action}", Form(await TokenOn(Client(who), game.HostForm), fields));

    public Task<HttpResponseMessage> Get(string who, string path = "/state") => Client(who).GetAsync(At + path);

    /// <summary>What a participant is drawn now: her screen, or the page at <paramref name="path"/>.</summary>
    public async Task<Drawn> Sees(string who, string path = "/state") =>
        Drawn.Of(await (await Get(who, path)).Content.ReadAsStringAsync());

    public Facts Facts() => game.Read(factory.Services, Guid.Parse(At[(At.LastIndexOf('/') + 1)..]));

    /// <summary>
    /// The same question put to the resolver. The persona is the one the roles she has acted
    /// in give (the opener is the host, a joiner a player, anybody else nobody), read off the
    /// domain state; the position is the state's phase; the history is this table's acts, each
    /// with whether she sent it, folded by the package into the last advancing slice.
    /// </summary>
    public XmResolved Resolved(string viewer)
    {
        var facts = Facts();
        var seat = facts.Players.Where(player => player.Name == Name(viewer)).ToList();
        string[] roles = seat is [var found] ? [found.IsHost ? game.RoleOf(game.Open) : game.RoleOf(game.Join)] : [];
        var persona = XmResolver.PersonaFor(game.Em, game.Xm, roles);
        var position = game.Position(facts.Phase);
        var history = Acts.Select(act => new XmHistoryEvent(game.SliceOf(act.Command), act.Who == viewer));
        var last = XmResolver.LastAdvancing(game.Em, game.Xm, persona, position, history);
        return XmResolver.Resolve(game.Em, game.Xm, new XmSituation(persona, position, last));
    }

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
}
