using System.Collections.Generic;
using System.Linq;

namespace Emlang.CodeGen;

/// <summary>
/// The decision model the generated decider dispatches on: the one whose state element has a
/// `phase` prop typed by an enum of `types:`, with its declared lifecycle as the library
/// resolved it (ADR 022, ADR 025). Null for a spec without one: the skeleton is then emitted
/// without guards. This app has one decider per spec; <see cref="SpecReading"/> says so when
/// a spec has more.
/// </summary>
public sealed record GuardedModel(string PhaseEnum, EmLifecycle Lifecycle)
{
    public static GuardedModel? Of(EmSpec spec) =>
        spec.Models.FirstOrDefault(m => m.PhaseEnum is not null) is { } model
        && spec.Lifecycle(model.Name) is { } lifecycle
            ? new GuardedModel(model.PhaseEnum!, lifecycle)
            : null;

    /// <summary>The refused cells of one command's row: each position where the lifecycle
    /// answers, with the rejection it answers there.</summary>
    public IEnumerable<KeyValuePair<string, string>> Refusals(string command) =>
        Lifecycle.Row(command)
            .Where(cell => cell.Value is EmAnswer.Refused)
            .Select(cell => new KeyValuePair<string, string>(cell.Key, ((EmAnswer.Refused)cell.Value).Rejection));

    /// <summary>The positions in which the document declares no answer to the command: it is
    /// neither taken there nor refused. A document that lints has none.</summary>
    public IReadOnlyList<string> Undeclared(string command) =>
        [.. Lifecycle.Row(command).Where(cell => cell.Value is EmAnswer.Undeclared).Select(cell => cell.Key)];
}
