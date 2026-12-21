# S1 results: Lean as a judge of em documents

2026-12-19. Spike S1 of `../PROTOCOL.md`. Definitions were fixed in `DEFINITION.md` before
`em-check` existed (`out/definition.stamp`: 16:00:04 UTC, sha256 `2e54f9de...`, unchanged
since; the first build and the first run on the documents came after).

## Verdicts

| # | Prediction | Verdict | The number |
| --- | --- | --- | --- |
| P1 | Three rules rewritten in Lean agree with `em lint` on every document | **Held on the four documents the protocol names, failed on the fifth my brief adds** | 12 of 12 cells agree on the protocol's four (all are 0 = 0). On `time-off` the Lean rules report 8 findings where `em lint` reports 6: two new findings from old rules |
| P2 | The producible property fails for at least one fold test in at least one document | **Failed** | Weak: 0 of 31 fold tests fail. Strong: 28 of 31 fail, and all 28 are the same abbreviation, none a defect |
| P3 | The check is proved sound with no `sorry`, in under 250 lines | **Held** | Definition, check and soundness: 77 lines. With completeness: 168 lines. No `sorry`, no `axiom`, no `native_decide` |

P2 is the one that matters for the kill criterion. Read plainly: the property the prediction
describes (weak) found nothing in any document. The strong variant fails almost everywhere,
but for a reason that is a property of the definition and not of the documents.

## What was built

All in `prototypes/lean/s1-em-check/`. Nothing outside it was changed, nothing committed.

| File | Lines | What it is |
| --- | --- | --- |
| `EmCheck/Model.lean` | 134 | An em document: slices, steps, tests. `given`, `when` and `then` are typed, so a command in a `given` is not a value |
| `EmCheck/Load.lean` | 88 | JSON to the model, with core `Lean.Json`. Refuses a kind its section does not allow |
| `EmCheck/Rules.lean` | 89 | The three rules, from the dialect text |
| `EmCheck/Producible.lean` | 168 | The property, the check, soundness, completeness. Generic: knows no em |
| `EmCheck/Abstract.lean` | 157 | Steps and folds of a document, weak and strong, `unproducible_nil` |
| `EmCheck/Ring.lean` | 74 | Two counterexample documents and the proofs that they fail |
| `EmCheck/Report.lean` | 86 | Document to steps and folds, and the text printed per fold test |
| `Main.lean` | 46 | The executable `em-check` |
| `Axioms.lean`, `EmCheck.lean` | 19, 7 | `#print axioms`, the library root |
| **Lean total** | **868** | |
| `tools/yaml2json.py` | 142 | YAML to JSON with PyYAML, keeping line and column of every element |
| `tools/compare.py` | 96 | Runs `em lint` and `em-check` on each document, compares by position |
| `tools/failures.py`, `tools/mutate.py` | 44, 74 | The failure table; a post hoc sensitivity measurement |
| `ring/ring.em.yaml`, `ring/backwards.em.yaml` | 46, 71 | The counterexample documents |
| `fixtures/fold-shape.em.yaml`, `fixtures/query.em.yaml` | 75, 125 | Every branch of the three rules, since the five documents exercise few |
| `DEFINITION.md` | 131 | The definitions, fixed beforehand |

## Build

```
cd prototypes/lean/s1-em-check
export PATH="$HOME/.elan/bin:$PATH"
LEAN_NUM_THREADS=2 lake build
```

Cold (after `rm -rf .lake`): 30 jobs, **1 min 14 s** wall clock, no error and no warning,
on the first attempt. Measured once, with `LEAN_NUM_THREADS=2`, on a machine short of memory
with six other agents building, so it is an upper bound. `lean-toolchain` is
`leanprover/lean4:v4.36.0`, no dependency, `lakefile.toml` has the four required options.

To reproduce the numbers: `python tools/compare.py`, then `python tools/failures.py` and
`python tools/mutate.py`. Output lands in `out/`.

`lake exe em-check` worked here; the non-ASCII profile path did not bite. `compare.py` calls
`.lake/build/bin/em-check.exe` directly anyway.

