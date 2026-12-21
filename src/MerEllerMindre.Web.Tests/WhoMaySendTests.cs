using AwesomeAssertions;
using Emlang;
using MerEllerMindre.Web.Infrastructure;
using MerEllerMindre.Web.Presentation;
using MerEllerMindre.Web.Xm;
using Microsoft.Extensions.DependencyInjection;
using Xmlang;
using Xunit;
using Bb = Blindbudet.Domain;
using Mem = MerEllerMindre.Domain;
using Ttt = TankTillTusen.Domain;

namespace MerEllerMindre.Web.Tests;

/// <summary>
/// The pieces under "only who may send it can send it" (ADR 024), now that the answer is the
/// resolver's (ADR 027), each on its own:
/// <list type="bullet">
/// <item>who may send what (<c>*Surfaces.MaySend</c>, which asks <see cref="Experience"/>, which
/// holds the answers of the xm resolver), as a table of every command each Event Model declares
/// by every phase and every kind of viewer;</item>
/// <item>the dry run (<c>*ApplicationService.Refusal</c>): the decider's answer to a command
/// on a state, with nothing appended;</item>
/// <item>a command as a viewer is offered it (<see cref="ComposedCommand.Offer"/>): the role clause,
/// confirm and its copy, and the reason it is drawn disabled with.</item>
/// </list>
/// What a browser gets is held in <see cref="ConfirmDisabledSendersTests"/>,
/// <see cref="XmConformanceTests"/> and <see cref="ViewerWhoIsNobodyTests"/>.
/// </summary>
public sealed class WhoMaySendTests : IClassFixture<TestAppFactory>
{
    private static readonly XmCatalog Catalog = new(Path.Combine(AppContext.BaseDirectory, "specs"));

    private static readonly Guid Host = Guid.NewGuid();
    private static readonly Guid Player = Guid.NewGuid();
    private static readonly Guid NobodyInTheGame = Guid.NewGuid();

    private readonly TestAppFactory _factory;

    public WhoMaySendTests(TestAppFactory factory) => _factory = factory;

    // --- Who may send what ------------------------------------------------------------------------

    /// <summary>
    /// One command, and who may send it in each phase of a game: a letter each for a stranger
    /// (S), a player who is not the host (P) and the host (H), a dash where she may not.
    /// "--H" is the host alone, "SPH" anybody, "---" nobody. The table is not written into the
    /// application any more: it is what the two documents say, and this pins it.
    /// </summary>
    private sealed record Rule(string Command, string Lobby, string Started, string Ended);

    private static void Holds(EmSpec em, IReadOnlyList<Rule> rules, Func<string, Guid?, string, bool> maySend)
    {
        rules.Select(rule => rule.Command).Should().BeEquivalentTo(
            em.Elements.Where(element => element.Kind == 'c').Select(element => element.Name),
            "every command the Event Model declares has a rule here: a new one is nobody's until the documents say whose it is");

        foreach (var rule in rules)
        {
            foreach (var (phase, who) in new[] { ("Lobby", rule.Lobby), ("Started", rule.Started), ("Ended", rule.Ended) })
            {
                maySend(phase, null, rule.Command).Should().Be(who[0] == 'S', "{0} in {1} from a viewer with no identity", rule.Command, phase);
                maySend(phase, NobodyInTheGame, rule.Command).Should().Be(who[0] == 'S', "{0} in {1} from an identity that is no player's", rule.Command, phase);
                maySend(phase, Player, rule.Command).Should().Be(who[1] == 'P', "{0} in {1} from a player who is not the host", rule.Command, phase);
                maySend(phase, Host, rule.Command).Should().Be(who[2] == 'H', "{0} in {1} from the host", rule.Command, phase);
            }
        }
        maySend("Started", Host, "NoSuchCommand").Should().BeFalse("a command the documents do not name is nobody's");
    }

