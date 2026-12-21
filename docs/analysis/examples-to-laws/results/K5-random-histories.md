# K5. Random histories, generated for every model (step 3)

2026-12-20 to 21. Working copy `C:\code\GitHub\kvissig-work`. Nothing committed, nothing
written outside the copy. Every number below was measured in the copy; where something was
read off code and not run, it says so.

**In one paragraph.** Every Tests project now gets a second generated file, `Histories.g.cs`:
a test of random histories of the game's decision model, derived from what the spec declares
and from nothing else. Hand-written per game: a seam of 22, 22 and 26 lines of code. A
prediction was registered before the first run and held in all six rows: BlindBudet green,
Mer eller Mindre throwing in four cells, Tänk Till Tusen throwing in one and breaking one
range law. Four defects, fixed spec first. `dotnet test -m:1`: **747 passed, 0 failed, 0
skipped** (657 before). The histories cost about 0.4, 0.45 and 0.95 seconds a game. Of 22
planted mutations the 175 scenarios catch 18 and the histories 15, and no mutation is caught
by the histories alone: what the histories found that no scenario did came from data and
context no scenario gives, not from code a scenario already looks at.

## 1. Files changed

Snapshot (md5 and `wc -l` of every file) taken before the first edit. 36 files differ: 16 new,
20 changed, none deleted.

| File | Before | After | What |
| --- | ---: | ---: | --- |
| `src/Emlang.Generators/CodeGen/HistoryModel.cs` | new | 94 | what a history needs from the document, as data |
| `src/Emlang.Generators/CodeGen/TypeWalk.cs` | new | 64 | every scalar reachable from a typed root, with the C# that yields it |
| `src/Emlang.Generators/CodeGen/HistoryDraws.cs` | new | 253 | the draw of a prop (the rules of 4.2), the seam's generated half |
| `src/Emlang.Generators/CodeGen/HistoryShow.cs` | new | 60 | how a command and the state are written down |
| `src/Emlang.Generators/CodeGen/HistoriesEmitter.cs` | new | 241 | the tables, the laws, the two hooks |
| `src/Emlang.Generators/CodeGen/HistoryHarness.cs` | new | 790 | the harness and `HistoryRun`: 762 of the lines are the text it emits |
| `src/Emlang.Generators/EmlangTestsGenerator.cs` | 25 | 29 | routes the second file |
| `src/Emlang.Generators.Tests/HistoriesEmitterTests.cs` | new | 335 | the derivation pinned, 65 cases |
| `src/Emlang.Generators.Tests/GeneratorTests.cs` | 179 | 189 | a tests project gets two files |
| `src/Emlang.Generators.Tests/SpecTestsCensusTests.cs` | 73 | 73 | 173 scenarios became 175 |
| `src/Blindbudet.Domain.Tests/HistorySeam.cs` | new | 42 | the seam (22 lines of code) |
| `src/MerEllerMindre.Domain.Tests/HistorySeam.cs` | new | 44 | the seam (22) |
| `src/TankTillTusen.Domain.Tests/HistorySeam.cs` | new | 56 | the seam (26) |
| `src/Blindbudet.Domain.Tests/ContextEdgeTests.cs` | new | 51 | pinned, not decided: a stuck auction |
| `src/TankTillTusen.Domain.Tests/ContextEdgeTests.cs` | new | 79 | pinned: a stuck game; two players with one id |
| `src/MerEllerMindre.Domain.Tests/CardsBelowZeroTests.cs` | new | 85 | pinned: what a card below zero scores |
| `specs/mer-eller-mindre.em.yaml` | 1 706 | 1 718 | `x: QuestionPackEmpty`, one scenario |
| `specs/mer-eller-mindre.xm.yaml` | 324 | 325 | its label |
| `specs/tank-till-tusen.em.yaml` | 1 418 | 1 436 | one scenario, the comment of `InvalidSolution` |
| `src/MerEllerMindre.Domain/Decider.Impl.cs` | 562 | 581 | the refusal at open; `Decider.Distance` |
| `src/TankTillTusen.Domain/Decider.Impl.cs` | 319 | 317 | `ScoreRound` without a dictionary keyed by id |
| `src/TankTillTusen.Domain/Puzzles.cs` | 248 | 253 | a sum and a product in 64 bits |
| `src/MerEllerMindre.Domain.Tests/Fixtures.cs`, `NormalizeDifferenceTests.cs`, `QuestionSelectionTests.cs` | 151, 38, 108 | 159, 74, 108 | an empty pack fixture; `Distance` tests |
| `src/TankTillTusen.Domain.Tests/Fixtures.cs`, `SolutionValidatorTests.cs` | 152, 65 | 157, 89 | a puzzle of large tal; overflow tests |
| `src/MerEllerMindre.Web.Tests/RejectionLabelTests.cs` | 242 | 242 | 22 rejections became 23 |
| `tools/pack.cs` | 396 | 396 | one line: the shared `Decider.Distance` (the tool still runs) |
| `specs/bugs.md` | 113 | 129 | four entries |
| `docs/adr/026-generated-random-histories.md` | new | 181 | the decision record |
| `docs/adr/README.md`, `CLAUDE.md`, `specs/CLAUDE.md` | 34, 191, 455 | 35, 201, 483 | the row; how to replay; what a spec line is now held to |
| `docs/analysis/examples-to-laws/results/K5-prediction.md` | new | 66 | registered before the first run |
| this file | new | | |

