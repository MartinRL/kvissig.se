using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using Emlang.Predicates;

namespace Emlang.CodeGen;

/// <summary>
/// One `holds:` of an invariant as the history test checks it (ADR 028). An invariant whose
/// `holds:` is a list is a conjunction "whose members are reported one by one": each member is
/// an entry of its own, with its own count of the states that exercised it, and is named by
/// the sentence and its place in the list. Holds and Exercised are C# over the state `s`;
/// Problem says why there is none (a predicate this generator has no C# for).
/// </summary>
public sealed record HistoryInvariant(
    string Sentence,
    string Text,
    IReadOnlyList<string> During,
    IReadOnlyList<string> Derived,
    string Method,
    string Holds,
    string Exercised,
    string? Problem)
{
    /// <summary>The method that tells whether a state exercises the predicate.</summary>
    public string ExercisedMethod => Method + "Exercised";
}

/// <summary>
/// The invariants a document declares on its decision model, each `holds:` turned into a C#
/// predicate over the typed state by <see cref="PredicateEmitter"/>. Nothing is decided here:
/// the predicate is the library's checked tree, `during:` is as written (none: every position
/// but absent), and the derived props a predicate stands on are the library's reading.
/// </summary>
public static class HistoryInvariants
{
    public static IReadOnlyList<HistoryInvariant> Of(HistoryModel model)
    {
        var methods = new HashSet<string>(StringComparer.Ordinal);
        var found = new List<HistoryInvariant>();
        foreach (var invariant in model.Invariants)
        {
            var members = invariant.Holds.Where(holds => holds.Predicate is not null).ToList();
            for (var i = 0; i < members.Count; i++)
                found.Add(Member(invariant, members[i], members.Count == 1 ? null : i + 1, members.Count, methods));
        }
        return found;
    }

    private static HistoryInvariant Member(EmInvariant invariant, EmHolds holds, int? member, int members, HashSet<string> methods)
    {
        var predicate = holds.Predicate!;
        var sentence = member is { } number
            ? $"{invariant.Sentence} ({number.ToString(CultureInfo.InvariantCulture)} of {members.ToString(CultureInfo.InvariantCulture)})"
            : invariant.Sentence;
        var method = Unique(MethodName(invariant.Sentence) + (member?.ToString(CultureInfo.InvariantCulture) ?? ""), methods);
        var (text, during, derived) = (OneLine(holds.Text), invariant.During ?? [], PredicateWalk.Derived(predicate));
        try
        {
            return new HistoryInvariant(
                sentence, text, during, derived, method, PredicateEmitter.Holds(predicate), PredicateEmitter.Exercised(predicate), null);
        }
        catch (NotSupportedException refused)
        {
            return new HistoryInvariant(sentence, text, during, derived, method, "false", "false", refused.Message);
        }
    }

    /// <summary>A sentence as a C# method name: its words, each capitalized, and nothing else.</summary>
    public static string MethodName(string sentence)
    {
        var name = new StringBuilder();
        var start = true;
        foreach (var letter in sentence)
        {
            if (!char.IsLetterOrDigit(letter))
            {
                start = true;
                continue;
            }
            name.Append(start ? char.ToUpperInvariant(letter) : letter);
            start = false;
        }
        return name.Length == 0 || char.IsDigit(name[0]) ? "Invariant" + name : name.ToString();
    }

    /// <summary>Two sentences that differ only in punctuation would be one method: the second is numbered.</summary>
    private static string Unique(string wanted, HashSet<string> taken)
    {
        var name = wanted;
        for (var number = 2; !taken.Add(name) || !taken.Add(name + "Exercised"); number++)
            name = wanted + "_" + number.ToString(CultureInfo.InvariantCulture);
        return name;
    }

    /// <summary>A predicate folded over several lines of YAML, as one line of a report.</summary>
    private static string OneLine(string text) =>
        string.Join(" ", text.Split([' ', '\t', '\r', '\n'], StringSplitOptions.RemoveEmptyEntries));
}