    // How to read the tables. Open: the catalog is about no game, so it is drawn in every phase,
    // to a viewer without a persona (the command carries no identity) and to the host (she holds
    // the role that opens); a player of this game holds no such role here. Join: by the documents
    // anybody's while the lobby is open (the host and a player hold the player role, and no
    // surface of theirs composes it), refused by the lifecycle afterwards. That row is the
    // documents' answer and stays so; the shell refuses its P and its H on a ground neither model
    // holds, that this client is in the game already, and sends her to the game instead
    // (AlreadyInTheGameTests; ADR 027, amendment). Start: the host's, in the lobby.
    // An answer: a player's (the host is one), while the game runs. The gears' commands: nobody's.
    // Next and end: the host's, from her round results, by the role clause like the start (ADR 031).

    [Fact]
    public void BlindBudet_says_who_may_send_each_command_of_its_event_model()
    {
        Bb.AuctionState In(string phase) => new()
        {
            Phase = Enum.Parse<Bb.AuctionPhase>(phase),
            HostPlayerId = Host,
            Players = [new Bb.Player(Host, "Martin", IsHost: true), new Bb.Player(Player, "Nils", IsHost: false)],
        };

        Holds(Catalog.BlindbudetModel,
            [
                new("OpenAuction", Lobby: "S-H", Started: "S-H", Ended: "S-H"),
                new("JoinAuction", Lobby: "SPH", Started: "---", Ended: "---"),
                new("StartAuction", Lobby: "--H", Started: "---", Ended: "---"),
                new("PlaceBid", Lobby: "---", Started: "-PH", Ended: "---"),
                new("RevealLot", Lobby: "---", Started: "---", Ended: "---"),
                new("AskNextLot", Lobby: "---", Started: "--H", Ended: "---"),
                new("EndAuction", Lobby: "---", Started: "--H", Ended: "---"),
            ],
            (phase, viewer, command) => AuctionSurfaces.MaySend(Catalog.BlindbudetExperience, In(phase), viewer, command));
    }

    [Fact]
    public void MerEllerMindre_says_who_may_send_each_command_of_its_event_model()
    {
        Mem.GameState In(string phase) => new()
        {
            Phase = Enum.Parse<Mem.GamePhase>(phase),
            HostPlayerId = Host,
            Players = [new Mem.Player(Host, "Martin", IsHost: true), new Mem.Player(Player, "Nils", IsHost: false)],
        };

        Holds(Catalog.MerEllerMindreModel,
            [
                new("OpenLobby", Lobby: "S-H", Started: "S-H", Ended: "S-H"),
                new("JoinGame", Lobby: "SPH", Started: "---", Ended: "---"),
                new("StartGame", Lobby: "--H", Started: "---", Ended: "---"),
                new("SubmitDirection", Lobby: "---", Started: "-PH", Ended: "---"),
                new("RevealDirection", Lobby: "---", Started: "---", Ended: "---"),
                new("SubmitDifference", Lobby: "---", Started: "-PH", Ended: "---"),
                new("ScoreDifference", Lobby: "---", Started: "---", Ended: "---"),
                new("AskNextQuestion", Lobby: "---", Started: "--H", Ended: "---"),
                new("EndGame", Lobby: "---", Started: "--H", Ended: "---"),
            ],
            (phase, viewer, command) => GameSurfaces.MaySend(Catalog.MerEllerMindreExperience, In(phase), viewer, command));
    }

