# K2: the deciders guard their own gates, "too late" has a name, the copy is a label

Builder's results for step 1c on the application side, 2026-12-20. Work copy:
`C:\code\GitHub\kvissig-work`. Nothing committed, nothing written to `C:\code\GitHub\kvissig.se`.

**Outcome.** The prediction registered before the build held: all 12 predicted inputs threw on
the code as it stood, and four inputs it did not mention threw as well. The three deciders now
refuse, by name, a command that names another round than the current one, "next" and "end" out
of turn, and a bid or a solution from someone who is not a player: 14 rejections, 33 scenarios,
spec first. A command that comes too late answers `AuctionAlreadyEnded` / `GameAlreadyEnded`
through the mapping form of `otherwise:`. An event without `enters:` cannot move the phase. The
three `Describe` switches are gone: the copy of all 57 rejections is a label in the xm
documents, and a missing label stops the start and fails a test. 549 tests pass (472 before),
the CodeHealth gate is green with every touched file at 10.0, and the random-history probe
reports nothing in 10,000 of 10,000 histories (7,577 before). Two throws remain, both in Mer
eller Mindre, both on reference data no pack of the catalog can hold; they are reported in
section 9, not fixed.

## 0. Read this before copying files back

The real repository moved while I worked. At 19:31 it went to Xmlang and Emlang 0.9.1:
`local-nuget/` holds the four 0.9.1 packages, `src/MerEllerMindre.Web/MerEllerMindre.Web.csproj`
references `Xmlang 0.9.1`, `.emlang.yaml` dropped the retired rule, and the global tools `xm`
and `em` on PATH became 0.9.1. My copy had been made before that.

I brought those three things into my copy from the real repository (they are identical to it
now, and are not in my list of changed files), and every number below is measured on that base.
That changed one decision, see section 6.

Do not copy back `docs/analysis/examples-to-laws/REPORT.md` (mine is older than the real one).
`results/A-xmlang-lifecycle.md` and `results/E2-types-invariants-language.md` exist only in the
real repository; I did not touch them.

## 1. The prediction, tested before anything was fixed (task 0)

`proposals/types-and-invariants.md`, section 4.8, predicted which commands still throw after
step 1, and that nothing else does. I added `prototypes/lean/edge-cases/predicted.cs`, a sibling
of `edge.cs` (36 cases over the three real deciders: `P-*` the predicted inputs, `X-*` inputs
the prediction says do not throw, and four it never mentions), and ran it on the code as it
stood. Output: `out/k2-before/predicted.txt`.

| Predicted failure (4.8) | Probe rows | Before the fix | After |
| --- | --- | --- | --- |
| BlindBudet: `PlaceBid` and `RevealLot` throw on a lot index outside the deck | P-BB1 to P-BB4 (index 99 and -1) | **occurred**, 4 of 4, `ArgumentOutOfRangeException` | `NotCurrentLot` |
| Mer eller Mindre: `RevealDirection` and `ScoreDifference` throw on a question index outside the deck | P-MEM1, P-MEM2 | **occurred**, 2 of 2 | `NotCurrentQuestion` |
| Mer eller Mindre: `SubmitDirection` and `SubmitDifference` throw after `AskNextQuestion` ran past the last question | P-MEM3, P-MEM4 | **occurred**, 2 of 2 | not reachable: `AskNextQuestion` answers `NoNextQuestion` |
| Tänk Till Tusen: `SubmitSolution` and `ScoreRound` throw on a round index outside the set | P-TTT1 to P-TTT4 | **occurred**, 4 of 4 | `NotCurrentRound` |
| "Nothing else from A1 to A8" | 24 X rows | **did not hold**: see below | |

What threw and was **not** predicted:

| Row | Input | Before | After |
| --- | --- | --- | --- |
| X-BB8 | BlindBudet `PlaceBid` on lot 0 of a pack with no lots | `ArgumentOutOfRangeException` | `NotCurrentLot` |
| X-TTT9 | Tänk Till Tusen `SubmitSolution` on round 0 of a set with no puzzles | `ArgumentOutOfRangeException` | `NotCurrentRound` |
| X-MEM6 | Mer eller Mindre `SubmitDirection` in a game opened on a pack with no questions | `ArgumentOutOfRangeException` | **still throws** |
| X-MEM7 | Mer eller Mindre `ScoreDifference` on a card whose values are `decimal.MaxValue` and -1 | `OverflowException` | **still throws** |

One cause for three of them: a deck with no rounds. The prediction read the bodies with the
packs of its own seam in mind, and none of those is empty.

Two more rows threw before the fix and are of the predicted kind, reached by a path the
prediction names only for Mer eller Mindre: after "next" ran past the last round, a command
that names the current index throws in BlindBudet and Tänk Till Tusen too (X-BB6, X-TTT6). I
count them as predicted. After the fix neither is reachable.

