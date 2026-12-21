using Emlang;
using Xmlang;

namespace MerEllerMindre.Web.Xm;

/// <summary>
/// The copy of a rejection lives with the labels of its game's Experience Model, keyed by the
/// rejection's name (ADR 023): <c>NotEnoughPlayers: Det behövs minst 2 spelare.</c> under
/// <c>labels: sv:</c>. An endpoint answers a refused command with one lookup here, where each
/// game used to keep an exhaustive switch from rejection to text. Exhaustiveness moved with the
/// copy: <see cref="Unlabelled"/> names every rejection an Event Model declares that has no
/// label, and <see cref="XmCatalog"/> refuses to start while there is one.
/// </summary>
public static class Rejections
{
    /// <summary>The locale the site is written in.</summary>
    public const string Locale = "sv";

    /// <summary>The text for a rejection a decider returned: the label keyed by the name of
    /// its type (the value a decider's error union holds).</summary>
    public static string Copy(XmSpec xm, object? rejection) =>
        Copy(xm, rejection?.GetType().Name ?? throw new ArgumentNullException(nameof(rejection)));

    /// <summary>The text for a rejection by its name.</summary>
    public static string Copy(XmSpec xm, string rejection) =>
        xm.Labels[Locale].Elements[rejection].Self!;

    /// <summary>The rejections <paramref name="em"/> declares that have no label of their own
    /// in <paramref name="xm"/>. Empty when the copy is exhaustive.</summary>
    public static IReadOnlyList<string> Unlabelled(XmSpec xm, EmSpec em)
    {
        var labels = xm.Labels.TryGetValue(Locale, out var map) ? map.Elements : null;
        return [.. Declared(em).Where(name =>
            labels is null || !labels.TryGetValue(name, out var label) || string.IsNullOrWhiteSpace(label.Self))];
    }

    /// <summary>
    /// Every rejection an Event Model declares, each once: its <c>x:</c> steps, and every name
    /// the lifecycle of a decision model gives (<c>absent:</c> on the state element, and
    /// <c>otherwise:</c> on a command as one name or as a mapping from position to name). It
    /// is read off the model the Emlang library parsed, by the code the linter runs: the web
    /// project does not read the YAML a second time.
    /// </summary>
    public static IReadOnlyList<string> Declared(EmSpec em) =>
        [.. em.Elements.Where(element => element.Kind == 'x').Select(element => element.Name)
            .Concat(em.Lifecycles.SelectMany(lifecycle => NamedBy(lifecycle)))
            .Distinct()];

    /// <summary>The rejections a lifecycle names: the model's `absent:`, then what each of
    /// its commands answers where it is not taken.</summary>
    private static IEnumerable<string> NamedBy(EmLifecycle lifecycle) =>
        lifecycle.Commands
            .SelectMany(Refusals)
            .Prepend(lifecycle.Absent)
            .OfType<string>();

    /// <summary>What one command's `otherwise:` names: one rejection per position of the
    /// mapping form, or the one name (null when the command is taken everywhere).</summary>
    private static IEnumerable<string?> Refusals(EmCommandLifecycle command)
    {
        if (command.OtherwiseIn is { } byPosition)
            return byPosition.Values;
        return [command.Otherwise];
    }
}
