# K7. Invariants declared and checked on every random history (step 4), and the slice as the type of a body

2026-12-21. Working copy `C:\code\GitHub\kvissig-work`. Nothing committed, nothing written
outside the copy. Every number below was measured in the copy; where something was read off
code and not run, it says so.

**In one paragraph.** The three specs now declare what must never happen: 23, 19 and 20
sentences (35, 29 and 29 predicates) on the state element of BlindBudet, Mer eller Mindre and
Tänk Till Tusen. The generator turns every `holds:` into a C# predicate and the random
histories check it after every accepted decision, about 200 000 checks a game on the fixed
seed. A prediction registered before the emitter had been compiled said five invariants
would be red from two causes and nothing else; that is what the first run showed. One cause
was a real defect in two games (a game opened on nothing starts and can never end), fixed spec
first with a refusal at open. The other ("player ids are unique") is the owner's call and is
not declared. Seven of the eight mutations K5 listed as "only an invariant would catch" are
now caught by a sentence, by name; the eighth cannot be. Two of six mutations of my own are
caught by an invariant and by NO scenario, which K5's table never had. Part B is done too: a
decide body now returns the type of its own slice, and a body that returns a lifecycle
rejection, or a rejection or an event of another slice, does not compile.
`dotnet test MerEllerMindre.slnx -m:1`: **813 passed, 0 failed, 0 skipped** (747 before).

## 1. Files changed

Snapshot (md5 and `wc -l` of 493 files) taken before the first edit. 28 files changed, 9 new,
none deleted. The three seams (`HistorySeam.cs`) are untouched, byte for byte.

| File | Before | After | What |
| --- | ---: | ---: | --- |
| `src/Emlang.Generators/CodeGen/PredicateEmitter.cs` | new | 237 | a predicate as C#, and when a state exercises it |
| `src/Emlang.Generators/CodeGen/HistoryInvariants.cs` | new | 101 | one entry a `holds:`: its name, its method, its `during:` |
| `src/Emlang.Generators/CodeGen/CommandSlice.cs` | new | 31 | a slice read once: events before the command, after it, its `x:` steps (part B) |
| `src/Emlang.Generators/CodeGen/HistoriesEmitter.cs` | 241 | 261 | the table of invariants and their methods |
| `src/Emlang.Generators/CodeGen/HistoryHarness.cs` | 790 | 835 | the check, the counts, the report, the time |
| `src/Emlang.Generators/CodeGen/HistoryModel.cs` | 94 | 87 | carries the invariants; reads the slice through `CommandSlice` |
| `src/Emlang.Generators/CodeGen/DeciderEmitter.cs` | 111 | 182 | the slice types and the widening (part B) |
| `src/Emlang.Generators.Tests/PredicateEmitterTests.cs` | new | 269 | 34 predicates pinned, all compiled; 38 cases |
| `src/Emlang.Generators.Tests/SliceTypeTests.cs` | new | 158 | the slice types pinned (part B); 14 cases |
| `src/Emlang.Generators.Tests/HistoriesEmitterTests.cs` | 335 | 438 | the invariants of the games and the emitted table |
| `src/Emlang.Generators.Tests/LifecycleEmitterTests.cs` | 340 | 334 | guards widen; the rule-6 test reduced (part B) |
| `src/Emlang.Generators.Tests/DeciderEmitterTests.cs`, `SpecTestsCensusTests.cs`, `Emlang.Generators.Tests.csproj` | 62, 73, 58 | 63, 73, 58 | a body's signature; 175 scenarios became 177; a comment |
| `specs/blindbudet.em.yaml` | 1 279 | 1 390 | `derived:`, `invariants:`, `x: AuctionPackEmpty`, one scenario |
| `specs/mer-eller-mindre.em.yaml` | 1 718 | 1 802 | `derived:`, `invariants:` |
| `specs/tank-till-tusen.em.yaml` | 1 436 | 1 542 | `derived:`, `invariants:`, `x: PuzzleSetEmpty`, one scenario |
| `specs/blindbudet.xm.yaml`, `specs/tank-till-tusen.xm.yaml` | 281, 279 | 282, 280 | one label line each |
| `src/Blindbudet.Domain/Decider.Impl.cs` | 328 | 333 | the refusal at open; bodies typed by their slice; `LotGate` gone |
| `src/MerEllerMindre.Domain/Decider.Impl.cs` | 581 | 585 | bodies typed by their slice |
| `src/TankTillTusen.Domain/Decider.Impl.cs` | 317 | 321 | the refusal at open; bodies typed by their slice; `RoundGate` gone |
| `src/Blindbudet.Domain/State.cs` | 107 | 110 | `IsResolved(i)` |
| `src/TankTillTusen.Domain/State.cs` | 123 | 134 | `SolutionReplays(i, p)` (a derived prop), `IsScored(i)` |
| `src/Blindbudet.Domain.Tests/ContextEdgeTests.cs`, `Fixtures.cs` | 51, 134 | 31, 138 | pins the refusal; an empty fixture pack |
| `src/TankTillTusen.Domain.Tests/ContextEdgeTests.cs`, `Fixtures.cs` | 79, 157 | 66, 158 | pins the refusal; the stub deals nothing at `svår` |
| `src/MerEllerMindre.Web.Tests/RejectionLabelTests.cs` | 242 | 242 | 17 and 18 rejections became 18 and 19 |
| `specs/bugs.md` | 129 | 137 | two entries |
| `specs/CLAUDE.md`, `CLAUDE.md`, `docs/adr/README.md` | 483, 201, 35 | 587, 217, 37 | a section on invariants; the type of a body; two rows |
| `docs/adr/028-declared-invariants.md`, `029-the-slice-is-the-type-of-a-body.md` | new | 123, 130 | the two decision records |
| `docs/analysis/examples-to-laws/results/K7-prediction.md` | new | 124 | registered before the first run |
| this file | new | | |

**The emitter**: 338 lines in two new files (`PredicateEmitter`, `HistoryInvariants`), plus 45
lines of harness text and 20 of table emission.

**Generated `Histories.g.cs`** (written with `-p:EmitCompilerGeneratedFiles=true`):

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Lines before | 1 097 | 1 164 | 1 138 |
| Lines after | 1 463 | 1 476 | 1 450 |
| of which the invariants (a row of the table and two methods a predicate) | 319 | 265 | 265 |
| of which the harness, the same text for every model | 627 (582 before) | 627 | 627 |

## 2. Before, the prediction, and the first run

`dotnet test MerEllerMindre.slnx -m:1` before the first edit: 747 passed, 0 failed, 0 skipped.