The 18 rows the prediction says do not throw did not throw. Twelve of them were accepted where
no rule of the game allows it, which is not a throw and so not a miss of the prediction, but is
what the gates are for: a bid on a lot that is not open yet (X-BB1), a stranger's bid and
solution (X-BB2, X-TTT2), a solution for a round that has not started (X-TTT1), "next" before
the round is finished (X-BB3, X-MEM2, X-TTT3) and after the last one (X-BB5, X-TTT5), "end"
before the first round is finished (X-BB4, X-MEM3, X-TTT4). Three rows show the name problem:
ending an ended game answered `AuctionNotStarted` / `GameNotStarted` (X-BB7, X-MEM5, X-TTT7).

Tally: 36 rows. 12 predicted to throw, 12 threw. 2 of the predicted kind by another path, both
threw. 18 predicted not to throw, none threw. 4 not mentioned, all 4 threw.

The second half of the prediction (seven invariants red once they are declared) could not be
tested: no invariant is declared yet. The two the fuzz probe checks by hand, "the current index
is inside the deck" and "whoever holds a bid is a player" (rows 10 and 13 of the corpus), were
broken in 722 and 493 of 10,000 histories before and hold in all 10,000 now.

## 2. Files changed (mine only, compared with `C:\code\GitHub\kvissig.se`)

| | File | Lines before | after | + | - |
| --- | --- | --- | --- | --- | --- |
| M | `specs/blindbudet.em.yaml` | 1082 | 1251 | 193 | 24 |
| M | `specs/mer-eller-mindre.em.yaml` | 1462 | 1652 | 212 | 22 |
| M | `specs/tank-till-tusen.em.yaml` | 1183 | 1373 | 211 | 21 |
| M | `specs/blindbudet.xm.yaml` | 261 | 281 | 20 | 0 |
| M | `specs/mer-eller-mindre.xm.yaml` | 299 | 324 | 25 | 0 |
| M | `specs/tank-till-tusen.xm.yaml` | 258 | 279 | 21 | 0 |
| M | `src/Blindbudet.Domain/Decider.Impl.cs` | 292 | 328 | 44 | 8 |
| M | `src/MerEllerMindre.Domain/Decider.Impl.cs` | 533 | 562 | 37 | 8 |
| M | `src/TankTillTusen.Domain/Decider.Impl.cs` | 281 | 319 | 48 | 10 |
| M | `src/Blindbudet.Domain/State.cs` | 97 | 107 | 12 | 2 |
| M | `src/MerEllerMindre.Domain/State.cs` | 131 | 138 | 9 | 2 |
| M | `src/TankTillTusen.Domain/State.cs` | 113 | 123 | 12 | 2 |
| M | `src/Emlang.Generators/CodeGen/SpecModel.cs` | 189 | 217 | 33 | 5 |
| M | `src/Emlang.Generators/CodeGen/Lifecycle.cs` | 159 | 227 | 93 | 25 |
| M | `src/Emlang.Generators/CodeGen/DeciderEmitter.cs` | 103 | 112 | 17 | 8 |
| M | `src/Emlang.Generators.Tests/LifecycleTests.cs` | 252 | 337 | 89 | 4 |
| M | `src/Emlang.Generators.Tests/LifecycleEmitterTests.cs` | 253 | 339 | 111 | 25 |
| M | `src/Emlang.Generators.Tests/LifecycleFactsTests.cs` | 105 | 115 | 10 | 0 |
| M | `src/Emlang.Generators.Tests/TestModelTests.cs` (census) | 84 | 84 | 3 | 3 |
| M | `src/MerEllerMindre.Web/AuctionEndpoints.cs` | 213 | 198 | 4 | 19 |
| M | `src/MerEllerMindre.Web/GameEndpoints.cs` | 305 | 284 | 2 | 23 |
| M | `src/MerEllerMindre.Web/TankEndpoints.cs` | 234 | 218 | 2 | 18 |
| A | `src/MerEllerMindre.Web/Xm/Rejections.cs` | 0 | 65 | 65 | 0 |
| M | `src/MerEllerMindre.Web/Xm/XmCatalog.cs` | 42 | 53 | 11 | 0 |
| A | `src/MerEllerMindre.Web.Tests/RejectionLabelTests.cs` | 0 | 242 | 242 | 0 |
| A | `prototypes/lean/edge-cases/predicted.cs` | 0 | 275 | 275 | 0 |
| M | `prototypes/lean/edge-cases/RESULTS.md` | 128 | 181 | 53 | 0 |
| A | `docs/adr/023-deciders-guard-their-own-gates.md` | 0 | 163 | 163 | 0 |
| M | `docs/adr/022-declared-lifecycle-generated-guards.md` (addendum) | 102 | 163 | 61 | 0 |
| M | `docs/adr/README.md` (index row) | 31 | 32 | 1 | 0 |
| M | `specs/CLAUDE.md` | 386 | 443 | 61 | 4 |
| M | `specs/bugs.md` (five entries) | 81 | 101 | 20 | 0 |
| M | `CLAUDE.md` | 175 | 183 | 12 | 4 |
| A | `docs/analysis/examples-to-laws/results/K2-gates-names-labels.md` | | | | |

