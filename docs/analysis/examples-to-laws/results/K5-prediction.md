# K5. Prediction, registered before the first run of the generated histories

2026-12-20, late evening. Working copy `C:\code\GitHub\kvissig-work`.

State of the work when this was written: the emitter (`src/Emlang.Generators/CodeGen/Histor*.cs`,
`TypeWalk.cs`) builds, the three seams are written, and the three Tests projects COMPILE with
their generated `Histories.g.cs`. **No history has been run**: not `dotnet test`, not a probe.
What follows comes from reading the three `Decider.Impl.cs`, the three specs, the seams and my
own harness. This file is not edited after the first run; the outcome is in
`K5-random-histories.md`.

The run it predicts: 400 histories of the fixed seed (1) and 100 of the seed of the day
(20261220) per game, at most 150 decisions each, the policy of the proposal's 4.2, the
assertions A1 to A8 and C1, C2, C4. The seams hold more than the live catalogs do, on purpose
(a pack with no round, values the types allow and no catalog has): what is predicted red
below is red because of that data, and each row says so.

## What I expect to be red

| # | Game | Predicted failure | Assertion | Why | Confidence |
| ---: | --- | --- | --- | --- | ---: |
| 1 | Mer eller Mindre | `SubmitDirection` throws `ArgumentOutOfRangeException` in `started` | A1 | A game opened on the seam's pack with no card: `state.Questions[state.CurrentQuestionIndex]` with an empty deck (`Decider.Impl.cs:186`). Known: X-MEM6 of `predicted.cs` | 95% |
| 2 | Mer eller Mindre | `SubmitDifference` throws `ArgumentOutOfRangeException` in `started` | A1 | The same deck: `state.DirectionRevealed(state.CurrentQuestionIndex)` (`:239`) | 95% |
| 3 | Mer eller Mindre | `ScoreDifference` throws `OverflowException` in `started` | A1 | The seam's card `decimal.MaxValue` and -1: `Math.Abs(a - b)` (`:283`). Known: X-MEM7 | 90% |
| 4 | Mer eller Mindre | `OpenLobby` throws `OverflowException` in `absent` | A1 | The same card, in a pack of 5 opened for a round of 4: the balanced pick computes the band of every card, `QuestionSelection.BandOf` (`:509`). Same cause as row 3, another site, in no earlier prediction | 75% |
| 5 | Tänk Till Tusen | `ScoreRound` throws `ArgumentException` in `started` | A1 | `state.Players.ToDictionary(p => p.PlayerId, ...)` (`:212`) when two players hold one id. The history's id source hands out an id it has handed out before 1 time in 100 (the proposal's 4.2). In no earlier prediction; ADR 023 says the deciders trust their context for distinct ids | 80% |
| 6 | Tänk Till Tusen | `RoundScored.reachedValue` `int (1..)?` holds 0 (and `state.rounds.reachedValues` with it) | A7 | The seam's puzzle with tal 65536, 65536, 3: `SolutionValidator.Apply` multiplies in 32 bits, 65536 x 65536 is 0, and a build that ends there is accepted and scored. A range law broken by an event. In no earlier prediction | 75% |

## What I expect to be green

| Claim | Confidence |
| --- | ---: |
| BlindBudet: nothing red, A1 to A8, C1, C2, C4. Its bodies were probed by `fuzz.cs` (10,000 clean histories); the seam adds worths of 0, below 0, 0.24, 0.01 and `decimal.MaxValue` and a pack with no lot, and I find no arithmetic in `DecideRevealLot` that leaves 0..100 or throws on them | 75% |
| Mer eller Mindre: no range law is broken, by the negative cards either (-6 and 27; -40 and -89; 3 and -3): `NormalizeDifference` clamps, so the facit is 100, 0 and 100 | 85% |
| No game: A2, A3, A4, A6, A8. Every body returns only the `x:` steps of its own slice, emits only its slice's events, and the phase is assigned by generated code | 85% |
| C1 in every game: each taken cell is accepted at least once in the 400 histories of the fixed seed, the three "end" commands included | 80% |
| C2 in every game: each refused cell is sent at least once | 85% |
| C4 in every game: each range law sees at least one value | 80% |
| Reported, not asserted: every rejection of each document is answered at least once | 65% |

## What the policy will reach, and how deep

The proposal predicted `ended` reached in more than 90% of histories and a game played to its
end in more than 60%. I predict it is far below that, because a person's command is always in
turn and the cap is 150 decisions:

| Game | Histories that reach `ended` (of 400) | Stopped by the cap of 150 |
| --- | --- | --- |
| BlindBudet | 35% to 60% | most of the rest |
| Mer eller Mindre | 10% to 35% (two answers a player and two gears a question) | most of the rest |
| Tänk Till Tusen | 20% to 45% | most of the rest |

Time: under one second a game for the two tests together (about 50,000 decisions), Tänk Till
Tusen the slowest because its seam solves five puzzles once.

## What I am least sure of

- My own harness. It is 480 lines nobody has run. A first run that fails for a reason of the
  harness (a draw that throws, an id printed wrong, A8 comparing two printings that differ for
  no reason) is more likely than any single row above being wrong: 40%.
- Row 4 needs a round count of exactly 4 on one pack of five: a handful of histories in 400.
- Rows 5 and 6 need a rare draw (a repeated id among the players; a build that ends on 0) and
  then a scored round. If the histories are shallower than I think, they stay hidden.
- Whether a stuck game (BlindBudet and Tänk Till Tusen opened on nothing: every command
  refused, for ever) shows anywhere. I predict it shows NOWHERE in A1 to A8: nothing throws and
  no range is broken. It is what an invariant would say (step 4).
