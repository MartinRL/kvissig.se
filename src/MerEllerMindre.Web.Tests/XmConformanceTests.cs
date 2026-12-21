using System.Text;
using AwesomeAssertions;
using Xmlang;
using Xunit;

namespace MerEllerMindre.Web.Tests;

/// <summary>
/// The shipped screens held against the resolver of the xm package, over every situation of the
/// three games (ADR 027). A situation is a game, the acts that lead to it and the participant
/// who looks: the 57 rows of <c>prototypes/lean/s4-xm-interp/out/compare.md</c>, each written
/// as its script (17 for BlindBudet, 17 for Tänk Till Tusen, 23 for Mer eller Mindre).
///
/// For every row the real application is driven to that state over HTTP, the fragment the
/// viewer is rendered is read through its two data attributes (which surface, which commands,
/// enabled or disabled with which reason), and the resolver is asked the same question: the
/// persona her acted roles give, the position of the game, the last slice that advanced her,
/// then <see cref="XmResolver.Resolve"/>. The two must say the same.
///
/// 51 rows agree. Six differ, and each is pinned here as the exact difference it is, with its
/// reason, so that the test turns red the day either side changes: a characterization, not a
/// weakened assertion. Surface selection stays hand-written (<c>*Surfaces.Select</c>); this
/// test is what holds it to the derivation.
/// </summary>
public sealed class XmConformanceTests : IClassFixture<TestAppFactory>
{
    private readonly TestAppFactory _factory;

    public XmConformanceTests(TestAppFactory factory) => _factory = factory;

    /// <summary>One row: the game, its number in the table, who looks (M the host, N a player),
    /// what has happened, the script that makes it happen, and the surface the table says she
    /// is on. <paramref name="Navigates"/>: she went somewhere herself (a GET, no event).</summary>
    internal sealed record Situation(
        string Game, int Number, string Viewer, string What, string Script, string Surface, string? Navigates = null);

    /// <summary>What the two sides said of one row.</summary>
    internal sealed record Held(string? DrawnSurface, string Application, string Resolver, bool Agrees)
    {
        public string Outcome => Agrees ? "agrees" : $"application: {Application}; resolver: {Resolver}";
    }

    // --- The 57 situations ------------------------------------------------------------------------

    /// <summary>BlindBudet and Tänk Till Tusen: one answer a round, 17 situations each.</summary>
    private static IReadOnlyList<Situation> OneAnswerARound(string spec)
    {
        var g = PlayedGame.Of(spec);
        var answer = g.Answer;
        var three = $"{g.Lobby}, {g.Join} O";
        var next = $"{g.RoundResults}, {g.Next} M";
        Situation Row(int number, string viewer, string what, string script, string surface) =>
            new(spec, number, viewer, what, script, surface);
        return
        [
            Row(1, "M", "host has opened, alone", $"{g.Open} M", "LobbyVärd"),
            Row(2, "M", "a player joins (2 players)", g.Lobby, "LobbyVärd"),
            Row(3, "N", "she has joined", g.Lobby, "LobbySpelare"),
            Row(4, "N", "another player joins", three, "LobbySpelare"),
            Row(5, "M", "host has started", g.Started, g.Card),
            Row(6, "N", "host has started", g.Started, g.Card),
            Row(7, "N", "she has answered", $"{g.Started}, {answer} N", "Väntan"),
            Row(8, "N", "another player answers, she has not", $"{three}, {g.Start} M, {answer} O", g.Card),
            Row(9, "M", "host has answered", $"{g.Started}, {answer} M", "Väntan"),
            Row(10, "M", "a player answers, host has not", $"{g.Started}, {answer} N", g.Card),
            Row(11, "M", "all answers in, round scored (more rounds left)", g.RoundResults, "RundresultatVärd"),
            Row(12, "M", "all answers in, last round scored", g.LastRoundResults, "RundresultatVärd"),
            Row(13, "N", "all answers in, round scored", g.RoundResults, "RundresultatSpelare"),
            Row(14, "M", "next round begins (the host's button sends it)", next, g.Card),
            Row(15, "N", "next round begins", next, g.Card),
            Row(16, "M", "game has ended", g.Ended, "Slutställning"),
            Row(17, "N", "game has ended", g.Ended, "Slutställning"),
        ];
    }