`K7-prediction.md`: stamped 2026-12-21T08:16:09Z, md5 `80840698d07cf312f563306baccb2f21`,
unchanged since. Written after the emitter's source and before its first compile, and before
any `invariants:` block was in a spec. The first run started 08:19:22Z: fixed seed 1, 400
histories; seed of the day 20261221, 100. Logs kept.

| Predicted | Confidence | Observed on the first run |
| --- | ---: | --- |
| BlindBudet "once an auction has started, the current lot is a lot of the deck" red; open on the empty pack, join, start; 8 to 24 of 400 histories | 90% | **red, 16 of 400, 3 decisions** |
| BlindBudet "player ids are unique" red; 2 to 8 of 400; open, join | 90% | **red, 3 of 400, 2 decisions** |
| Mer eller Mindre "player ids are unique" red | 90% | **red, 4 of 400**, 3 decisions (the second joiner repeated the host's id) |
| Tänk Till Tusen "once a game has started, the current round is a round of the set" red; 10 to 30 of 400; open, join, start | 92% | **red, 21 of 400, 3 decisions** |
| Tänk Till Tusen "player ids are unique" red | 90% | **red, 5 of 400, 2 decisions** |
| Nothing else red (58 sentences green) | 60% | **held**, on the fixed seed and on the seed of the day |
| At least one sentence red because my predicate is wrong | 30% | did not happen |
| None never exercised on the fixed seed | 65% | **held**. The least exercised: 253 states. The two I doubted: an exact bid 627 states, a player who submitted nothing 6 859 |
| "My emitter fails for a reason of its own" | 50% | **did not happen**: the generated C# compiled and ran on its first build, and no assertion of the harness has been changed for a wrong answer since |
| The invariants add less than 0.3 s a game | 60% | **wrong**: 0.57 to 0.93 s a game as measured (section 7) |

Two counts in the prediction's headings were wrong (29 and 30 predicates for Mer eller Mindre
and Tänk Till Tusen; the specs as run had 30 and 29). They count my own list, they predict
nothing, and the file is left as stamped. Seven of seven on what would be red and what would
not; the one prediction about time failed.

## 3. Every invariant declared

"First run": the fixed seed of the first run. "Exercised": the states of the 400 histories
that exercised the predicate in a normal run after the fixes (exact). A sentence with several
predicates has one row a predicate. `d:` is its `during:`. The sentence is the plain words;
`holds:` is the spec's.

### BlindBudet: 23 sentences, 35 predicates, 4 of them on the derived `totalScore`

| Sentence | `holds:` | First run | Exercised |
| --- | --- | --- | ---: |
| names in the roster are unique | `all p in players, count(q in players where q.name == p.name) == 1` | green | 7 786 |
| there is exactly one host, and it is the host player | `count(p in players where p.isHost) == 1` | green | 7 786 |
| | `all p in players where p.isHost, p.playerId == hostPlayerId` | green | 7 786 |
| an auction that has started has at least two players | d: started, ended. `count(players) >= 2` | green | 6 519 |
| an auction has a lot to play | `count(lots) >= 1` | held back, green since the fix | 7 786 |
| the lobby has no current lot | d: lobby. `currentLotIndex == -1` | green | 1 267 |
| once an auction has started, the current lot is a lot of the deck | d: started, ended. `0 <= currentLotIndex < count(lots)` | **red**, 16 of 400 | 6 519 |
| every lot before the current one is resolved | `all l at i in lots where i < currentLotIndex, l.resolved` | green | 4 457 |
| a lot after the current one is untouched | `all l at i in lots where i > currentLotIndex, l.bids is empty and not l.resolved` | green | 5 985 |
| an ended auction has resolved every lot | d: ended. `all l in lots, l.resolved` | green | 287 |
| every bidder is a player | `all l in lots, all (p, _) in l.bids, any q in players, q.playerId == p` | green | 6 119 |
| a resolved lot holds a bid and a profit for every player | `all l in lots where l.resolved, all q in players, q.playerId in l.bids and q.playerId in l.profits` | green | 4 856 |
| an unresolved lot shows nothing of its outcome | `all l in lots where not l.resolved, l.trueWorth is none and l.pricePaid is none and l.winnerIds is empty and l.profits is empty` | green | 7 204 |
| a resolved lot shows its worth, the worth of its card, and a price | `all l in lots where l.resolved, l.trueWorth is set and l.pricePaid is set` | green | 4 856 |
| | `all l in lots, all w in l.trueWorth, w == l.lot.trueWorth` | green | 4 856 |
| the winners of a lot placed the price paid, and no valid bid is higher | `all l in lots, all price in l.pricePaid, all w in l.winnerIds, any (p, b) in l.bids, p == w and b == price` | green | 4 208 |
| | `all l in lots where count(l.winnerIds) > 0, all price in l.pricePaid, price <= l.lot.trueWorth` | green | 4 208 |
| | `all l in lots, all price in l.pricePaid, all (_, b) in l.bids where b <= l.lot.trueWorth, b <= price` | green | 4 208 |
| | `all l in lots where count(l.winnerIds) > 0, all price in l.pricePaid, all (p, b) in l.bids where b == price, p in l.winnerIds` | green | 4 208 |
| a player who bid over the worth is not among the winners and scores nothing | `all l in lots, all (p, b) in l.bids where b > l.lot.trueWorth, p not in l.winnerIds` | green | 5 357 |
| | `all l in lots where l.resolved, all (p, b) in l.bids where b > l.lot.trueWorth, all (q, v) in l.profits where q == p, v == 0` | green | 4 230 |
| if every bid is an overbid there is no winner and nothing is paid | `all l in lots where l.resolved, (all (_, b) in l.bids, b > l.lot.trueWorth) implies (l.winnerIds is empty and all price in l.pricePaid, price == 0)` | green | 2 448 |
| if there is no winner every bid is an overbid | `all l in lots where l.resolved and l.winnerIds is empty, all (_, b) in l.bids, b > l.lot.trueWorth` | green | 2 448 |
| a player who bid exactly the worth wins and scores exactly ten | `all l in lots where l.resolved, all (p, b) in l.bids where b == l.lot.trueWorth, p in l.winnerIds` | green | 655 |
| | `all l in lots where l.resolved, all (p, b) in l.bids where b == l.lot.trueWorth, all (q, v) in l.profits where q == p, v == 10` | green | 655 |
| whoever is not a winner of a lot scores nothing, and the winners score the same | `all l in lots, all (p, v) in l.profits where p not in l.winnerIds, v == 0` | green | 4 808 |
| | `all l in lots, all (p, v) in l.profits where p in l.winnerIds, all (q, w) in l.profits where q in l.winnerIds, v == w` | green | 4 208 |
| a total is never negative | `all p in players, totalScore(p.playerId) >= 0` | green | 7 786 |
| nothing is on the scoreboard before the auction ends | d: lobby, started. `finalScoreboard is empty and winnerIds is empty` | green | 7 499 |
| the winners are exactly the players at the highest total, and there is one | d: ended. `count(winnerIds) > 0` | green | 287 |
| | `all w in winnerIds, any p in players, p.playerId == w` | green | 287 |
| | `all p in players where p.playerId in winnerIds, all q in players, totalScore(p.playerId) >= totalScore(q.playerId)` | green | 287 |
| | `all p in players where p.playerId not in winnerIds, any q in players, totalScore(q.playerId) > totalScore(p.playerId)` | green | 264 |
| the final scoreboard lists every player once, with their name and total | d: ended. `count(finalScoreboard) == count(players)` | green | 287 |
| | `all p in players, count(e in finalScoreboard where e.playerId == p.playerId and e.playerName == p.name and e.totalScore == totalScore(p.playerId)) == 1` | green | 287 |