    [Fact]
    public void TankTillTusen_says_who_may_send_each_command_of_its_event_model()
    {
        Ttt.TankState In(string phase) => new()
        {
            Phase = Enum.Parse<Ttt.TankPhase>(phase),
            HostPlayerId = Host,
            Players = [new Ttt.Player(Host, "Martin", IsHost: true), new Ttt.Player(Player, "Nils", IsHost: false)],
        };

        Holds(Catalog.TankTillTusenModel,
            [
                new("OpenLobby", Lobby: "S-H", Started: "S-H", Ended: "S-H"),
                new("JoinGame", Lobby: "SPH", Started: "---", Ended: "---"),
                new("StartGame", Lobby: "--H", Started: "---", Ended: "---"),
                new("SubmitSolution", Lobby: "---", Started: "-PH", Ended: "---"),
                new("ScoreRound", Lobby: "---", Started: "---", Ended: "---"),
                new("AskNextPuzzle", Lobby: "---", Started: "--H", Ended: "---"),
                new("EndGame", Lobby: "---", Started: "--H", Ended: "---"),
            ],
            (phase, viewer, command) => TankSurfaces.MaySend(Catalog.TankTillTusenExperience, In(phase), viewer, command));
    }

    public static TheoryData<string> Games => new("blindbudet", "tank-till-tusen", "mer-eller-mindre");

    private static Experience Of(string spec) => spec switch
    {
        "blindbudet" => Catalog.BlindbudetExperience,
        "tank-till-tusen" => Catalog.TankTillTusenExperience,
        _ => Catalog.MerEllerMindreExperience,
    };

    /// <summary>Before a game exists there is nobody to be: the one who opens it has no persona
    /// and stands at no instance. The resolver renders her the open command and no other.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void With_no_game_in_view_a_viewer_may_open_one_and_send_nothing_else(string spec)
    {
        var game = PlayedGame.Of(spec);
        var x = Of(spec);

        var hers = x.Em.Elements.Where(element => element.Kind == 'c').Select(element => element.Name)
            .Where(command => x.MaySend(Experience.Nowhere, command));

        hers.Should().Equal(game.Open);
        x.Denial(Experience.Nowhere, game.Open).Should().BeNull();
        x.Denial(Experience.Nowhere, game.Join).Should().Be(game.Label(x.Em.Lifecycles.Single().Absent!),
            "a join with no game in view is answered by the model's absent: rejection");
    }

    /// <summary>The table the application looks its answers up in is the resolver's, for every
    /// viewer in every position: nothing is added and nothing is lost on the way.</summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void The_situations_of_a_document_are_resolved_once_and_say_what_the_resolver_says(string spec)
    {
        var x = Of(spec);
        var situations = XmResolver.Personas(x.Em, x.Xm).Append<XmPersona?>(null)
            .SelectMany(viewer => XmResolver.Positions(x.Em).Select(position => new XmSituation(viewer, position)))
            .ToList();

        situations.Should().HaveCount(12, "three viewers by four positions");
        foreach (var at in situations)
            Flat(x.Seen(at)).Should().Be(Flat(XmResolver.Resolve(x.Em, x.Xm, at)));
    }

    private static string Flat(XmResolved resolved) =>
        resolved.Current?.Name + " | " + resolved.Routed?.Command + " | " + string.Join("; ", resolved.Surfaces.Select(surface =>
            $"{surface.Name} {surface.Kind}: " + string.Join(", ", surface.Commands.Select(command =>
                $"{command.Command} {command.Rendered} {command.Confirm} {command.Enablement.GetType().Name} {command.Destination}"))));

    /// <summary>
    /// The application draws a command to nobody the resolver does not render it to. Until ADR
    /// 031 there was one exception, written into Experience (ADR 027): the host's button for
    /// the two commands the Event Model gave to a processor. The host sends them now, by the
    /// role clause like any command, and the exception is gone. Searched for over every
    /// viewer, position, surface and command, so that none can slip back in.
    /// </summary>
    [Theory]
    [MemberData(nameof(Games))]
    public void Nothing_is_drawn_to_a_viewer_the_resolver_does_not_render_it_to(string spec)
    {
        var x = Of(spec);

        var beyond =
            from viewer in XmResolver.Personas(x.Em, x.Xm).Append<XmPersona?>(null)
            from position in XmResolver.Positions(x.Em)
            let at = new XmSituation(viewer, position)
            from surface in x.Seen(at).Surfaces
            from command in surface.Commands
            where x.Composed(at, surface.Name, command.Command)!.Drawn != command.Rendered
            select $"{viewer?.Name ?? "nobody"} at {position}: {surface.Name} {command.Command}";

        beyond.Should().BeEmpty();
    }