    /// <summary>Mer eller Mindre: the two-stage round adds the reveal, the tap-through and the
    /// difference, 23 situations.</summary>
    private static IReadOnlyList<Situation> TwoAnswersARound()
    {
        const string spec = "mer-eller-mindre", direction = "SubmitDirection", difference = "SubmitDifference";
        var g = PlayedGame.Of(spec);
        var three = $"{g.Lobby}, {g.Join} O";
        var revealed = $"{g.Started}, {direction} M, {direction} N, RevealDirection";
        var next = $"{g.RoundResults}, {g.Next} M";
        Situation Row(int number, string viewer, string what, string script, string surface, string? navigates = null) =>
            new(spec, number, viewer, what, script, surface, navigates);
        return
        [
            Row(1, "M", "host has opened, alone", $"{g.Open} M", "LobbyVärd"),
            Row(2, "M", "a player joins (2 players)", g.Lobby, "LobbyVärd"),
            Row(3, "N", "she has joined", g.Lobby, "LobbySpelare"),
            Row(4, "N", "another player joins", three, "LobbySpelare"),
            Row(5, "M", "host has started", g.Started, "Riktningsfråga"),
            Row(6, "N", "host has started", g.Started, "Riktningsfråga"),
            Row(7, "N", "she has answered", $"{g.Started}, {direction} N", "Väntan"),
            Row(8, "N", "another player answers, she has not", $"{three}, {g.Start} M, {direction} O", "Riktningsfråga"),
            Row(9, "M", "host has answered", $"{g.Started}, {direction} M", "Väntan"),
            Row(10, "M", "a player answers, host has not", $"{g.Started}, {direction} N", "Riktningsfråga"),
            Row(11, "M", "all directions in, direction revealed", revealed, "Riktningsavslöjande"),
            Row(12, "N", "all directions in, direction revealed", revealed, "Riktningsavslöjande"),
            Row(13, "N", "she taps through to the difference (GET, no event)", revealed, "Skillnadsfråga", "/difference"),
            Row(14, "N", "she has sized the difference", $"{revealed}, {difference} N", "Väntan"),
            Row(15, "M", "host has sized the difference", $"{revealed}, {difference} M", "Väntan"),
            Row(16, "M", "a player sizes the difference, host has not", $"{revealed}, {difference} N", "Riktningsavslöjande"),
            Row(17, "M", "all answers in, round scored (more rounds left)", g.RoundResults, "RundresultatVärd"),
            Row(18, "M", "all answers in, last round scored", g.LastRoundResults, "RundresultatVärd"),
            Row(19, "N", "all answers in, round scored", g.RoundResults, "RundresultatSpelare"),
            Row(20, "M", "next round begins (the host's button sends it)", next, "Riktningsfråga"),
            Row(21, "N", "next round begins", next, "Riktningsfråga"),
            Row(22, "M", "game has ended", g.Ended, "Slutställning"),
            Row(23, "N", "game has ended", g.Ended, "Slutställning"),
        ];
    }

    private static readonly IReadOnlyList<Situation> Situations =
        [.. OneAnswerARound("blindbudet"), .. OneAnswerARound("tank-till-tusen"), .. TwoAnswersARound()];

    public static TheoryData<string, int> Every()
    {
        var data = new TheoryData<string, int>();
        foreach (var situation in Situations)
            data.Add(situation.Game, situation.Number);
        return data;
    }

    // --- The documented difference -------------------------------------------------------------------