**The emitter**: 1 502 lines in six new files. 740 of them are generator logic; 762 are the
text of the harness (575) and of `HistoryRun` (187), emitted the same for every model.

**Generated `Histories.g.cs`**:

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Lines | 1 097 | 1 164 | 1 138 |
| of which read off the spec (draws, tables, laws, printing) | 335 | 402 | 376 |
| of which the same text for every model (harness 582, `HistoryRun` 179) | 761 | 761 | 761 |
| Draw hooks declared (one per command prop) | 13 | 18 | 14 |
| Range laws | 15 | 20 | 32 |

**The seam**, against the 130 hand-written policy lines of `s6-differential/runner/Program.cs`:

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Lines of code (no comment, no blank) | 22 | 22 | 26 |
| the reference data | 9 | 9 | 9 |
| the context | 5 | 5 | 4 |
| a hook | 2 (the pack id) | 2 (the pack id) | 8 (a solution that replays; how many puzzles are dealt) |
| a helper that builds a record | 2 | 2 | 1 |
| the class | 4 | 4 | 4 |

None of the 130 lines of policy survives: `InPlace`, `OutOfPlace` and the twelve kinds are the
matrix, the initiators and the types. What could still be derived from the 22: the three lines
that hand the history's id source, clock and random source to the context (the same in every
game); and the pack-id hook, if the document could say that `packId` names an entry of a
catalog. The data itself could be DRAWN instead of written if the document declared the
context (`FindPack: string -> Lot[]`): the decimal rule already sends 0, -1 and
`decimal.MaxValue`, and risk 10 (whoever writes the packs decides what the test can see) would
go. Not derivable: Tänk Till Tusen's solution, which is valid only by meaning.

## 2. What is derived, and from what

| The test needs to know | It reads | In the generated file |
| --- | --- | --- |
| Which commands exist, and where each is taken | the lifecycle's matrix (`EmLifecycle.Row`): `during:`, `otherwise:`, `absent:` | `Commands[].Row`, and C1, C2, A2, A3 |
| Whose a command is | the initiator of its slice, `a:` or `auto:` (`EmSpec.InitiatorsOf`) | `Processor` |
| When a processor's command is in turn | the `e:` steps its slice lists before it (`EmSpec.Chains`) | `Triggers` |
| What a command may emit | the `e:` steps after it | `Emits`, A4 |
| What a body may answer | the `x:` steps of its slice | `Refusals`, A3, C3 |
| Where an event leads; which command leaves a position | `enters:` | `Enters`, `Leaves`, A6 |
| How to draw a prop | its type and range; its name against the typed state element and the records it holds | `HistorySeam.New<Command>` |
| Which ranges are laws | a range on an event prop, a state prop, or a field of a record one of them holds, through records, lists, maps and optionals | `RangeLaws`, `EventLaws`, `StateLaws`, A7, C4 |
| How to print a command, and to compare two states | the types | `Describe`, `Show`, A8 |
| Whether an invariant is declared | `invariants:` (`EmDecisionModel.Invariants`) | none: a failing fact if there is one |

