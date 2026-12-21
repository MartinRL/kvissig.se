using System.Globalization;
using Blindbudet.Domain;
using MerEllerMindre.Web.Xm;
using Xmlang;

namespace MerEllerMindre.Web.Presentation;

/// <summary>
/// The Blindbudet residue for the xm runtime renderer: the fine screen selector (xm v0.2
/// finding 8 — inexpressible in during×for), the per-surface materializers reducing
/// AuctionState + xm labels to the closed Field vocabulary, and the command bindings
/// (route table + AskNextLot/EndAuction mutual exclusion on hasNextLot). All judgment
/// that used to live only in Razor is a pure, unit-testable function here.
/// </summary>
public static class AuctionSurfaces
{
    private static readonly CultureInfo SvSe = CultureInfo.GetCultureInfo("sv-SE");

    /// <summary>(AuctionState, viewer) → xm surface name — the fine selection the xm
    /// during×for lattice deliberately leaves to the concrete stratum (xmlang v0.2).
    /// Hand-written still: the resolver's selection default needs the last slice that advanced
    /// the viewer, which the request path does not have. XmConformanceTests holds this function
    /// to that default over every situation (ADR 027). A viewer without a persona in the lobby
    /// does not get here: she is routed to the join form (<see cref="RoutedTo"/>).</summary>
    public static string Select(AuctionState state, Guid? viewer) =>
        state.Phase switch
        {
            AuctionPhase.Ended => "Slutställning",
            AuctionPhase.Lobby => viewer == state.HostPlayerId ? "LobbyVärd" : "LobbySpelare",
            AuctionPhase.Started => SelectStarted(state, viewer),
            // NotCreated never reaches here (the endpoint guards AuctionNotFound first).
            _ => "LobbySpelare"
        };

    private static string SelectStarted(AuctionState state, Guid? viewer)
    {
        var round = state.Lots[state.CurrentLotIndex];
        if (round.Resolved)
            return viewer == state.HostPlayerId ? "RundresultatVärd" : "RundresultatSpelare";
        return viewer is { } id && round.Bids.ContainsKey(id) ? "Väntan" : "Budgivning";
    }

    /// <summary>
    /// WHO SHE IS AND WHERE THE AUCTION IS: the two facts of an instance the xm resolver asks for
    /// and neither model holds (ADR 027). The role is the one she has acted in here: the
    /// opener is the host, a joiner a player, and anybody else has acted in none and is given
    /// no persona. The position is the phase. Who may send what follows from these two and the
    /// two documents; this file used to say it by hand (ADR 024) and no longer does.
    /// </summary>
    public static XmSituation Situation(Experience x, AuctionState state, Guid? viewer) =>
        x.Situation(state.Phase, viewer switch
        {
            { } id when id == state.HostPlayerId => "host",
            { } id when state.IsPlayer(id) => "player",
            _ => null,
        });

    /// <summary>
    /// Is the command rendered to this viewer where the game is, and not refused there by the
    /// lifecycle: the resolver's answer (<see cref="Experience.MaySend"/>). A surface draws a
    /// command only to such a viewer and an endpoint executes a posted command only for her,
    /// so what is drawn and what is taken cannot drift apart. Whether the command would be
    /// TAKEN now is the decider's answer. A command the documents give to nobody is nobody's
    /// (RevealLot is the reveal gear's).
    /// </summary>
    public static bool MaySend(Experience x, AuctionState state, Guid? viewer, string command) =>
        x.MaySend(Situation(x, state, viewer), command);

    /// <summary>The same question for a command already formed.</summary>
    public static bool MaySend(Experience x, AuctionState state, Guid? viewer, AuctionCommand command) =>
        MaySend(x, state, viewer, NameOf(command));

    /// <summary>The viewer as the sender of a command that carries her identity: her id when
    /// she may send it, else nothing.</summary>
    public static Guid? Sender(Experience x, AuctionState state, Guid? viewer, string command) =>
        MaySend(x, state, viewer, command) ? viewer : null;

    /// <summary>The unidentified viewer (xm, Defaults): the page of the bare form a viewer
    /// without a persona is routed to here (the join form, while joining is open), or null
    /// when the resolver puts her on a surface.</summary>
    public static string? RoutedTo(Experience x, AuctionState state, Guid? viewer) =>
        x.RoutedTo(Situation(x, state, viewer)) is nameof(JoinAuction) ? JoinPath(state) : null;

    /// <summary>The page of the join form, the bare form of JoinAuction.</summary>
    public static string JoinPath(AuctionState state) => $"/blindbudet/{state.JoinCode:N}/join";

    /// <summary>The page of the auction itself: its shell.</summary>
    public static string GamePath(AuctionState state) => $"/blindbudet/{state.JoinCode:N}";

