using AwesomeAssertions;
using Xunit;
using static TankTillTusen.Domain.Tests.Fixtures;

namespace TankTillTusen.Domain.Tests;

/// <summary>
/// What the decider does with a context the application's own never is: a generator that deals
/// no puzzle. The generated random histories (ADR 026) send it 5 times in 100.
///
/// DECIDED 2026-12-21: a game is not opened when the context deals no puzzle (PuzzleSetEmpty).
/// Until then it opened and started, and was then stuck: every command was refused, "end"
/// included, for ever. Nothing threw and no range was broken, so the histories stayed green
/// over it and this file pinned the stuck game as an open question. The first invariant
/// declared on the state element saw it on its first run ("once a game has started, the
/// current round is a round of the set", ADR 028).
///
/// NOT HERE ANY MORE: an id source that hands out one id twice. Until the owner's ruling of
/// 2026-12-21 the histories sent it 1 time in 100, and a test in this file pinned what two
/// players with one id did: one identity to every map of the state, one solution answering
/// for both, both scored by it, and nothing thrown (ScoreRound had thrown there, on a table
/// keyed by player id). The ruling: an id the context mints is new. That is the whole contract
/// of an id generator, the decider trusts its context for it (ADR 023, amendment), and a
/// repeated id is not an input the types allow. The id source of the histories never repeats,
/// the spec declares "player ids are unique", and the pinned test went with the input it
/// described.
/// </summary>
public class ContextEdgeTests
{
    [Fact]
    public void A_game_is_not_opened_when_the_context_deals_no_puzzle()
    {
        var dealsNothing = Context with { GeneratePuzzles = (_, _) => [] };

        var result = Decider.Decide(TankState.Initial, new OpenLobby("Martin", Difficulty.Klassisk, 7), dealsNothing);

        var refusal = result is Err err ? err.Error.Value?.GetType().Name : null;
        refusal.Should().Be(nameof(PuzzleSetEmpty), "a game has a puzzle to play");
    }
}