**Not derived**: the context and how it is built; the reference data and its edges; a value
valid only by meaning; when the shell would really send a processor's command (the trigger
event stands in for the `Todo` gate); several instances of a model at once; and the views (the
document does not say in which positions a view exists, so "every projection is total" is not
a declaration).

Rules of 4.2 as built, and which a game exercises: 3 (`gameId`, `joinCode`, `packId`), 4
(`playerId`), 6 (`lotIndex`, `questionIndex`, `roundIndex`), 7 (`roundCount`, a decimal with a
range, the indexes of a `Step`), 10 and 11 (names), 12 (two enums), 14 (`Solution`). Rules 2
(`expectedX`), 5 (an id the state does not hold), 13 (an instant, a day), a byte, an optional
and a record built by its members are emitted and pinned as text on a small fixture, and **no
game compiles or runs them**.

## 3. The prediction against the first run

`K5-prediction.md`, md5 `94e3c1460843b84c4335c6c5a0def396`, stamped 2026-12-20T20:55:11Z before
the first `dotnet test`; the md5 is unchanged. First run: fixed seed 1, 400 histories; seed of
the day 20261220, 100. Logs kept.

| # | Predicted (confidence) | Observed |
| ---: | --- | --- |
| 1 | MEM `SubmitDirection` throws `ArgumentOutOfRangeException` in `started`, a pack with no card (95%) | yes: 10 of 400 histories; shortest 4 decisions |
| 2 | MEM `SubmitDifference` throws the same (95%) | yes: 6 histories; 4 decisions |
| 3 | MEM `ScoreDifference` throws `OverflowException`, `decimal.MaxValue` and -1 (90%) | yes: 61 histories; 9 decisions |
| 4 | MEM `OpenLobby` throws `OverflowException` in `absent`, the balanced pick (75%) | yes: 10 histories; 1 decision |
| 5 | TTT `ScoreRound` throws `ArgumentException`, two players with one id (80%) | yes: 4 histories; 6 decisions |
| 6 | TTT `RoundScored.reachedValue` `int (1..)?` holds 0 (75%) | yes: 67 histories; it held -196608 on the fixed seed and 0 on the seed of the day; 5 decisions |
| | BlindBudet green (75%) | yes |
| | No range law broken by the cards below zero (85%) | held |
| | A2, A3, A4, A6, A8 in no game (85%) | held |
| | C1, C2, C4 in every game (80 to 85%) | held |
| | Every rejection answered at least once (65%) | held: the rarest was answered 44 times |
| | `ended` reached: BB 35 to 60%, MEM 10 to 35%, TTT 20 to 45% | BB **68.5%** (wrong, too low); MEM 25% on the first run and 26.5% after the fixes; TTT 22% and 25.75% |
| | Under a second a game | BB 0.8 s, MEM 0.7 s, **TTT 2.2 s** on the first run (wrong); 0.4, 0.45 and 0.95 s now (section 7) |
| | "My harness fails for a reason of its own: 40%" | it did not: two compile errors before the first run, none after, and no assertion of the harness has been changed for a wrong answer since |

Six of six. Nothing was red that was not predicted. The proposal's own prediction for depth
("`ended` reached in more than 90% of histories") was wrong in all three games.

## 4. Every finding of the first run, and what was done

| # | Finding | Done | Spec |
| ---: | --- | --- | --- |
| 1, 2 | MEM: a game opens on a pack with no card, starts, and the first answer indexes an empty deck (X-MEM6 of `predicted.cs`) | **fixed**: a refusal at open | `x: QuestionPackEmpty` on Open Lobby, the scenario "cannot open lobby on a pack with no questions", the label "Frågepaketet har inga frågor." |
| 3, 4 | MEM: `Math.Abs(a - b)` overflows for two values further apart than a decimal holds: at scoring (X-MEM7), and at open when the balanced pick computes a card's band (new) | **fixed**: `Decider.Distance`, a total distance that stops at `decimal.MaxValue`; such a distance is at least 100% of the larger value, so the facit is 100 as the formula says | none needed: the formula is unchanged where it was defined. Unit tests; `tools/pack.cs` uses it too |
| 5 | TTT: `ScoreRound` throws when two players hold one id (`ToDictionary`) | **fixed**: the solution is replayed per player | none. The question behind it is the owner's (below) |
| 6 | TTT: a sum and a product were computed in 32 bits: 65536 x 65536 was the result 0, a build ending there was accepted, and `RoundScored` carried a reached value of 0 or -196608 against `int (1..)?` | **fixed**: computed in 64 bits and refused (`InvalidSolution`) beyond an int. This also ends the silent wrong positives (65539 x 65536 "was" 196608) | the scenario "a build whose product does not fit an int is an invalid solution"; the comment of `InvalidSolution` |