    /// <summary>Why six rows differ, and why they stay (DESIGN, xm point 8).</summary>
    private const string TheOwnersCall =
        "the Event Model gives next and end to a processor (auto: System), the product has the host press a button; "
        + "changing either changes the product, so it is the owner's call and the difference is said out loud";

    /// <summary>The six rows, each as the exact difference it is: on the host's round results
    /// the application draws the one of next and end that would be taken, and the resolver
    /// renders neither, because no role a persona holds is an automation's.</summary>
    private static readonly IReadOnlyDictionary<(string Game, int Number), string> Pinned =
        new Dictionary<(string, int), string>
        {
            [("blindbudet", 11)] = "application: RundresultatVärd with AskNextLot; resolver: RundresultatVärd with no command",
            [("blindbudet", 12)] = "application: RundresultatVärd with EndAuction; resolver: RundresultatVärd with no command",
            [("tank-till-tusen", 11)] = "application: RundresultatVärd with AskNextPuzzle; resolver: RundresultatVärd with no command",
            [("tank-till-tusen", 12)] = "application: RundresultatVärd with EndGame; resolver: RundresultatVärd with no command",
            [("mer-eller-mindre", 17)] = "application: RundresultatVärd with AskNextQuestion; resolver: RundresultatVärd with no command",
            [("mer-eller-mindre", 18)] = "application: RundresultatVärd with EndGame; resolver: RundresultatVärd with no command",
        };

    // --- Holding one row ---------------------------------------------------------------------------------

    private async Task<Held> Hold(Situation situation)
    {
        var game = PlayedGame.Of(situation.Game);
        var table = await new Table(_factory, game).Play(situation.Script);
        var resolved = table.Resolved(situation.Viewer);

        if (situation.Navigates is not null)
            (await table.Sees(situation.Viewer)).Surface.Should().Be(resolved.Current,
                "before she navigates she is where the last event put her");

        var drawn = await table.Sees(situation.Viewer, situation.Navigates ?? "/state");
        // Where the selection default puts her; after a navigation of her own, the surface
        // she went to, which must be one the resolver gives her in this position.
        var on = situation.Navigates is null
            ? resolved.Current
            : resolved.Surfaces.FirstOrDefault(surface => surface.Bound && surface.Name == drawn.Surface)?.Name;
        var rendered = resolved.Surfaces.SingleOrDefault(surface => surface.Name == on)?.Commands
            .Where(command => command.Rendered).ToList() ?? [];

        return new Held(
            drawn.Surface,
            Describe(drawn.Surface, drawn.Commands.Select(command => command.Disabled ? $"{command.Name} (disabled: {command.Reason})" : command.Name)),
            Describe(on, rendered.Select(Said)),
            Agree(game, drawn, on, rendered));
    }

    /// <summary>A rendered command as the resolver says it: by its name when the lifecycle
    /// takes it, with the state guards it names for the decider, or as refused.</summary>
    private static string Said(XmResolvedCommand command) => command.Enablement switch
    {
        XmEnablement.Refused refused => $"{command.Command} (refused: {refused.Rejection})",
        XmEnablement.Taken { StateGuards.Count: > 0 } taken => $"{command.Command} (ask the decider: {string.Join(", ", taken.StateGuards)})",
        _ => command.Command,
    };

    private static string Describe(string? surface, IEnumerable<string> commands)
    {
        var drawn = commands.ToList();
        return $"{surface ?? "no surface"} with {(drawn.Count == 0 ? "no command" : string.Join(", ", drawn))}";
    }

    private static bool Agree(PlayedGame game, Drawn drawn, string? surface, IReadOnlyList<XmResolvedCommand> rendered) =>
        drawn.Surface == surface
        && drawn.Commands.Select(command => command.Name).SequenceEqual(rendered.Select(command => command.Command))
        && drawn.Commands.Zip(rendered).All(pair => Agree(game, pair.First, pair.Second.Enablement));

