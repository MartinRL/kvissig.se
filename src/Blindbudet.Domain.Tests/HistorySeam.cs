namespace Blindbudet.Domain.Tests;

/// <summary>
/// The seam of the generated random histories (Histories.g.cs, ADR 026): what
/// specs/blindbudet.em.yaml cannot say. The context, and the packs an auction can be opened on
/// (the catalog is reference data of the context, on no element of the document).
///
/// The packs decide what the test can see. They hold what the type allows
/// (`Lot.trueWorth: decimal`, no range), which is more than the live pack holds:
///   in the live pack (175 lots)   a fractional worth (17 lots; 0.24 is the smallest)
///   not in it, and the type and the parser allow it
///                                 a worth of 0, a negative worth, the widest decimal,
///                                 a pack with no lot at all
/// One rule for a seam: a hook may add values the types cannot know; it may not remove values
/// the types allow.
/// </summary>
public static partial class HistorySeam
{
    private static readonly AuctionPack[] Packs =
    [
        Pack("duo", 100, 1000),
        Pack("trio", 200, 0, 7.5m),
        Pack("odd", 1, -5, 0.24m, 1_000_000_007),
        Pack("vast", decimal.MaxValue, 0.01m),
        Pack("mini-ten", 10, 20, 30, 40, 50, 60, 70, 80, 90, 100),   // a "mini" slug with more than 7 lots: sampled at open
    ];

    private static readonly AuctionPack Empty = Pack("empty");

    public static partial AuctionContext Context(HistoryRun run) => new(
        NewGuid: run.NextId,
        Now: run.Now,
        FindPack: slug => slug == Empty.PackId ? Empty : Packs.FirstOrDefault(pack => pack.PackId == slug),
        NextRandom: run.Next);

    /// <summary>A pack of the catalog 86 times in 100, the empty one 4, one that does not exist 10.</summary>
    static partial void DrawOpenAuctionPackId(HistoryRun run, AuctionState state, ref string? value) =>
        value = run.Next(100) switch { < 86 => run.Pick(Packs).PackId, < 90 => Empty.PackId, _ => "no-such-pack" };

    private static AuctionPack Pack(string slug, params decimal[] worths) =>
        new(slug, slug, [.. worths.Select((worth, i) => new Lot($"{slug}#{i}", worth, "kr"))]);
}