## P1: the three rules against `em lint` 0.5.0

A finding is (line, column, rule). "Dialect text" is the rule as `emlang-dialect.md` and RFC
emlang-0002 state it. "Gated" adds the one condition the reference linter has and the text
does not. The kvissig specs were linted from the kvissig root (its `.emlang.yaml` ignores two
warning rules, neither of the three); the other two have no config.

| Document | Rule | `em lint` | Lean, dialect text | Lean, gated | Text agrees | Gated agrees | Difference |
| --- | --- | --- | --- | --- | --- | --- | --- |
| mer-eller-mindre | em-then-outside-query | 0 | 0 | 0 | yes | yes | |
| mer-eller-mindre | em-state-without-fold | 0 | 0 | 0 | yes | yes | |
| mer-eller-mindre | em-fold-shape | 0 | 0 | 0 | yes | yes | |
| blindbudet | em-then-outside-query | 0 | 0 | 0 | yes | yes | |
| blindbudet | em-state-without-fold | 0 | 0 | 0 | yes | yes | |
| blindbudet | em-fold-shape | 0 | 0 | 0 | yes | yes | |
| tank-till-tusen | em-then-outside-query | 0 | 0 | 0 | yes | yes | |
| tank-till-tusen | em-state-without-fold | 0 | 0 | 0 | yes | yes | |
| tank-till-tusen | em-fold-shape | 0 | 0 | 0 | yes | yes | |
| lob-ap | em-then-outside-query | 0 | 0 | 0 | yes | yes | |
| lob-ap | em-state-without-fold | 0 | 0 | 0 | yes | yes | |
| lob-ap | em-fold-shape | 0 | 0 | 0 | yes | yes | |
| time-off | em-then-outside-query | 3 | 4 | 3 | **NO** | yes | +73:13 |
| time-off | em-state-without-fold | 3 | 4 | 3 | **NO** | yes | +66:13 |
| time-off | em-fold-shape | 0 | 0 | 0 | yes | yes | |

My own documents, as a check on the rewrite (not part of P1):

| Document | Rule | `em lint` | Lean, dialect text | Lean, gated | Difference |
| --- | --- | --- | --- | --- | --- |
| fixtures/fold-shape | em-fold-shape | 8 | 8 | 8 | none: all eight findings at the same position with the same message |
| fixtures/query | em-then-outside-query | 5 | 6 | 5 | +77:13 |
| fixtures/query | em-state-without-fold | 1 | 3 | 1 | +71:13, +82:13 |
| ring, backwards | all three | 0 | 0 | 0 | none |

Gated agrees in all 27 cells, so the gate is the whole of the difference.

### The disagreement, and who is right

`time-off.em.yaml`, test "manager can assign themselves" (line 64): its `given` holds
`s: Request` with `status: pending` and, beside it, `e: Request / Created`. `em lint` reports
`em-given-not-one-state` at 70:13 and stops looking at that test. Lean also reports:

- 73:13 `em-then-outside-query`: `ReviewerAssigned` is emitted by a decision on `Request` and
  folded by no fold test of `Request`.
- 66:13 `em-state-without-fold`: `Request` is given with props and is the `then` of no fold test.

In `Linter.cs` this is `if (states.Count != 1 || events.Count > 0) return;` in `LintDecision`,
before both rules. The dialect text ("Decision models", 5) and RFC emlang-0002 (lines 283 and
285) state both rules for every decision test, with no such condition: "Every non-empty state
element in a decision test's `given` MUST be the `then` of at least one fold test".

**By the text, Lean is right** and the linter under-reports: an author who fixes line 70 by
deleting the stray event gets two new errors on the next run, on a test they just touched.
It is a defensible choice (do not pile findings on a test that is already ill-shaped), but it
is a choice the text does not record. Either the text gains "for a decision test that gives
exactly one state and no event", or the linter drops the early return. The same early return
also hides the two rules for a test that gives two states (`fixtures/query`, 82:13).

So P1 depends on what "every document" covers. The protocol names four documents; on those
the three rules agree, trivially, because nothing fires. On the only document where anything
fires, six findings coincide and two are new.