    /// <summary>
    /// THE SHELL'S OWN RULE (ADR 027, amendment): somebody who already is in the auction does
    /// not join it again. The page she is sent to instead (the auction), or null for a viewer
    /// without a persona, whose join the documents answer. Neither model can say this. The
    /// join carries a name and no identity, and the documents give the form to everybody who
    /// holds the player role, the host included; only the shell, which keeps her identity in
    /// the cookie, knows that this client has joined. Without the rule a second join from the
    /// same phone replaced that identity: a host stopped being the host, and nobody could start.
    /// </summary>
    public static string? AlreadyIn(XmSituation at, AuctionState state) => at.Viewer is null ? null : GamePath(state);

    /// <summary>The command the host's "next" button sends: AskNextLot while a lot follows,
    /// EndAuction after the last (the mutual exclusion on hasNextLot, EM finding 3). Used
    /// twice: to draw the button, and to form the command the /next route executes.</summary>
    public static AuctionCommand Next(AuctionState state) =>
        state.HasNextLot ? (AuctionCommand)new AskNextLot(state.GameId) : new EndAuction(state.GameId);

    private static string NameOf(AuctionCommand command) => command.Value!.GetType().Name;

    /// <summary>
    /// A command that needs no typed input, as this viewer has it on the surface: nothing when
    /// the resolver does not render it to her there. Otherwise it is drawn with the document's
    /// confirm and put to the decider first, a dry run on the state being drawn, and a command
    /// the decider would refuse now is drawn disabled with the label of that rejection instead
    /// of being left out.
    /// </summary>
    private static IReadOnlyList<CommandModel> Offer(XmSurface surface, AuctionRenderContext c, AuctionCommand command)
    {
        var name = NameOf(command);
        return c.Experience.Composed(c.At, surface.Name, name)?.Offer(Route(c, name), () => c.Refusal(command)) is { } offered
            ? [offered]
            : [];
    }

    public static XmScreenModel Screen(AuctionRenderContext c)
    {
        var xm = c.Experience.Xm;
        var name = Select(c.State, c.Viewer);
        var surface = xm.Surfaces.Single(s => s.Name == name);
        var labels = xm.Labels["sv"].Elements;
        return name switch
        {
            "LobbyVärd" => LobbyHost(surface, labels, c),
            "LobbySpelare" => LobbyPlayer(surface, labels, c),
            "Budgivning" => Bid(surface, labels, c),
            "Väntan" => Waiting(surface, labels, c),
            "RundresultatVärd" or "RundresultatSpelare" => RoundResults(surface, labels, c),
            _ => Standings(surface, labels, c)
        };
    }

    public static string Label(XmSpec xm, string element) =>
        xm.Labels["sv"].Elements[element].Self!;

    public static string Label(XmSpec xm, string element, string field) =>
        xm.Labels["sv"].Elements[element].Fields[field].Self!;

    private static XmScreenModel LobbyHost(
        XmSurface surface, IReadOnlyDictionary<string, XmLabelEntry> labels, AuctionRenderContext c)
    {
        var fields = new Dictionary<string, Field>
        {
            ["joinCode"] = new QrField(QrCode.SvgFor(c.JoinUrl), c.JoinUrl, c.ShowJoinUrl),
            ["players"] = LobbyRoster(c, labels),
        };
        // Always offered. With one player the decider answers NotEnoughPlayers to the dry run
        // and the command is drawn disabled with that label; the roster's pill has the count.
        return new XmScreenModel(
            surface, fields,
            Offer(surface, c, new StartAuction(c.State.GameId)),
            c.Token,
            Heading: labels["LobbyVärd"].Self,
            Sub: "Övriga spelare går med genom att skanna QR-koden.",
            PollPath: StatePath(c, withUrl: c.ShowJoinUrl),
            Steps: HowItWorks);
    }

    private static XmScreenModel LobbyPlayer(
        XmSurface surface, IReadOnlyDictionary<string, XmLabelEntry> labels, AuctionRenderContext c)
    {
        var hostName = c.State.Players.FirstOrDefault(p => p.IsHost)?.Name ?? "";
        var fields = new Dictionary<string, Field> { ["players"] = LobbyRoster(c, labels) };
        return new XmScreenModel(
            surface, fields, [], c.Token,
            Heading: labels["LobbySpelare"].Self,
            Sub: $"Väntar på att {hostName} startar auktionen…",
            PollPath: StatePath(c),
            Steps: HowItWorks);
    }

    /// <summary>players self-highlighting ("du") per the xm self: players.playerId.</summary>
    private static RosterField LobbyRoster(AuctionRenderContext c, IReadOnlyDictionary<string, XmLabelEntry> labels) =>
        new(labels["Roster"].Fields["players"].Self,
            [.. c.State.Players.Select(p => new RosterRow(
                p.Name + (p.IsHost ? " (värd)" : ""),
                p.PlayerId == c.Viewer ? "du" : "med"))],
            CountPill: $"{c.State.Players.Count} med");

