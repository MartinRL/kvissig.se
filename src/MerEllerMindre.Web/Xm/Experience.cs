using Emlang;
using Xmlang;

namespace MerEllerMindre.Web.Xm;

/// <summary>
/// What the two models of one game say a viewer is shown and may send: the answers of the
/// resolver of the xm package (<see cref="XmResolver"/>), taken at run time instead of being
/// written by hand (ADR 027). A surface asks it which of its commands this viewer is drawn,
/// with which confirm and whether the lifecycle takes it where the game is; an endpoint asks it
/// whether a posted command is hers to send. So what is drawn and what is executed are one
/// answer, and it is the documents' answer.
///
/// The resolver is a pure function of the two models, a viewer and a position, and a game has
/// few of each: every persona and the viewer without one, by every position. All of them are
/// resolved once, when the document is loaded, and a render looks its situation up. A resolve
/// costs 40 to 200 microseconds and 65 to 140 kB; the lobby polls once a second per phone.
///
/// What the resolver cannot know stays with the caller: which persona the viewer is and where
/// the instance is (<see cref="Situation"/>, from the folded state), which surface she is on
/// (the hand-written selectors, held to the resolver by a conformance test), and whether a
/// state guard holds now (a dry run of the decider, passed to <see cref="ComposedCommand.Offer"/>).
/// </summary>
public sealed class Experience
{
    /// <summary>The member of a generated phase enum that stands for <c>absent</c>.</summary>
    private const string NotCreated = "NotCreated";

    private readonly Dictionary<(string? Persona, XmPosition Position), XmResolved> seen = [];
    private readonly Dictionary<(string? Persona, XmPosition Position), HashSet<string>> sendable = [];
    private readonly Dictionary<(string? Persona, XmPosition Position, string Surface, string Command), ComposedCommand> composed = [];
    private readonly Dictionary<(XmPosition Position, string Command), string?> refused = [];
    private readonly Dictionary<string, XmPersona?> personas;
    private readonly Dictionary<string, XmPosition> positions;
    private readonly HashSet<string> processors;

    public Experience(EmSpec em, XmSpec xm)
    {
        Em = em;
        Xm = xm;
        personas = em.ActorRoles().ToDictionary(
            role => role, role => XmResolver.PersonaFor(em, xm, [role]), StringComparer.OrdinalIgnoreCase);
        // One decision model per game: a phase names its position. A second model with a phase
        // of the same name would have to be told apart here, and this throws until it is.
        var everywhere = XmResolver.Positions(em);
        positions = everywhere.OfType<XmPosition.In>().ToDictionary(
            position => position.Phase, position => (XmPosition)position, StringComparer.OrdinalIgnoreCase);
        var commands = em.Elements.Where(element => element.Kind == 'c').Select(element => element.Name).ToList();
        processors = [.. commands.Where(command => !em.InitiatorsOf(command).Any(initiator => initiator.IsActor()))];

        foreach (var position in everywhere)
        {
            foreach (var command in commands)
                refused[(position, command)] = Rejection(XmResolver.Enablement(em, command, position));
            foreach (var viewer in XmResolver.Personas(em, xm).Append<XmPersona?>(null))
                Resolve(new XmSituation(viewer, position));
        }
    }

    public EmSpec Em { get; }

    public XmSpec Xm { get; }

    /// <summary>Nobody, looking at no instance: who opens a game is, until it is open.</summary>
    public static XmSituation Nowhere { get; } = new(null, new XmPosition.Absent());

    /// <summary>
    /// A viewer at an instance, as the resolver is asked: the persona of somebody who has acted
    /// in <paramref name="role"/> there (the one with the fewest roles that holds it), or no
    /// persona for a viewer who has acted in none (null); and the position the instance's
    /// <paramref name="phase"/> is.
    /// </summary>
    public XmSituation Situation(Enum phase, string? role) =>
        new(role is null ? null : personas[role], Position(phase));

    private XmPosition Position(Enum phase) =>
        phase.ToString() is var name && name == NotCreated ? Nowhere.Position : positions[name];

    /// <summary>Everything the resolver gives the viewer in the situation, resolved at load.</summary>
    public XmResolved Seen(XmSituation at) => seen[Key(at)];

    /// <summary>
    /// Is <paramref name="command"/> hers to send where the instance is: some surface she has
    /// there renders it to her, and the lifecycle does not refuse it there. An endpoint
    /// executes a posted command only when this is true. Whether a state guard would refuse it
    /// is not asked here: executing the command asks the decider.
    /// </summary>
    public bool MaySend(XmSituation at, string command) => sendable[Key(at)].Contains(command);

    /// <summary>
    /// What a post that is not executed is answered with: null when the command is hers to
    /// send; else the label of the rejection the lifecycle answers where the instance is; and
    /// where it is the role clause that withholds it, an empty text, since no rejection of the
    /// Event Model says "not yours" and a label cannot hold what the model does not declare.
    /// </summary>
    public string? Denial(XmSituation at, string command)
    {
        if (MaySend(at, command))
            return null;
        return refused.GetValueOrDefault((at.Position, command)) is { } rejection
            ? XmLabels.Of(Xm, Rejections.Locale, rejection)
            : "";
    }

    /// <summary>
    /// The command as the viewer has it on the surface where the instance is, or nothing when
    /// she has no such surface there or it does not compose the command: the presentation
    /// cannot draw what the documents do not arrange.
    /// </summary>
    public ComposedCommand? Composed(XmSituation at, string surface, string command) =>
        composed.GetValueOrDefault((at.Viewer?.Name, at.Position, surface, command));

