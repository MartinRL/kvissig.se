using AwesomeAssertions;
using Xunit;

namespace MerEllerMindre.Domain.Tests;

/// <summary>
/// NormalizeDifference is total: a guess is an unbounded decimal from the form, and the old
/// value / mx * 100 threw OverflowException for a huge one, after the guess had been accepted,
/// so the round could never be scored (found 2026-12-19, prototypes/lean/edge-cases).
/// </summary>
public class NormalizeDifferenceTests
{
    [Theory]
    [InlineData("0", "30", 0)]
    [InlineData("10", "30", 33)]
    [InlineData("15", "30", 50)]
    [InlineData("29.9", "30", 100)]   // 99.67 rounds to 100
    [InlineData("30", "30", 100)]
    [InlineData("31", "30", 100)]     // clamped
    [InlineData("70000000000000000000000000000", "30", 100)]   // used to overflow
    [InlineData("1000000000000000000000000000", "0.5", 100)]   // used to overflow
    [InlineData("-5", "30", 0)]       // used to throw on the byte cast
    [InlineData("10", "0", 0)]
    [InlineData("10", "-3", 0)]
    public void Normalizes_into_0_to_100_for_every_input(string value, string mx, byte expected) =>
        Decider.NormalizeDifference(decimal.Parse(value, System.Globalization.CultureInfo.InvariantCulture),
                                    decimal.Parse(mx, System.Globalization.CultureInfo.InvariantCulture))
            .Should().Be(expected);

    [Fact]
    public void Never_throws_at_the_edges_of_decimal()
    {
        decimal[] edges = [decimal.MinValue, -1m, 0m, 0.0000000000000000000000000001m, 1m, decimal.MaxValue];
        foreach (var value in edges)
            foreach (var mx in edges)
                Decider.NormalizeDifference(value, mx).Should().BeInRange((byte)0, (byte)100);
    }

    private static decimal Number(string text) => decimal.Parse(text, System.Globalization.CultureInfo.InvariantCulture);

    /// <summary>Distance is |a - b| wherever a decimal holds it.</summary>
    [Theory]
    [InlineData("100", "60", "40")]
    [InlineData("60", "100", "40")]
    [InlineData("-6", "27", "33")]
    [InlineData("-40", "-89", "49")]
    [InlineData("0.5", "0.25", "0.25")]
    [InlineData("7", "7", "0")]
    public void Distance_is_how_far_apart_two_values_are(string a, string b, string expected) =>
        Decider.Distance(Number(a), Number(b)).Should().Be(Number(expected));

    /// <summary>Math.Abs(a - b) threw OverflowException here: found by the generated random
    /// histories (ADR 026) on a card of decimal.MaxValue and -1, in ScoreDifference and in the
    /// balanced pick of OpenLobby.</summary>
    [Fact]
    public void Distance_saturates_where_a_decimal_cannot_hold_it()
    {
        Decider.Distance(decimal.MaxValue, -1m).Should().Be(decimal.MaxValue);
        Decider.Distance(-1m, decimal.MaxValue).Should().Be(decimal.MaxValue);
        Decider.Distance(decimal.MinValue, decimal.MaxValue).Should().Be(decimal.MaxValue);
        Decider.Distance(decimal.MaxValue, 0m).Should().Be(decimal.MaxValue);
        Decider.Distance(decimal.MinValue, 0m).Should().Be(decimal.MaxValue);
        Decider.Distance(decimal.MinValue, decimal.MinValue).Should().Be(0m);
    }

    [Fact]
    public void Distance_never_throws_and_is_never_negative_at_the_edges_of_decimal()
    {
        decimal[] edges = [decimal.MinValue, -1m, 0m, 0.0000000000000000000000000001m, 1m, decimal.MaxValue];
        foreach (var a in edges)
            foreach (var b in edges)
                Decider.Distance(a, b).Should().BeGreaterThanOrEqualTo(0m);
    }
}