None of the four was reachable through the site with the live catalog: the pack parsers refuse
an empty file, the largest card value is 480 000 000, the application's id source does not
repeat, and six tal of 1 to 100 multiply to at most 937 500 000. Each is a case the document's
types allow. Each has its entry in `specs/bugs.md`.

**Left to the owner, with the fact pinned** (the seam still sends the data; the histories are
green over it because nothing throws and no range is broken; a hand-written test states what
happens and names the question):

| Fact | Pinned in | The question |
| --- | --- | --- |
| A card with one value below zero (-6 and 27, in the live catalog): the facit saturates at 100 and every guess of 27 or more is exact. Two values below zero: the facit and every guess are 0 | `CardsBelowZeroTests` (2 tests) | Does the card go, or does the formula learn about values below zero? |
| BlindBudet and Tänk Till Tusen opened on nothing: the game starts, and every command is refused for ever, "end" included | `ContextEdgeTests` (one test a game) | A refusal at open, as Mer eller Mindre now has, is one more rejection for a state the catalog rules out. Only an invariant would see the state (step 4) |
| Two players with one id: one identity to every map of the state, both scored by the one solution | `ContextEdgeTests` (TTT) | Should a join be refused, or the context trusted for distinct ids (ADR 023)? The proposal's 4.2 makes the history's id source repeat 1 time in 100; ADR 023 says the deciders trust it. The two were never reconciled |

**Observed, not asserted**: the deciders accept `""`, `" "` and a name of 300 characters as a
player's name (they are in the traces above). The type grammar has no constraint on a string,
and the only check is `required` on the HTML input.

## 5. Mutations: how strong is it, with no invariant declared?

22 mutations, one at a time, each reverted (`mutate.py`; the game's whole Tests project run
each time). "Scenarios" is `SpecTests`: the 175 scenarios and the 69 lifecycle facts.

| # | Kind | Mutation | Scenarios | Histories |
| --- | --- | --- | --- | --- |
| M01 | remove a gate | BB `PlaceBid` no longer asks whether the bidder is a player | 1 fails | **C3 only**: `PlayerNotInAuction` never answered |
| M18 | remove a gate | BB "next" no longer asks whether a lot follows | 1 | **C3 only**: `NoNextLot` |
| M19 | remove a gate | MEM "next" no longer asks whether a question follows | 1 | A1 (two cells), C3 |
| M22 | remove a gate | MEM a difference is taken before the direction is revealed | 1 | **C3 only**: `DirectionNotRevealed` |
| M02 | swap two gates | BB `PlaceBid` answers `BidNegative` before `PlayerNotInAuction` | **0** | **pass** |
| M03 | swap two gates | BB `PlaceBid` asks `AlreadyBid` before the lot gate | 2 | A1 `ArgumentOutOfRangeException` |
| M04 | loosen "current" to "inside the deck" | BB the lot gate | 2 | **pass** |
| M05 | off-by-one in "next" | BB `AskNextLot` starts the lot after the next | 1 | **pass** |
| M06 | off-by-one in "next" | BB `HasNextLot`: `<` becomes `<=` | 4 | **C1 only**: `EndAuction` never accepted (and C2, C3 after it) |
| M07 | off-by-one in "next" | MEM `HasNextQuestion`: `<` becomes `<=` | 4 | A1 (two cells), C1 |
| M08 | wrong rounding | BB the profit is floored | **0** | **pass** |
| M09 | wrong rounding | MEM a normalized difference is floored | **0** (one hand-written unit test fails) | **pass** |
| M10 | a score outside its range | TTT the round score is not capped at 100 | 1 | A7 `RoundScored.roundScore (-10..100)` |
| M11 | a score outside its range | MEM the direction bonus is -20 | 1 | A7 `DirectionScored.bonusPoints (-10..0)` |
| M12 | a score outside its range | BB an overbid is not disqualified | 2 | A7 `RoundScored.profit (0..100)`, and A1 twice: `DivideByZeroException` (a worth of 0) and `OverflowException` (the widest worth) |
| M13 | an event moves the phase it should not | BB the fold of `BidPlaced` sets the phase to `ended` | **0** | **pass** |
| M14 | the wrong rejection, of its own slice | BB `RevealLot` answers `NotCurrentLot` for `NotAllBidsIn` | 1 | **C3 only** |
| M15 | the wrong rejection, of another slice | BB `RevealLot` answers `AlreadyBid` | 1 | A3 |
| M16 | a lifecycle rejection from a body | BB `RevealLot` answers `AuctionNotStarted` | 1 | A3 (rule 6) |
| M17 | accepted with no event | BB a taken name is accepted, nothing emitted | 1 | A4 |
| M20 | a fold that forgets | TTT `RoundScored` no longer stores the round score | 2 | **C4 only**: `state.rounds.roundScores` never saw a value |
| M21 | the wrong winner | BB the lowest total wins | 1 | **pass** |

