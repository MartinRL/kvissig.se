using System.Collections.Generic;
using System.Linq;

namespace Emlang.CodeGen;

/// <summary>
/// One command as a random history needs to know it, every fact read off the document:
/// who sends it (a person, or a processor and after which events), what it may emit and
/// answer, where it is taken, and where it leaves the position it is taken in.
/// Row and Leaves have one entry per position of the model, in the model's order.
/// </summary>
public sealed record HistoryCommand(
    EmElement Element,
    bool IsProcessors,
    IReadOnlyList<string> Triggers,
    IReadOnlyList<string> Emits,
    IReadOnlyList<string> Refusals,
    IReadOnlyList<string?> Row,
    IReadOnlyList<bool> Leaves)
{
    public string Name => Element.Name;
}

/// <summary>
/// What the document declares about the histories of its decision model (ADR 026), and
/// nothing the document does not say:
///   which commands exist and where each is taken     the lifecycle's matrix (`during:`)
///   whose a command is, and when it is in turn       the initiator of its slice (`a:` or
///                                                    `auto:`) and, for a processor, the
///                                                    events its slice lists before it
///   what a command may emit, and what it may answer  the `e:` and `x:` steps of its slice
///   where an event leads                             `enters:`
///   how to draw a prop, and which ranges are laws    the types (HistoryDraws, TypeWalk)
///   what must hold of every state                    `invariants:` (HistoryInvariants)
/// Null for a spec without a decision model with phases: there is then no matrix to walk.
/// </summary>
public sealed record HistoryModel(
    GuardedModel Guarded,
    EmElement State,
    EmTypes Types,
    IReadOnlyList<HistoryCommand> Commands,
    IReadOnlyList<EmElement> Events,
    IReadOnlyList<EmInvariant> Invariants)
{
    public IReadOnlyList<string> Positions => Guarded.Lifecycle.Positions;

    public static HistoryModel? Of(EmSpec spec)
    {
        if (GuardedModel.Of(spec) is not { } guarded)
            return null;
        var lifecycle = guarded.Lifecycle;
        if (spec.Elements.FirstOrDefault(e => e.Kind == 's' && e.Name == lifecycle.Model) is not { } state)
            return null;
        return new HistoryModel(
            guarded,
            state,
            spec.Types,
            [.. spec.Elements.Where(e => e.Kind == 'c').Select(command => Command(spec, lifecycle, command))],
            [.. spec.Elements.Where(e => e.Kind == 'e')],
            spec.Model(lifecycle.Model)?.Invariants ?? []);
    }

    /// <summary>The positions an event leads to: one, several (the body picks), or none (the
    /// phase stays).</summary>
    public IReadOnlyList<string> Enters(string @event) =>
        Guarded.Lifecycle.Events.FirstOrDefault(e => e.Event == @event)?.Enters ?? [];

    private static HistoryCommand Command(EmSpec spec, EmLifecycle lifecycle, EmElement command)
    {
        var slice = CommandSlice.Of(spec, command.Name);
        var row = lifecycle.Row(command.Name).ToDictionary(cell => cell.Key, cell => cell.Value);
        var initiators = spec.InitiatorsOf(command.Name).ToList();
        var processors = initiators.Count > 0 && initiators.All(initiator => initiator.IsAutomation);
        return new HistoryCommand(
            command,
            processors,
            processors ? slice.Before : [],
            slice.Events,
            slice.Rejections,
            [.. lifecycle.Positions.Select(position => row.TryGetValue(position, out var rejection) ? rejection : null)],
            [.. lifecycle.Positions.Select(position => lifecycle.IsTaken(command.Name, position) && Leaves(lifecycle, slice.Events, position))]);
    }

    /// <summary>A command leaves a position when one of its events enters somewhere else.</summary>
    private static bool Leaves(EmLifecycle lifecycle, IReadOnlyList<string> emits, string position) =>
        lifecycle.Events.Any(e => emits.Contains(e.Event) && e.Enters.Count > 0 && !e.Enters.Contains(position));
}