    private static XmScreenModel Bid(
        XmSurface surface, IReadOnlyDictionary<string, XmLabelEntry> labels, AuctionRenderContext c)
    {
        var i = c.State.CurrentLotIndex;
        var lot = c.State.Lots[i].Lot;
        // description/unit are hoisted into the heading + keypad; totalLots is composed into
        // the lotIndex pill copy — the presence contract's deliberate omissions.
        var fields = new Dictionary<string, Field>
        {
            ["lotIndex"] = new TextField($"Budrunda {i + 1} / {c.State.Lots.Count} · BlindBudet", "pill"),
        };
        // The bid needs typed input, so it is not put to the decider before it is drawn. The
        // resolver withholds it from a viewer without a persona: she has no identity to bid with.
        var bid = c.Experience.Composed(c.At, surface.Name, nameof(PlaceBid))?.Offer(Route(c, nameof(PlaceBid)));
        return new XmScreenModel(
            surface, fields,
            bid is null ? [] : [bid with { Input = CommandInput.Keypad, InputLabel = labels[nameof(PlaceBid)].Fields["amount"].Self, Unit = lot.Unit }],
            c.Token,
            Heading: lot.Description,
            Sub: bid is null ? null : "Vad tror du den är värd? Ditt bud är hemligt tills alla har bjudit.",
            // A typed-input surface does not poll: polling would wipe a half-entered bid. A
            // viewer the bid is withheld from has nothing to wipe, and follows the auction.
            PollPath: bid is null ? StatePath(c) : null);
    }

    private static XmScreenModel Waiting(
        XmSurface surface, IReadOnlyDictionary<string, XmLabelEntry> labels, AuctionRenderContext c)
    {
        var i = c.State.CurrentLotIndex;
        var submitted = c.State.Lots[i].Bids.Keys.ToHashSet();
        var done = c.State.Players.Where(p => submitted.Contains(p.PlayerId)).ToList();
        var pending = c.State.Players.Where(p => !submitted.Contains(p.PlayerId)).ToList();
        var view = labels["Bid progress"].Fields;

        var fields = new Dictionary<string, Field>
        {
            ["lotIndex"] = new TextField($"Budrunda {i + 1} / {c.State.Lots.Count}", "pill"),
        };
        if (pending.Count > 0)
            fields["pendingPlayerIds"] = new RosterField(view["pendingPlayerIds"].Self,
                [.. pending.Select(p => new RosterRow(p.Name, "bjuder…", Pending: true))]);
        if (done.Count > 0)
            fields["submittedPlayerIds"] = new RosterField(view["submittedPlayerIds"].Self,
                [.. done.Select(p => new RosterRow(p.Name, p.PlayerId == c.Viewer ? "du · klar" : "klar"))]);

        return new XmScreenModel(
            surface, fields, [], c.Token,
            Heading: labels["Väntan"].Self,
            Sub: $"{done.Count} av {c.State.Players.Count} klara",
            PollPath: StatePath(c));
    }

    private static XmScreenModel RoundResults(
        XmSurface surface, IReadOnlyDictionary<string, XmLabelEntry> labels, AuctionRenderContext c)
    {
        var i = c.State.CurrentLotIndex;
        var round = c.State.Lots[i];
        var view = labels["Round scores"].Fields;

        var fields = new Dictionary<string, Field>
        {
            ["lotIndex"] = new TextField($"Budrunda {i + 1} / {c.State.Lots.Count}", "pill"),
            ["trueWorth"] = new TextField($"{Money(round.TrueWorth ?? 0m)} {round.Lot.Unit}", "answer", Label: view["trueWorth"].Self),
            // pricePaid is composed into the winner line, never a field of its own.
            ["winnerIds"] = new TextField(WinnerLine(c.State, round, view["winnerIds"].Empty!), "sub"),
            ["playerProfits"] = ResultsTable(c.State, round, c.Viewer, view),
        };
        var commands = Offer(surface, c, Next(c.State));
        return new XmScreenModel(
            surface, fields, commands, c.Token,
            Heading: round.Lot.Description,
            Footer: commands.Count > 0 ? null : "Väntar på att värden går vidare…",
            PollPath: StatePath(c));
    }

    private static string WinnerLine(AuctionState state, LotRound round, string emptyLabel)
    {
        var names = state.Players.ToDictionary(p => p.PlayerId, p => p.Name);
        var winners = round.WinnerIds.Select(id => names.GetValueOrDefault(id, "")).ToList();
        var price = $"{Money(round.PricePaid ?? 0m)} {round.Lot.Unit}";
        return winners.Count switch
        {
            0 => emptyLabel,
            1 => $"{winners[0]} vann med budet {price}.",
            _ => $"{string.Join(" och ", winners)} delade vinsten med budet {price}."
        };
    }