| | Count | Which |
| --- | ---: | --- |
| Caught by the scenarios | 18 | all but M02, M08, M09, M13 |
| Caught by the histories | 15 | by an assertion on a decision (A1, A3, A4, A7): 9. By a coverage assertion alone (C1, C3, C4): 6 |
| Caught by the histories and by no scenario | **0** | |
| Caught by neither | 4 | M02, M08, M09 (a unit test), M13 |

What this says, plainly:

- **On code a scenario already looks at, the scenarios are the stronger test.** They were
  written for these gates and these numbers. The histories' own contribution in this run is
  section 4: inputs no scenario gives.
- **Coverage as an assertion carries six of the fifteen.** With C3 only reported, as the
  proposal had it, the histories would have caught nine. A removed gate does not throw and
  breaks no range; it shows as a rejection nothing answers any more.
- **M13 cannot exist.** The generated `Evolve` gives the state the phase it had before an
  event without `enters:`, so the mutant behaves like the original. The textual rule-6 test of
  `Emlang.Generators.Tests` fails on its text (checked). A6 tested nothing about a body here.
- **`fuzz.cs`'s four findings before the gates** (K2 section 7): the two throws on an index
  taken from the command are M03, caught by A1. "The current index outside the deck after
  `AskNextLot`" is M18 and "a bid held for someone who is not a player" is M01: the generated
  test sees both only as a rejection that is never answered. `fuzz.cs` named them, because it
  holds two hand-written invariants. So: no, not everything, not by name.

**The case for step 4**: what only an invariant or a law would catch, or would name.

| Mutation | The invariant or law |
| --- | --- |
| M04, a bid or a reveal on a lot that is not the current one | "a lot after the current one holds no bid"; "every lot before the current one is resolved" |
| M05, a lot is skipped | "every lot before the current one is resolved" |
| M21, the wrong winner | a law on `EndAuction`: no player of the scoreboard has a higher total than a winner |
| M01, M18, M22, M06, M14: seen only as a hole in coverage | "every bidder is a player"; "while an auction runs, the current lot is a lot of the deck"; "a difference is held only once the direction is revealed" |
| the stuck game of section 4 | "while a game runs, the current round is a round of the deck" |
| M08, M09, the rounding | a law would be the formula written a second time: refused by the design. A scenario on a half is the honest catch (none exists: both pass all 175) |
| M02, the order of two gates | which rejection answers first is not expressible (corpus row 63b) |

## 6. The numbers of a normal run

Fixed seed 1, 400 histories, at most 150 decisions; after the fixes. Deterministic: three runs
gave the same counts.

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Decisions | 41 819 | 56 301 | 53 813 |
| Accepted | 7 544 (18%) | 9 210 (16%) | 9 573 (18%) |
| Refused | 34 275 | 47 091 | 44 240 |
| Decisions a history; accepted a history | 104.5; 18.9 | 140.8; 23.0 | 134.5; 23.9 |
| Histories that reach `lobby`, `started` | 400, 400 | 400, 400 | 400, 400 |
| **Histories that reach the end of a game (`ended`)** | **274 (68.5%)** | **106 (26.5%)** | **103 (25.75%)** |
| Stopped by the cap of 150, in `started` | 126 | 294 | 297 |
| Rejections declared; answered at least once | 17; 17 | 23; 23 | 18; 18 |
| The rarest rejection | `AuctionPackNotFound` 44 | `QuestionPackEmpty` 17 | `GameNotFound` 54 |
| Range laws; values checked | 15; 104 847 | 20; 111 200 | 32; 1 453 653 |
| Invariants; decision laws | 0; 0 | 0; 0 | 0; 0 |