`edge.cs` and `fuzz.cs` are untouched. `out/k2-before/` and `out/k2-after/` in the copy
(git-ignored) hold the test logs, the probe outputs, the matrices, the CodeHealth scores and the
emitted generated files.

## 3. Per game

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen | Sum |
| --- | --- | --- | --- | --- |
| Rejections, before to after | 11 to 17 | 17 to 22 | 12 to 18 | 40 to 57 |
| of which new for a gate | 5 | 4 | 5 | 14 |
| of which new for "too late" | 1 | 1 | 1 | 3 |
| Scenarios, before to after | 43 to 54 | 51 to 62 | 46 to 57 | 140 to 173 |
| of which decision tests | 28 to 39 | 33 to 44 | 31 to 42 | 92 to 125 |
| Scenarios changed because the declaration changed | 1 | 1 | 1 | 3 |
| Scenarios changed because a given state no longer passes a gate | 0 | 0 | 0 | 0 |
| `x:` steps, before to after | 8 to 14 | 14 to 19 | 9 to 15 | 31 to 48 |
| Commands whose `otherwise:` is a mapping | 6 of 7 | 8 of 9 | 6 of 7 | 20 of 23 |
| `Decider.Impl.cs` lines, before to after | 292 to 328 | 533 to 562 | 281 to 319 | 1106 to 1209 |
| `State.cs` lines | 97 to 107 | 131 to 138 | 113 to 123 | |
| `Decider.g.cs` lines (generated) | 120 to 120 | 148 to 148 | 120 to 120 | |
| events pinned to the phase before, of all events | 5 of 8 | 8 of 11 | 5 of 8 | 18 of 27 |
| `Errors.g.cs` lines (generated) | 20 to 26 | 26 to 31 | 21 to 27 | |
| Matrix cells: taken, refused | 7, 21 | 9, 27 | 7, 21 | 23, 69 |
| refused cells whose answer changed (all in `ended`) | 6 | 8 | 6 | 20 |
| refused cells with a scenario, before to after | 7 to 8 | 7 to 8 | 7 to 8 | 21 to 24 |

### Gates added, and the order they answer in

Bold is new. Everything else was there, in the order shown unless noted.

| Command | Answers, first to last |
| --- | --- |
| BlindBudet `PlaceBid` | **`PlayerNotInAuction`**, `BidNegative`, `LotAlreadyResolved`, **`NotCurrentLot`**, `AlreadyBid` |
| BlindBudet `RevealLot` | `LotAlreadyResolved`, **`NotCurrentLot`**, `NotAllBidsIn` (was: `NotAllBidsIn`, `LotAlreadyResolved`) |
| BlindBudet `AskNextLot` | **`LotNotResolved`**, **`NoNextLot`** (had no guard) |
| BlindBudet `EndAuction` | **`LotsRemain`** (had no guard) |
| Mer eller Mindre `SubmitDirection`, `SubmitDifference` | unchanged: they carry no index and already answered `PlayerNotInGame` first |
| Mer eller Mindre `RevealDirection` | `DirectionAlreadyRevealed`, **`NotCurrentQuestion`**, `NotAllDirectionsIn` (was: `NotAllDirectionsIn`, `DirectionAlreadyRevealed`) |
| Mer eller Mindre `ScoreDifference` | `QuestionAlreadyScored`, **`NotCurrentQuestion`**, `NotAllDifferencesIn` (was: `NotAllDifferencesIn`, `QuestionAlreadyScored`) |
| Mer eller Mindre `AskNextQuestion` | **`QuestionNotScored`**, **`NoNextQuestion`** (had no guard) |
| Mer eller Mindre `EndGame` | **`QuestionsRemain`** (had no guard) |
| Tänk Till Tusen `SubmitSolution` | **`PlayerNotInGame`**, `RoundAlreadyScored`, **`NotCurrentRound`**, `AlreadySubmitted`, `DeadlinePassed`, `InvalidSolution` |
| Tänk Till Tusen `ScoreRound` | `RoundAlreadyScored`, **`NotCurrentRound`**, `NotReadyToScore` |
| Tänk Till Tusen `AskNextPuzzle` | **`RoundNotScored`**, **`NoNextPuzzle`** (had no guard) |
| Tänk Till Tusen `EndGame` | **`RoundsRemain`** (had no guard) |

The order I chose: who sends it, then which round it names, then what the body already
checked, in the order it had. For the round: a round of the deck that is already finished
answers its existing rejection first, wherever the game has moved since, so a late bid on an
earlier lot learns that the lot is closed and not that it named the wrong one; every other
round than the current one answers `NotCurrent...`, and that covers every index outside the
deck. In three bodies this moved "already finished" ahead of "not everyone has answered"; no
scenario depended on the old order. Four scenarios pin "finished answers before not-current":
one in BlindBudet (`PlaceBid`), two in Mer eller Mindre (`RevealDirection`,
`ScoreDifference`), one in Tänk Till Tusen (`SubmitSolution`). `RevealLot` and `ScoreRound`
share the gate function of those bodies and have no scenario of their own for the order.

### Every rejection added, and why