### Mer eller Mindre: 19 sentences, 29 predicates, 3 on `totalScore`

| Sentence | `holds:` | First run | Exercised |
| --- | --- | --- | ---: |
| names in the roster are unique | as BlindBudet | green | 9 210 |
| there is exactly one host, and it is the host player (2) | as BlindBudet | green | 9 210 each |
| a game that has started has at least two players | d: started, ended. `count(players) >= 2` | green | 7 914 |
| a game has between one and twenty-one questions to play | `1 <= count(questions) <= 21` | green | 9 210 |
| the lobby has no current question | d: lobby. `currentQuestionIndex == -1` | green | 1 296 |
| once a game has started, the current question is a question of the deck | d: started, ended. `0 <= currentQuestionIndex < count(questions)` | green | 7 914 |
| every question before the current one is scored | `all q at i in questions where i < currentQuestionIndex, q.scored` | green | 4 250 |
| a question after the current one is untouched | `all q at i in questions where i > currentQuestionIndex, q.directions is empty and q.correctDirection is none and q.differences is empty and not q.scored` | green | 7 832 |
| an ended game has scored every question | d: ended. `all q in questions, q.scored` | green | 106 |
| whoever holds a guess is a player | `all q in questions, all (g, _) in q.directions, any p in players, p.playerId == g` | green | 7 514 |
| | the same for `q.differences` | green | 5 828 |
| the direction is revealed once every player has answered, and then everyone has a bonus | `all q in questions where q.correctDirection is set, all p in players, p.playerId in q.directions and p.playerId in q.directionScores` | green | 6 224 |
| | `all q in questions where q.correctDirection is none, q.directionScores is empty` | green | 8 469 |
| nobody has guessed a difference before the direction is revealed | `all q in questions where q.correctDirection is none, q.differences is empty` | green | 8 469 |
| the revealed direction is mer exactly when A is at least B | `all q in questions, all d in q.correctDirection, (d == mer and q.card.valueA >= q.card.valueB) or (d == mindre and q.card.valueA < q.card.valueB)` | green | 6 224 |
| the bonus is minus ten for the right direction and nothing for the wrong one | `all q in questions, all d in q.correctDirection, all (p, g) in q.directions where g == d, all (r, v) in q.directionScores where r == p, v == -10` | green | 5 621 |
| | the same with `g != d` and `v == 0` | green | 5 697 |
| a round score below zero comes from the direction bonus | `all q in questions, all (p, v) in q.roundScores where v < 0, all (r, b) in q.directionScores where r == p, b == -10` | green | 1 154 |
| a scored question holds a guess and a score for every player, and shows its difference | `all q in questions where q.scored, all p in players, p.playerId in q.differences and p.playerId in q.roundScores` | green | 4 612 |
| | `all q in questions where q.scored, q.correctDirection is set and q.correctDifference is set` | green | 4 612 |
| | `all q in questions where not q.scored, q.correctDifference is none and q.roundScores is empty` | green | 8 983 |
| nothing is on the scoreboard before the game ends | d: lobby, started. `finalScoreboard is empty and winnerIds is empty` | green | 9 104 |
| the winners are exactly the players at the lowest total, and there is one (4) | d: ended. As BlindBudet with `<=` and `<` | green | 106, 106, 106, 96 |
| the final scoreboard lists every player once, with their name and total (2) | d: ended. As BlindBudet | green | 106 each |

### Tänk Till Tusen: 20 sentences, 29 predicates, 3 on `totalScore` and 1 on `solutionReplays`

| Sentence | `holds:` | First run | Exercised |
| --- | --- | --- | ---: |
| names in the roster are unique; one host (2) | as BlindBudet | green | 10 041 each |
| a game that has started has at least two players | d: started, ended. `count(players) >= 2` | green | 8 722 |
| a game has a puzzle to play | `count(rounds) >= 1` | added with the fix, green | 10 041 |
| the lobby has no current round | d: lobby. `currentRoundIndex == -1` | green | 1 319 |
| once a game has started, the current round is a round of the set | d: started, ended. `0 <= currentRoundIndex < count(rounds)` | **red**, 21 of 400 | 8 722 |
| every round before the current one is scored | `all r at i in rounds where i < currentRoundIndex, r.scored` | green | 7 366 |
| a round after the current one is untouched | `all r at i in rounds where i > currentRoundIndex, r.startedAt is none and r.solutions is empty and not r.scored` | green | 9 516 |
| every round up to the current one has started | `all r at i in rounds where i <= currentRoundIndex, r.startedAt is set` | green | 8 722 |
| an ended game has scored every round | d: ended. `all r in rounds, r.scored` | green | 107 |
| whoever holds a solution is a player | `all r in rounds, all (p, _) in r.solutions, any q in players, q.playerId == p` | green | 8 116 |
| every stored solution replays to a value on its puzzle | `all r at i in rounds, all (p, _) in r.solutions, solutionReplays(i, p)` | green | 8 116 |
| a scored round shows the sample solution and holds a score for every player | `all r in rounds where r.scored, r.sampleSolution is set` | green | 7 766 |
| | `all r in rounds where r.scored, all q in players, q.playerId in r.roundScores` | green | 7 766 |
| | `all r in rounds where not r.scored, r.sampleSolution is none and r.reachedValues is empty and r.roundScores is empty` | green | 9 816 |
| a reached value is held for exactly those who submitted | `all r in rounds where r.scored, all (p, _) in r.solutions, p in r.reachedValues` | green | 7 419 |
| | `all r in rounds, all (p, _) in r.reachedValues, p in r.solutions` | green | 7 419 |
| a round score is minus ten or within one to a hundred | `all r in rounds, all (_, v) in r.roundScores, v == -10 or 1 <= v <= 100` | green | 7 766 |
| an exact hit scores minus ten, and nothing else does | `all r in rounds, all (p, v) in r.reachedValues where v == r.puzzle.target, all (q, s) in r.roundScores where q == p, s == -10` | green | 5 835 |
| | the same with `v != r.puzzle.target` and `1 <= s <= 100` | green | 6 927 |
| a player who submitted nothing scores exactly a hundred | `all r in rounds where r.scored, all (p, v) in r.roundScores where p not in r.solutions, v == 100` | green | 7 398 |
| nothing is on the scoreboard before the game ends | d: lobby, started. As the sisters | green | 9 934 |
| the winners are exactly the players at the lowest total, and there is one (4) | d: ended. As Mer eller Mindre | green | 107, 107, 107, 95 |
| the final scoreboard lists every player once, with their name and total (2) | d: ended. As BlindBudet | green | 107 each |