### Found on the way

- **The text and the parser disagree on kind keys.** The dialect's element table lists
  `trg:`/`trigger:` and `err:`/`exception:`. `em lint` 0.5.0 answers `unknown key "trigger"`
  to `- trigger: Host /Catalog` (`out/keys.em.yaml`). `EmAst.cs` has `translator`, `rej` and
  `rejection` instead, and names the kinds Translator and Rejection.
- The rule the text calls `orphan-exception` is `orphan-rejection` in `Linter.cs`.

## The property

`DEFINITION.md` has it in full. In short, of one YAML document only this is kept:

- a **step** per decision test that gives exactly one state and expects at least one event
  and no exception: the state's name (`model`), whether it has no props (`empty`), its pinned
  `phase`, the event names it emits in order;
- a **fold** per fold test: `model`, pinned `phase`, the event names it folds in order.

```
Producible steps ok fits : List E → Prop
  nil  : Producible []
  step : Producible L → d ∈ steps → ok L d → fits d C → Producible (L ++ C)
```

A fold test of model `M` is judged relative to `M`: steps are cut down to the events in
`M`'s query, a step on another model is always allowed, a chunk fits a step when the two are
equal up to the length of each run of one name, and a step on `M` is allowed after `L` when:

| | step gives the empty state | step gives a state with props |
| --- | --- | --- |
| **weak** | `L = []` | `L ≠ []` |
| **strong** | `L = []` | some fold test of `M` has exactly the events `L`, with the same phase where both pin one |

Weak is the candidate definition plus one direction (a decision test on the empty state may
be used only while nothing has happened: the dialect defines the empty state as "the query
matched no events"). Strong is the candidate definition. For the three games, which have one
model, both are the candidates read literally.

## Theorems

All in namespace `EmCheck`. `E` is any type of event names, `D` any type of decisions.

| Theorem | Statement | Axioms |
| --- | --- | --- |
| `search_sound` | `Producible P → search n P R = true → Producible (P ++ R)` | propext, Quot.sound |
| `check_sound` | `check steps ok fits L = true → Producible steps ok fits L` | propext, Quot.sound |
| `check_complete` | `Producible steps ok fits L → check steps ok fits L = true` | propext, Quot.sound |
| `check_iff` | `check steps ok fits L = true ↔ Producible steps ok fits L` | propext, Quot.sound |
| `check_false` | `check steps ok fits L = false → ¬ Producible steps ok fits L` | propext, Quot.sound |
| `Producible.mono` | where `ok` implies `ok'` on the steps, `Producible … ok … L → Producible … ok' … L` | none |
| `unproducible_nil` | `a.unproducible s ft = [] → ∀ f ∈ a.folds, a.ProducibleFold s ft f` | propext, Classical.choice, Quot.sound |
| `mem_unproducible` | `f ∈ a.unproducible s ft ↔ f ∈ a.folds ∧ ¬ a.ProducibleFold s ft f` | the same three |
| `strong_weak` | where every fold folds at least one event, strongly producible implies weakly producible | the same three |
| `ring_unproducible` | `ring.unproducible .weak .runs = [ringFold]` (by `decide`) | the same three |
| `ring_only_nil` | in the ring, `Producible … L → L = []` | the same three |
| `ring_fold_never_producible` | `¬ ring.ProducibleFold .weak .runs ringFold` | the same three |
| `backwards_unproducible` | `backwards.unproducible .weak .runs = [backwardsFold]` (by `decide`) | the same three |
| `backwards_never_producible` | `¬ backwards.ProducibleFold .weak .runs backwardsFold` | the same three |
| `forwards_producible` | `["GameOpened", "GuessSubmitted"]` is producible in `backwards` | the same three |

Only the three axioms of Lean's own logic appear (`out/axioms.txt`, from
`lake env lean Axioms.lean`). No `sorryAx`, no `Lean.ofReduceBool`. The generic theorems do
not even need `Classical.choice`.

