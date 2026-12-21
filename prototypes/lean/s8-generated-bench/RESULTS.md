# S8: the bench, generated (RESULTS)

Spike S8 of `../PROTOCOL-4.md`. Worked 2026-12-21 from 09:01 to 10:50 by the machine's clock, the report
after that. `DEFINITION.md` was on disk at 09:15:34, before the tool, the notation or any proof was touched;
`out/timeline.txt` has every step with its time. All six steps of the protocol are done and build.

**In one paragraph.** The language has a second target: `em lean <spec>` prints an em document in the Lean
notation, and Lean elaborates what it prints. BlindBudet's 541-line Lean document is generated from today's
YAML and was never edited; its 54 scenarios are kernel-checked theorems; S7's bodies were carried with 2 changed
lines and S7's three proof files with none. `lob-ap` (two decision models, one without phases, a lifecycle that
goes back, an event that picks its phase) elaborates through the same tool and notation, and `em_laws` says by
name where it goes back. The histories the application's own generated test plays were recorded without
touching its generator, and the first run of the comparison found 0 differences in 414,745 decisions. All 19
invariants the corpus fixture declares for BlindBudet were emitted as `Prop`s that elaborate; 16 are proved of
every reachable state and 3 are refuted by a reachable state. **P27, P29, P32 and P33 held. P28 failed by 7
lines (127 against 120). P30 failed (266 lines of notation against 80; the kill criterion of 300 was not met).
P31 failed on its first half as I had defined it (two of the six laws need a second text where an event picks
its phase) and held on its second. P34 held on its first half (19 of 19 translate) and failed on its second
(13 of the 19 need invariants S7 had not proved: 641 lines, not 30).**

## 1. What was built

Lines are raw / code by S7's counting rule / code by a strict rule (section 9 says why there are two).

**In the language repository** (`C:\code\GitHub\xmlang`, nothing committed):

| File | Raw | Code | What it is |
| --- | ---: | ---: | --- |
| `src/emlang/Emlang/Lean/LeanTarget.cs` | 495 | 387 | The printer: `types`, slices, steps, typed props, lifecycle keys, scenarios, the matrix, `em_laws`; one `em_model` per decision model; the invariants |
| `src/emlang/Emlang/Lean/LeanPredicate.cs` | 201 | 152 | A checked predicate of `holds:` as a Lean `Prop` |
| `src/emlang/Emlang/Lean/LeanText.cs` | 105 | 79 | Names (guillemets for a word Lean keeps), string literals, line breaking |
| `src/emlang/Emlang.Cli/Program.cs` | +109 | | The command `em lean <file> [-o] [--namespace] [--notation] [--import] [--invariants]` |
| `tests/Emlang.Tests/LeanTargetTests.cs` | 227 | 164 | 14 tests; the whole emitted text of a fixture is pinned |
| `tests/Emlang.Tests/fixtures/lean-small.em.yaml`, `lean-small.lean` | 202, 133 | | The fixture (one of everything the target prints) and its pinned text |
| `README.md`, `emlang-dialect.md` | 1 line each | | What `em lean` is |

801 lines of C# for the target, 109 for the command, 227 of tests. No existing file of the library was changed.

**In this folder**, a Lake project started from copies of S7's sources:

| File | Raw | Code | Kind | Against S7 |
| --- | ---: | ---: | --- | --- |
| `S8/Em/Notation.lean` | 1436 | 1231 | library | +656 -267 (S7: 1047 / 899) |
| `S8/Em/Prelude.lean` | 46 | 30 | library | new: `Guid`, `DateTimeOffset`, `DateOnly`, a day and an instant from numbers |
| `S8/Em/Model.lean` | | | library | deleted (102 lines: the YAML round trip) |
| `S8/BlindBudet/Spec.lean` | 541 | 518 | **generated** | S7 wrote 424 / 402 by hand |
| `S8/BlindBudet/Invariants.lean` | 109 | 68 | **generated** | new: 19 `Prop`s from the corpus fixture |
| `S8/LobAp/Spec.lean` | 1117 | 1064 | **generated** | new: two `em_model`s, 78 scenarios, 3 `Prop`s |
| `S8/Small/Spec.lean` | 133 | 112 | **generated** | new: the pinned fixture of the tool's tests, elaborated |
| `S8/BlindBudet/Vocabulary.lean` | 61 | 43 | by hand | +17 -66 (S7: 110 / 82) |
| `S8/BlindBudet/Fixtures.lean` | 105 | 76 | by hand | +5 -1 |
| `S8/BlindBudet/SpecTests.lean` | 11 | 8 | by hand | +2 -1 |
| `S8/BlindBudet/Decider.lean` | 420 | 318 | bodies | +2 -16 |
| `S8/BlindBudet/Properties.lean`, `Totality.lean`, `Counterexamples.lean` | 1816 | 1525 | proofs | **0 lines changed** |
| `S8/BlindBudet/Kept.lean` | 337 | 287 | proofs | new: what a revealed lot holds, the roster, the lobby (19 theorems) |
| `S8/BlindBudet/Over.lean` | 219 | 197 | proofs | new: who wins an ended auction (7) |
| `S8/BlindBudet/Covered.lean` | 179 | 157 | proofs | new: a profit for every player (7) |
| `S8/BlindBudet/InvariantProofs.lean` | 269 | 223 | proofs | new: the 19 invariants, proved or refuted (20) |
| `S8/Replay.lean`, `Main.lean` | 239 | 190 | comparison | +17 -6 |
| `histories/Recorder.cs`, `Histories.csproj` | 360 | | comparison | new: drives the application's generated history test |
| `scripts/regen.sh`, `loc.py`, `Axioms.lean`, `DumpGenerated.lean`, `mutants.py`, `SpecTestsOnMutants.lean` | 334 | | scripts | `EmitYaml.lean` deleted |