`solutionReplays: int, Guid -> bool` is a new member of `TankState`, written for this one
invariant: the decider reads it nowhere.

### Where they come from

- **K5's "case for step 4"**: every bidder is a player; every lot before the current one is
  resolved; a lot after the current one holds no bid (here stronger: untouched); the current
  lot is a lot of the deck; a difference is held only once the direction is revealed; and the
  winners (which K5 expected to need a law).
- **What S7 proved of BlindBudet**: an auction that exists has a player (here: one host, two
  players once started); next never skips a lot; an ended auction has every lot resolved;
  every bidder is a player; no winner means all overbid; an exact bid wins and scores ten.
  And the one S7 found false, now true because the state it failed on is refused.
- **The corpus** (`corpus-*.em.yaml`): rows 7, 8, 10 to 16, 19, 23 to 29, 31, 35, 37, 38, 39,
  44 to 47. Lifted with three kinds of change: a conjunction of opposite implications split
  into a list (so that each half must be exercised); the biconditional of the winners
  written as two quantifiers with `where`; the scoreboard row matched by id, name and total.
- **New**: at least two players once started; nothing on the scoreboard before the end; the
  lobby has no current round; an unresolved round shows nothing; the shared win (everyone on
  the price paid wins, and the winners score the same); the bonus by direction; an exact hit
  is the only minus ten; reached values exactly for those who submitted.

## 4. What was done about each red one