Every cell, accepted/refused (a taken cell in bold):

```text
BlindBudet        absent       lobby         started          ended
  OpenAuction     400/44 *     0/40          0/1251           0/113
  JoinAuction     0/11         873/876 *     0/1250           0/107
  StartAuction    0/9          400/199 *     0/1295           0/100
  PlaceBid        0/7          0/54          3580/13259 *     0/119
  RevealLot       0/10         0/51          1152/10763 *     0/128
  AskNextLot      0/11         0/47          865/2436 *       0/122
  EndAuction      0/10         0/45          274/1789 *       0/129

Mer eller Mindre  absent       lobby         started          ended
  OpenLobby       400/201 *    0/46          0/1741           0/33
  JoinGame        0/11         896/909 *     0/1754           0/30
  StartGame       0/8          400/207 *     0/1793           0/37
  SubmitDirection 0/9          0/33          2782/11928 *     0/24
  SubmitDifference 0/5         0/44          2350/12415 *     0/33
  RevealDirection 0/12         0/28          914/5945 *       0/51
  ScoreDifference 0/6          0/43          749/5963 *       0/29
  AskNextQuestion 0/6          0/34          613/1866 *       0/37
  EndGame         0/11         0/31          106/1729 *       0/39

Tänk Till Tusen   absent       lobby         started          ended
  OpenLobby       400/83 *     0/31          0/1599           0/48
  JoinGame        0/11         895/931 *     0/1644           0/56
  StartGame       0/8          400/174 *     0/1713           0/36
  SubmitSolution  0/7          0/57          3282/26139 *     0/34
  ScoreRound      0/9          0/68          2317/6727 *      0/42
  AskNextPuzzle   0/9          0/62          2176/2125 *      0/42
  EndGame         0/10         0/45          103/2487 *       0/43
```

(`*` marks a taken cell: 7, 9 and 7 of them, each accepted at least 103 times; 21, 27 and 21
refused cells, each sent at least 5 times; no refused cell was ever accepted.)

The range laws with the fewest values: `AuctionStarted.firstLotIndex` 400,
`NextQuestionStarted.questionIndex` 613, `GameStarted.firstRoundIndex` 400. The law that was
broken on the first run, `RoundScored.reachedValue (1..)`, now sees 3 155 values and holds.

**A deep run** (`EM_HISTORIES=10000`, the fixed seed): green in all three.

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Decisions | 1 042 917 | 1 417 329 | 1 325 970 |
| Reach `ended` | 6 863 | 2 338 | 2 826 |
| Time | 3.2 s | 6.0 s | 9.0 s |

## 7. Time, seeds, test counts, CodeHealth, lint, probes

**Tests** (`dotnet test MerEllerMindre.slnx -m:1`):

| Project | Before | After | Duration before | Duration after |
| --- | ---: | ---: | ---: | ---: |
| Blindbudet.Domain.Tests | 81 | 84 | 865 ms | 701 ms |
| MerEllerMindre.Domain.Tests | 143 | 156 | 1 s | 596 ms |
| TankTillTusen.Domain.Tests | 106 | 114 | 3 s | 2 s |
| MerEllerMindre.Web.Tests | 132 | 132 | 4 s | 2 s |
| Emlang.Generators.Tests | 195 | 261 | 2 s | 2 s |
| **Total** | **657** | **747 passed, 0 failed, 0 skipped** | | |

The durations the runner prints are too coarse to show the cost (the machine was busier
before). The histories time themselves:

| The two history tests, alone, three runs | Fixed seed, 400 | Seed of the day, 100 | A decision |
| --- | --- | --- | --- |
| BlindBudet | 281, 285, 321 ms | 86, 92, 98 ms | 7 µs |
| Mer eller Mindre | 313, 328, 438 ms | 61, 65, 94 ms | 6 µs |
| Tänk Till Tusen | 730, 740, 764 ms | 183, 188, 198 ms | 14 µs |