The check is a search with fuel equal to the list's length. Soundness is what the brief asked
for. Completeness came cheaply (91 more lines) and is what makes a rejection mean "not
producible" and not "the search gave up": every FAIL and every ok below is exact with respect
to the definition. One theorem covers weak, strong and both side measurements, because `ok`
and `fits` are parameters.

## The counterexample

`ring/ring.em.yaml`, 46 lines, the analogue of the ring. One command, one event, one state:

```yaml
slices:
  Submit Guess:
    steps:
      - a: Player /Question
      - c: SubmitGuess
        props: { gameId: Guid, playerId: Guid }
      - e: Game / GuessSubmitted
        props: { gameId: Guid, playerId: Guid }
    tests:
      a guess is submitted:
        given:
          - s: Game
            props: { gameId: g1 }
        when:
          - c: SubmitGuess
            props: { gameId: g1, playerId: p1 }
        then:
          - e: Game / GuessSubmitted
            props: { playerId: p1 }
  Decision Model:
    steps:
      - s: Game
        props: { gameId: Guid }
    tests:
      a guess gives a game:
        given:
          - e: Game / GuessSubmitted
            props: { gameId: g1, playerId: p1 }
        then:
          - s: Game
            props: { gameId: g1 }
```

`em lint ring.em.yaml` with no rule ignored: `OK (no issues found)`. The event is folded, the
state has a fold, the fold is tagged, the actor is named. Yet the only decision needs a game
that is there, and a game is there only after that decision's event. `em-check` reports the
fold as not producible, weakly and strongly, stopped at 0 of 1. `ring_only_nil` proves, by
induction on the derivation and without the check, that the only producible history of this
document is the empty one, and `ring_fold_never_producible` follows.

`ring/backwards.em.yaml` is the case from the brief: a game is opened from the empty state, a
guess is submitted in a game that is there, and a fold test lists `GuessSubmitted` before
`GameOpened`. It lints clean too. `backwards_never_producible` proves it fails, this time
through the check and `mem_unproducible`.

The Lean values `ring` and `backwards` are transcribed by hand from the YAML, as in
`factory-proofs`. `em-check` on the YAML itself gives the same verdicts
(`out/ring.folds.txt`, `out/backwards.folds.txt`).

## P2: the five documents

| Document | Successful decision tests (distinct steps) | Fold tests | Weak fails | Strong fails |
| --- | --- | --- | --- | --- |
| mer-eller-mindre | 12 (9) | 5 | 0 | 4 |
| blindbudet | 13 (7) | 5 | 0 | 4 |
| tank-till-tusen | 14 (7) | 5 | 0 | 4 |
| lob-ap | 22 (21) | 16 | 0 | 16 |
| time-off | 4 (4) | 0 | 0 | 0 |
| **All five** | 65 | **31** | **0** | **28** |

`time-off` has no fold test at all (its state tests expect `v: State / Request`, a view), so
the property says nothing there; that is what `em-state-without-fold` already reports.

The two side measurements never differ from the main ones: with exact chunks (no runs) and
with the candidate's weak read verbatim (first-only), the verdict of every one of the 31 fold
tests is the same. The refinements I made to the candidates changed no result.

### Weak: nothing

Every one of the 31 lists can be written by the document's own decision tests, from the
empty state, with the right kind of given at each step. No event is folded that no successful
decision test emits. No fold starts anywhere but at the opening decision.

### Strong: 28 failures, one cause

Every failing fold stops at the **first step that gives a state with props**, because no
fold test asserts the state for exactly the events before it. The three that pass are the
games' one-event folds ("an opened game waits in the lobby"), which need no such step.