7,055 lines of Lean in 20 files, 1,900 of them generated. Hand-written theorems: S7's (the three proof files,
`grep -c '^theorem'`: 79, 20, 37; 2 in `Decider.lean`, 2 in the notation) and 53 new. Generated theorems:
54 scenarios and 9 laws for BlindBudet; 9 laws for `LobAp.Supplier`; 6 laws, `Lifecycle.goes_back` and a lemma of
the picking event for `LobAp.Invoice`; 9 laws for the small fixture.

Build, from this folder:

```bash
scripts/regen.sh              # writes the four generated files with the em CLI of the language repository
export PATH="$HOME/.elan/bin:$PATH"; LEAN_NUM_THREADS=2 lake build
```

Outcome: `Build completed successfully (38 jobs)`, no warning (warnings are errors), these info lines:

```
em_laws BlindBudet: 9 theorems about the declared lifecycle, each for any bodies.
em_fixtures BlindBudet: 42 fixtures and the context, from BlindBudet.Fixtures.
em_check BlindBudet: 54 of 54 spec tests hold (39 decision, 5 fold, 10 projection), each a theorem proved by `decide`.
em_laws LobAp.Supplier: 9 theorems about the declared lifecycle, each for any bodies.
em_laws LobAp.Invoice: 6 theorems about the declared lifecycle, each for any bodies. The declared lifecycle goes back in 5 place(s) ... (section 5)
em_laws Small: 9 theorems about the declared lifecycle, each for any bodies.
```

No `sorry`, no `axiom`, no `native_decide` (`out/grep-sorry.txt`: nothing). `#print axioms` on 48 results
(`out/axioms.txt`): `propext`, `Classical.choice`, `Quot.sound` at most, no `sorryAx`; six of the generated laws
depend on no axiom. Toolchain `leanprover/lean4:v4.36.0`, no dependency. `scripts/regen.sh --check` after the
last build: the four generated files are byte for byte what the tool writes.

Cold build (`rm -rf .lake/build`, `LEAN_NUM_THREADS=2 lake build`): **5 min 24.6 s** at 10:30 while other
builders were compiling (34 jobs, before `Over.lean` and `Covered.lean` existed), and **58.2 s** at 10:47 on a
machine that had gone quiet (38 jobs, every file). The same sources, a factor of five: the times of this
morning measure the machine more than the code.

How it went, because the cost is a result. The notation built on its second attempt and the generated
`Spec.lean` on its second build; `Vocabulary`, `Fixtures`, `Decider`, `SpecTests` and S7's three proof files
then built on their first. `lob-ap` took four builds. `Kept.lean`, `Over.lean` and `Covered.lean` each built
on their second (one error, one error, five uses of a deprecated lemma name). Eleven builds failed in all
(`out/build-*.txt`); in none of them was a statement false: every error was syntax, a name, or a proof step.

## 2. The generated document

One slice of `S8/BlindBudet/Spec.lean`, as the tool wrote it:

```lean
slice "✍️ Place Bid"
  a: "🧑‍🎓 Player" / "Lot"
  c: PlaceBid { gameId: Guid, playerId: Guid, lotIndex: int (0..), amount: decimal (0..) }
    during: started
    otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }
  x: PlayerNotInAuction
  x: BidNegative
  x: LotAlreadyResolved
  x: NotCurrentLot
  x: AlreadyBid
  e: Game / BidPlaced {
      gameId: Guid,
      playerId: Guid,
      lotIndex: int (0..),
      amount: decimal (0..),
      bidAt: DateTimeOffset }
  v: "Bid progress"
  test "bid placed successfully"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils], lots: [lot0Fresh] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: 0, amount: 90 }
    then e: Game / BidPlaced { playerId: nilsId, lotIndex: 0, amount: 90, bidAt: bidAt }
```

The root `types:` section, which S7's copy of the document did not have, is printed as it is written, and the
notation reads the type grammar as it stands (ranges, the three shapes, defaults):

```lean
types
  AuctionPhase: lobby | started | ended
  Player: { playerId: Guid, name: string, isHost: bool }
  LotRound: {
      lot: Lot,
      bids: map<Guid, decimal (0..)> = {},
      trueWorth: decimal? = none,
      winnerIds: Guid[] = [],
      pricePaid: decimal (0..)? = none,
      profits: map<Guid, int (0..100)> = {},
      resolved: bool = false }
```

and the file ends with the matrix the language's library resolved, and the laws:

```lean
matrix
  OpenAuction: taken, AuctionAlreadyExists, AuctionAlreadyExists, AuctionAlreadyExists
  JoinAuction: AuctionNotFound, taken, AuctionAlreadyStarted, AuctionAlreadyEnded
  ...
em_laws BlindBudet
```

**The tool is a printer.** It writes the document element for element in document order; what the keys mean is
the Lean elaborator's to say, as it is the C# generator's. Two things it does not leave to the elaborator,
because the library already holds them checked: the matrix (the elaborator resolves `during:`, `otherwise:`,
`absent:` itself, as S7's did, and the build stops if a cell differs from the library's; 28 cells for
BlindBudet, 8 and 160 for lob-ap, all agree) and the predicates of `holds:` (section 7).

**How a value of a scenario is rendered** is decided by the type its prop declares: a `string` is quoted
whatever the YAML needed (`hostName: "Martin"`), a number is a number, `true` and `false` a bool, a case of
the enum a case, a YAML null `none`, `minted` in a `then` the pin of presence, a day `ymd(2026, 9, 30)`, an
instant `utc(2026, 9, 1, 9, 0, 0)`, and every other bare word the name of a fixture. A word Lean keeps for
itself is written in guillemets (`«at»: DateTimeOffset`, `phase: «open»`).

**How a Lean type is chosen for an em type** is one table of the notation (`scalarTypes`), the same for
every model: `string` is `String`, `int` is `Int` whatever its range, `byte` is `Nat`, `bool` is `Bool`,
`decimal` is `Int`, `Guid`, `DateTimeOffset` and `DateOnly` are structures of the library; `T?`, `T[]` and
`map<K, T>` are `Option T`, `List T` and `List (K × T)`; the `phase` of a state is an `Option` whose `none` is
the position `absent`. **`decimal` is `Int`, as in S7, and for S7's reasons**: an amount is a whole count of
one unit, the order, the equality, the subtraction and the ratio a score is built on are the same in any unit,
`omega` works on `Int`, and 139 theorems are stated over it. The tool refuses, with the line, a decimal in a
scenario that is not a whole number. In the comparison a C# decimal is carried as its whole count of
10^-28, which every C# decimal has exactly (section 6).