About 0.4, 0.45 and 0.95 seconds a game, 1.8 seconds for the suite. Tänk Till Tusen took 2.2
seconds on the first run. Two changes brought it under the budget: the state is held to its
range laws once a decision and not once an event (its state holds up to 21 puzzles, each
re-read on every check), and the seam's largest puzzle has five tal, not six (solving six once
cost a second).

**Five seeds of the day** (`EM_TODAY=20261222` to `20261226`, the whole suite each time):
747 of 747 five times. No failure, no difference in outcome. `ended` was reached by 72, 67,
64, 62, 68 of 100 histories in BlindBudet; 24, 23, 27, 25, 22 in Mer eller Mindre; 31, 28, 21,
27, 22 in Tänk Till Tusen.

**Replay**: `EM_SEED=1 EM_HISTORY=17` prints history 17 of BlindBudet whole: 97 decisions, 80
of them refused, and the state it ended in.

**Lint**: `em lint` (0.9.2) on the three specs: `OK (no issues found)`, three times. `xm lint`
on the three xm documents: 0 errors, 3 warnings, 3 info each, as before.

**CodeHealth**: `CLAUDE_PROJECT_DIR=<copy> bash .claude/hooks/codehealth.sh --changed < /dev/null`:
exit 0. The gate's scope is the Domain and Web projects: it scored every changed file there, of mine the two
`Decider.Impl.cs` and `Puzzles.cs`. The generator is outside its scope and was not scored.

**Probes**: `fuzz.cs`, unchanged: "10000 histories of up to 40 commands: 49173 accepted,
350827 rejected, 10000 histories with nothing to report", as before. `predicted.cs`: 36 rows,
**0 throw** (2 before): X-MEM6 is "not reachable: OpenLobby rejected: QuestionPackEmpty",
X-MEM7 is "accepted, 3 event(s)".

## 8. Decisions the design did not settle

1. **The fixed seed is 1**, not a date, so that it is never the seed of the day. `EM_TODAY`
   sets the seed of the day (the five-seed runs needed it).
2. **C3 is an assertion** (every declared rejection is answered at least once). The proposal
   reported it. Measured first: the rarest rejection was answered 44 times. It is what catches
   four of the six mutations that only coverage sees.
3. **C4 is new**: a range law that never saw a value fails the run, by the standing DESIGN
   gives an invariant that was never exercised. It caught M20.
4. **A3 is stronger than the proposal's**: inside `during` a refusal must be one of the
   slice's own `x:` steps (the proposal: only "not a lifecycle rejection"). It is what
   `specs/CLAUDE.md` already says an `x:` list is. It caught M15.
