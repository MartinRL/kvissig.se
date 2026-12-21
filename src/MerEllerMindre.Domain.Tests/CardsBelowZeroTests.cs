using AwesomeAssertions;
using Xunit;
using static MerEllerMindre.Domain.Tests.Fixtures;

namespace MerEllerMindre.Domain.Tests;

/// <summary>
/// PINNED, NOT DECIDED. What a card with a value below zero scores today.
///
/// The scoring text of the spec, correctDifference = round(|A - B| / max(A, B) * 100), is a
/// number from 0 to 100 only when no card value is below zero. The live catalog holds one such
/// card (familj.csv: the ice of a hockey rink, -6 °C, against a competition pool, 27 °C), and
/// the seam of the generated random histories holds three (ADR 026). Nothing throws and no
/// range law is broken on them, so the histories are green over these cards; these facts say
/// what the decider does, so that the green run hides nothing.
///
/// OPEN QUESTION for the owner (K4, section 4; K5): does such a card go (the question asks
/// "colder or warmer", an interval scale), or does the formula learn about values below zero?
/// Until he says, the behaviour is left as it is and these tests change with the answer.
/// </summary>
public class CardsBelowZeroTests
{
    private static (byte Facit, IReadOnlyList<DifferenceScored> Scores) Scored(decimal a, decimal b, decimal martinGuesses, decimal nilsGuesses)
    {
        var round = Round(
            new Question("card", "A", "B", a, b, "°C", "d"),
            directions: new Dictionary<Guid, Direction> { [MartinId] = Direction.Mer, [NilsId] = Direction.Mindre },
            correctDirection: a >= b ? Direction.Mer : Direction.Mindre,
            directionScores: new Dictionary<Guid, int> { [MartinId] = 0, [NilsId] = 0 },
            differences: new Dictionary<Guid, decimal> { [MartinId] = martinGuesses, [NilsId] = nilsGuesses });
        var state = GameState.Initial with
        {
            GameId = GameId,
            Phase = GamePhase.Started,
            Players = [HostMartin, PlayerNils],
            CurrentQuestionIndex = 0,
            Questions = [round]
        };

        var result = Decider.Decide(state, new ScoreDifference(GameId, 0), Context);

        if (result is not Ok<GameEvent[]> ok)
            throw new InvalidOperationException("the question was not scored");
        byte facit = 0;
        var scores = new List<DifferenceScored>();
        foreach (var e in ok.Value)
        {
            if (e is QuestionDifferenceRevealed revealed)
                facit = revealed.CorrectDifference;
            if (e is DifferenceScored scored)
                scores.Add(scored);
        }
        return (facit, scores);
    }

    /// <summary>-6 and 27: the values are 33 apart and the larger one is 27, so the facit is
    /// 33 / 27 = 122%, clamped to 100. A guess of 27 or more is then exact, the true
    /// difference (33) and anything above it alike.</summary>
    [Fact]
    public void One_value_below_zero_the_facit_saturates_at_100_and_every_guess_of_the_larger_value_or_more_is_exact()
    {
        var (facit, scores) = Scored(-6m, 27m, martinGuesses: 33m, nilsGuesses: 27m);

        facit.Should().Be(100);
        scores.Select(s => s.DifferencePoints).Should().Equal((byte)0, (byte)0);

        var (_, far) = Scored(-6m, 27m, martinGuesses: 1000m, nilsGuesses: 13m);

        far.Select(s => s.GuessedDifferenceNormalized).Should().Equal((byte)100, (byte)48);
        far.Select(s => s.DifferencePoints).Should().Equal((byte)0, (byte)52);
    }

    /// <summary>-40 and -89: the larger value is below zero, nothing can be normalized by it,
    /// and the facit and every guess are 0. Every player scores 0 points on the card whatever
    /// they guess.</summary>
    [Fact]
    public void Two_values_below_zero_the_facit_and_every_guess_are_0()
    {
        var (facit, scores) = Scored(-40m, -89m, martinGuesses: 49m, nilsGuesses: 100000m);

        facit.Should().Be(0);
        scores.Select(s => s.GuessedDifferenceNormalized).Should().Equal((byte)0, (byte)0);
        scores.Select(s => s.DifferencePoints).Should().Equal((byte)0, (byte)0);
    }
}