    // --- The dry run: the decider's answer, nothing appended ---------------------------------------

    [Fact]
    public void BlindBudet_a_dry_run_names_the_rejection_and_appends_nothing()
    {
        var service = _factory.Services.GetRequiredService<AuctionApplicationService>();
        var result = service.Open(new Bb.OpenAuction("Martin", "testauktion"));
        var opened = result is Bb.Ok<Bb.AuctionEvent[]> ok && ok.Value is [Bb.AuctionOpened first, ..]
            ? first
            : throw new InvalidOperationException("the auction was not opened");
        var start = new Bb.StartAuction(opened.GameId);

        var alone = service.Load(opened.GameId);
        service.Refusal(alone, start).Should().Be(nameof(Bb.NotEnoughPlayers), "a guard of the hand-written body");
        service.Refusal(alone, new Bb.AskNextLot(opened.GameId)).Should().Be(nameof(Bb.AuctionNotStarted), "a guard generated from the lifecycle");

        service.Execute(opened.GameId, new Bb.JoinAuction(opened.JoinCode, "Nils"));
        var two = service.Load(opened.GameId);
        service.Refusal(two, start).Should().BeNull("the decider would take it");

        service.Load(opened.GameId).Should().BeEquivalentTo(two, "asking sends nothing");
        service.Load(opened.GameId).Phase.Should().Be(Bb.AuctionPhase.Lobby);
    }

    [Fact]
    public void MerEllerMindre_a_dry_run_names_the_rejection_and_appends_nothing()
    {
        var service = _factory.Services.GetRequiredService<GameApplicationService>();
        var result = service.Open(new Mem.OpenLobby("Martin", "alla-aldrar", Mem.Decider.DefaultRoundCount("alla-aldrar")));
        var opened = result is Mem.Ok<Mem.GameEvent[]> ok && ok.Value is [Mem.LobbyOpened first, ..]
            ? first
            : throw new InvalidOperationException("the lobby was not opened");
        var start = new Mem.StartGame(opened.GameId);

        var alone = service.Load(opened.GameId);
        service.Refusal(alone, start).Should().Be(nameof(Mem.NotEnoughPlayers), "a guard of the hand-written body");
        service.Refusal(alone, new Mem.AskNextQuestion(opened.GameId)).Should().Be(nameof(Mem.GameNotStarted), "a guard generated from the lifecycle");

        service.Execute(opened.GameId, new Mem.JoinGame(opened.JoinCode, "Nils"));
        var two = service.Load(opened.GameId);
        service.Refusal(two, start).Should().BeNull("the decider would take it");

        service.Load(opened.GameId).Should().BeEquivalentTo(two, "asking sends nothing");
        service.Load(opened.GameId).Phase.Should().Be(Mem.GamePhase.Lobby);
    }

    [Fact]
    public void TankTillTusen_a_dry_run_names_the_rejection_and_appends_nothing()
    {
        var service = _factory.Services.GetRequiredService<TankApplicationService>();
        var result = service.Open(new Ttt.OpenLobby("Martin", Ttt.Difficulty.Klassisk, Ttt.Decider.DefaultRoundCount));
        var opened = result is Ttt.Ok<Ttt.TankEvent[]> ok && ok.Value is [Ttt.LobbyOpened first, ..]
            ? first
            : throw new InvalidOperationException("the lobby was not opened");
        var start = new Ttt.StartGame(opened.GameId);

        var alone = service.Load(opened.GameId);
        service.Refusal(alone, start).Should().Be(nameof(Ttt.NotEnoughPlayers), "a guard of the hand-written body");
        service.Refusal(alone, new Ttt.AskNextPuzzle(opened.GameId)).Should().Be(nameof(Ttt.GameNotStarted), "a guard generated from the lifecycle");

        service.Execute(opened.GameId, new Ttt.JoinGame(opened.JoinCode, "Nils"));
        var two = service.Load(opened.GameId);
        service.Refusal(two, start).Should().BeNull("the decider would take it");

        service.Load(opened.GameId).Should().BeEquivalentTo(two, "asking sends nothing");
        service.Load(opened.GameId).Phase.Should().Be(Ttt.TankPhase.Lobby);
    }