**What the elaborator generates from the document** (`out/generated/*.lean`, written by
`scripts/DumpGenerated.lean`; 481 lines for BlindBudet, 967 for the invoice model; nothing of it is on disk in
the sources): the enums and records of `types:` with their defaults, `Command`, `Event`, `Rejection`, `State`
and the views, the empty state, the slice of each command as two types, the obligations, the matrix as a
function, the dispatch. Three things are new against S7:

```lean
/-- The empty state: the zero of each prop's type, or the default the document declares. -/
def initial : State where
  gameId := default
  ...
  currentLotIndex := (-1)
  lots := []

/-- What a person owes the document: a body per command, per event and per tested view. `Context` is whatever
the decider is handed; the document cannot say. -/
structure Bodies (Context : Type) where
  decidePlaceBid : State → (gameId : Guid) → (playerId : Guid) → (lotIndex : Int) → (amount : Int) → Context →
    Except PlaceBidRejection (List PlaceBidEvent)
  ...

/-- What the scenarios name: one value per name, with the type the prop gives it. -/
structure FixtureSet (Context : Type) where
  context : Context
  lot0 : Lot
  martinId : Guid
  ...
```

The empty state is generated (S7 wrote it in `Decider.lean`). The context is a parameter, so the document
elaborates before anybody has said what a context is, and the laws are proved for any context as well as any
bodies. And the fixtures are an obligation like the bodies: the elaborator collects every name a scenario
uses where a value is expected, with the type the prop gives it, and a scenario is a function of the bodies
and of that structure. So a generated document depends on no hand-written file, and the list of fixtures a
person owes is itself generated. `em_fixtures BlindBudet from BlindBudet.Fixtures` fills it by name from S7's
definitions and names the ones that are missing.

**What the tool cannot derive, and a person still writes for a model.**

| | BlindBudet (written) | lob-ap (owed; nothing was written) |
| --- | --- | --- |
| The context and its reference data | `Vocabulary.lean`: `AuctionPack`, `Context`, and three helpers the bodies and proofs share (`upsert`, `lotAt?`, `mapLot`). 43 lines of code (S7: 82) | two contexts (the document names a `SupplierContext` and an `ApproverContext` in its comments only) |
| The fixtures | `Fixtures.lean`: 42 names and the stub context. 76 lines (S7: 74) | 6 names for the supplier model, 22 for the invoice model |
| Glue | `SpecTests.lean`: one line of `em_check`. 8 lines | |
| **Outside bodies and proofs** | **127 lines** (S7: 558) | |
| The bodies | `Decider.lean`: 7 `decide`, 8 `evolve`, 7 `project`. 318 lines | supplier: 4, 4 and 2; invoice: 16, 17, 9, and 1 `pick` |
| The proofs | S7's 1,525 lines carried; 864 new for the invariants | |

Not derived and not attempted: a range as a statement (the 15 range laws the generated history test checks
could be 15 `Prop`s), the `derived:` props as obligations (an invariant that reads one takes it as a
parameter), a translator initiator (`t:`), a mapping or a record written out as the value of a scenario.

## 3. The predictions

| # | Prediction | Result | Measurement |
| --- | --- | --- | --- |
| P27 | The generated document elaborates with no hand edit; every scenario a kernel-checked theorem by `decide` | **HELD** | `Spec.lean` is byte for byte the tool's output (`regen.sh --check`) and builds; `em_check`: 54 of 54, and `em parse` counts 54 tests in the reference document. It took two builds: the first failed to parse at `map<` and one line of the notation changed (not the emitted text) |
| P28 | Hand-written outside bodies and proofs under 120 lines of code (S7: 558) | **FAILED, by 7** | 127 = vocabulary 43 + fixtures 76 + glue 8, by the rule the 558 was counted with. By a strict count (no comment line at all): 93, against 516 for S7 |
| P29 | S7's 139 theorems build with fewer than 40 changed lines | **HELD** | 0. `Properties.lean`, `Totality.lean` and `Counterexamples.lean` are byte-identical to S7's; the two theorems of `Decider.lean` and the two of the notation are unchanged. All build |
| P30 | `lob-ap` elaborates under the same notation with fewer than 80 changed or added lines of `Notation.lean` | **FAILED** | +266 -77 against the snapshot taken when BlindBudet built (`out/notation-before-lobap/`); +18 in `Prelude.lean` beside it |
| P31 | On `lob-ap` the laws other than monotonicity are proved by the same generated text; monotonicity fails with a message that names the command and the event that go back | **first half FAILED as defined, second half HELD** | All six laws are proved for both models. For the supplier model and for four of the six on the invoice model, by the text BlindBudet is proved with. `phase_after` and `phase_after_all` need a second text on the invoice model, because an event picks its phase. The message names all five pairs, and the first is a theorem (section 5) |
| P32 | The histories of the application's generated policy can be replayed without changing its generator | **HELD** | `Histories.g.cs` is compiled as emitted (sha256 `9b8078ee...`), with the application's `HistorySeam.cs` as it is; `out/refsrc` is unchanged (41 of 41 files by sha256). The hook is a name, not a seam (section 6) |
| P33 | Zero differences on the first run, at least 100,000 decisions | **HELD** | 4,000 histories, 414,745 decisions, 0 differences, `out/histories.compare.first.txt`. Amounts that are not whole numbers and `decimal.MaxValue` were compared, not set aside |
| P34 | Three quarters of the corpus invariants translate mechanically; each is proved from S7's theorems in under 30 lines or refuted | **first half HELD, second half FAILED** | 19 of 19 translate and elaborate. All 19 are settled: 16 proved, 3 refuted. Six of them from S7's theorems as they stand, in 2 to 8 lines each; thirteen need three invariants S7 had not proved (641 lines), after which the longest proof of one is 30 lines |