    /// <summary>
    /// Enablement, in its two layers. Taken by the lifecycle: drawn enabled, or drawn disabled
    /// with the label of one of the state guards the resolver names for the decider (the dry
    /// run answered it). Refused by the lifecycle: drawn disabled with that rejection's label.
    /// </summary>
    private static bool Agree(PlayedGame game, DrawnCommand drawn, XmEnablement enablement) => enablement switch
    {
        XmEnablement.Taken taken => !drawn.Disabled || taken.StateGuards.Any(guard => game.Label(guard) == drawn.Reason),
        XmEnablement.Refused { Rejection: { } rejection } => drawn.Disabled && game.Label(rejection) == drawn.Reason,
        _ => false,
    };

    // --- The test ----------------------------------------------------------------------------------------

    [Theory]
    [MemberData(nameof(Every))]
    public async Task The_application_draws_what_the_resolver_resolves(string game, int number)
    {
        var situation = Situations.Single(row => row.Game == game && row.Number == number);

        var held = await Hold(situation);

        held.DrawnSurface.Should().Be(situation.Surface,
            "the script leads to the situation the row names ({0}: {1})", situation.Viewer, situation.What);
        held.Outcome.Should().Be(Pinned.GetValueOrDefault((game, number), "agrees"),
            Pinned.ContainsKey((game, number)) ? TheOwnersCall : "the hand-written presentation conforms to the derivation");
    }

    [Fact]
    public async Task Of_the_57_situations_51_agree_and_6_are_the_documented_difference()
    {
        var rows = new List<(Situation Situation, Held Held)>();
        foreach (var situation in Situations)
            rows.Add((situation, await Hold(situation)));

        // The table of every row, for whoever reads the run: beside the test assembly.
        await File.WriteAllTextAsync(Path.Combine(AppContext.BaseDirectory, "xm-conformance.md"), Report(rows));

        rows.Should().HaveCount(57);
        rows.Count(row => row.Held.Agrees).Should().Be(51);
        rows.Where(row => !row.Held.Agrees).Select(row => (row.Situation.Game, row.Situation.Number))
            .Should().BeEquivalentTo(Pinned.Keys, TheOwnersCall);
    }

    /// <summary>The six rows are no secret of this test: they are the two commands per game
    /// the linter warns about, composed for the host and sent by no person in the Event Model.</summary>
    [Theory]
    [InlineData("blindbudet", "AskNextLot", "EndAuction")]
    [InlineData("tank-till-tusen", "AskNextPuzzle", "EndGame")]
    [InlineData("mer-eller-mindre", "AskNextQuestion", "EndGame")]
    public void The_documented_difference_is_what_the_linter_warns_about(string spec, string next, string end)
    {
        var game = PlayedGame.Of(spec);

        var warned = XmLinter.Lint(game.Xm, game.Em)
            .Where(finding => finding.Severity == XmSeverity.Warning)
            .ToList();

        warned.Should().HaveCount(2).And.OnlyContain(finding => finding.Rule == "xm-command-trigger-mismatch");
        warned.Select(finding => finding.Message).Should().Contain(message => message.Contains($"'{next}'"))
            .And.Contain(message => message.Contains($"'{end}'"));
        (game.Next, game.End).Should().Be((next, end));
    }

    private static string Report(IReadOnlyList<(Situation Situation, Held Held)> rows)
    {
        var report = new StringBuilder();
        report.AppendLine("| Game | # | Viewer | Situation | The application draws | The resolver resolves | Outcome |");
        report.AppendLine("| --- | ---: | --- | --- | --- | --- | --- |");
        foreach (var (situation, held) in rows)
            report.AppendLine(
                $"| {situation.Game} | {situation.Number} | {(situation.Viewer == "M" ? "Värd" : "Spelare")} | {situation.What} "
                + $"| {held.Application} | {held.Resolver} "
                + $"| {(held.Agrees ? "agrees" : Pinned.ContainsKey((situation.Game, situation.Number)) ? "pinned" : "FINDING")} |");
        return report.ToString();
    }
}
