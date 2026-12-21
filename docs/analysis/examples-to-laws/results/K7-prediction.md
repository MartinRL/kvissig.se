# K7. Prediction, registered before the first run of any invariant

Registered 2026-12-21T08:16:09Z (UTC), before the predicate emitter has been compiled and before any
`invariants:` block is in a spec of the application. Written from reading the three
`Decider.Impl.cs`, the three `State.cs`, the three seams (`HistorySeam.cs`) and the harness of
step 3. Nothing was run.

The first run declares what is WANTED, the invariants I expect to be red included. One is held
back on purpose: "a game has a round to play" (`count(lots) >= 1`). It fails at the very first
decision of exactly the histories in which "the current round is a round of the deck" fails
three decisions later, and a history ends at its first failure, so declaring both would hide
the one the lead ruled on. It is added together with the fix.

"Exercised" as I will build it (DESIGN: "never non-trivially true"), followed inward: an `all`
is exercised by a state in which it ranges, after its `where`, over an element that exercises
its body; an `implies` when its premise holds and its conclusion is exercised; an `and` when
both sides are; everything else whenever it is checked. A `holds:` list is one entry a member.

## BlindBudet: 23 sentences on the first run, 35 predicates

| # | Invariant | First run | Confidence |
| ---: | --- | --- | ---: |
| 1 | names in the roster are unique | green | 95% |
| 2 | player ids are unique | **red**: a join whose minted id repeats a player's (the history's id source repeats 1 time in 100). Shortest: open, join. In 2 to 8 of 400 histories | 90% |
| 3 | there is exactly one host, and it is the host player (2) | green | 95% |
| 4 | an auction that has started has at least two players | green | 95% |
| 5 | the lobby has no current lot | green | 97% |
| 6 | once an auction has started, the current lot is a lot of the deck | **red**: opened on the pack with no lot (4 opens in 100). Shortest: open, join, start. In 8 to 24 of 400 histories | 90% |
| 7 | every lot before the current one is resolved | green | 92% |
| 8 | a lot after the current one is untouched | green | 92% |
| 9 | an ended auction has resolved every lot | green | 95% |
| 10 | every bidder is a player | green | 92% |
| 11 | a resolved lot holds a bid and a profit for every player | green | 90% |
| 12 | an unresolved lot shows nothing of its outcome | green | 92% |
| 13 | a resolved lot shows its worth, the worth of its card, and a price (2) | green | 92% |
| 14 | the winners of a lot placed the price paid, and no valid bid is higher (4) | green | 85% |
| 15 | a player who bid over the worth is not among the winners and scores nothing (2) | green | 92% |
| 16 | if every bid is an overbid there is no winner and nothing is paid | green | 90% |
| 17 | if there is no winner every bid is an overbid | green | 88% |
| 18 | a player who bid exactly the worth wins and scores exactly ten (2) | green; exercised at all: 75% | 88% |
| 19 | whoever is not a winner of a lot scores nothing, and the winners score the same (2) | green | 90% |
| 20 | a total is never negative | green | 97% |
| 21 | nothing is on the scoreboard before the auction ends | green | 97% |
| 22 | the winners are exactly the players at the highest total, and there is one (4) | green | 90% |
| 23 | the final scoreboard lists every player once, with their name and total (2) | green, also where two players share an id: a row is matched by id, name and total, and names are unique | 80% |
| (24) | held back until the fix: an auction has a lot to play | would be red at the first decision | 95% |

## Mer eller Mindre: 20 sentences, 29 predicates

| # | Invariant | First run | Confidence |
| ---: | --- | --- | ---: |
| 1 | names in the roster are unique | green | 95% |
| 2 | player ids are unique | **red**, as in BlindBudet | 90% |
| 3 | there is exactly one host, and it is the host player (2) | green | 95% |
| 4 | a game that has started has at least two players | green | 95% |
| 5 | a game has between one and twenty-one questions to play | green (it refuses an empty pack since this morning) | 90% |
| 6 | the lobby has no current question | green | 97% |
| 7 | once a game has started, the current question is a question of the deck | green | 92% |
| 8 | every question before the current one is scored | green | 92% |
| 9 | a question after the current one is untouched | green | 92% |
| 10 | an ended game has scored every question | green | 95% |
| 11 | whoever holds a guess is a player (2) | green | 92% |
| 12 | the direction is revealed once every player has answered, and then everyone has a bonus (2) | green | 90% |
| 13 | nobody has guessed a difference before the direction is revealed | green | 92% |
| 14 | the revealed direction is mer exactly when A is at least B | green | 92% |
| 15 | the bonus is minus ten for the right direction and nothing for the wrong one (2) | green | 90% |
| 16 | a round score below zero comes from the direction bonus | green | 88% |
| 17 | a scored question holds a guess and a score for every player, and shows its difference (3) | green | 90% |
| 18 | nothing is on the scoreboard before the game ends | green | 97% |
| 19 | the winners are exactly the players at the lowest total, and there is one (4) | green | 90% |
| 20 | the final scoreboard lists every player once, with their name and total (2) | green | 80% |