| Red | Cause | Done |
| --- | --- | --- |
| BlindBudet, "once an auction has started, the current lot is a lot of the deck" | An auction opened on a pack with no lot starts, its current index is 0 in an empty deck, and every command is refused for ever. K5 pinned it as an open question; S7 found the same state | **Fixed, spec first** (the lead's ruling): `x: AuctionPackEmpty` on Open Auction, the scenario "cannot open auction on a pack with no lots", the label "Leken har inga budrundor.", the body, the fixture pack `empty-pack`. `ContextEdgeTests` now pins the refusal (2 cases, one with a "mini" slug). The invariant stands without an escape clause, and "an auction has a lot to play" is declared beside it |
| Tänk Till Tusen, "once a game has started, the current round is a round of the set" | The same, when the context deals no puzzle | **Fixed, spec first**: `x: PuzzleSetEmpty`, the scenario "cannot open a game the context deals no puzzle for", the label "Inga pussel kunde skapas.", the body (the puzzles are dealt before the ids are minted, so a refused open mints nothing). `ContextEdgeTests` pins the refusal. "a game has a puzzle to play" is declared |
| "player ids are unique", all three games | The id source of the histories repeats an id 1 time in 100; the deciders trust the context for distinct ids (ADR 023) | **Not declared, and nothing else touched** (the lead's ruling): the seam's id source is as it was, no join is refused. The sentence stands in each spec as a comment where it would be declared, with the evidence. The owner's call (section 13) |

`RejectionLabelTests` counts 18 and 19 rejections (17 and 18). Two entries in `specs/bugs.md`.
"an auction has a lot to play" was held back from the first run on purpose: it fails at the
first decision of exactly the histories the ruled-on invariant fails in three decisions
later, and a history ends at its first failure.

## 5. Wanted, and the predicate language cannot say it

| Wanted | The construct that is missing | What holds it today |
| --- | --- | --- |
| BlindBudet: a winner's profit is `round((worth - bid) / worth * 100)`, half away from zero | arithmetic (`-`, `/`, `*`) and `round` | nothing but the body. Two scenarios pin two profits, none on a half (K5's M08 passes everything) |
| Mer eller Mindre: the facit is `round(abs(A - B) / max(A, B) * 100)`; the points are the distance between the normalized guess and the facit; the round score is the points plus the bonus | arithmetic, `abs`, `max`, `round`; and the state does not hold the points | scenarios, and hand-written unit tests of `NormalizeDifference` |
| Tänk Till Tusen: a miss scores `min(abs(reached - target), 100)` | `-`, `abs`, `min` | scenarios. Declared instead: a miss scores within 1 to 100, an exact hit is the only -10 |
| BlindBudet: a total is at most `100 * count(lots)` | multiplication | the range `0..100` on every profit |
| Tänk Till Tusen: no solution is held that was submitted after the deadline and its grace | time arithmetic; and the state does not remember when a solution was submitted | the gate `DeadlinePassed` and its scenarios |
| The roster does not change after the start; a resolved lot never changes again | two states (a law, or `before`) | the lifecycle (`JoinAuction` is taken in `lobby` only); the gates |
| The total reported on a score event is the player's total after it is folded; a reveal scores every player exactly once | the events of one decision (a law) | scenarios. Half of it is an invariant: a resolved round holds a score for every player |
| BlindBudet: a "mini" pack is sampled to at most seven lots | a predicate on the text of a string (`packId` contains "mini"); and the pack is context | `SamplingTests` |
| A name is not blank | a predicate on a string beyond `==` (blank, trimmed, length) | nothing. Not declared on purpose either: the owner's call |
| Tänk Till Tusen: the sample solution shown is the puzzle's own | `==` between two records (scalars and enums only) | a fold scenario |
| Tänk Till Tusen: every stored solution replays | a function. Said, through the derived prop `solutionReplays` | the invariant, standing on a hand-written body |
| Which rejection answers first (K5's M02); the right rejection of its own slice (M14) | not a property of a state | scenarios pin the pairs that matter |
| Mer eller Mindre: a game has as many questions as the host asked for, or the whole pack | the state does not hold the round count, and the pack is context | `QuestionSelectionTests`. Declared instead: between 1 and 21 |

None of these is a request to extend the language. Arithmetic is refused by design, and the
rows about two states or about events are what a decision law would say.

**Decision laws.** Emlang 0.9.2 has no key for a law about one decision: the library parses
`invariants:` and `derived:` and nothing else. The harness keeps its second hook, empty, and
the generated file says why. **"The wrong winner" (M21) does not need one**: the fold stores
what the decision computed (`winnerIds`, `finalScoreboard`) and the total is a derived prop,
so the law is an invariant of the state in `ended`, and it caught M21 in 264 of 400
histories. The proposal's 3.4 predicted this. A law would still be needed for the total on an
event, one score an event, and the frame of the roster.

## 6. The mutations (A4)

One at a time, each reverted (the game's whole Tests project run each time; a baseline per
game first: 86, 156 and 115 tests green). "Scenarios" is the failing tests of `SpecTests`; no
hand-written test failed in any row. "Before" is K5's table. The histories column is the
fixed seed; every invariant named there was also broken on the seed of the day.

| # | Mutation | Scenarios | Histories before (K5) | Histories now: the invariant, by name | Predicted |
| --- | --- | ---: | --- | --- | --- |
| M04 | BB the lot gate loosened to "inside the deck" | 2 | pass | **"a lot after the current one is untouched"**, PlaceBid, 202 of 400 histories | that one (85%) |
| M05 | BB "next" starts the lot after the next | 1 | pass | **"every lot before the current one is resolved"**, 241 of 400; and "the current lot is a lot of the deck", 158 | the first (90%) |
| M21 | BB the lowest total wins | 1 | pass | **"the winners are exactly the players at the highest total" (3 of 4)**, EndAuction, 264 of 400 | that one (95%) |
| M01 | BB a bid from someone who is not a player | 1 | C3 only | **"every bidder is a player"**, PlaceBid, 337 of 400 (and C3) | that one (90%) |
| M18 | BB "next" with no lot to follow | 1 | C3 only | **"once an auction has started, the current lot is a lot of the deck"**, AskNextLot, 231 of 400 (and C3) | that one (90%) |
| M22 | MEM a difference before the direction is revealed | 1 | C3 only | **"nobody has guessed a difference before the direction is revealed"**, SubmitDifference, 400 of 400 | that one (90%) |
| M06 | BB `HasNextLot`: `<` becomes `<=` | 4 | C1 only | **"once an auction has started, the current lot is a lot of the deck"**, AskNextLot, 294 of 400 | that one (85%) |
| M14 | BB `NotCurrentLot` answered for `NotAllBidsIn` | 1 | C3 only | **none**: C3 only, as before. The state is the same whichever rejection answers | none (95%) |
| N1 | MEM the bonus goes to the wrong direction | 1 | | "the bonus is minus ten for the right direction and nothing for the wrong one", both members: 333 and 63 of 400 | |
| N2 | MEM a tie is revealed as `mindre` (`>=` becomes `>`) | **0** | | **"the revealed direction is mer exactly when A is at least B"**, 66 of 400. Nothing else fails: no scenario plays a tie | |
| N3 | MEM the highest total wins | 1 | | "the winners are exactly the players at the lowest total" (3 of 4), 96 of 400 | |
| N4 | TTT the fold of `NextPuzzleStarted` forgets the start time | **0** | | **"every round up to the current one has started"**, AskNextPuzzle, 400 of 400. No scenario folds a second round's start | |
| N5 | TTT a player who submitted nothing scores 99 | 2 | | "a player who submitted nothing scores exactly a hundred", 396 of 400 | |
| N6 | BB only the first of the players on the winning bid wins | 2 | | "the winners of a lot placed the price paid" (4 of 4: everyone on the price paid wins), 61 of 400 | |

| | Count |
| --- | ---: |
| K5's eight, caught by a named invariant now | **7** (M04, M05, M21, M01, M18, M22, M06) |
| of which the histories did not see at all before | 3 (M04, M05, M21) |
| of which they saw only as a hole in coverage before | 4 (M01, M18, M22, M06) |
| still not caught by name | 1 (M14), and it cannot be |
| My six, caught by a named invariant | 6 |
| Caught by the histories and by no scenario | **2** (N2, N4). K5's table had none |

The eight predictions about K5's mutations held, eight of eight.

Read with care: a history ends at its first failure, so in a mutated run the coverage
assertions (C1 to C5) fire for everything the stopped histories never reached. They are in
the logs and left out of the table. For N1 to N6 there is no "before": I did not run them
against the harness without invariants. M02, M08, M09 and M13 were not planted again: an
invariant cannot say the first three (section 5) and the fourth cannot exist (K5).

## 7. The numbers of a normal run, and of a deep one (A5)

Fixed seed 1, 400 histories, at most 150 decisions; after the fixes. Three runs gave the same
counts. The counts differ from K5's because a game opened on nothing is now refused in two
games, and Tänk Till Tusen deals its puzzles before it mints its ids.

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Decisions; accepted | 40 965; 7 786 | 56 301; 9 210 | 53 460; 10 041 |
| Histories that reach `ended` | 287 (71.75%) | 106 (26.5%) | 107 (26.75%) |
| Sentences declared; predicates (one entry a `holds:`) | 23; 35 | 19; 29 | 20; 29 |
| of which stand on a derived prop | 4 | 3 | 4 |
| Checks of a state (a predicate evaluated on a state in its `during:`) | 210 677 | 192 750 | 210 184 |
| of which on a state that exercised the predicate | 142 694 (68%) | 149 289 (77%) | 179 546 (85%) |
| The least exercised predicate | 264 states | 96 | 95 |
| Range laws; values checked (K5's check, unchanged) | 15; 109 160 | 20; 111 200 | 32; 1 550 685 |
| Time of the fixed seed, three runs | 1 560, 1 634, 1 682 ms | 1 982, 2 016 ms (3 936 cold) | 1 796, 2 319, 2 947 ms |
| of which evaluating invariants | 662 to 718 ms | 673 to 685 ms | 571 to 934 ms |
| Time before, as K5 measured it on 2026-12-20 | 281 to 321 ms | 313 to 438 ms | 730 to 764 ms |

**On the times.** The machine was shared with two other builders compiling during these
runs: the part of a run that is NOT invariants took 22 microseconds a decision in BlindBudet
today against the 7 K5 measured for the whole run yesterday. So the honest before and after
is the split the harness now reports: evaluating the invariants is 32% to 42% of a run, 3 to
4 microseconds a check. On yesterday's machine that would be about 0.2, 0.15 and 0.3 seconds
a game (computed, not measured). The prediction "less than 0.3 s a game" is wrong as measured.

**A deep run** (`EM_HISTORIES=10000`, the fixed seed): green in all three.

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Decisions | 1 022 062 | 1 417 329 | 1 321 124 |
| Reach `ended` | 7 197 | 2 338 | 2 944 |
| Checks of a state | 5 291 547 | 4 849 743 | 5 038 026 |
| The least exercised predicate | 6 712 | 2 203 | 2 624 |
| Time (of which invariants) | 32.4 s (13.3) | 24.6 s (8.1) | 60.1 s (18.3) |
| K5, 2026-12-20 | 3.2 s | 6.0 s | 9.0 s |

## 8. What is emitted, and what a failure looks like

```csharp
// "every bidder is a player"
// holds: all l in lots, all (p, _) in l.bids, any q in players, q.playerId == p
private static bool EveryBidderIsAPlayer(AuctionState s) =>
    s.Lots.All(l => l.Bids.All(kv => s.Players.Any(q => q.PlayerId == kv.Key)));

private static bool EveryBidderIsAPlayerExercised(AuctionState s) =>
    s.Lots.Any(l => l.Bids.Any());

// "the winners of a lot placed the price paid, and no valid bid is higher (1 of 4)"
private static bool TheWinnersOfALotPlacedThePricePaidAndNoValidBidIsHigher1(AuctionState s) =>
    s.Lots.All(l => l.PricePaid is not { } price || l.WinnerIds.All(w => l.Bids.Any(kv => kv.Key == w && kv.Value == price)));
```

```text
1. invariant "once an auction has started, the current lot is a lot of the deck" is broken: StartAuction in lobby
   in 16 of 400 histories
   holds: 0 <= currentLotIndex < count(lots)
   the state after: { gameId: #1, joinCode: #3, packId: "empty", phase: Started, hostPlayerId: #2, players: [{playerId: #2, name: "Dee", isHost: true}, {playerId: #4, name: " ", isHost: false}], currentLotIndex: 0, lots: [], finalScoreboard: [], winnerIds: [] }
   the shortest is history 131, 3 decisions (the refused ones left out)
     OpenAuction(hostName: "Dee", packId: "empty")                                 ok: AuctionOpened
     JoinAuction(joinCode: #3, playerName: " ")                                    ok: PlayerJoined
     StartAuction(gameId: #1)                                                      FAILED: "once an auction has started, the current lot is a lot of the deck" is broken
   replay: EM_SEED=1 EM_HISTORY=131 dotnet test --filter "FullyQualifiedName~Histories"
```

`PredicateEmitterTests` pins the emitted text, and the text that says when a state exercises
it, for 34 predicates that cover every construct of the language (comparison and chain; `all`
and `any` over a list, with `where`, with `at`; the entries of a map; an optional entered by a
pattern, with and without `where`; `implies`, `or`, `and`, `not`; `in` and `not in` on a list
and on a map; `is set`, `is none`, `is empty`; `count` and `count ... where`; a derived prop
with and without a parameter; decimal, negative, string and bool literals; an enum case;
a binder that is taken, one that is a C# keyword, one that is `s`). All 68 expressions are
compiled together against a hand-written state, and the compiler is shown to refuse the two
shapes the emitter avoids (CS0136, CS0128).

## 9. Part B: the slice is the type of the body

**Done.** ADR 029.

**The design.** For every command the generated skeleton declares two unions, private and
nested in `Decider`, and the partial a body implements returns the second:

```csharp
private union PlaceBidEvent(BidPlaced);
private union PlaceBidDecision(Ok<PlaceBidEvent[]>, PlayerNotInAuction, BidNegative, LotAlreadyResolved, NotCurrentLot, AlreadyBid);

private static partial PlaceBidDecision DecidePlaceBid(AuctionState state, PlaceBid command, AuctionContext context);

private static Result<AuctionEvent[]> Widen(PlaceBidDecision decision) =>
    decision switch
    {
        Ok<PlaceBidEvent[]> ok => new Ok<AuctionEvent[]>(Array.ConvertAll<PlaceBidEvent, AuctionEvent>(ok.Value, Widen)),
        PlayerNotInAuction x => new Err(x),
        BidNegative x => new Err(x),
        LotAlreadyResolved x => new Err(x),
        NotCurrentLot x => new Err(x),
        AlreadyBid x => new Err(x),
    };
```

and the generated guard calls the body through it:
`AuctionPhase.Started => Widen(DecidePlaceBid(state, command, context))`. The rejections are
cases of the decision itself, not a union of their own: C# converts a case to its union
implicitly and does not chain two such conversions, so a flat union is what lets a body write
`return new NotCurrentLot();`. Tried first in a scratch project (nested private unions, a
constructed generic as a case, an exhaustive switch under warnings as errors): it compiled
and ran on the first build, and so did the three games.

**A body before and after** (`DecidePlaceBid`, BlindBudet):

```csharp
// before
private static partial Result<AuctionEvent[]> DecidePlaceBid(AuctionState state, PlaceBid command, AuctionContext context)
{
    if (!state.IsPlayer(command.PlayerId))
        return new Err(new PlayerNotInAuction());

    if (command.Amount < 0)
        return new Err(new BidNegative());

    if (LotGate(state, command.LotIndex) is { } refused)
        return refused;

    if (state.Lots[command.LotIndex].Bids.ContainsKey(command.PlayerId))
        return new Err(new AlreadyBid());

    return new Ok<AuctionEvent[]>([
        new BidPlaced(state.GameId, command.PlayerId, command.LotIndex, command.Amount, context.Now())
    ]);
}

// after
private static partial PlaceBidDecision DecidePlaceBid(AuctionState state, PlaceBid command, AuctionContext context)
{
    if (!state.IsPlayer(command.PlayerId))
        return new PlayerNotInAuction();

    if (command.Amount < 0)
        return new BidNegative();

    if (state.IsResolved(command.LotIndex))
        return new LotAlreadyResolved();

    if (!state.IsCurrent(command.LotIndex))
        return new NotCurrentLot();

    if (state.Lots[command.LotIndex].Bids.ContainsKey(command.PlayerId))
        return new AlreadyBid();

    return new Ok<PlaceBidEvent[]>([
        new BidPlaced(state.GameId, command.PlayerId, command.LotIndex, command.Amount, context.Now())
    ]);
}
```

(Comments left out of both.) The bodies did not get worse to read: a rejection is returned as
itself, and the gate that was a helper is two questions of the state, as Mer eller Mindre's
bodies already asked them.

**The three compiler errors** (scratch edits in `DecidePlaceBid`, each built and reverted;
the project builds again after the last):

| A body that returns | The compiler |
| --- | --- |
| a lifecycle rejection: `return new AuctionNotStarted();` | `Decider.Impl.cs(174,20): error CS0029: Cannot implicitly convert type 'Blindbudet.Domain.AuctionNotStarted' to 'Blindbudet.Domain.Decider.PlaceBidDecision'` |
| a rejection of another slice: `return new NameAlreadyTaken();` | `Decider.Impl.cs(174,20): error CS0029: Cannot implicitly convert type 'Blindbudet.Domain.NameAlreadyTaken' to 'Blindbudet.Domain.Decider.PlaceBidDecision'` |
| an event of another slice: `new NextLotStarted(state.GameId, command.LotIndex)` in its `Ok` | `Decider.Impl.cs(191,13): error CS0029: Cannot implicitly convert type 'Blindbudet.Domain.NextLotStarted' to 'Blindbudet.Domain.Decider.PlaceBidEvent'` |
| (a fourth) the old answer: `return new Ok<AuctionEvent[]>([...])` | `Decider.Impl.cs(190,16): error CS0029: Cannot implicitly convert type 'Blindbudet.Domain.Ok<Blindbudet.Domain.AuctionEvent[]>' to 'Blindbudet.Domain.Decider.PlaceBidDecision'` |

**What was deleted.**

- The textual rule-6 assertion: `No_hand_written_body_returns_a_lifecycle_rejection` searched
  the bodies for `new <rejection>(` of five lifecycle rejections a game. `SliceTypeTests`
  holds the types instead: no lifecycle rejection is a case of a decision type, and a
  decision type is exactly its slice (events after the command, its `x:` steps, in order).
- `LotGate` and `RoundGate`, helpers that returned `Err?` for two slices at once. A value
  cannot be of two slices' types. Their two questions are members of the state now
  (`IsResolved(i)`, `IsScored(i)`).

**What was kept, and why.** The test is renamed
`No_hand_written_body_reads_or_assigns_the_phase` and keeps its other two assertions: the
type does not stop a body from READING the phase and refusing with a rejection of its own
slice, which would be a second lifecycle hidden in a body. A3 and the second half of A4 of
the history test stay too: for a body that compiles they cannot fail, and like A2 they are
assertions about the generator now (the generated file says so).

**The constraints.** The slice types are private and nested, so the public surface is what it
was (all public types are records: the architecture tests are unchanged and green); every
switch is exhaustive, no default arm; nothing throws (`Decider_is_total_and_synchronous`
green in the three games); code health 10.0 for the three `Decider.Impl.cs`.

## 10. Tests, lint, code health, the probes

`dotnet test MerEllerMindre.slnx -m:1`:

| Project | Before | After |
| --- | ---: | ---: |
| Blindbudet.Domain.Tests | 84 | 86 |
| MerEllerMindre.Domain.Tests | 156 | 156 |
| TankTillTusen.Domain.Tests | 114 | 115 |
| MerEllerMindre.Web.Tests | 132 | 132 |
| Emlang.Generators.Tests | 261 | 324 |
| **Total** | **747** | **813 passed, 0 failed, 0 skipped** |

- **Five other seeds of the day** (`EM_TODAY=20261222` to `20261226`, the whole suite each
  time): 813 of 813 five times.
- **Lint**: `em lint` (0.9.2) on the three specs: `OK (no issues found)`, three times.
  `xm lint` on the three xm documents: 0 errors, 3 warnings, 3 info each, as before.
- **Code health**: `CLAUDE_PROJECT_DIR=<copy> bash .claude/hooks/codehealth.sh --changed <
  /dev/null`: exit 0. Scores of the changed files in its scope: the three `Decider.Impl.cs`
  10.0, BlindBudet's `State.cs` 10.0, Tänk Till Tusen's `State.cs` 9.68.
- **Probes**: `fuzz.cs`: "10000 histories of up to 40 commands: 49173 accepted, 350827
  rejected, 10000 histories with nothing to report", as before. `predicted.cs`: no row
  observes a throw; its last line is now "X-TTT9 | Tänk Till Tusen SubmitSolution on round 0
  of a game opened on a set with no puzzles | predicted: not mentioned | observed: not
  reachable: OpenLobby rejected: PuzzleSetEmpty".

## 11. Decisions the design did not settle

1. **"Exercised" is followed inward.** DESIGN: "every outermost `all` ranged over at least
   one element, and the premise of an outermost `implies` held". As built: an `all` is
   exercised by an element that exercises its body, an `implies` when its premise holds and
   its conclusion is exercised, an `and` when both sides are, everything else whenever it is
   checked. By the design's wording "every bidder is a player" would count as exercised in a
   lobby with a deck and no bid.
2. **A `holds:` list is one entry a member**, with its own count, named `"sentence" (2 of
   4)`. It makes `(a implies b) and (not a implies c)` something the run refuses (it is
   exercised by no state): the two halves are written as two members.
3. **A history ends at its first broken invariant**, and the invariants are checked in
   document order, so one broken invariant hides the ones after it in those histories.
4. **A sentence that is red for the seam's data and whose remedy is a product question is not
   declared**, and stays as a comment in the spec. The lead ruled this for the ids; I made it
   the rule (ADR 028, 5).
5. **A predicate the emitter has no C# for is an `#error` in the generated file.** None
   exists: the invariant grammar cannot write the two forms the emitter refuses.
6. **A derived prop is the member of the state record of that name**, PascalCase; one without
   a parameter is a property. A throw inside one is a failure of the invariant that read it.
7. **Names in the emitted C# are unique in the whole expression**: a binder that is taken
   gets a number, a C# keyword its `@`, and `s` is the state.
8. **Invariants are not checked on the state a fold test ends in** (the proposal's 2.3 says
   they should be). Not built: section 14.
9. **The time spent on invariants is reported by the run.**
10. **A rejection named for what is empty**: `AuctionPackEmpty` beside `AuctionPackNotFound`;
    `PuzzleSetEmpty` in the game that has no pack. For the scenario of the second, the stub
    context of the spec tests deals no puzzle at difficulty `svår`: a scenario can give a
    command and not a context.
11. **Tänk Till Tusen deals before it mints.** A refused open consumes no id.
12. **Part B: the decision type is flat** (the rejections are its cases), **private and
    nested** (not on the surface), and the accepted track is the hand-written `Ok<T>` over
    the slice's event union. The widening is generated code with no default arm.
13. **Part B: a command whose slice lists no event and no `x:` step is an `#error`**: its
    body would have nothing to answer. No document has one.
14. **Part B: the residue of the textual test is kept** (reads or assigns the phase).

## 12. Where DESIGN.md, the proposal, the library or K5's harness turned out wrong or unworkable

1. **DESIGN's definition of "exercised" is too weak for nested quantifiers** and silent on a
   conjunction of implications (decisions 1 and 2). Both should be said in the dialect text:
   they change how an invariant is written.
2. **Three rows of the proposal's corpus are not exercisable as written** (31, 39, 47:
   `(resolved implies X) and (not resolved implies Y)` and its sisters). They lint clean. A
   lint rule could say it: a conjunction of implications whose premises exclude each other.
3. **K5's table gave the wrong winner to a decision law.** A state invariant catches it.
4. **K5's harness reported a broken invariant without its predicate**, and its `Invariant`
   record had no place for it or for the derived props; its hook counted the states that
   exercised and not the states checked. All added.
5. **A first failure hides later invariants** (decision 3). The harness could check every
   invariant on the failing state and report all that are broken there. Not done.
6. **The library did what was asked; three notes.** `EmHolds.Text` is the scalar as YAML
   folded it, so a predicate over several lines needs its white space collapsed before it is
   printed. Nothing detects two sentences that give one method name; the generator numbers
   the second. `em-derived-unused` is a warning and the Domain projects treat a warning as an
   error: a derived prop the last invariant stops reading breaks the build.
7. **The generated files on disk are not the build's.** `obj/.../generated/Histories.g.cs`
   was K5's until a build with `-p:EmitCompilerGeneratedFiles=true --no-incremental` wrote it
   again. Whoever reads the generated file to review an invariant reads a stale one.
8. **DESIGN's amendment 5 says "a union per slice for its rejections and one for its
   events".** A separate union of rejections is unworkable in C# as a body would read: a
   rejection would have to be converted twice (to the rejection union, then to the body's
   return type) and C# does not chain two user-defined conversions. One flat union does it.
9. **Rule 7 of DESIGN allows an `x:` step that names a lifecycle rejection** ("adds
   nothing"). With the slice as a type it would add something: that rejection would become a
   case of the body's type. No document does it; the Lean notation makes it an error, and the
   dialect should.
10. **The textual test held more than rule 6**, and DESIGN's "the test that reads the bodies
    as text goes away" would have dropped two assertions the type does not replace
    (decision 14).

## 13. The owner's calls

| Call | Evidence | What stands until it is made |
| --- | --- | --- |
| **Two players with one id.** Should a join be refused, or the context trusted for distinct ids (ADR 023)? | "player ids are unique" was red on its first run in all three games: 3, 4 and 5 of 400 histories, on the join whose minted id repeats a player's. Shortest: open, join. Nothing else is red with two such players: every other sentence holds for them, the scoreboard included (its row is matched by id, name and total) | Not declared; a comment in each spec where it would stand; `ContextEdgeTests` (Tänk Till Tusen) pins what two such players do |
| **A blank name.** The deciders accept `""`, `" "` and 300 characters | The first failing history of BlindBudet has a player called `" "` | Nothing declared. The language could say `p.name != ""` and nothing about blank |
| **A card value below zero** (Mer eller Mindre) | Unchanged from K5: `CardsBelowZeroTests`. "the revealed direction is mer exactly when A is at least B" holds for such cards and says nothing about the facit | Nothing declared about the facit |
| **A context that deals fewer puzzles than asked** (Tänk Till Tusen): the seam deals 2 for a round count of up to 21 | Green: nothing is broken by it. The state does not hold the round count, so "as many as asked" cannot be an invariant | Declared: at least one |
| **Should the slice types be public?** | Private today: the web shell cannot ask, at compile time, what `PlaceBid` may answer | Private. Making them public adds 46 types to the three games' surface |

## 14. What I could not do, or did not

- **Invariants on the state a fold test ends in**: not built. The fold tests give partial
  events (a host with no name), and I did not want a second place where red means "the
  fixture" before the first is understood.
- **All broken invariants of a failing state** in one report: not built.
- **No shrinking**, as in K5: the shortest failing history seen.
- **The "exercised" counts say a predicate spoke, not that it could have failed.** Only a
  mutation shows which sentences have teeth: seven of K5's eight and six of mine did.
- **Times are from a loaded machine** (section 7), and "before" is K5's measurement of the
  day before plus the split the harness reports; I did not rebuild the state before my edits
  to time it.
- **The Lean bench (step 5) is untouched**: the invariants are not emitted as Lean `Prop`s,
  and the Lean model was not brought in step with the two new rejections.
- **The compile errors of part B are shown by scratch edits, not held by a test.** The test
  project's Roslyn (4.14) does not know `union`, so a test cannot compile a body; what is
  tested is the emitted types.
- **The web project** is untouched except the two counts in `RejectionLabelTests` and one
  label line in two xm documents. CI was not run. Nothing was looked at in a browser.
- **The copy is not merged back**: the lead does that. `DESIGN.md`, `REPORT.md`, `proposals/`,
  the earlier results, `BOARD.md`, `prototypes/` and `local-nuget/` are untouched.

## 15. For the article

What surprised me is how little the first run had to tell me, and how much the writing did.
Sixty-two sentences about three games that had only ever had examples, and every one of them
was already true of the code except the two the examples could never have shown: a game
opened on nothing, which no scenario opens, and two players with one id, which no scenario
mints. The work was not finding what the games get wrong; it was finding out which of the
things I wanted to say are properties of a state at all. The wrong winner turned out to need
no law, because the fold stores the winners; the rounding cannot be said without writing the
body a second time; and "which rejection answers first" is not about a state however it is
phrased. The rule that an invariant must have been exercised turned out to be a rule of
grammar: "if resolved then this, and if not then that" is true of every state and exercised
by none, and the test refused it until it was written as two sentences. And the proof that
the sentences earn their lines came from the mutations, not from the green run: a tie
revealed as "mindre", and a fold that forgets when the second round started, passed all 177
scenarios, and each was caught by one sentence nobody had written down before.