| Rejection | Games | Reason |
| --- | --- | --- |
| `PlayerNotInAuction` / `PlayerNotInGame` | BlindBudet / Tänk Till Tusen | The sender is not a player. Sister of Mer eller Mindre's existing `PlayerNotInGame`. In BlindBudet a stranger's bid could be the highest valid bid: no winner, yet a price paid |
| `NotCurrentLot` / `NotCurrentQuestion` / `NotCurrentRound` | all three | The command names another round than the one being played. One name covers a later round of the deck and an index outside it: while a game runs the current index is inside the deck, so "outside" is a case of "not the current one" |
| `LotNotResolved` / `QuestionNotScored` / `RoundNotScored` | all three | "Next" before the current round is finished |
| `NoNextLot` / `NoNextQuestion` / `NoNextPuzzle` | all three | "Next" when the current round is the last. A fact of its own: it tells the caller to end instead |
| `LotsRemain` / `QuestionsRemain` / `RoundsRemain` | all three | "End" while a round is left to play. One name for "rounds remain" and "the current one is not finished": for the person who asked it is one fact |
| `AuctionAlreadyEnded` / `GameAlreadyEnded` | all three | Lifecycle: a command that is not taken because the game is over |

14 for the gates, 3 for the lifecycle. I considered and dropped a separate rejection for "index
outside the deck" and a second one for "end".

### Scenarios

Added, 11 per game:

- **BlindBudet**: cannot bid as a non-member; cannot bid on a lot that is not the current one;
  cannot bid on a lot outside the deck; a late bid on an earlier lot learns that it is resolved;
  cannot bid in an ended auction; cannot reveal a lot that is not the current one; cannot reveal
  a lot outside the deck; cannot ask the next lot before the current one is revealed; cannot ask
  the next lot after the last one; cannot end while lots remain; cannot end before the last lot
  is revealed.
- **Mer eller Mindre**: cannot submit direction in an ended game; cannot reveal the direction of
  a question that is not the current one; cannot reveal the direction of a question outside the
  deck; revealing an earlier question again learns that it is revealed; cannot score a question
  that is not the current one; cannot score a question outside the deck; scoring an earlier
  question again learns that it is scored; cannot ask the next question before the current one is
  scored; cannot ask the next question after the last one; cannot end while questions remain;
  cannot end before the last question is scored.
- **Tänk Till Tusen**: cannot submit as a non-member; cannot submit to a round that is not the
  current one; cannot submit to a round outside the set; a late solution for an earlier round
  learns that it is scored; cannot submit in an ended game; cannot score a round that is not the
  current one; cannot score a round outside the set; cannot ask the next puzzle before the
  current round is scored; cannot ask the next puzzle after the last round; cannot end while
  rounds remain; cannot end before the last round is scored.

Changed, one per game, because they contradicted the new declaration: "cannot start an ended
auction" (BlindBudet) and "cannot start an ended game" (Mer eller Mindre, Tänk Till Tusen)
expected `...AlreadyStarted` and now expect `...AlreadyEnded`.

Changed because a given state no longer passes a new gate: **none**. I expected some. Every
existing scenario of an index-carrying command already gave a current index that matched the
index of its command, and every "next" and "end" scenario already gave rounds in the state the
gate asks for.

### The application services, and ruling 7

`AuctionApplicationService`, `GameApplicationService` and `TankApplicationService` are
untouched. Each asks the body's questions before it sends a gear command, and none disagrees
with a guard: the reveal and score gears send the current index, and only when the round is
unfinished and complete; the progression gear returns early unless the current round is
finished, then sends "next" if a round follows and "end" otherwise, which is exactly when the
two gates of "next" and the one gate of "end" pass. One thing to know: when the progression
gear has nothing to do it returns `Ok` with an empty event list. That is the shell's own return
value for "no command sent", not a decision; no decider produces it.

Ruling 7 holds for all 23 bodies: an accepted decision emits at least one event. The three
reveal and score bodies emit one event plus one per player; every other body emits exactly one.
No body answers `Ok` with an empty list.

Ruling 11: no guard for a command that names another game. `specs/CLAUDE.md` says in one
sentence that it is the shell's to refuse.

## 4. The generator (task 1)

| | Before | After |
| --- | --- | --- |
| `src/Emlang.Generators` source lines | 1111 | 1216 |
| `src/Emlang.Generators.Tests` source lines | 1326 | 1507 |
| Generator test cases | 123 | 148 |