**Kill criteria.** "A hand edit per slice": not met; no slice was edited and the tool has no case for a
document. "The notation rewritten for lob-ap (more than 300 lines)": not met by the measure registered
(266 lines of `Notation.lean`). It is close, and with the 18 lines of `Prelude.lean` the library changed by
284. I did not stop, and section 5 says what the notation had assumed.

## 4. The maintenance cycle, redone

S7's cycle was one day of change of the application: the lifecycle was declared and the deciders got their
gates. It cost 658 lines outside proofs and 893 in proofs. Its own table, with what each line would have cost
had the target existed:

| S7's cost | Lines | With the target |
| --- | ---: | --- |
| The document mirrored by hand (`Spec.lean`) | 97 | **0**: `em lean` prints it |
| Checking the mirror (`Model.toYaml`, `em parse` and `em matrix` on both) | 6 and the time | **0**: the matrix of the library is checked against the elaborator's at every build |
| The notation taught the lifecycle keys, the slice as a type, `em_laws` | 400 | **400, once**: this was a change of the LANGUAGE (four new keys), not of the model. The printer's share of such a change is about 20 lines of C# (`Written`, `Matrix`) |
| The bodies (`Decider.lean`) | 155 | 155 |
| The proofs | 893 | 893 |

So S7's cycle would have cost **155 lines outside proofs and 893 in proofs for the model, and 400 lines once
for the language**. The 250 that P25 predicted for "outside proofs" would have held for the model.

Today is a second data point, measured and not estimated. Since S7's copy the document changed by +80 -52
lines: every prop became typed and the enums and records moved to a root `types:` section. That is a change of
the language again. It cost:

| | Lines |
| --- | ---: |
| The notation: `types`, the type grammar, defaults, the generated empty state, fixtures as an obligation, the context as a parameter, the matrix check | +404 -204 |
| The printer and its command, written from nothing | 801 + 109 of C# |
| The model, by hand: `Vocabulary.lean` | +17 -66 |
| `Fixtures.lean`, `SpecTests.lean` | +7 -2 |
| The bodies | +2 -16 |
| The proofs | **0** |

The model side of the cycle was 26 added lines and 84 removed ones, and no proof moved, although every type a
theorem mentions is now generated from the document instead of written beside it.

Wall time, from `out/timeline.txt`:

| Part | From, to | Minutes |
| --- | --- | ---: |
| Reading, copies, `DEFINITION.md` | 09:01 to 09:15 | 14 |
| The notation for the target, the printer (written while the notation built), BlindBudet green on the generated document | 09:15 to 09:45 | 30 |
| The recorder, 4,000 histories, the first run (the executable failed to build once) | 09:33 to 09:58 | within the above, then 13 |
| lob-ap: four builds of the document | 09:46 to 10:19 | 33 |
| The invariants: three new invariants, 19 results | 10:13 to 10:47 | 34, beside the next two |
| Mutants, scenarios on mutants, axioms, two cold builds, the comparison twice more | 10:19 to 10:50 | |
| **Until the last measurement** | 09:01 to 10:50 | **109** |

## 5. lob-ap

`rfcs/0001-evidence/lob-ap.em.yaml`: 1,704 lines, 33 slices, 78 scenarios, 17 types, two decision models.
`em lean` prints it as one `em_model` per model (`LobAp.Supplier`, `LobAp.Invoice`), each slice with the model
it is of, each with all the types, its matrix, `em_laws` and, for the invoice model, three `Prop`s.

**What elaborated**: everything. Both models, the 78 scenarios (each a function of bodies and fixtures nobody
has written), both matrices (8 and 160 cells agree with the library's), the three invariants. No body, no
fixture and no context exists for it, and none was needed: the obligations are structures, and the laws are
theorems about any value of them.

**What `em_laws` says.**

```
em_laws LobAp.Supplier: 9 theorems about the declared lifecycle, each for any bodies.
em_laws LobAp.Invoice: 6 theorems about the declared lifecycle, each for any bodies. The declared lifecycle
goes back in 5 place(s), so "the phase never goes backward" is not a law of this document and its three
theorems are not stated:
  WithdrawSubmission, taken in submitted, emits SubmissionWithdrawn, which enters draft
  ReopenInvoice, taken in rejected, emits InvoiceReopened, which enters draft
  HoldInvoice, taken in approved, emits InvoiceHeld, which enters onHold
  ReleaseHold, taken in onHold, emits HoldReleased, which enters submitted
  ReversePayment, taken in paid, emits PaymentReversed, which enters approved
The first of these is the theorem Lifecycle.goes_back.
```

`Lifecycle.goes_back` is the refutation as a kernel-checked statement: there is a command, a position it is
taken in, an event of its slice and a phase that event may enter, with a lower rank. "Back" is by the order
the enum lists the phases in (`draft | submitted | onHold | approved | ...`), which is why holding an approved
invoice counts and voiding a scheduled one does not.

**What happens without the diagnosis** (`em_laws ... unchecked`, kept to see it). On the document as it is,
S7's text of the order law cannot be stated at all: `Lifecycle.enters` is a list there (`out/lobap-unchecked.txt`,
"Type mismatch: `some q` ... expected `List InvoicePhase`"). On a copy in which the picking event enters one
phase (`out/lobap-nopick-unchecked.txt`) the proof stops with unsolved goals, and the names are in the case
tags, by accident of how the proof splits:

```
error: unsolved goals
case WithdrawSubmission.SubmissionWithdrawn.some.submitted
...
⊢ False
```

So the information was already there, as a dump. The diagnosis reads the declared table before any proof is
attempted, says it in a sentence, and does not stop the build: a lifecycle that goes back on purpose is a
document, not an error.

**The six laws, law by law (P31).**