    // --- What is deliberately still hidden by state -----------------------------------------------

    /// <summary>
    /// On the round results the host is drawn one of next and end, chosen by has-next: the
    /// other is hidden by state alone, on purpose (ADR 024, "still false": both are the host's
    /// since ADR 031, and two buttons on every round is the owner's call). This
    /// pins what the decision would stand on: since ADR 023 the decider refuses the hidden one
    /// by name, the name has a label, and the dry run finds it.
    /// </summary>
    [Fact]
    public void BlindBudet_the_progression_command_the_host_is_not_drawn_is_one_the_decider_refuses_by_name()
    {
        var service = _factory.Services.GetRequiredService<AuctionApplicationService>();
        var opened = service.Open(new Bb.OpenAuction("Martin", "testauktion")) is Bb.Ok<Bb.AuctionEvent[]> ok
            && ok.Value is [Bb.AuctionOpened first, ..]
                ? first
                : throw new InvalidOperationException("the auction was not opened");
        var id = opened.GameId;
        var nils = service.Execute(id, new Bb.JoinAuction(opened.JoinCode, "Nils")) is Bb.Ok<Bb.AuctionEvent[]> join
            && join.Value is [Bb.PlayerJoined joined, ..]
                ? joined.PlayerId
                : throw new InvalidOperationException("Nils did not join");
        service.Execute(id, new Bb.StartAuction(id));

        void BothBidOn(int lot)
        {
            service.Execute(id, new Bb.PlaceBid(id, opened.HostPlayerId, lot, 1m));
            service.Execute(id, new Bb.PlaceBid(id, nils, lot, 2m));
            service.RunRevealGear(id);
        }

        BothBidOn(0);
        var firstResults = service.Load(id);
        AuctionSurfaces.Next(firstResults).Value.Should().BeOfType<Bb.AskNextLot>("a lot follows");
        service.Refusal(firstResults, new Bb.AskNextLot(id)).Should().BeNull();
        service.Refusal(firstResults, new Bb.EndAuction(id)).Should().Be(nameof(Bb.LotsRemain));
        Rejections.Copy(Catalog.Blindbudet, nameof(Bb.LotsRemain)).Should().Be("Det finns budrundor kvar.");

        service.Execute(id, AuctionSurfaces.Next(firstResults));
        BothBidOn(1);
        var lastResults = service.Load(id);
        AuctionSurfaces.Next(lastResults).Value.Should().BeOfType<Bb.EndAuction>("it was the last lot");
        service.Refusal(lastResults, new Bb.EndAuction(id)).Should().BeNull();
        service.Refusal(lastResults, new Bb.AskNextLot(id)).Should().Be(nameof(Bb.NoNextLot));
        Rejections.Copy(Catalog.Blindbudet, nameof(Bb.NoNextLot)).Should().Be("Det finns inga fler budrundor.");
    }

    // --- A command as a viewer is offered it --------------------------------------------------------

    private static readonly Experience Auction = Catalog.BlindbudetExperience;

    private static XmSituation HostInTheLobby => Auction.Situation(Bb.AuctionPhase.Lobby, "host");

    private static XmSituation PlayerInARound => Auction.Situation(Bb.AuctionPhase.Started, "player");

