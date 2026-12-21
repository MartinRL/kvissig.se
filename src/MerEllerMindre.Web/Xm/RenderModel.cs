using Xmlang;

namespace MerEllerMindre.Web.Xm;

/// <summary>The closed set of command input idioms. None = a plain submit button.
/// Grows only by plan-level decision (MEM adds DirectionPicker/DifferenceSlider).</summary>
public enum CommandInput { None, Keypad }

/// <summary>A composed command materialized for rendering: its xm $self label, the
/// hand-written endpoint route it posts to, and its input idiom. The interpreter renders
/// the FORM only — binding records, endpoints and Decider dispatch stay hand-written.
/// Confirm is the assent question of a command composed with <c>confirm: true</c>, asked
/// before the command is sent. DisabledReason is the label of the rejection the decider
/// would answer now: the command is drawn, disabled, with that text beneath it (never hidden
/// by state alone). Both come from the document, through <see cref="ComposedCommand.Offer"/> (ADR 024, ADR 027).</summary>
public sealed record CommandModel(
    string Name,
    string Label,
    string Route,
    CommandInput Input = CommandInput.None,
    string? InputLabel = null,
    string? Unit = null,
    string? Confirm = null,
    string? DisabledReason = null);

/// <summary>
/// Everything SurfaceRenderer needs for one screen: the xm surface (composition order,
/// salience tiers), the materialized FieldBag keyed by EM field names, the commands, and
/// the residue chrome slots. Presence contract: the xm owns order and tier; the BAG owns
/// presence — a field the materializer leaves out (e.g. data composed into another field's
/// copy, or an on-demand id nobody renders) is a deliberate, unit-tested judgment, never a
/// render-time fallback.
/// </summary>
public sealed record XmScreenModel(
    XmSurface Surface,
    IReadOnlyDictionary<string, Field> Fields,
    IReadOnlyList<CommandModel> Commands,
    string Token,
    string? Heading = null,
    string? Sub = null,
    string? Footer = null,
    string? PollPath = null,
    string? PlayAgainHref = null,
    string? ShareText = null,
    StepsField? Steps = null,
    // Optional per-item citation (a collapsed "Källa" disclosure with auto-linked URLs) —
    // residue chrome like Steps: the EM view carries no source field, so it rides beside
    // the bag rather than through a tier.
    string? Source = null);