    private static TableField ResultsTable(
        AuctionState state, LotRound round, Guid? viewer, IReadOnlyDictionary<string, XmLabelEntry> view)
    {
        var worth = round.TrueWorth ?? 0m;
        var bidLabel = view["pricePaid"].Self!;
        var profitLabel = view["playerProfits"].Self!;
        var winners = round.WinnerIds.ToHashSet();
        var rows = state.Players.Select(p => new TableRow(
            [
                new TableCell(Who(p, state, viewer), "who"),
                new TableCell(Money(round.Bids.GetValueOrDefault(p.PlayerId)), "round", bidLabel,
                    Bad: round.Bids.TryGetValue(p.PlayerId, out var bid) && bid > worth),
                new TableCell(round.Profits.GetValueOrDefault(p.PlayerId).ToString(SvSe), "round", profitLabel),
                new TableCell(state.TotalScore(p.PlayerId).ToString(SvSe), "total"),
            ],
            IsWinner: winners.Contains(p.PlayerId)));
        return new TableField(
            [new TableCell("Spelare", "who"), new TableCell(bidLabel), new TableCell(profitLabel), new TableCell("Total", "total")],
            [.. rows]);
    }

    private static string Who(Player p, AuctionState state, Guid? viewer) =>
        p.Name + (p.PlayerId == state.HostPlayerId ? " (värd)" : "") + (p.PlayerId == viewer ? " · du" : "");

    private static XmScreenModel Standings(
        XmSurface surface, IReadOnlyDictionary<string, XmLabelEntry> labels, AuctionRenderContext c)
    {
        var winners = c.State.WinnerIds.ToHashSet();
        var names = c.State.Players.ToDictionary(p => p.PlayerId, p => p.Name);
        // HIGHEST total wins — the OPPOSITE of MEM (descending, top of the board is best).
        var rows = c.State.FinalScoreboard
            .OrderByDescending(e => e.TotalScore)
            .Select((e, idx) => new TableRow(
                [
                    new TableCell((idx + 1).ToString(SvSe), "rank"),
                    new TableCell(e.PlayerName + (e.PlayerId == c.State.HostPlayerId ? " (värd)" : ""), "who"),
                    new TableCell(e.TotalScore.ToString(SvSe), "total"),
                ],
                IsWinner: winners.Contains(e.PlayerId)));
        var winnerNames = c.State.WinnerIds.Select(id => names.GetValueOrDefault(id, "")).ToList();

        var fields = new Dictionary<string, Field>
        {
            ["winnerIds"] = new TextField(
                (winnerNames.Count > 1 ? "delar segern!" : "vann!") + " 🏆", "winner-banner",
                Strong: string.Join(" & ", winnerNames)),
            ["finalScoreboard"] = new TableField([], [.. rows]),
        };
        return new XmScreenModel(
            surface, fields, [], c.Token,
            Heading: labels["Slutställning"].Self,
            Sub: "Högst total poäng vinner.",
            PlayAgainHref: "/blindbudet",
            ShareText: "Vi spelade just BlindBudet, auktionsspelet där ni lägger hemliga bud utan att bjuda över; närmast (eller exakt) vinner. Online men tillsammans i samma rum. Testa själv!");
    }

    /// <summary>Static game-rules copy — neither data nor judgment about data, so it is
    /// deliberately inexpressible in xm and lives here as residue.</summary>
    private static readonly StepsField HowItWorks = new("Så funkar det",
    [
        new Step("Lägg ett hemligt bud", "i varje budrunda: vad tror du det sanna värdet är?"),
        new Step("Bjud inte över", ": det högsta budet som inte överstiger sant värde vinner. Pricka sant värde exakt så får du 10 poäng. Bjuder du över får du 0."),
        new Step("Högst total vinner.", ""),
    ]);

    /// <summary>The route table: where a command is posted. Both progression commands post
    /// to the /next gear route (EM finding 3: processors in the model, a host button here).</summary>
    private static string Route(AuctionRenderContext c, string command) =>
        $"/blindbudet/{c.State.JoinCode:N}/" + command switch
        {
            nameof(StartAuction) => "start",
            nameof(PlaceBid) => "bid",
            _ => "next",
        };

    private static string StatePath(AuctionRenderContext c, bool withUrl = false) =>
        $"/blindbudet/{c.State.JoinCode:N}/state{(withUrl ? "?url" : "")}";

    private static string Money(decimal value) => value.ToString("0.###", SvSe);
}