| Law | Supplier | Invoice |
| --- | --- | --- |
| `accepted_only_during`, `refused`, `named_by_the_guard`, `emits_own` | the text of BlindBudet | the text of BlindBudet |
| `phase_after` | the text of BlindBudet | **restated**: `Lifecycle.After s.phase e (evolveWith b s e).phase`, a relation (the phase is one the event may enter, or the one before if it enters none) |
| `phase_after_all` | the text of BlindBudet | **restated**: `Lifecycle.Trail s.phase es (es.foldl (evolveWith b) s).phase` |
| the three of order | the text of BlindBudet, with two `try` added (a phase enum with one case) | not stated: the lifecycle goes back |

For BlindBudet nothing was weakened: its nine statements are S7's, generalized over the context. Not built:
the three laws of order for a document that is monotone AND has a picking event (they are reported as not
stated).

**What the notation had assumed about games.** Each of these was true of the three games and false of
accounts payable:

1. **A document is one decision model.** lob-ap has two. Solved in the tool, not the notation: one `em_model`
   per model (about 30 lines of C#: which model a slice is of, the types in an order Lean can read).
2. **A model has phases, and every command says `during:`.** The supplier has no `phase`; its positions are
   `absent` and `present`, and a command that says nothing is taken in `present`. The elaborator now gives
   such a model an enum `Position` with one case and a `phase` of it, so the rest is one mechanism.
3. **An event enters at most one phase**, so the phase after an event is a function of the declaration.
   `HoldReleased` enters `[submitted, approved]`: "the body picks". The event gets an obligation of its own,
   `pickHoldReleased : State → ... → HoldReleasedPick`, typed by exactly those two phases, so a body cannot pick
   a third; and two laws become statements about a relation.
4. **The lifecycle only goes forward.** S7 stated the three laws of order unconditionally and a document where
   they fail did not build.
5. **A lifecycle rejection is never an `x:` step.** S7 made it an error. lob-ap lists `InvoiceNotFound` and its
   `otherwise:` names as `x:` steps, which the language's rule 7 allows ("adds nothing"). They are now left out
   of the slice's own rejections, so the law that no body returns one still holds, for any bodies.
6. **A type is declared before it is used, and no name is a word Lean keeps.** `BulkResult` holds
   `SkippedInvoice` and is declared first; a record has a field `at`.
7. **A scenario's values are fixtures, numbers, texts and cases.** lob-ap has days, an instant, YAML nulls.
8. **A view takes no argument.** Two views have a `(@param)` prop; the projection now takes it as an argument
   and the view structure does not hold it.
9. **The fixtures exist before the document is elaborated.** S7's `Spec.lean` imported `Fixtures.lean`. This
   one was changed before lob-ap was run (`DEFINITION.md`, decision 3), with lob-ap in view.

Where the 266 lines went, by my own estimate by section: the picking event with its type, its obligation and
the relational laws about 95; the diagnosis of order with its theorem and the `unchecked` switch about 60;
names in guillemets where Lean keeps the word about 30; the model without phases about 25; projection
arguments about 15; days and instants about 10; the rest about 30. Decisions 3, 4 and 7 of `DEFINITION.md`
(fixtures as an obligation, the context as a parameter, one `em_model` per model in the tool) were taken
with lob-ap in view and are not in the 266; the reader should discount P30's number by that: without them it
would have been larger.

What first contact found, beside the above: `date(` is one token of Lean's own library (`Std.Time`), so a day
is written `ymd(...)`; a lifecycle rejection that is also an `x:` step was declared twice; `simp` reports what
it leaves instead of failing, so the alternative for a picking event must stand before the one that ends in
`simp`.

## 6. The comparison

**Where the histories came from.** From the application's own generated test, `Histories.g.cs` (ADR 026), as
`src/Emlang.Generators` emits it for `Blindbudet.Domain.Tests`: its policy chooses every command and draws
every value, its seam (`HistorySeam.cs`, the application's, unchanged) provides the packs and the context.
`histories/Histories.csproj` compiles those two files as they are, beside one file of mine, `Recorder.cs`. The
harness calls `Decider.Decide` and `Decider.Evolve` by name from the namespace `Blindbudet.Domain.Tests`; a
class `Decider` in that namespace is found before the one of `Blindbudet.Domain`, so the calls arrive at the
recorder, which wraps the context it is handed (every id, clock reading, pack lookup and random draw of one
decision is written down), asks the real decider, and writes the command, the answer and the state the events
fold to. The generator was not referenced and not changed. `Replay.lean` changed by 17 lines: a pack lookup is
now a recorded answer of the context like an id or a draw, because the seam's packs are private to it.

That is a trick with a name, and it is fragile in the way such tricks are. The seam the generator should have
is three lines in `HistoryHarness.cs`: a static `Func<State, Command, Context, Result<Event[]>> Decide =
Decider.Decide` that `History.Answer` calls, or a `static partial void Decided(HistoryRun run, State before,
Command command, Result<Event[]> result)` in the seam. Either lets a recorder, a second decider or a
differential test stand where the name does now.

**The first run, as it was.** No pilot preceded it. The comparison executable did not build on its first
attempt (`Replay.lean` named the constructors `Guid.mk` and `DateTimeOffset.mk`, which do not resolve through
the alias the generated namespace exports; two lines, harness, before any run). Then, whole:

```
== S8: S8/BlindBudet/Decider.lean ==
histories 4000; decisions compared 414745; decisions not compared (after a history's first difference) 0; histories with a difference 0; first at history number none
time: reading and parsing 33947 ms, replaying and comparing 4238 ms (1 decider(s))
```

| | |
| --- | ---: |
| Histories (seed 1, the application's gate seed) | 4,000 |
| Decisions compared | 414,745 (75,137 accepted, 339,608 refused, 0 thrown) |
| Decisions that differ | 0 |
| States compared (after each accepted decision) | 75,137, 0 differ |
| The generated test itself on these histories | green: every assertion held, every cell of the matrix was taken |

It ran on the bodies as S7 left them, before any new proof was written. It was repeated after each cold
build: 0 differences both times. One recording took 66 s (183 MB), one comparison 28 to 51 s.

**Decimals were not set aside.** S6 and S7 excluded amounts that are not whole numbers or beyond 10^15. The
generated policy sends them (the seam's packs hold worths of 7.5, 0.24, -5, 0 and `decimal.MaxValue`; the
policy bids halves, hundredths and the ends of the type), and they were compared exactly, as whole counts of
10^-28. I had registered that the model's exact ratio and the C#'s quotient rounded at 28 digits would
differ for a winning bid within 10^-26 of a half percent of a 29-digit worth (S6's probe 2). It did not
happen in 11,350 reveals. The difference still exists; the policy does not reach it.

**Coverage**, from the generated test's own tally: accepted / refused, `*` where the command is taken.

| Command | absent | lobby | started | ended |
| --- | ---: | ---: | ---: | ---: |
| OpenAuction | 4000 / 437 * | 0 / 515 | 0 / 12541 | 0 / 1233 |
| JoinAuction | 0 / 86 | 8909 / 9498 * | 0 / 12393 | 0 / 1154 |
| StartAuction | 0 / 86 | 4000 / 2074 * | 0 / 12613 | 0 / 1111 |
| PlaceBid | 0 / 79 | 0 / 507 | 35680 / 132428 * | 0 / 1157 |
| RevealLot | 0 / 83 | 0 / 559 | 11350 / 104287 * | 0 / 1190 |
| AskNextLot | 0 / 82 | 0 / 555 | 8439 / 23638 * | 0 / 1238 |
| EndAuction | 0 / 87 | 0 / 572 | 2759 / 18265 * | 0 / 1140 |

All 28 cells; every acceptance in the one cell where the command is taken. All 17 rejections are answered
(`NotAllBidsIn` 74,860 down to `AuctionPackNotFound` 437). A history is 103.7 decisions and 18.8 accepted
ones on average; 2,759 of 4,000 reach `ended` and 1,241 are stopped by the cap of 150. S7's hand-written
policy accepted 80% of what it sent (263,264 of 328,630); this one accepts 18% of what it sends and
reaches the end in 69% of its histories: it is the shallower and wider of the two.

**Sensitivity** (carried from S7, outside the protocol): each of S7's mutations of `Decider.lean`, compared
with the same 4,000 histories, and the document's own 54 scenarios evaluated on the mutant.

| # | Mutation | First history that notices | Histories that notice | The 54 scenarios |
| --- | --- | ---: | ---: | --- |
| M00 | none (control) | never | 0 | 54 pass |
| M01 | overbid test `<=` becomes `<` | 3 | 906 | 1 fails |
| M02 | an exact bid scores 0, not the flat 10 | 3 | 906 | 1 fails |
| M03 | rounding: a half goes down | 15 | 399 | 54 pass |
| M04 | `PlaceBid`: already-bid answers before the lot gate | 1 | 3,540 | 1 fails |
| M05 | winners in bid order, not player order | 7 | 288 | 54 pass |
| M07 | rounding: a half goes to the even neighbour | 15 | 152 | 54 pass |
| M08 | `totalScore` sums over all lots | **never** | 0 | 54 pass |
| M09 | `AuctionStarted` never moves the index backward | **never** | 0 | 54 pass |
| M10 | `EndAuction`: only the first tied leader wins | 30 | 357 | 1 fails |
| M11 | `sampleLots`: `<=` becomes `<` | **never** | 0 | 54 pass |
| M12 | `RoundScored` appends instead of replacing | 54 | 37 | 54 pass |
| M13 | `PlaceBid` does not ask whether the sender is a player | 1 | 3,763 | 1 fails |
| M14 | not-current answers before already-resolved | 1 | 3,247 | 1 fails |
| M15 | the current-lot check loosened to "inside the deck" | 1 | 2,809 | 2 fail |

The generated policy notices 11 of 14, the hand-written one of S7 noticed 12, the scenarios 7. The one it
loses is M11: it shows only on a "mini" pack of exactly seven lots, S7's runner had one and the application's
seam has one of ten. M08 and M09 are invisible on reachable states, as in S7.

## 7. The invariants (P34)

The corpus fixture `tests/Emlang.Tests/fixtures/corpus-blindbudet.em.yaml` declares 19 invariants (24
predicates) on a state element with the same props as the application's. `em lean --invariants` writes one
`Prop` over the state for each, from the checked tree, with its `during:` as a premise and a derived prop it
reads as a parameter:

```lean
/-- every lot before the current one is resolved (in every position but absent). -/
def every_lot_before_the_current_one_is_resolved (s : State) : Prop :=
  s.phase ≠ none →
    ∀ (i : Nat) l, s.lots[i]? = some l → i < s.currentLotIndex → l.resolved = true

/-- a total is never negative (in every position but absent). -/
def a_total_is_never_negative (totalScore : State → Guid → Int) (s : State) : Prop :=
  s.phase ≠ none →
    ∀ p ∈ s.players, totalScore s p.playerId ≥ 0
```

All 19 translate, with no case in the tool for any of them, and all 19 elaborate against the `State` the
application's document generates. Each is then stated as `Reachable s → Invariant s`. Lines are code lines of
the theorem itself.

| Row | Invariant | Result | From | Lines |
| ---: | --- | --- | --- | ---: |
| 7 | names in the roster are unique | proved | `Kept` | 2 (+13 for a lemma) |
| 8 | there is exactly one host, and it is the host player | proved | `Kept` | 12 |
| 9 | player ids are unique | **refuted** | a state S7 had: an id source that repeats itself | 6 |
| 10 | the current lot is in the deck | **refuted** | a state S7 had: a pack with no lots | 4 |
| 11 | every lot before the current one is resolved | proved | `Kept`, S7's `Played` | 15 |
| 12 | nothing is held for a lot after the current one | proved | `Kept` | 3 |
| 13 | every bidder is a player | proved | S7's `Played`, as it stands | 2 |
| 14 | a resolved lot holds a bid and a profit for every player | proved | `Kept`, `Covered` | 11 |
| 15 | an ended auction has resolved every lot | proved | S7's `Played`, as it stands | 3 |
| 16 | the winners are exactly the players at the best total, and there is one | proved | `Over` | 5 |
| 19 | the final scoreboard lists every player once, with their total | **refuted** | a new game of 12 commands: two players on one id | 6 (+8) |
| 23 | a player who bid over the worth is not among the winners | proved | `Kept`, S7's `overbid_never_wins` | 11 |
| 24 | a player who bid over the worth scores nothing | proved | `Kept` | 9 |
| 25 | every winner placed the price paid, which is the highest valid bid | proved | `Kept`, S7's `winners_share_highest_valid_bid` | 30 |
| 26 | if every bid is an overbid there is no winner and nothing is paid | proved | `Kept`, S7's `no_winner_of_all_overbid` | 8 |
| 27 | if there is no winner every bid is an overbid | proved | `Kept`, S7's `no_winner_means_all_overbid` | 5 |
| 28 | a player who bid exactly the worth wins and scores exactly ten | proved | `Kept`, S7's `exact_bid_wins` | 19 |
| 29 | a total is never negative | proved | S7's `reachable_totalScore_bounds`, as it stands | 4 |
| 31 | a resolved lot shows its worth, and it is the worth of its card | proved | `Kept` | 13 |

**16 proved, 3 refuted, none open.** Six were settled from what S7 left, in 2 to 8 lines each. The other
thirteen are about things S7 had not proved of reachable states, and cost three invariants:

| File | Code | What it proves of every reachable state | Why S7's theorems did not reach it |
| --- | ---: | --- | --- |
| `Kept.lean` | 287 | What a revealed lot holds (its winners are the ones `resolve` names, the price paid is the winning bid, a profit entry is the winner's profit or nothing), nothing is bid or revealed after the current lot, there is no current lot before the start, one host, no name twice | S7's theorems about winners are about `resolve`, the function; the invariants are about what is STORED on a lot after the reveal. The link is a fold over the score events |
| `Over.lean` | 197 | In an ended auction the winners are the players at the best total | S7's relation of an accepted decision leaves the scoreboard and the winners of `AuctionEnded` open: the body of `EndAuction` had to be opened again |
| `Covered.lean` | 157 | Every player has a profit entry on every revealed lot | It is not true of the states a reveal passes through between two `RoundScored` events, so it cannot be kept event by event; it is a fact about the state after the whole decision |

By the measure registered (a shared lemma counted once, under the first invariant that needs it), row 7
carries 287 lines, row 16 carries 197 and row 14 carries 157. That is the second half of P34 failing, three
times. What it shows is worth more than the half: **the tool gives the statement for nothing and the proof
for nothing less than before.** A declared invariant that an existing theorem already covers costs a line; one
that says something new about the bodies costs an induction over the accepted decisions, and twice it cost
reading a body again (`join_name_is_new`, `end_auction_events`).

The three refutations are findings about the document, not about the code. Rows 9 and 19 are false because
nothing makes a minted id new: a context whose id source repeats itself gives two players one id, and the
decider accepts. They hold of every history with fresh ids, which is an assumption about the context the
document does not state. Row 10 is false of an auction opened on a pack with no lots, as S7 found. The
application's generated test would meet row 10 (its seam has the empty pack) and would meet rows 9 and 19 one
time in a hundred (its id source hands out an old id that often).

One clash the first build of the `Prop`s found: a generated `Prop` wrote `decide (...)`, and in the namespace
of a decider `decide` is the decider. The tool now writes `Decidable.decide`.

## 8. Changes to the language repository

Before: 633 tests pass (469 + 164), run at 09:14. After: **647 pass (483 + 164)**. Nothing committed, nothing
packed, nothing installed. `BOARD.md`, `rfcs/0001-evidence/design-first-PROTOCOL.md`,
`rfcs/emlang-evidence/PLAN.md` and `rfcs/xmlang-0002-frontend-architecture.md` were not touched (their diffs
are byte-identical to the ones taken at 09:13). Only `Linting/EmAst.cs` names the YAML library, as before, and
the three new files of the library use no file, console, clock or random source (the test that reads the
sources for those names passes).

New: `src/emlang/Emlang/Lean/` (three files), `em lean` in `Emlang.Cli/Program.cs`,
`tests/Emlang.Tests/LeanTargetTests.cs`, two fixtures, one line each in `README.md` and `emlang-dialect.md`.

**What the library needed to be a good source for a second target: nothing had to change.** No line of
`EmParser.cs`, `EmTypes.cs`, `EmLifecycle.cs`, `EmInvariants.cs`, `Linting/` or `Predicates/` was edited. The
printer reads the syntax tree for what is written and where, and the model for what it means, and the two
were enough. What carried the target:

- the checked predicate (`EmHolds.Predicate`: every name resolved, every collection knowing whether it is a
  list, an optional or a map). The whole translation to a `Prop` is 152 lines because nothing is inferred;
- `EmLifecycle.IsTaken` and `Answer`: the matrix is about a dozen lines;
- `EmTypeSyntax.ParseProp` and `EmTypes`: a type is data, so spelling it for Lean is a `switch`;
- `Linter.Lint` as the gate: the tool refuses a document with a lint error and prints the findings.

What a second target had to work out for itself, and the library could offer (none of it was needed badly
enough to add today):

1. **Which decision model a slice is of.** A command has `LifecycleOf`; a slice has nothing. The printer
   derives it in about a dozen lines (the model of the slice's state element, of its command, or of the events its steps
   and tests name).
2. **The typed props of a step as it is written.** The syntax node has the annotation as text; the typed
   fields exist for the declared element (`EmElement.Fields`) and, per slice, in `EmSliceChain`, which has no
   initiators and no lifecycle keys. The printer parses each annotation again.
3. **What a value in a scenario IS.** The linter checks a value against its type; it does not hand back the
   reading (a text, a number, a case, a day, a fixture name). The C# generator has its reading and the Lean
   target now has another, about 30 lines. They agree on today's documents because the comparison and the scenarios
   say so, not by construction. This is the one place where two targets could drift silently, and the one I
   would move into the library first.
4. **`types:` in an order a target can emit.** A record may be declared before a record it holds. The printer
   sorts them.
5. `Answer` is null both where a command is taken and where nothing is declared; `IsTaken` tells them apart.

## 9. Departures, and what I could not do

- **Three design decisions were taken with lob-ap in view before either document ran** (fixtures as an
  obligation, the context as a parameter, one `em_model` per model in the tool). They are in `DEFINITION.md`.
  P30 measures what lob-ap needed after them.
- **P28's counting rule.** `DEFINITION.md` says "neither blank nor comment, counted by `scripts/loc.py`,
  which is first checked against S7's table". The check failed for the rule as I had written it: S7's 402, 82
  and 74 are reproduced only by a rule under which the lines of a comment block that spans several lines DO
  count (all ten of its files agree with that rule and with no other I tried). P28's threshold was set against
  numbers counted that way, so P28 is judged that way (127), and the strict count is given beside it (93). My
  own header comment in `Vocabulary.lean` is 20 of the 127 lines; I did not shorten it after seeing the number.
- **P31's first half** is reported by my definition of it (one text for both documents), which is stricter
  than "all six are proved".
- **The laws of order are not stated for a document that is monotone and has a picking event.** No document
  here is one.
- **An `x:` step that names a lifecycle rejection is no longer an error** (S7's departure, undone for lob-ap).
- **The YAML round trip is gone** (`Model.lean`, `scripts/EmitYaml.lean`), replaced by the matrix check and
  `scripts/DumpGenerated.lean`.
- **The tool's list of words Lean keeps is a list** (79 words). The elaborator asks Lean's own token table. A
  word missing from the tool's list shows as a parse error of Lean at that word.
- **The histories**: seed 1 and 4,000 histories were chosen when the recorder first ran, by the recorder's own
  count of decisions, before Lean read the file. The recorder's build output went to `out/runner/bin/` (the
  `Directory.Build.props` carried from S7), not to the artifacts path I passed.
- **The mutation table and the scenarios on the mutants** are carried from S7 and are outside PROTOCOL-4.
- **lob-ap has no bodies**, so its 78 scenarios are typed and unproved, and its three invariants are stated
  and unproved. Nothing about accounts payable was verified beyond the declaration.
- **A range is not yet a statement** in Lean, and a `derived:` prop is not yet an obligation.
- **Not mine, and noticed**: during the morning `local-nuget/` of the application gained 0.9.3 packages and its
  `src/`, `specs/` and `docs/` changed (other builders). I changed nothing there: every file of mine in that
  repository is under `prototypes/lean/s8-generated-bench/`, S7's sources have the sha256 they had
  (`out/s7-sources.sha256.before`), and nothing was committed in either repository.

## 10. Frankly

**Is a generated bench now cheap enough to keep beside a decider about money or authority?** Yes, and the
measurement that says so is P29, not the ones that failed. The document changed its whole type system between
S7 and today, and 139 theorems about the bodies did not notice: no line of three proof files moved. That is
what "generated" bought. A proof about a body depends on the body and on the vocabulary; when the vocabulary
is elaborated from the document the application builds from, a change of the document reaches the proofs only
where it changes what they are about.

What remains hand-written, per model: the context and its reference data (43 lines here), one line per fixture
(76), a line of glue, the bodies (318, about the size of the C# they follow), the glue of the comparison (some
60 lines of `Replay.lean` are this model's: JSON instances, the context of a decision, three lists of names),
and as many proofs as one wants. Per change of the model: the bodies that changed, and the proofs that
recorded what the old bodies did. Per change of the LANGUAGE: the notation, and a few lines of the printer.
The last one is the cost I would watch. Twice in two days the language grew (lifecycle keys, then types), and
twice the notation paid 400 lines. That is the price of a second implementation of the dialect's meaning, and
it is the same price the C# generator pays.

Four things I would say plainly to anyone who reads "generated" as "free":

1. **The statement is generated; the proof is not.** 19 invariants cost nothing to state and 864 lines to
   settle. The three that were false were cheap, and they were the most useful.
2. **The laws are about the Lean elaborator's dispatch**, as S7 said. They are tied to the C# generator by the
   matrix check (now mechanical, at every build, against the library both targets read) and by the comparison.
   An elaborator that agrees with the library on 196 cells is not thereby the C# generator.
3. **The bodies are still a port.** The comparison is the only thing between `Decider.lean` and
   `Decider.Impl.cs`: 414,745 decisions without a difference, 11 of 14 planted errors noticed. It is now cheap
   to run, because the application generates the histories and a recorder of 265 lines listens.
4. **The notation was a notation for these games.** A line-of-business document cost 266 lines and showed nine
   assumptions. It now covers two models, a model without phases, a lifecycle that goes back and an event that
   picks. A third document of a new shape will cost again, and less.

Would I keep it? For BlindBudet, as a thing run when the rules change: yes, now, because the cycle costs the
bodies and nothing else. For a decider about money or authority: yes, and I would start from the invariants
table, because writing "the winners are exactly the players at the best total" in the document and getting
back either a theorem or a 12-command game that breaks it is the service nothing else in the tool chain gives.

## 11. For the article

- The Lean model of the game used to be kept in step by hand, and most of the hand's work was copying the
  specification; now `em lean` prints the specification as a Lean document, and when the specification changed
  its whole type system, none of the 139 theorems about the game's rules had to be touched.
- The same tool printed an accounts-payable model nobody had written a line of code for, and Lean proved six
  laws about any code anyone could write for it, then named the five places where its lifecycle goes back on
  purpose; getting there showed nine things the notation had quietly assumed because every document so far
  had been a game.
- The application now generates random histories from its own specification; a recorder listened to four
  thousand of them, and the Lean model agreed with the running C# on every one of 414,745 decisions, decimals
  with 28 digits included.
- Nineteen invariants written as sentences with a predicate each came out as nineteen Lean statements for
  nothing; sixteen are now theorems about every reachable state and three are false, each refuted by a short
  game, two of them because nothing in the specification says that a new id is new.
- Stating was free and proving was not: the thirteen invariants that said something the old theorems did not
  cover cost 641 lines of new proof, and twice the proof had to go back and read the code it was about.