    [Fact]
    public void A_command_composed_with_confirm_asks_with_its_confirm_label()
    {
        var start = Auction.Composed(HostInTheLobby, "LobbyVärd", "StartAuction")!.Offer("/lobby/start")!;

        start.Label.Should().Be("Starta auktion");
        start.Route.Should().Be("/lobby/start");
        start.Confirm.Should().Be("Starta auktionen? Sedan kan ingen fler gå med.");
    }

    [Fact]
    public void Without_a_confirm_label_the_question_is_the_commands_own_label()
    {
        // The same pair of documents, with the one $confirm label taken out.
        var document = File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "specs", "blindbudet.xm.yaml"));
        var label = document.Split('\n').Single(line => line.Contains("$confirm:"));
        var without = new Experience(Catalog.BlindbudetModel, XmParser.Parse(document.Replace(label + "\n", "")));

        var start = without.Composed(without.Situation(Bb.AuctionPhase.Lobby, "host"), "LobbyVärd", "StartAuction")!.Offer("/lobby/start")!;

        start.Confirm.Should().Be("Starta auktion?", "absent, the command's own label in a generic question");
    }

    [Fact]
    public void A_command_composed_without_confirm_asks_nothing()
    {
        Auction.Composed(PlayerInARound, "Budgivning", "PlaceBid")!.Offer("/bid")!.Confirm.Should().BeNull();
    }

    [Fact]
    public void A_command_the_decider_would_refuse_is_drawn_with_the_label_of_the_rejection()
    {
        var start = Auction.Composed(HostInTheLobby, "LobbyVärd", "StartAuction")!;

        start.Offer("/start", () => "NotEnoughPlayers")!.DisabledReason.Should().Be("Det behövs minst 2 spelare.");
        start.Offer("/start", () => null)!.DisabledReason.Should().BeNull("the decider would take it");
    }

    [Fact]
    public void A_command_the_surface_does_not_compose_for_her_is_not_drawn()
    {
        Auction.Composed(HostInTheLobby, "LobbyVärd", "PlaceBid")
            .Should().BeNull("the presentation draws what the document arranges, nothing else");
        Auction.Composed(HostInTheLobby, "Budgivning", "PlaceBid")
            .Should().BeNull("the surface is not active in the lobby");
        Auction.Composed(PlayerInARound, "RundresultatVärd", "AskNextLot")
            .Should().BeNull("the surface is the host's");

        var withheld = Auction.Composed(Auction.Situation(Bb.AuctionPhase.Started, null), "Budgivning", "PlaceBid")!;
        withheld.Drawn.Should().BeFalse("a viewer without a persona has no identity to bid with");
        withheld.Offer("/bid").Should().BeNull();
    }

    [Fact]
    public void A_bare_form_is_drawn_disabled_with_the_rejection_the_lifecycle_answers_where_the_game_is()
    {
        var nobodyInTheLobby = Auction.Situation(Bb.AuctionPhase.Lobby, null);
        var nobodyLater = Auction.Situation(Bb.AuctionPhase.Started, null);

        var open = Auction.BareForm(nobodyInTheLobby, "JoinAuction")!;
        var closed = Auction.BareForm(nobodyLater, "JoinAuction")!;

        open.Surface.Should().Be("✍️ Join Auction", "a bare form is named by its slice");
        open.Offer("/join")!.DisabledReason.Should().BeNull();
        closed.Offer("/join")!.DisabledReason.Should().Be("Auktionen har redan startat.");
        Auction.BareForm(nobodyInTheLobby, "StartAuction").Should().BeNull("a surface composes it, and it is the host's");
        Auction.RoutedTo(nobodyInTheLobby).Should().Be("JoinAuction");
        Auction.RoutedTo(nobodyLater).Should().BeNull("joining is over: she is on a surface");
        Auction.RoutedTo(HostInTheLobby).Should().BeNull("she has a persona");
    }
}