5. **A8 is in** (the proposal's first cut left it for later): once a state can be printed
   from its types, comparing two printings is one line.
6. **The state is held to its laws once a decision, an event once an event** (section 7).
   The states between two events of one decision are seen by nobody.
7. **A decimal with a range takes rule 9's draw and rule 7's edges** (55% built on a decimal
   of the state, 20% inside the range, 25% an edge). See 9.1.
8. **Rule 3's stranger** for a prop that is no id is the type's own draw. **Rule 4's stale
   id** is the last value an accepted command carried under that prop name.
9. **A command "leaves" a position** only if one of its events cannot stay: an event that
   enters a list holding the current position does not count.
10. **A terminal position is one where no command is taken**, not one where nothing is in
    turn; a row of the policy that is empty gives way to the next.
11. **A hook per command prop that is not optional**, `ref T? value`, unset meaning "the
    rules". The draws live in the generated half of `HistorySeam`, because a `partial void`
    hook can be called only from inside its class.
12. **A history ends at its first failure.** A kind is the assertion, what happened, the
    command and the position. "Shortest" counts the decisions that are not refusals.
13. **An invariant declared before step 4 is one failing fact**, not an empty hook that
    passes.
14. **What the seams hold** (each says which of its edges the live catalog has), and that
    they hold a pack with no round although only one game throws on it.
15. **The empty deck is refused in Mer eller Mindre only**, where it was red. In the other
    two it is pinned and reported.
16. **Views are not checked.**

## 9. Where DESIGN.md, the proposal or the library turned out wrong or unworkable

1. **The proposal's rule order makes its rule 9 unreachable.** "The first rule that applies",
   and rule 7 (a number with a range) stands before rule 9 (a decimal). Every decimal a
   command carries has a range (`amount`, `guessedDifference`: `decimal (0..)`), so no bid
   would ever have been built on a worth, and the proposal's own sentence "rule 9's
   `decimal.MaxValue` is what finds MEM1 and MEM6" could not have come true.
2. **The proposal's depth** ("`ended` reached in more than 90% of histories, played to the end
   in more than 60%"): 68.5%, 26.5% and 25.75%. The document says who may send a command and
   not how often it makes sense to: a person's command is always in turn, so 82 to 84% of all
   decisions are refused, and "a rejected draw replaces the preference" costs four draws in
   five. I kept the policy as written and report the number.
3. **The proposal's budget** (8 microseconds a decision) leaves out that A7 on the state is
   linear in the state, on every check: 40 microseconds in Tänk Till Tusen as first built.
4. **A6 tests nothing about a body in these games** (DESIGN's table says "yes for a list and
   for none"): amendment 2 pins the phase of an event without `enters:`, and no event enters
   a list. A2 and A6 are both about the generator. M13 is the evidence.
5. **ADR 023 and the proposal's 4.2 contradict each other** on ids: the deciders "trust their
   context for distinct ids", and the history's id source repeats one in a hundred. Together
   they produced finding 5. Nobody had decided which holds.
6. **"A range on an event prop is a law" checks the context's data too**:
   `LobbyOpened.puzzles.numbers (1..)` is a law about what the seam deals, not about a body.
   Of Tänk Till Tusen's 32 range laws, 16 are about a puzzle or its sample solution.
7. **Ranges cannot say what the first two findings needed**: that a deck has a card (K4 said
   so), and that a name is not blank. The empty deck was found because the seam held one.
8. **The library** did everything asked of it; no workaround. Three notes: `EmSliceChain.Steps`
   leaves the initiator out, so "the events before the `auto:`" is read as "the events before
   the command" (the same in every slice here); an analyzer may not name `Environment`
   (RS1035), not even for a line end; and nothing in the type grammar constrains a string.

## 10. What I could not do, or did not

- **No shrinking** beyond "the shortest of the histories that failed that way".
- **Invariants and decision laws**: the two hooks are empty (step 4). **Records from
  `types:`**: step 2b.
- **The policy is not improved for depth.** A quarter of the histories of two games reach the
  end; the late cells are still accepted 103 times and more.
- **Rules 2, 5 and 13**, a byte, an optional and a record built by its members are pinned as
  text and run by no game (section 2).
- **Views, several instances of a model, the `Todo` gates**: not derived.
- **The replay line is POSIX syntax** (`EM_SEED=1 EM_HISTORY=17 dotnet test ...`); the docs
  give the PowerShell form.
- **Not checked**: CI (`ci.yml` was not run), anything in a browser, the generators'
  incremental caching in an editor with the second file.
- **`prototypes/lean/`** untouched except to run the two probes. `DESIGN.md`, `REPORT.md`,
  `proposals/`, the earlier results and `BOARD.md` untouched.
- **The copy is not merged back**: the lead does that. `local-nuget/` was not touched.

## 11. For the article

The test nobody wrote ran correctly the first time it ran, and everything it found had been
predicted an hour earlier by reading the bodies with one question in mind: what do the types
allow that no catalog holds? That is the part a reader would not expect: the generated test
found nothing in the code the 175 scenarios look at (of 22 planted mutations it caught 15, the
scenarios 18, and not one was its alone), and four defects in the places no example goes,
because its seam was allowed to deal a pack with no card, a card of `decimal.MaxValue`, a
puzzle whose tal multiply past 32 bits and an id source that repeats itself. Six of the
fifteen mutations it caught, it caught by noticing an absence: a gate that is removed throws
nothing and breaks no range, it just stops answering, and "every rejection the document names
was answered at least once" is the only assertion that sees that. And the first range law
broken by an event was broken by -196608, a reached value in a game whose every number is
between 1 and 999: the declaration `int (1..)` had been true of every scenario for months and
was false of the arithmetic.
