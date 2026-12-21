using System.Collections.Generic;
using System.Linq;

namespace Emlang.CodeGen;

/// <summary>
/// What the slice of a command says about its decision, read off the steps of the slice in
/// document order: the events listed BEFORE the command (what a processor is in turn after),
/// the events listed AFTER it (what an accepted decision may emit), and the `x:` steps (what
/// its hand-written body may answer). The generated decider makes the last two the TYPE of
/// the body (ADR 029); the generated history test draws and asserts by all three (ADR 026).
/// Empty for a command no slice holds.
/// </summary>
public sealed record CommandSlice(
    IReadOnlyList<string> Before, IReadOnlyList<string> Events, IReadOnlyList<string> Rejections)
{
    public static CommandSlice Of(EmSpec spec, string command)
    {
        var steps = spec.Chains
            .Select(chain => chain.Steps)
            .FirstOrDefault(chain => chain.Any(step => Is(step, command)))
            ?? [];
        var at = steps.TakeWhile(step => !Is(step, command)).Count();
        return new CommandSlice(Names(steps.Take(at), 'e'), Names(steps.Skip(at + 1), 'e'), Names(steps, 'x'));
    }

    private static bool Is(EmElement step, string command) => step.Kind == 'c' && step.Name == command;

    private static IReadOnlyList<string> Names(IEnumerable<EmElement> steps, char kind) =>
        [.. steps.Where(step => step.Kind == kind).Select(step => step.Name).Distinct()];
}
