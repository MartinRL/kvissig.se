namespace MerEllerMindre.Domain.Tests;

/// <summary>
/// The seam of the generated random histories (Histories.g.cs, ADR 026): what
/// specs/mer-eller-mindre.em.yaml cannot say. The context, and the packs a game can be opened
/// on (the catalog is reference data of the context, on no element of the document).
///
/// The packs decide what the test can see. They hold what the type allows
/// (`Question.valueA` / `valueB: decimal`, no range), which is more than the live catalog holds:
///   in the live catalog (3 955 cards)  fractions (610 cards), a zero (13 cards), and one
///                                      card with a value below zero (-6 and 27 °C)
///   not in it, and the type and the parser allow it
///                                      fewer cards than the round count (the smallest live
///                                      pack has 175), two equal values, two values below
///                                      zero, the widest decimals, a pack with no card at all
/// One rule for a seam: a hook may add values the types cannot know; it may not remove values
/// the types allow.
/// </summary>
public static partial class HistorySeam
{
    private static readonly QuestionPack[] Packs =
    [
        Pack("duo", (100, 60), (80, 100)),
        Pack("trio", (0.5m, 0.25m), (0, 5), (7, 7)),
        Pack("cold", (-6, 27), (-40, -89), (3, -3)),
        Pack("nine", (1, 2), (10, 9), (30, 100), (55, 50), (4, 400), (70, 7), (12, 12.5m), (1000, 250), (3, 8)),   // more cards than a round of 4 to 8: the balanced pick runs
        Pack("vast", (decimal.MaxValue, -1), (1, 2), (5, 3), (2, 2), (9, 1)),
    ];

    private static readonly QuestionPack Empty = Pack("empty");

    public static partial GameContext Context(HistoryRun run) => new(
        NewGuid: run.NextId,
        Now: run.Now,
        FindPack: slug => slug == Empty.PackId ? Empty : Packs.FirstOrDefault(pack => pack.PackId == slug),
        NextRandom: run.Next);

    /// <summary>A pack of the catalog 86 times in 100, the empty one 4, one that does not exist 10.</summary>
    static partial void DrawOpenLobbyQuestionPackId(HistoryRun run, GameState state, ref string? value) =>
        value = run.Next(100) switch { < 86 => run.Pick(Packs).PackId, < 90 => Empty.PackId, _ => "no-such-pack" };

    private static QuestionPack Pack(string slug, params (decimal A, decimal B)[] cards) =>
        new(slug, slug, [.. cards.Select((card, i) => new Question($"{slug}#{i}", $"{slug}#{i}A", $"{slug}#{i}B", card.A, card.B, "u", "d"))]);
}