- **(a) `otherwise:` as a mapping.** `SpecLifecycle.Otherwise` is a list of `SpecRefusal`
  (rejection, and the position it is written for; null for the one-name form). `Lifecycle`
  resolves it per command: one name answers every refused phase; a mapping must have exactly
  the refused phases as keys. Each of these is a `#error` naming the spec line: a refused phase
  with no key, a key for a position the command is taken in, a key that is no phase (`absent`
  included: the model's `absent:` answers there), a value that is not one name, an empty
  mapping. The guards, the rejection union (a name that appears only inside a mapping joins it)
  and the refused-cell facts follow from the same model; nothing else changed in the emitters.
- **(b) The pinned phase.** In the generated `Evolve`, an event with no `enters:` is given the
  phase the state had before: `PlayerJoined e => EvolvePlayerJoined(state, e) with { Phase =
  state.Phase },`. An event with one `enters:` value gets that phase, as before. Only an event
  that enters a list is left to its body; `LifecycleModel.EntersOneOf` now carries those events
  with their phases, for the assertion step 3 is to generate. None of the three games has one.
- 25 test cases added: the mapping in flow and block style, the row of a mapped command, the
  name that exists only in a mapping, seven ways a mapping fails to add up, the guard text of a
  mapped command, two `#error` texts, the pin, the list left alone, the count of pinned events
  per game, "a command refused in `ended` says the game has ended" per game, and the fact of a
  mapped cell. Existing tests updated, none weakened: the three pinned matrices of the games
  and the count of lifecycle rejections in the rule 6 test (4 to 5), because the declaration
  changed; one row of the fixture's matrix and the assertion on a scalar `otherwise:`, because
  the fixture and the type changed; the test "an event with a list or no enters is left to its
  body", which amendment 2 makes false and which is now two tests; and the census of the Tank
  fixture (46 to 57 tests).

## 5. The matrix of BlindBudet after the mapping

From `em matrix` 0.9.1 (the linter now on PATH); the generator's own matrix is pinned row by row
in `LifecycleEmitterTests` and agrees.

```
Game
  command      | absent              | lobby                 | started                   | ended
  -------------+---------------------+-----------------------+---------------------------+------------------------
  OpenAuction  | taken (1)           | AuctionAlreadyExists  | AuctionAlreadyExists      | AuctionAlreadyExists
  JoinAuction  | AuctionNotFound (1) | taken (1)             | AuctionAlreadyStarted (1) | AuctionAlreadyEnded
  StartAuction | AuctionNotFound (1) | taken (1)             | AuctionAlreadyStarted (1) | AuctionAlreadyEnded (1)
  PlaceBid     | AuctionNotFound (1) | AuctionNotStarted (1) | taken (1)                 | AuctionAlreadyEnded (1)
  RevealLot    | AuctionNotFound     | AuctionNotStarted     | taken (6)                 | AuctionAlreadyEnded
  AskNextLot   | AuctionNotFound     | AuctionNotStarted     | taken (1)                 | AuctionAlreadyEnded
  EndAuction   | AuctionNotFound     | AuctionNotStarted     | taken (2)                 | AuctionAlreadyEnded
  7 commands x 4 positions = 28 cells: 7 taken, 21 refused, 0 not declared; 15 have a scenario, 13 have none
```

Before, the last column read `AuctionAlreadyStarted` twice and `AuctionNotStarted` four times.
Mer eller Mindre: `9 commands x 4 positions = 36 cells: 9 taken, 27 refused, 0 not declared; 17
have a scenario, 19 have none`. Tänk Till Tusen: `7 commands x 4 positions = 28 cells: 7 taken,
21 refused, 0 not declared; 15 have a scenario, 13 have none`.

The declaration, the same shape in every game: the creating command keeps one name
(`otherwise: AuctionAlreadyExists`, true in every phase); join and start are
`{ started: ...AlreadyStarted, ended: ...AlreadyEnded }`; every play and gear command is
`{ lobby: ...NotStarted, ended: ...AlreadyEnded }`.

## 6. The copy of a rejection is a label (task 4)

**What moved.** The three `Describe` switches are gone: 14, 20 and 15 lines, 49 in all (the
three endpoint files went from 752 to 700 lines). In their place, 57 labels in `labels: sv:` of
the three xm documents (17, 22 and 18, each block under a three-line comment), keyed by the
rejection's exact name, string form only, and one lookup, `Rejections.Copy(xm, rejection)` in
the new `src/MerEllerMindre.Web/Xm/Rejections.cs` (65 lines): the label keyed by the name of
the rejection's type. The six call sites pass the value of the decider's error union.

**How exhaustiveness is held**, now that the compiler no longer holds it:

- **At start-up.** `XmCatalog.Load`, beside the lint it already ran, takes the rejections the
  Event Model declares (the `x:` steps and every name in `absent:` and `otherwise:`, mapping
  form included) and throws if one has no `sv` label. It reads them off the model the Emlang
  library parsed, so the web project is not another reader of the YAML.
- **`RejectionLabelTests`, 19 cases.** Per game: every declared rejection has a label, and the
  count is pinned (17, 22, 18); the declared names are exactly the cases of the decider's
  generated error union, which ties the library's reading to the generator's; every case of
  the union resolves through the real lookup; the copy follows the rules for Swedish site copy.
  The catalog throws when a label is removed (three cases: a gate, a rejection named in
  `otherwise:`, the model's `absent:`). A refused join over HTTP answers 400 with the label, in
  all three games. One case reads an inline document with every form a rejection is declared
  in.
- **The xm linter**, as before: a label that resolves to no element is `xm-orphan-label`.

**What the linter said.** Two versions, because the tool changed under the run.

- **xm 0.6.1**, the version the brief names. It accepts a rejection as a label key when the
  rejection is an `x:` step, and refuses one that the Event Model declares only by naming it in
  `absent:` or `otherwise:`. On my three final documents it reports five errors each, exactly
  the five lifecycle rejections of the game:

  ```
  error   xm-orphan-label: label 'AuctionNotFound' (sv) resolves to no element
  error   xm-orphan-label: label 'AuctionAlreadyExists' (sv) resolves to no element
  error   xm-orphan-label: label 'AuctionAlreadyStarted' (sv) resolves to no element
  error   xm-orphan-label: label 'AuctionNotStarted' (sv) resolves to no element
  error   xm-orphan-label: label 'AuctionAlreadyEnded' (sv) resolves to no element
  5 error(s), 4 warning(s), 3 info
  ```

  (Measured with 0.6.1 installed into a scratch directory from the package the repository
  shipped, after the tool on PATH had changed.) The path that weakened nothing was to list the
  five as `x:` steps as well, which the dialect allows. I built that first, and with it 0.6.1
  said `0 error(s)` on all three.
- **xm 0.9.1**, what is on PATH now and what the real repository references. It labels a
  rejection however the Event Model declares it: `0 error(s), 4 warning(s), 3 info` on each of
  the three documents, the same four warnings and three infos as before my change, with no
  rejection listed twice. So I removed the 15 listed steps again. The `x:` steps of a slice
  are, as step 1 left them, exactly the rejections its body returns.

**What the xm specification would have to say.** `xmlang-spec.md`, "Labels", still reads
"rejection (an `x:` element)". What 0.9.1 does, and what the sentence should say: the exact
name of a rejection an Event Model declares, by an `x:` step or by naming it in `absent:` or
`otherwise:`. The text is behind the tool.

**Swedish texts changed.** Three, all BlindBudet, for the rule that a lot is a "budrunda":

| Rejection | Before | After |
| --- | --- | --- |
| `AlreadyBid` | Du har redan lagt ett bud på den här lotten. | Du har redan lagt ett bud i den här budrundan. |
| `LotAlreadyResolved` | Lotten är redan avslöjad. | Budrundan är redan avslöjad. |
| `AuctionPackNotFound` | Lottpaketet hittades inte. | Leken hittades inte. |

The third text was also a literal in the 404 of `GET /blindbudet/new/{packId}`; that endpoint
now reads the label. "Leken" because the catalog's heading already says "Välj lek". The other
37 existing texts moved word for word.

New texts, 17:

| Rejection | Text |
| --- | --- |
| `AuctionAlreadyEnded` | Auktionen är redan slut. |
| `PlayerNotInAuction` | Du är inte med i auktionen. |
| `NotCurrentLot` | Det är inte den budrundan som pågår. |
| `LotNotResolved` | Budrundan är inte avslöjad än. |
| `NoNextLot` | Det finns inga fler budrundor. |
| `LotsRemain` | Det finns budrundor kvar. |
| `GameAlreadyEnded` (Mer eller Mindre) | Omgången är redan slut. |
| `NotCurrentQuestion` | Det är inte den frågan som pågår. |
| `QuestionNotScored` | Frågan är inte rättad än. |
| `NoNextQuestion` | Det finns inga fler frågor. |
| `QuestionsRemain` | Det finns frågor kvar. |
| `GameAlreadyEnded` (Tänk Till Tusen) | Spelet är redan slut. |
| `PlayerNotInGame` (Tänk Till Tusen) | Du är inte med i spelet. |
| `NotCurrentRound` | Det är inte det pusslet som pågår. |
| `RoundNotScored` | Pusslet är inte avslöjat än. |
| `NoNextPuzzle` | Det finns inga fler pussel. |
| `RoundsRemain` | Det finns pussel kvar. |

A test holds every rejection label to the copy rules: no em dash, never the forbidden price
word, and no "lott" in BlindBudet.

## 7. Tests, CodeHealth, linters, probes

`dotnet test MerEllerMindre.slnx -m:1`, whole solution, 0 failed, 0 skipped:

| Project | Before | After |
| --- | --- | --- |
| `Blindbudet.Domain.Tests` | 70 | 81 |
| `MerEllerMindre.Domain.Tests` | 132 | 143 |
| `TankTillTusen.Domain.Tests` | 95 | 106 |
| `Emlang.Generators.Tests` | 123 | 148 |
| `MerEllerMindre.Web.Tests` | 52 | 71 |
| Sum | 472 | 549 |

CodeHealth, `bash .claude/hooks/codehealth.sh --changed < /dev/null` with `CLAUDE_PROJECT_DIR`
set to the copy: exit 0.

| File | Before | After |
| --- | --- | --- |
| `src/MerEllerMindre.Web/AuctionEndpoints.cs` | 10.0 | 10.0 |
| `src/MerEllerMindre.Web/GameEndpoints.cs` | 9.47 | 10.0 |
| `src/MerEllerMindre.Web/TankEndpoints.cs` | 10.0 | 10.0 |
| `src/Blindbudet.Domain/Decider.Impl.cs` | 10.0 | 10.0 |
| `src/MerEllerMindre.Domain/Decider.Impl.cs` | 10.0 | 10.0 |
| `src/TankTillTusen.Domain/Decider.Impl.cs` | 10.0 | 10.0 |
| `src/MerEllerMindre.Web/Xm/XmCatalog.cs` | 10.0 | 10.0 |
| `src/MerEllerMindre.Web/Xm/Rejections.cs` (new) | | 10.0 |
| the three `State.cs` | | 10.0 |

The new em linter. I ran the built binary in the xmlang checkout
(`src/emlang/Emlang.Cli/bin/Debug/net10.0/Emlang.Cli.dll`, read-only, built at 19:16 and again
at 19:23) while I worked, and the `em` 0.9.1 that reached PATH later on the final documents.
Both read the mapping form, and both say, on all three specs:

```
specs/blindbudet.em.yaml: OK (no issues found)
specs/mer-eller-mindre.em.yaml: OK (no issues found)
specs/tank-till-tusen.em.yaml: OK (no issues found)
```

`em matrix` prints the 92 cells of section 5. One thing it told me that I would not have
guessed: listing a lifecycle rejection as an `x:` step in the Decision Model slice, where no
command precedes it, is `orphan-rejection` (a warning). That is why the listing I built for
xm 0.6.1 sat on command slices.

### `predicted.cs` (36 cases, the three games)

| | Before | After |
| --- | --- | --- |
| Rows that throw | 18 | 2 |
| of them predicted (12) or of the predicted kind (2) | 14 | 0 |
| of them not predicted | 4 | 2 (X-MEM6, X-MEM7) |
| Rows refused by a rejection | 6 | 30 |
| Rows accepted | 12 | 0 |
| Rows whose setup the decider now refuses | 0 | 4 |

### `edge.cs`, unchanged

| Case | Before | After |
| --- | --- | --- |
| BB2 PlaceBid 90 by someone who never joined | accepted | rejected: `PlayerNotInAuction` |
| BB3 RevealLot after it (players bid 50 and 60) | winners=0 pricePaid=90 profits=[0,0] | winners=1 pricePaid=60 profits=[0,40] |
| BB4 RevealLot with lot index 99 | THROWS `ArgumentOutOfRangeException` | rejected: `NotCurrentLot` |
| BB6 AskNextLot after the last lot | accepted; currentLotIndex=2 with 2 lots | rejected: `NoNextLot` |
| BB7 StartAuction on an ended auction | rejected: `AuctionAlreadyStarted` | rejected: `AuctionAlreadyEnded` |
| BB1, BB5, BB8, BB9, MEM1 to MEM6 | | unchanged |

### `fuzz.cs`, unchanged (10,000 seeded histories of up to 40 commands, BlindBudet)

| Finding | Before | After |
| --- | --- | --- |
| current lot index outside the deck after AskNextLot | 722 | 0 |
| a bid held for someone who is not a player | 493 | 0 |
| Decide throws on PlaceBid in Started (lot index from the command) | 572 | 0 |
| Decide throws on RevealLot in Started (lot index from the command) | 636 | 0 |
| Kinds of finding | 4 | 0 |
| Accepted / rejected decisions | 51,333 / 307,836 | 49,173 / 350,827 |
| Histories with nothing to report | 7,577 | **10,000** |

Output after, verbatim:

```
10000 histories of up to 40 commands: 49173 accepted, 350827 rejected, 10000 histories with nothing to report
```

Neither its invariants nor what it sends needed a change: no command gained a prop. It still
sends a stranger's bid one time in ten and a lot index from outside the deck one time in five.
With every history now running its full 40 commands, 400,000 decisions were made where 359,169
were before, and 12% of them are accepted. A uniform random command is refused seven times in
eight: that is the "shallow histories" risk of the proposal seen from the other side, and the
policy of step 3 (80% in turn) is what answers it.

## 8. Decisions DESIGN.md did not settle, and where it turned out wrong

Decisions:

1. **The order of the gates** (section 3), and that it moved "already finished" ahead of "not
   everyone has answered" in `RevealLot`, `RevealDirection` and `ScoreDifference`.
2. **The gate is "names the current round"**, with one rejection that also covers an index
   outside the deck.
3. **One rejection for "end", two for "next".**
4. **"End" is gated on the two facts the progression read model shows** (the current round is
   finished, none follows), not on "every round of the deck is finished". The two agree on
   every state a history can reach; the first is what the shell and the `Todo` view already say.
5. **Join and start answer "already ended" in `ended` too**, not only the play and gear
   commands. The creating command keeps one name: it is refused because the game exists, in
   every phase.
6. **One example scenario per game for the new lifecycle name**, on the command a person can
   really send too late (bid, direction, solution). Not required: the generated facts cover all
   69 refused cells.
7. **In the generator, `absent` as a key of the mapping is an error**, with a message that says
   who answers there. A refused phase the mapping leaves out leaves that cell of the row without
   a rejection and stops the build with a `#error`.
8. **The pin is emitted only for a model with phases**; `EntersOneOf` was added to the model so
   that step 3 has the lists.
9. **The lookup is keyed by the CLR type name of the union's value.** It relies on the
   generator naming the record after the rejection, which it does, and which a test now pins
   (the declared names are exactly the union's cases).
10. **The start-up check reads the Emlang library's model.** I first wrote a small YAML reader
    in the web project, because 0.6.1's parser did not know the lifecycle keys. That would have
    been a third reader of the Event Model grammar, beside the linter and the generator. With
    0.9.1 the library reports `Elements` and `Lifecycles`, so the reader went, and the web
    project no longer touches YamlDotNet.
11. **I brought my copy up to the real repository's 0.9.1 base** in the middle of the run
    (section 0) and removed the 15 listed steps. The alternative was to deliver documents that
    carry a workaround for a version the repository no longer uses.
12. **`predicted.cs` is a sibling probe**, so `edge.cs` stays byte for byte what it was and its
    before and after can be compared line by line.
13. **A deck with no rounds, and card values that cannot be subtracted, are not fixed** (section
    9).

Where the design, or what it rests on, turned out wrong or weaker than it reads:

1. **"A command that names an index outside the deck" (step 1c) is narrower than the hole.** An
   index inside the deck that is not the current one was accepted: a bid on a lot not yet open
   stayed in the state until its lot came up, and in Tänk Till Tusen a solution was accepted for
   a round that had not started and so had no deadline. The brief had it right ("names the
   CURRENT one"); DESIGN's sentence should say that too.
2. **"Nothing else from A1 to A8" (the proposal's prediction) was wrong for inputs outside its
   own seam**: a deck with no rounds throws in every game, and a card with extreme values
   throws in Mer eller Mindre. Both come through the context, not through a command. A
   prediction about "the first run" silently assumed the packs of the seam.
3. **The step 1 record said "a new rejection reaches the web shell as a compile error" and
   counted it as a strength.** Task 4 gives that up on purpose. What replaces it catches the
   same set later: at the first test run and at start-up, not at the build.
4. **The xm specification's sentence about rejection labels is behind the linter** (section 6).
5. **A tool version named in a brief is a fact with a time stamp.** "xm 0.6.1 on PATH" was true
   when the brief was written and false an hour later.

## 9. What I could not do

- **Two throws remain in Mer eller Mindre.** `SubmitDirection` and `SubmitDifference` index the
  deck with the current index, which is outside it when the deck is empty (X-MEM6); and
  `ScoreDifference` subtracts the two card values, which overflows for `decimal.MaxValue` and -1
  (X-MEM7). No pack of the catalog can produce either: the pack parsers refuse a pack with no
  rows, and the cards hold real-world magnitudes. BlindBudet and Tänk Till Tusen stopped throwing
  on an empty deck as a side effect of the gate, but such a game is then stuck: every command is
  refused and it can never end. The honest fix is a refusal at open, which is one more rejection
  per game for a state the catalog rules out, and the owner asked for a small vocabulary. I
  would settle it in step 2a with a range on the type (a deck of at least one round, a card value
  above zero), which the generated test then holds every event to. Until then the deciders
  trust their context here, as they trust it for a clock and for distinct ids.
- **The invariant half of the prediction** (seven invariants red in fifteen places) is not
  tested: no invariant is declared before step 4.
- **Nothing was run in a browser.** The web project builds, its 71 tests pass, and three of the
  new ones post a refused join over HTTP in each game and read the label back.
- **The other texts for "not found"** ("Auktionen hittades inte.", "Spelet hittades inte.",
  "Frågepaketet hittades inte.") are still literals in the 404 answers of the endpoints. They
  repeat three labels. They were never in a switch, so I left them.
- **The generator still reads the YAML itself** (step 1b is not done). The mapping form is
  therefore implemented twice, in the Emlang library and in `Lifecycle.cs`. They agree on the
  three specs and on the errors I tried; `RejectionLabelTests` would catch them disagreeing
  about which rejections exist.
- **I did not build in the xmlang repository**, as instructed. I used its already built binary
  and, later, the released tools.
- **The Lean model of BlindBudet** (`prototypes/lean/s2-em-dsl/`) is now further behind the C#:
  it lacks the four gates as well as the two guards of the morning. Off limits, not touched.

## 10. For the article

The prediction was right about all twelve throws it named and wrong about the sentence that
looked safest, "nothing else": a deck with no rounds threw in every game, because whoever reads
a body for what can go wrong reads it with a plausible deck in mind. I expected the new gates to
break existing scenarios and none did: all 140 had always given a state in which their command
was the right one for the current round, so the examples had been well-behaved in exactly the
way a caller is not. The fuzz probe went from 7,577 clean histories to 10,000 without a
character of it being changed, and it still sends a stranger's bid one time in ten. What a
reader would not expect is that deleting three exhaustive switches made the code health go up
and left exhaustiveness intact, only later: a missing text used to stop the compiler and now
stops the start. And the linter I was told to work around was replaced while I was working
around it, so the workaround was built, measured and removed in the same hour.
