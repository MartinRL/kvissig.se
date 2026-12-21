using AwesomeAssertions;
using Xunit;
using static TankTillTusen.Domain.Tests.Fixtures;

namespace TankTillTusen.Domain.Tests;

/// <summary>
/// What the decider does with a context the application's own never is: a generator that deals
/// no puzzle, and an id source that hands out one id twice. The generated random histories
/// (ADR 026) send both (no puzzle 5 times in 100, a repeated id 1 time in 100).
///
///   1. DECIDED 2026-12-21: a game is not opened when the context deals no puzzle
///      (PuzzleSetEmpty). Until then it opened and started, and was then stuck: every command
///      was refused, "end" included, for ever. Nothing threw and no range was broken, so the
///      histories stayed green over it and this file pinned the stuck game as an open
///      question. The first invariant declared on the state element saw it on its first run
///      ("once a game has started, the current round is a round of the set", ADR 028).
///   2. PINNED, NOT DECIDED: when the id source repeats an id, two players share it. They are
///      one identity to every map of the state, one of them answers for both, and both are
///      scored. ScoreRound used to throw here (a dictionary keyed by player id); it no longer
///      does. Whether a join should be refused, or the context trusted for distinct ids as
///      ADR 023 says, is the owner's call. The invariant "player ids are unique" was red on
///      its first run for exactly this (5 of 400 histories) and is therefore not declared:
///      see the comment in the spec's `invariants:`.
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

    [Fact]
    public void Two_players_with_one_id_are_both_scored_by_the_one_solution_and_nothing_throws()
    {
        var state = TankState.Initial with
        {
            GameId = GameId,
            Phase = TankPhase.Started,
            Players = [HostMartin, new Player(MartinId, "Nils", IsHost: false)],
            CurrentRoundIndex = 0,
            Rounds = [Round(Puzzle0, startedAt: StartedAt, solutions: new Dictionary<Guid, Solution> { [MartinId] = SolHit })]
        };

        var result = Decider.Decide(state, new ScoreRound(GameId, 0), Context);

        if (result is not Ok<TankEvent[]> ok)
        {
            Assert.Fail("expected the round to be scored");
            return;
        }
        var scores = new List<RoundScored>();
        foreach (var e in ok.Value)
            if (e is RoundScored scored)
                scores.Add(scored);
        scores.Select(s => (s.PlayerId, s.ReachedValue, s.RoundScore)).Should().Equal(
            (MartinId, (int?)100, -10),
            (MartinId, (int?)100, -10));
    }
}