## Tänk Till Tusen: 20 sentences, 30 predicates

| # | Invariant | First run | Confidence |
| ---: | --- | --- | ---: |
| 1 | names in the roster are unique | green | 95% |
| 2 | player ids are unique | **red**, as in BlindBudet | 90% |
| 3 | there is exactly one host, and it is the host player (2) | green | 95% |
| 4 | a game that has started has at least two players | green | 95% |
| 5 | the lobby has no current round | green | 97% |
| 6 | once a game has started, the current round is a round of the set | **red**: the seam's context deals no puzzle 5 times in 100. Shortest: open, join, start. In 10 to 30 of 400 histories | 92% |
| 7 | every round before the current one is scored | green | 92% |
| 8 | a round after the current one is untouched | green | 90% |
| 9 | every round up to the current one has started | green | 90% |
| 10 | an ended game has scored every round | green | 95% |
| 11 | whoever holds a solution is a player | green | 92% |
| 12 | every stored solution replays to a value on its puzzle (through the derived `solutionReplays`) | green | 88% |
| 13 | a scored round shows the sample solution and holds a score for every player (3) | green | 88% |
| 14 | a reached value is held for exactly those who submitted (2) | green | 85% |
| 15 | a round score is minus ten or within one to a hundred | green | 92% |
| 16 | an exact hit scores minus ten, and nothing else does (2) | green | 88% |
| 17 | a player who submitted nothing scores exactly a hundred | green; exercised at all: 80% | 90% |
| 18 | nothing is on the scoreboard before the game ends | green | 97% |
| 19 | the winners are exactly the players at the lowest total, and there is one (4) | green | 90% |
| 20 | the final scoreboard lists every player once, with their name and total (2) | green | 80% |

## In sum

- **Red on the first run: five invariants, two causes.** "player ids are unique" in all three
  games (the id source of the history repeats; ADR 023 says the deciders trust the context),
  and "the current round is a round of the deck" in BlindBudet and Tänk Till Tusen (a game
  opened on nothing). Nothing else red: 60%. That leaves 58 sentences predicted green, and I
  give 30% to at least one of them being red because my PREDICATE is wrong, not the body, and
  10% to one being red because a body is wrong in a way I did not see.
- **Never exercised on the fixed seed**: none, 65%. The two I am least sure of are named
  above (an exact bid; a player who submitted nothing).
- **My emitter fails for a reason of its own** before any of this can be observed (generated
  C# that does not compile, a pattern variable declared twice, a wrong "exercised"): 50%.
- **Time**: the invariants add less than 0.3 s a game on the fixed seed (0.4, 0.45 and 0.95 s
  before): 60%. Tänk Till Tusen is the risk: one invariant replays every stored solution.

## The mutations of the table in K5, planted again after the fixes (A4)

| Mutation | Predicted to be caught by | Confidence |
| --- | --- | ---: |
| M04, the lot gate loosened to "inside the deck" | "a lot after the current one is untouched" | 85% |
| M05, "next" starts the lot after the next | "every lot before the current one is resolved" | 90% |
| M21, the lowest total wins | "the winners are exactly the players at the highest total": a state invariant suffices, because the fold stores the winners. No decision law is needed | 95% |
| M01, a bid from someone who is not a player | "every bidder is a player" | 90% |
| M18, "next" with no lot to follow | "the current lot is a lot of the deck" | 90% |
| M22, a difference before the direction is revealed | "nobody has guessed a difference before the direction is revealed" | 90% |
| M06, `HasNextLot` off by one | "the current lot is a lot of the deck" | 85% |
| M14, `NotCurrentLot` answered for `NotAllBidsIn` | **by no invariant**: the state is the same whichever rejection answers | 95% |
