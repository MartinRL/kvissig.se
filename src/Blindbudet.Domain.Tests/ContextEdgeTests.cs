using AwesomeAssertions;
using Xunit;

namespace Blindbudet.Domain.Tests;

/// <summary>
/// What the decider does with a context no catalog produces: a pack with no lot. It refuses to
/// open an auction on it (AuctionPackEmpty).
///
/// Until 2026-12-21 it opened and started, and was then stuck: every command was refused,
/// "end" included, for ever. Nothing threw and no range was broken, so the generated random
/// histories (ADR 026) stayed green over it, and this file pinned the stuck auction as an open
/// question. The first invariant declared on the state element saw it on its first run ("once
/// an auction has started, the current lot is a lot of the deck", ADR 028), and the refusal at
/// open is the ruling. The seam of the histories still opens on such a pack 4 times in 100.
/// </summary>
public class ContextEdgeTests
{
    [Theory]
    [InlineData("empty")]
    [InlineData("empty-mini")]   // a "mini" slug is sampled at open: refused before the sampling
    public void An_auction_is_not_opened_on_a_pack_with_no_lot(string slug)
    {
        var noLots = Fixtures.Context with { FindPack = _ => new AuctionPack(slug, "Empty", []) };

        var result = Decider.Decide(AuctionState.Initial, new OpenAuction("Martin", slug), noLots);

        var refusal = result is Err err ? err.Error.Value?.GetType().Name : null;
        refusal.Should().Be(nameof(AuctionPackEmpty), "an auction has a lot to play");
    }
}