Verdict for all 28: **deliberate abbreviation**. None is a genuine defect, none an artefact.
The missing prefix is the same within a document: `[LobbyOpened, PlayerJoined]` or
`[AuctionOpened, PlayerJoined]` in the games (no fold asserts the lobby with two players),
`[InvoiceDrafted]` and `[SupplierCreated]` in lob-ap (its `draft` fold is
`[InvoiceDrafted, DraftEdited]`). All are in the slice "Decision Model" ("Supplier Decision
Model", "Invoice Decision Model" in lob-ap).

| Document | Line | Test | State | Events | Strong stops after | at |
| --- | --- | --- | --- | --- | --- | --- |
| mer-eller-mindre | 1339 | state folds a direction into the decision model | Game (started) | LobbyOpened, PlayerJoined, GameStarted, DirectionSubmitted | 2 of 4 | GameStarted |
| mer-eller-mindre | 1375 | scoring a question folds both reveals and round scores into that question | Game (started) | LobbyOpened, PlayerJoined, GameStarted, DirectionSubmitted ×2, QuestionDirectionRevealed, DirectionScored ×2, DifferenceSubmitted ×2, QuestionDifferenceRevealed, DifferenceScored ×2 | 2 of 13 | GameStarted |
| mer-eller-mindre | 1404 | the next round advances the current index | Game (started) | LobbyOpened, PlayerJoined, GameStarted, NextQuestionStarted | 2 of 4 | GameStarted |
| mer-eller-mindre | 1416 | an ended game rests in its terminal phase | Game (ended) | LobbyOpened, PlayerJoined, GameStarted, GameEnded | 2 of 4 | GameStarted |
| blindbudet | 962 | state folds a bid into the decision model | Game (started) | AuctionOpened, PlayerJoined, AuctionStarted, BidPlaced | 2 of 4 | AuctionStarted |
| blindbudet | 986 | resolving a lot folds the reveal and profits into that lot | Game (started) | AuctionOpened, PlayerJoined, AuctionStarted, BidPlaced ×2, LotRevealed, RoundScored ×2 | 2 of 8 | AuctionStarted |
| blindbudet | 1013 | the next round advances the current index | Game (started) | AuctionOpened, PlayerJoined, AuctionStarted, NextLotStarted | 2 of 4 | AuctionStarted |
| blindbudet | 1025 | an ended game rests in its terminal phase | Game (ended) | AuctionOpened, PlayerJoined, AuctionStarted, AuctionEnded | 2 of 4 | AuctionStarted |
| tank-till-tusen | 1056 | state folds a submitted solution into the decision model | Game (started) | LobbyOpened, PlayerJoined, GameStarted, SolutionSubmitted | 2 of 4 | GameStarted |
| tank-till-tusen | 1083 | scoring a round folds the reveal and scores into that round | Game (started) | LobbyOpened, PlayerJoined, GameStarted, SolutionSubmitted ×2, PuzzleRevealed, RoundScored ×2 | 2 of 8 | GameStarted |
| tank-till-tusen | 1112 | the next round advances the current index | Game (started) | LobbyOpened, PlayerJoined, GameStarted, NextPuzzleStarted | 2 of 4 | GameStarted |
| tank-till-tusen | 1125 | an ended game rests in its terminal phase | Game (ended) | LobbyOpened, PlayerJoined, GameStarted, GameEnded | 2 of 4 | GameStarted |
| lob-ap | 1323 | supplier state folds deactivation | Supplier | SupplierCreated, SupplierDeactivated | 1 of 2 | SupplierDeactivated |
| lob-ap | 1332 | supplier state folds creation and update | Supplier | SupplierCreated, SupplierUpdated | 1 of 2 | SupplierUpdated |
| lob-ap | 1343 | supplier state folds reactivation | Supplier | SupplierCreated, SupplierDeactivated, SupplierReactivated | 1 of 3 | SupplierDeactivated |
| lob-ap | 1378 | state folds the approval and payment path | Invoice (paid) | InvoiceDrafted, InvoiceSubmitted, InvoiceApproved, PaymentScheduled, PaymentRunExecuted, InvoicePaid | 1 of 6 | InvoiceSubmitted |
| lob-ap | 1389 | hold remembers where it came from | Invoice (onHold) | InvoiceDrafted, InvoiceSubmitted, InvoiceHeld | 1 of 3 | InvoiceSubmitted |
| lob-ap | 1402 | release restores the held-from phase | Invoice (submitted) | InvoiceDrafted, InvoiceSubmitted, InvoiceHeld, HoldReleased | 1 of 4 | InvoiceSubmitted |
| lob-ap | 1411 | draft folds its edits | Invoice (draft) | InvoiceDrafted, DraftEdited | 1 of 2 | DraftEdited |
| lob-ap | 1420 | discard is terminal | Invoice (discarded) | InvoiceDrafted, DraftDiscarded | 1 of 2 | DraftDiscarded |
| lob-ap | 1431 | withdrawal returns the submission to draft | Invoice (draft) | InvoiceDrafted, InvoiceSubmitted, SubmissionWithdrawn | 1 of 3 | InvoiceSubmitted |
| lob-ap | 1442 | rejection waits for the clerk | Invoice (rejected) | InvoiceDrafted, InvoiceSubmitted, InvoiceRejected | 1 of 3 | InvoiceSubmitted |
| lob-ap | 1455 | reopen returns a rejected invoice to draft | Invoice (draft) | InvoiceDrafted, InvoiceSubmitted, InvoiceRejected, InvoiceReopened | 1 of 4 | InvoiceSubmitted |
| lob-ap | 1466 | approval waits for scheduling | Invoice (approved) | InvoiceDrafted, InvoiceSubmitted, InvoiceApproved | 1 of 3 | InvoiceSubmitted |
| lob-ap | 1479 | scheduling waits for the run | Invoice (scheduled) | InvoiceDrafted, InvoiceSubmitted, InvoiceApproved, PaymentScheduled | 1 of 4 | InvoiceSubmitted |
| lob-ap | 1490 | a reminder leaves the phase alone | Invoice (submitted) | InvoiceDrafted, InvoiceSubmitted, ApprovalReminderSent | 1 of 3 | InvoiceSubmitted |
| lob-ap | 1509 | reversal returns a paid invoice to approved | Invoice (approved) | InvoiceDrafted, InvoiceSubmitted, InvoiceApproved, PaymentScheduled, PaymentRunExecuted, InvoicePaid, PaymentReversed | 1 of 7 | InvoiceSubmitted |
| lob-ap | 1524 | void reverses the liability | Invoice (voided) | InvoiceDrafted, InvoiceSubmitted, InvoiceApproved, InvoiceVoided, LiabilityReversed | 1 of 5 | InvoiceSubmitted |

"×2" shortens a repeated name; the full lists are in `out/failures.md` and `out/*.folds.txt`.

Strong is satisfiable only by a document that writes a fold test for every prefix a decision
starts from. No document does, and the dialect does not ask for it. So strong measures an
authoring style, not correctness.

### Post hoc: is weak blind, or are the documents clean?

Not registered, added after the result, and not counted for any prediction. For each of the
31 fold tests I added mutants to the same document and asked `em-check` which are weakly
producible (`tools/mutate.py`, `out/mutants.md`).

| Document | Fold tests | Neighbour swaps | Rejected | One event removed | Rejected |
| --- | --- | --- | --- | --- | --- |
| mer-eller-mindre | 5 | 17 | 9 | 25 | 6 |
| blindbudet | 5 | 14 | 6 | 20 | 5 |
| tank-till-tusen | 5 | 14 | 6 | 20 | 5 |
| lob-ap | 16 | 40 | 23 | 56 | 22 |
| **All** | 31 | **85** | **44** | 121 | 38 |

Weak rejects a wrong first event, an event torn out of its decision's chunk and an event
nothing emits. It accepts 41 of 85 swapped orders, and they are the orders that matter:

- `[AuctionOpened, AuctionStarted, PlayerJoined, BidPlaced]`: a join after the start, which
  the spec itself refuses with `AuctionAlreadyStarted`.
- `[InvoiceDrafted, InvoiceApproved, InvoiceSubmitted]`: approved before submitted.
- `[InvoiceDrafted, InvoiceHeld, InvoiceSubmitted]`, `[…, PaymentScheduled, InvoiceApproved, …]`.

So "0 of 31" means two things at once. The documents are clean at the level weak can see.
And weak cannot see a phase out of order, which is where a real defect in a fold list would
most likely be. Strong sees it, at the price of demanding a fold test per prefix. The
property worth having sits between the two: "the phase each decision needs is the phase the
history has reached". The document cannot state it, because how an event moves the phase is
said only by fold tests of whole lists and by the `evolve` body. That is S2's ground, not a
linter's.

## Departures from `DEFINITION.md` and the protocol

- None in the definitions. `DEFINITION.md` is byte for byte what was stamped.
- Added after the result and labelled so: the mutation measurement above.
- Added and not announced beforehand: the two fixture documents for the rules; the theorems
  `Producible.mono` and `strong_weak`.
- The brief's fifth document, `time-off`, is not in the protocol's list. P1 is reported both
  ways for that reason.
- The loader accepts the kind keys of the text and of the parser, so it reads documents
  `em` refuses. None of the five is affected.

## What I could not do, and limits

- **No proof that the Lean rules equal the C# rules.** They are compared by position on nine
  documents. Four of the five real ones fire nothing, so the evidence for
  `em-then-outside-query` and `em-state-without-fold` rests on `time-off` and one fixture, and
  for `em-fold-shape` on one fixture alone.
- **The bridge is not verified.** `yaml2json.py` and `Load.lean` (one `partial def`) stand
  between the YAML and the model. The theorems are about the model, and for the ring about a
  hand-written value of it.
- **Tags, props and other models are not read.** The clause "a step on another model is
  always allowed" was never used: in lob-ap the queries of `Supplier` and `Invoice` share no
  event and no step on one writes into the other. The multi-model reading is untested.
- **Run-stretching was never needed.** Every fold with a per-player run has the two players
  the decision tests have.
- No document has more than one YAML document, so that path ran only on single ones.
- The other twelve lint rules are not written. The cold build time is one measurement.
- Machine, not code: a bare `lean` on a probe file failed twice with "failed to read file"
  on a toolchain file that exists (a different file each time) while free commit was 236 MB;
  the third try worked. The session was restarted once mid-work, with every file already
  written. `em` never failed.

## Where the effort went, frankly

Roughly: a third reading (the dialect, `Linter.cs`, RFC 0002, BlindBudet), a third deciding
what the property should say (what a step is, what "empty" means in both directions, what a
fold list is a history of when there are two models, how to treat per-player runs), a
sixth Lean, a sixth tooling and the machine. **Lean was not the fight.** The 868 lines
compiled with no error and no warning on the first build, proofs included; the proofs are
inductions over lists with `simp` and `omega`. The Python bridge for YAML cost more friction
than any theorem.

Would this have been as easy as a C# lint rule? Easier. The search is ten lines in any
language, and `Linter.cs` already has the `Fold` record and the per-document pass; a rule
`em-fold-unproducible` would be about forty lines beside the others, with line numbers for
nothing and no JSON detour. The rewrite of the three existing rules is 89 lines of Lean
against roughly 60 of C#, and bought one thing: it was written from the text, so it found
where the linter and the text part ways. A second implementation in any language would have
found that.

What the proof added, honestly: (1) that the fuel is enough, so a FAIL is a fact about the
definition and not about the search, which is the one non-obvious point of a ten-line
function; (2) pressure to state the property as one relation with parameters, so that weak,
strong and two side measurements share a theorem and cannot drift apart; (3) the ring's
failure as a theorem and not a test run. What it did not add: any finding in any document,
or any assurance that the definition is the right one. The mutation table, forty lines of
Python written afterwards, said more about the value of the property than the proofs did.

For the lead's prior ("Judge beside the YAML: yes, small"): on this evidence, smaller than
that. As a judge of **documents**, Lean said nothing here that a C# rule would not say for
less, and the new property found no defect in 31 fold tests. As a judge of the **dialect's
rules**, the yield was real but came from re-implementing from the text, not from proving:
one undocumented gate in the linter, one mismatch between the text's and the parser's
keys, and a counterexample showing the fold rules are hop by hop. Whether to add the weak
property as a rule is a cheap call either way: it costs forty lines of C#, and it would have
caught nothing so far.