    /// <summary>
    /// The bare form of <paramref name="command"/> as the viewer has it: the surface the
    /// Defaults derive for a command no surface that applies to her composes (named by its
    /// slice). Null when she is owed no such form.
    /// </summary>
    public ComposedCommand? BareForm(XmSituation at, string command) =>
        Seen(at).Surfaces
            .Where(surface => surface.Kind == XmSurfaceKind.BareForm)
            .Select(surface => Composed(at, surface.Name, command))
            .FirstOrDefault(form => form is not null);

    /// <summary>
    /// The unidentified viewer (xm, Defaults): at an instance, a viewer without a persona is
    /// routed to the bare form of the first command she can send that is taken there. This is
    /// that command, or null when she has a persona or the resolver puts her on a surface.
    /// </summary>
    public string? RoutedTo(XmSituation at) =>
        at.Viewer is null
        && Seen(at) is var resolved
        && resolved.Surfaces.FirstOrDefault(surface => surface.Name == resolved.Current) is { Kind: XmSurfaceKind.BareForm } form
            ? form.Commands[0].Command
            : null;

    // --- private -------------------------------------------------------------------------------

    private static (string? Persona, XmPosition Position) Key(XmSituation at) => (at.Viewer?.Name, at.Position);

    private void Resolve(XmSituation at)
    {
        var resolved = XmResolver.Resolve(Em, Xm, at);
        seen[Key(at)] = resolved;
        foreach (var surface in resolved.Surfaces)
            foreach (var item in surface.Commands)
                composed[(at.Viewer?.Name, at.Position, surface.Name, item.Command)] =
                    new ComposedCommand(Xm, surface, item) { Drawn = Draws(at, item), Refused = Refusal(at.Position, item) };
        sendable[Key(at)] =
        [
            .. resolved.Surfaces.SelectMany(surface => surface.Commands)
                .Where(item => Draws(at, item) && Refusal(at.Position, item) is null)
                .Select(item => item.Command),
        ];
    }

    /// <summary>
    /// The role clause as the application draws it: what the resolver renders, and ONE thing
    /// the resolver does not. THE DOCUMENTED DIFFERENCE (DESIGN, xm point 8; ADR 027): a
    /// command the Event Model gives to a processor and the Experience Model composes on a
    /// surface is drawn to the persona who has that surface. It is the host's "next" button:
    /// two commands per game, the two the linter warns about (xm-command-trigger-mismatch),
    /// and the six rows the conformance test pins. Never to a viewer without a persona.
    /// </summary>
    private bool Draws(XmSituation at, XmResolvedCommand item) =>
        item.Rendered || (at.Viewer is not null && processors.Contains(item.Command));

    /// <summary>The rejection the lifecycle answers to a composed command where the instance
    /// is, or null when it takes it. A surface about no instance defers to the position.</summary>
    private string? Refusal(XmPosition position, XmResolvedCommand item) =>
        item.Enablement is XmEnablement.PerInstance
            ? refused.GetValueOrDefault((position, item.Command))
            : Rejection(item.Enablement);

    /// <summary>A lifecycle refusal as the name of its rejection (empty when the Event Model
    /// declares none there, which em lint reports); null for anything the lifecycle takes.</summary>
    private static string? Rejection(XmEnablement enablement) =>
        enablement is XmEnablement.Refused answer ? answer.Rejection ?? "" : null;
}

/// <summary>
/// One command as one viewer has it on one surface where the instance is: what the resolver
/// says of it, ready to be drawn. Made by <see cref="Experience"/> when the document is loaded.
/// </summary>
public sealed class ComposedCommand
{
    private readonly XmSpec xm;
    private readonly XmResolvedCommand item;

    internal ComposedCommand(XmSpec xm, XmResolvedSurface surface, XmResolvedCommand item)
    {
        this.xm = xm;
        this.item = item;
        Surface = surface.Name;
    }

    /// <summary>The surface she has it on, as the resolver names it (a bare form is named by
    /// its slice).</summary>
    public string Surface { get; }

    /// <summary>The role clause: it is drawn to her. A command that is not stays out of her
    /// experience, and a hand-written answer idiom built around it is not hers either.</summary>
    public bool Drawn { get; internal init; }

    /// <summary>The rejection the lifecycle answers to it where the instance is; null: taken.</summary>
    internal string? Refused { get; init; }

    /// <summary>
    /// The command as it is drawn, posting to <paramref name="route"/>, or nothing when it is
    /// not drawn to her. Confirm and its copy come from the document. Enablement comes in the
    /// resolver's two layers: refused by the lifecycle, it is drawn disabled with that
    /// rejection's label; taken by the lifecycle, <paramref name="dryRun"/> asks the decider on
    /// the state being drawn (for a command that can be formed without the viewer's input) and
    /// a rejection it answers disables the command with its label. Never hidden by state alone.
    /// </summary>
    public CommandModel? Offer(string route, Func<string?>? dryRun = null)
    {
        if (!Drawn)
            return null;

        var offered = new CommandModel(
            item.Command, XmLabels.Of(xm, Rejections.Locale, item.Command), route,
            Confirm: item.Confirm ? XmLabels.Confirm(xm, Rejections.Locale, item.Command) : null);
        var refusal = Refused ?? (item.Enablement is XmEnablement.Taken ? dryRun?.Invoke() : null);
        return refusal is null ? offered : offered with { DisabledReason = XmLabels.Of(xm, Rejections.Locale, refusal) };
    }
}

/// <summary>A fragment request from a viewer who is routed elsewhere.</summary>
public static class Routed
{
    /// <summary>Send the viewer to <paramref name="page"/>: htmx follows <c>HX-Redirect</c>
    /// with a navigation of the whole page and swaps nothing in, so no surface that is not
    /// hers is drawn on the way.</summary>
    public static IResult To(HttpContext http, string page)
    {
        http.Response.Headers["HX-Redirect"] = page;
        return Results.Ok();
    }
}
