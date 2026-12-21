# A. Step 1 on the language side: the lifecycle is declared

2026-12-20. Repository `C:\code\GitHub\xmlang`. Nothing committed, pushed, packed or versioned; no global tool touched. The owner's four uncommitted files (`BOARD.md`, `rfcs/0001-evidence/design-first-PROTOCOL.md`, `rfcs/emlang-evidence/PLAN.md`, `rfcs/xmlang-0002-frontend-architecture.md`) are byte for byte as they were (`git diff --stat` on them: 42 insertions, 45 deletions, before and after).

`dotnet test -m:1` for the whole repository: **194 passed, 0 failed, 0 skipped** (Emlang.Tests 107, Xmlang.Tests 87).

## 1. What changed, file by file

22 tracked files changed (+1 268, −318 lines) and 8 files are new (2 075 lines). Lines are `wc -l`, before from `git show HEAD:<file>`.

| File | Before | After | What |
| --- | ---: | ---: | --- |
| `src/emlang/Emlang/Linting/EmAst.cs` | 426 | 545 | Reads `absent:`, `during:`, `otherwise:`, `enters:` beside `props:` on any element, with line and column, as a name, a list or a mapping (`EmLifecycleEntry`). Any other key is still `unknown key`. `EmNames.EnumValues` moved here (one copy for linter and model parser) |
| `src/emlang/Emlang/Linting/Lifecycle.cs` | new | 802 | `LifecycleAnalysis`: models, positions, commands, events, the nine rules. `EmLifecycles.Of` gives the same as data |
| `src/emlang/Emlang/Linting/EmMatrix.cs` | new | 105 | `em matrix` as a library function (so it is tested without the CLI) |
| `src/emlang/Emlang/Linting/Linter.cs` | 373 | 355 | Nine severities added, `em-phase-transition-uncovered` and its 20 lines removed, the early return in `LintDecision` removed |
| `src/emlang/Emlang/Linting/EmFormatter.cs` | 125 | 140 | Keeps the keys on the side of `props:` they were written on; scalar, flow list or flow mapping |
| `src/emlang/Emlang/EmLifecycle.cs` | new | 61 | Public model: `EmLifecycle` (positions, `Absent`, commands, events), `EmCommandLifecycle` (`During`, `Otherwise`, `OtherwiseIn`, `Refusal(position)`), `EmEventLifecycle`, `Answer(command, position)` |
| `src/emlang/Emlang/EmParser.cs` | 276 | 447 | `EmSpec.Lifecycles`, `LifecycleOf(command)`, `During(command)`; rejections named by the lifecycle become `x` elements; a key on the wrong element or in a test throws `FormatException` with its line |
| `src/emlang/Emlang.Cli/Program.cs` | 355 | 374 | `em matrix <file>` |
| `src/xmlang/Xmlang/XmLinter.cs` | 385 | 399 | `xm-command-phase-mismatch` uses a declared `during:` where there is one, scenarios otherwise |
| `src/xmlang/Xmlang.Cli/Program.cs` | 33 | 43 | Prints the model parser's refusal instead of a stack trace |
| `emlang-dialect.md` | 101 | 231 | Rewritten: see section 7 |
| `README.md` | 120 | 120 | One line: `em matrix` in the CLI list |
| `xmlang-spec.md` | 430 | 430 | One row: `xm-command-phase-mismatch` |
| `rfcs/0001-evidence/lob-ap.em.yaml` | 1 525 | 1 599 | Lifecycle of both models declared (section 4) |
| `src/samples/RequestSample/Specs/time-off.em.yaml` | 158 | 224 | Brought to the dialect, lifecycle included (section 5) |
| `src/samples/RequestSample/Specs/time-off.xm.yaml` | 109 | 111 | Only what the em change forces: `status` to `phase` (4 places), the split slice in two journeys |
| `src/samples/RequestSample/Domain/Decider.cs`, `State.cs`, `Web/Program.cs`, `README.md` | 138, 26, 62, 145 | 173, 29, 62, 148 | The C# follows the spec: guard on the position first, then the body. Builds (`dotnet build src/samples/RequestSample`: 0 warnings, 0 errors) |
| `tests/Emlang.Tests/LifecycleTests.cs` | new | 845 | 42 test methods: every rule with a passing and a failing document, the two counterexamples, the matrix, the parser |
| `tests/Emlang.Tests/DialectExampleTests.cs` | new | 70 | The dialect text against the code: its yaml parses, its lint table lists exactly `Linter.Severities`, its element table lists exactly the keys the parser reads |
| `tests/Emlang.Tests/fixtures/ring.em.yaml`, `backwards.em.yaml` | new | 46, 71 | Copied unchanged from `prototypes/lean/s1-em-check/ring/` |
| `tests/Emlang.Tests/LintingTests.cs`, `FormatterTests.cs` | 330, 178 | 399, 244 | `Clean` carries its lifecycle; tests for the removed early return; formatter keeps the keys |
| `tests/Xmlang.Tests/DocumentsTests.cs` | new | 75 | lob-ap and time-off held to both linters; both readers of the keys read the same |
| `tests/Xmlang.Tests/EmParserTests.cs`, `XmLinterV06Tests.cs` | 177, 292 | 321, 310 | The model, the refusals, the declared `during:` in xm |
| `tests/Xmlang.Tests/Snapshots/ApprovalTests.EmSpecShape.verified.txt` | 351 | 361 | The one snapshot that changed |

## 2. The rules

Nine new, with id and severity as in DESIGN.md. One example message each, as the linter prints it.

| Rule | Severity | Example |
| --- | --- | --- |
| `em-lifecycle-missing` | error | `command 'StartGame' of 'Game' has no `during:`; every command of a model with phases says in which positions it is taken` |
| `em-lifecycle-unknown` | error | `` `during:` of command 'StartGame' names 'lounge', which is not a position of 'Game' (absent, lobby, started)`` |
| `em-lifecycle-model` | error | `the decision tests of command 'StartGame' give different states (Game, Match); a command is of exactly one decision model` |
| `em-scenario-contradicts-lifecycle` | error | `test "cannot start twice": 'StartGame' is not taken in 'started', where the lifecycle answers 'GameAlreadyStarted'; the test expects 'GameNotFound'` |
| `em-during-uncovered` | error | `command 'StartGame' is taken in 'lobby' and no success scenario shows it there` |
| `em-fold-contradicts-lifecycle` | error | `fold test "a started game" pins 'Game' in phase 'lobby', and its events lead to 'started': the last of them to enter a phase is 'GameStarted'` |
| `em-fold-unproducible` | error | `fold test "a started game" cannot be produced: at event 1 of 2, 'GameStarted' is written by 'StartGame', which is not taken in 'absent' (during: lobby)` |
| `em-phase-unreachable` | error | `phase 'started' of 'Game' is reached by no walk from absent: no command taken in a position that is reached writes an event that enters it` |
| `em-phase-no-way-out` | warning | `phase 'open' of 'Shop' has no way out: a command is taken there, and no terminal phase (one where no command is taken) can be reached from it` |

Other messages of the same rules: `state 'Game' has no `absent:` rejection, and 1 of its commands is not taken in absent (StartGame)`; `command 'StartGame' is not taken in started and has no `otherwise:` rejection to answer there`; `` `enters:` belongs on an event; it is written on command 'StartGame'``; `` `during:` is written on command 'StartGame' inside test "game starts from the lobby"; lifecycle keys belong in steps, never in a test``; `'StartGame' is taken in 'lobby', and the test expects 'GameAlreadyStarted', the rejection the lifecycle answers with where the command is not taken`; `fold test "a cancelled order is refunded" cannot be produced: at event 2 of 2, 'CancelOrder' is taken in 'open', and none of its success scenarios writes 'RefundIssued' and the events after it as one step`.

**Retired:** `em-phase-transition-uncovered`. The linter now has 23 rules (14 old, 9 new). No other old rule was removed: none became redundant (`em-state-phase-without-fold` asks whether a fold test pins a given phase, which the declaration does not answer).

**Changed: the early return in `LintDecision` is removed**, and the dialect text now says what holds (rule 5 of "Decision models"). Every state a decision test gives is held to `em-state-without-fold` and `em-state-phase-without-fold`; a test that gives exactly one state is held to `em-then-outside-query` whether or not a stray event stands beside it. Why remove and not document: the text and RFC emlang-0002 state the rules for every decision test, and an author who fixed the first finding got two new ones on the same test. Check against the Lean rewrite of 19 December (S1, column "Lean, dialect text"): `fixtures/query` now gives 6 `em-then-outside-query` and 3 `em-state-without-fold` (Lean: 6 and 3; old linter: 5 and 1), the old `time-off` gives 4 and 4 (Lean: 4 and 4; old linter: 3 and 3), `fixtures/fold-shape` gives 8 `em-fold-shape` (Lean: 8).

**Added after the coordinator's message: `otherwise:` may be a mapping** from position to rejection name (`otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }`). Carried through `EmAst` (`EmLifecycleEntry.ByPosition`), `EmParser` (`EmCommandLifecycle.OtherwiseIn`, `Refusal(position)`, `EmLifecycle.Answer`), the formatter (flow mapping), the matrix (one name per cell), the dialect text and the linter:

- `em-lifecycle-unknown`: `` `otherwise:` of command 'PlaceBid' has the key 'absent', which is not a position of 'Game' other than absent (lobby, started, ended)``; `` `otherwise:` of command 'PlaceBid' names a rejection for 'started', a position in which the command is taken``; `` `otherwise:` of command 'PlaceBid' is neither one rejection name nor a mapping from position to rejection name`` (a value that is no name, and still `otherwise: [X]`).
- `em-lifecycle-missing`: `command 'PlaceBid' is not taken in ended, and its `otherwise:` names no rejection for it`.
- `em-scenario-contradicts-lifecycle`, per position: `test "a bid after the end is too late": 'PlaceBid' is not taken in 'ended', where the lifecycle answers 'AuctionAlreadyEnded'; the test expects 'AuctionNotStarted'`. In a taken position every value of the mapping is a lifecycle rejection of the command.
- 13 test cases for it (a clean three-phase document, six failing shapes, both scenario directions, matrix, formatter, parser, model parser with parity).

## 3. The two counterexamples

Both linted clean on 19 December under `em` 0.5.0 with no rule ignored (`OK (no issues found)`). They are now fixtures, copied unchanged; neither has a `phase` prop, so their positions are `absent` and `present`. Exact output of the new linter:

```
ring.em.yaml: 3 issue(s) found
----------------------------------------
ring.em.yaml:36:9: error: state 'Game' has no `absent:` rejection, and 1 of its commands is not taken in absent (SubmitGuess) [em-lifecycle-missing]
ring.em.yaml:36:9: error: 'Game' never leaves absent: no command that writes an event is taken there, so no history of it can begin [em-phase-unreachable]
ring.em.yaml:42:13: error: fold test "a guess gives a game" cannot be produced: at event 1 of 1, 'GuessSubmitted' is written by 'SubmitGuess', which is not taken in 'absent' (during: present) [em-fold-unproducible]
----------------------------------------
Summary: 3 error(s), 0 warning(s)
```

```
backwards.em.yaml: 6 issue(s) found
----------------------------------------
backwards.em.yaml:52:9: error: state 'Game' has no `absent:` rejection, and 2 of its commands are not taken in absent (OpenGame, SubmitGuess) [em-lifecycle-missing]
backwards.em.yaml:19:13: error: test "a game is opened": 'OpenGame' succeeds in 'absent', a position outside its `during:` (present) [em-scenario-contradicts-lifecycle]
backwards.em.yaml:9:9: error: command 'OpenGame' is taken in 'present' and no success scenario shows it there [em-during-uncovered]
backwards.em.yaml:52:9: error: 'Game' never leaves absent: no command that writes an event is taken there, so no history of it can begin [em-phase-unreachable]
backwards.em.yaml:58:13: error: fold test "an opened game is a game" cannot be produced: at event 1 of 1, 'GameOpened' is written by 'OpenGame', which is not taken in 'absent' (during: present) [em-fold-unproducible]
backwards.em.yaml:65:13: error: fold test "a guess before the opening" cannot be produced: at event 1 of 2, 'GuessSubmitted' is written by 'SubmitGuess', which is not taken in 'absent' (during: present) [em-fold-unproducible]
----------------------------------------
Summary: 6 error(s), 0 warning(s)
```

Two tests go one step further, because five of the six findings on `backwards` only say "nothing is declared yet":

- `backwards` with its lifecycle written down (`during: absent` and an `otherwise:` on `OpenGame`, `absent:` on the state) keeps **exactly one** finding, the one the document was built to show: `fold test "a guess before the opening" cannot be produced: at event 1 of 2, 'GuessSubmitted' is written by 'SubmitGuess', which is not taken in 'absent' (during: present)`.
- The ring cannot be rescued by a declaration. `during: [absent, present]` on its one command silences the three findings and raises `command 'SubmitGuess' is taken in 'absent' and no success scenario shows it there`. The author has to show a history that begins.

## 4. Before and after, document by document

"Old" is the installed `em` 0.5.0 with `lint: ignore: []` passed by `-c`. "New" is the linter built from source, same config.

| Document | Old linter | New linter, document as it was | New linter, document as it is now |
| --- | --- | --- | --- |
| `rfcs/0001-evidence/lob-ap.em.yaml` | 0 errors, 155 warnings (117 `em-phase-transition-uncovered`, 38 `em-view-prop-untraced`) | 23 errors (17 `em-lifecycle-missing`, 3 `em-fold-unproducible`, 1 each of `em-during-uncovered`, `em-scenario-contradicts-lifecycle`, `em-phase-unreachable`), 38 warnings | **0 errors**, 38 warnings (`em-view-prop-untraced`, about projections, untouched) |
| `lob-ap.xm.yaml` against it | OK | | OK (no issues found) |
| `src/samples/RequestSample/Specs/time-off.em.yaml` | 10 errors, 9 warnings | 16 errors, 9 warnings | **OK (no issues found)** |
| `time-off.xm.yaml` against it | 1 error, 2 warnings, 1 info | | 1 error, 1 warning (see section 9) |
| `ring.em.yaml` | OK | 3 errors | unchanged on purpose |
| `backwards.em.yaml` | OK | 6 errors | unchanged on purpose |
| kvissig `blindbudet.em.yaml` | 0 errors, 19 warnings (11 + 8) | | in `kvissig-work`, annotated by the other builder: 0 errors, 8 warnings |
| kvissig `mer-eller-mindre.em.yaml` | 0 errors, 25 warnings (15 + 10) | | 0 errors, 10 warnings |
| kvissig `tank-till-tusen.em.yaml` | 0 errors, 18 warnings (11 + 7) | | 0 errors, 7 warnings |

The six errors on the unannotated lob-ap that are not "missing" all come from `Supplier`, the model without a `phase` prop, where the default (`during: present`) already says something and `CreateSupplier` contradicts it.

### lob-ap: the matrix

Before (the new `em matrix` on the document as it was; `Invoice` only): `16 commands x 10 positions = 160 cells: 0 taken, 0 refused, 160 not declared; 30 have a scenario, 130 have none`. The old rule reported 117 of those 130 (it did not count the absent column). This is the same count as the Lean spike S5: 130 of 160.

After:

```
Supplier
  command            | absent               | present
  -------------------+----------------------+----------------------------
  CreateSupplier     | taken (1)            | DuplicateSupplierNumber (1)
  UpdateSupplier     | SupplierNotFound (1) | taken (1)
  DeactivateSupplier | SupplierNotFound     | taken (1)
  ReactivateSupplier | SupplierNotFound     | taken (1)
  4 commands x 2 positions = 8 cells: 4 taken, 4 refused, 0 not declared; 6 have a scenario, 2 have none

Invoice
  command            | absent          | draft                   | submitted              | onHold               | approved                | rejected             | scheduled            | paid                   | voided               | discarded
  -------------------+-----------------+-------------------------+------------------------+----------------------+-------------------------+----------------------+----------------------+------------------------+----------------------+---------------------
  DraftInvoice       | taken (1)       | InvoiceAlreadyExists    | InvoiceAlreadyExists   | InvoiceAlreadyExists | InvoiceAlreadyExists    | InvoiceAlreadyExists | InvoiceAlreadyExists | InvoiceAlreadyExists   | InvoiceAlreadyExists | InvoiceAlreadyExists
  EditDraft          | InvoiceNotFound | taken (1)               | InvoiceNotDraft (1)    | InvoiceNotDraft      | InvoiceNotDraft         | InvoiceNotDraft      | InvoiceNotDraft      | InvoiceNotDraft        | InvoiceNotDraft      | InvoiceNotDraft
  DiscardDraft       | InvoiceNotFound | taken (1)               | InvoiceNotDraft (1)    | InvoiceNotDraft      | InvoiceNotDraft         | InvoiceNotDraft      | InvoiceNotDraft      | InvoiceNotDraft        | InvoiceNotDraft      | InvoiceNotDraft
  SubmitInvoice      | InvoiceNotFound | taken (1)               | InvoiceNotDraft        | InvoiceNotDraft      | InvoiceNotDraft         | InvoiceNotDraft      | InvoiceNotDraft      | InvoiceNotDraft        | InvoiceNotDraft      | InvoiceNotDraft
  WithdrawSubmission | InvoiceNotFound | InvoiceNotSubmitted     | taken (1)              | InvoiceNotSubmitted  | InvoiceNotSubmitted (1) | InvoiceNotSubmitted  | InvoiceNotSubmitted  | InvoiceNotSubmitted    | InvoiceNotSubmitted  | InvoiceNotSubmitted
  ReopenInvoice      | InvoiceNotFound | InvoiceNotRejected      | InvoiceNotRejected     | InvoiceNotRejected   | InvoiceNotRejected      | taken (1)            | InvoiceNotRejected   | InvoiceNotRejected     | InvoiceNotRejected   | InvoiceNotRejected
  ApproveInvoice     | InvoiceNotFound | InvoiceNotSubmitted (1) | taken (1)              | InvoiceNotSubmitted  | InvoiceNotSubmitted     | InvoiceNotSubmitted  | InvoiceNotSubmitted  | InvoiceNotSubmitted    | InvoiceNotSubmitted  | InvoiceNotSubmitted
  RejectInvoice      | InvoiceNotFound | InvoiceNotSubmitted     | taken (1)              | InvoiceNotSubmitted  | InvoiceNotSubmitted     | InvoiceNotSubmitted  | InvoiceNotSubmitted  | InvoiceNotSubmitted    | InvoiceNotSubmitted  | InvoiceNotSubmitted
  ApproveInvoices    | InvoiceNotFound | InvoiceNotSubmitted     | taken (1)              | InvoiceNotSubmitted  | InvoiceNotSubmitted     | InvoiceNotSubmitted  | InvoiceNotSubmitted  | InvoiceNotSubmitted    | InvoiceNotSubmitted  | InvoiceNotSubmitted
  HoldInvoice        | InvoiceNotFound | InvoiceNotHoldable      | taken (1)              | InvoiceNotHoldable   | taken (1)               | InvoiceNotHoldable   | InvoiceNotHoldable   | InvoiceNotHoldable (1) | InvoiceNotHoldable   | InvoiceNotHoldable
  ReleaseHold        | InvoiceNotFound | InvoiceNotOnHold        | InvoiceNotOnHold       | taken (1)            | InvoiceNotOnHold (1)    | InvoiceNotOnHold     | InvoiceNotOnHold     | InvoiceNotOnHold       | InvoiceNotOnHold     | InvoiceNotOnHold
  SchedulePayment    | InvoiceNotFound | InvoiceNotApproved      | InvoiceNotApproved (1) | InvoiceNotApproved   | taken (1)               | InvoiceNotApproved   | InvoiceNotApproved   | InvoiceNotApproved     | InvoiceNotApproved   | InvoiceNotApproved
  ExecutePaymentRun  | InvoiceNotFound | InvoiceNotScheduled     | InvoiceNotScheduled    | InvoiceNotScheduled  | InvoiceNotScheduled     | InvoiceNotScheduled  | taken (1)            | InvoiceNotScheduled    | InvoiceNotScheduled  | InvoiceNotScheduled
  ReversePayment     | InvoiceNotFound | InvoiceNotPaid          | InvoiceNotPaid         | InvoiceNotPaid       | InvoiceNotPaid          | InvoiceNotPaid       | InvoiceNotPaid (1)   | taken (1)              | InvoiceNotPaid       | InvoiceNotPaid
  VoidInvoice        | InvoiceNotFound | InvoiceNotVoidable (1)  | InvoiceNotVoidable     | InvoiceNotVoidable   | taken (1)               | InvoiceNotVoidable   | taken (1)            | InvoiceNotVoidable (1) | InvoiceNotVoidable   | InvoiceNotVoidable
  RemindApprovers    | InvoiceNotFound | InvoiceNotSubmitted     | taken (1)              | InvoiceNotSubmitted  | InvoiceNotSubmitted     | InvoiceNotSubmitted  | InvoiceNotSubmitted  | InvoiceNotSubmitted    | InvoiceNotSubmitted  | InvoiceNotSubmitted
  16 commands x 10 positions = 160 cells: 18 taken, 142 refused, 0 not declared; 28 have a scenario, 132 have none
```

In numbers:

- **74 lines added, 0 removed**: 50 key lines (17 commands with `during:` and `otherwise:`, 14 `enters:`, 2 `absent:`), 14 comment lines for decisions, 8 lines of header, 2 lines of `props` in two scenarios. The three other supplier commands say nothing: the default is `present`.
- **Cells closed by declaration: 130** in `Invoice` (the 117 the old rule reported and 13 in the absent column), and 2 in `Supplier`. All 168 cells of the document are answered; no scenario was added.
- The cells through which a body that passed all 54 tests paid a voided invoice (S5, I4) are now `SubmitInvoice` in `voided`: `InvoiceNotDraft`, and `ExecutePaymentRun` in `voided`: `InvoiceNotScheduled`. A test pins both.
- `HoldReleased` has `enters: [submitted, approved]`; the fold test that pins `submitted` after a release passes because `submitted` is one of the two.
- **Decisions taken: 7**, marked by six `# DECISION:` comments (the comment on `RemindApprovers` carries two).

| # | Cell rule | Decided | Why |
| --- | --- | --- | --- |
| 1 | `DraftInvoice` on an invoice that exists | `InvoiceAlreadyExists` (new name, declared by naming) | The slice names no rejection for it. S5's body chose `ConcurrentEdit`, which elsewhere is the body's version guard |
| 2 | `ApproveInvoices` in a wrong phase | `InvoiceNotSubmitted` | Each selected invoice is decided like `ApproveInvoice` |
| 3 | `ExecutePaymentRun` on an invoice that is not scheduled | `InvoiceNotScheduled` (new name) | `NoPaymentsDue` must stay the body's answer, and rule 6 forbids a name being both |
| 4 | `RemindApprovers` outside `submitted` | `InvoiceNotSubmitted` | `NothingStale` must stay the body's answer, same reason |
| 5 | `RemindApprovers` on the empty state | `InvoiceNotFound` | The model's `absent:`; the fixed guard order leaves no other choice |
| 6 | Test `empty selection is rejected` gave the empty state and expected `NothingSelected` | The test now gives a submitted invoice | In `absent` the guard answers `InvoiceNotFound` before the body runs |
| 7 | Test `nothing due means no run` gave the empty state and expected `NoPaymentsDue` | The test now gives a scheduled invoice that is not due | Same |

Not counted as decisions, because the document said it: every other `during:` and `otherwise:` (the header diagram and the names of the rejections), every `enters:` (the fold tests), and `CreateSupplier` in `present`: `DuplicateSupplierNumber` (a scenario shows exactly that). The last has a consequence worth knowing: by rule 6 a body can no longer return `DuplicateSupplierNumber` for the tenant-wide uniqueness check the comment in the slice describes.

## 5. The sample (`src/samples/RequestSample`)

`time-off.em.yaml` had 10 errors under the old linter. It now lints clean: the slice with two commands is split in two, the view `State / Request` became the decision model `s: Request` with a `phase` prop and four fold tests, events carry their actor prop, and the lifecycle is declared (4 commands by 5 positions = 20 cells: 4 taken, 16 refused; 6 have a scenario). Two refusal scenarios were added as illustrations, one for `absent:` and one for `otherwise:`.

The C# took little, so it follows: `RequestStatus` became `RequestPhase` with `NotCreated` for `absent`; `Decide` dispatches every command on the phase first and lists every enum member; the bodies have no guard on absent or on the phase left; `Evolve` sets the phase each event's `enters:` declares; the rejection names are the spec's. It is hand-written (the sample has no generator) in the shape a generator derives. It builds with 0 warnings.

## 6. The xm side

Only `xm-command-phase-mismatch` reads which phases a command is live in. Where the command's model declares its `during:`, the declaration decides, and the message says so (`surface 'S' offers 'ApproveInvoice' during 'open', where the Event Model does not take it (during: paid)`); where it declares none, the old inference from success scenarios remains. With a declaration the check is also per model: only the surface's phases of the command's own model are compared. The row of `xmlang-spec.md` for that rule was changed to say this. `EmSpec` gained `LifecycleOf`, `During` and, through `EmLifecycle.Answer(command, position)`, the rejection that answers a command in a position: the datum an interpreter needs for "disabled, and why", without reading scenarios. Nothing else in xm was changed. The three game xm documents give the same summary under the old and the new `xm` (0 errors, 4 warnings, 3 info each).

## 7. The dialect text

`emlang-dialect.md` describes the language as it is: elements as the parser reads them, the decider rules, a new section "The lifecycle" (positions, the four keys, ten rules, histories, what a generator derives, the matrix), the lint table of 23 rules, the CLI. One paragraph says what changed on 2026-12-20. The migration guide and the changelog are gone.

Drift fixed: the element table listed `trg:`/`trigger:` and `err:`/`exception:` (both are parse errors) and missed `t:`/`translator:` and `rej:`/`rejection:`; the lint table listed `orphan-exception` (it is `orphan-rejection`) and `em-legacy-trigger` (it does not exist). A test in `LintingTests` ignored the non-existent `em-legacy-trigger` and so tested nothing; it now ignores a real rule.

So that the text cannot drift again without a red test: `DialectExampleTests` reads `emlang-dialect.md` and checks that its yaml parses, that its lint table and `Linter.Severities` are the same set with the same severities, that every key of its element table is read, and that the four dropped keys are parse errors.

## 8. Decisions DESIGN.md did not settle, and where it was wrong or unworkable

Settled, and written into the dialect text:

1. **"No `enters`: the phase stays as it is" is undefined in `absent`.** A model with phases would start in no phase, and then every phase is trivially reachable. New rule 9: a command of a model with phases that is taken in `absent` must write an event that declares `enters:` (`em-lifecycle-missing`). The coordinator reports this will be added to DESIGN.md.
2. **Who refuses a misplaced key.** The brief says the parsers refuse it; DESIGN.md's table gives it to the linter. `EmAst` records the key wherever it is written and `em lint` refuses it as `em-lifecycle-unknown` with line and column: a parse error would stop at the first one and hide every other finding, which is the fault the Lean spike found in the old linter. `EmParser`, which has no findings channel, throws a `FormatException` with the line, and `xm lint` prints it.
3. **A state with props that pins no phase** (in a model with phases) is "somewhere other than absent" and counts for no position. It is not an error; `em-during-uncovered` says how many success scenarios it disregarded for that reason. An application whose generator builds the state from the given props may want this to be an error. It did not occur in any document.
4. **An event written in several slices** (lob-ap's `InvoiceApproved`, by two commands) may repeat `enters:` and the values must agree (`em-lifecycle-unknown`). An event with `enters:` written by commands of two models is refused (`em-lifecycle-model`): with dynamic consistency boundaries one event can be in two queries, and `enters:` cannot say whose phase it means.
5. **Which command an event belongs to**: the one it follows in its slice. An event before the slice's command is an input of the slice (lob-ap has two) and is not written there.
6. **`em-phase-unreachable` also covers `present`.** DESIGN.md says "a phase"; the ring has no phases, and "this model never leaves absent" is its whole defect.
7. **`em-phase-no-way-out` does not apply to a model without phases.** `Supplier` is master data and never ends.
8. **`em-fold-contradicts-lifecycle`** is also reported when the walk ends in a list (`enters: [a, b]`) and the fold pins a third phase. DESIGN.md says "one definite phase".
9. **What a step is, for `em-fold-unproducible`**: the event list of one success scenario of the command (without one, the events after it in its slice), where a run of one event type may be longer or shorter. Events written only by commands of other models are passed over; an event no command writes is refused. This is the Lean spike's "weak" property plus positions. It accepts all 31 fold tests of lob-ap and the three annotated game specs. It rejects the two orders the spike's mutation table named as the ones weak could not see, checked on scratch copies: `[InvoiceDrafted, InvoiceApproved, InvoiceSubmitted]` in lob-ap (`at event 2 of 3, 'InvoiceApproved' is written by 'ApproveInvoice', which is not taken in 'draft' (during: submitted)`) and `[AuctionOpened, AuctionStarted, PlayerJoined, BidPlaced]` in blindbudet (`at event 3 of 4, 'PlayerJoined' is written by 'JoinAuction', which is not taken in 'started' (during: lobby)`).
10. **The walks are not derived from a declaration known to be wrong.** After an unknown position, an unreadable key or a command of no single model, the linter reports that and skips `em-phase-unreachable`, `em-phase-no-way-out` and `em-fold-unproducible` for the model. Without this an unannotated lob-ap gave one finding per phase and per fold test on top of the 16 that matter.
11. **`absent` and `present` as phase values, and a `phase` prop without an enum note**, are `em-lifecycle-unknown`.
12. **`em-fold-unproducible` is applied to fold tests only. This is deliberate** (the coordinator asked). DESIGN.md's rule is about a fold test's list, and a projection test's `given` is not one history: it interleaves instances (lob-ap's supplier directory gives two `SupplierCreated` for two suppliers) and often several models. Walking it needs the identity props to split the list per instance, which no rule reads today. So a projection test that gives the ended event alone passes, and so does one with a join after the start: the same swap that the rule refuses in a fold test of blindbudet is accepted in its projection test `shows who has bid and who is still pending` (checked on a scratch copy). It is a reasonable next rule, not an oversight.

Where DESIGN.md was wrong, unworkable, or has a consequence it does not state:

- **`otherwise:` as one name per command was too coarse**, as the coordinator's message says and as the game matrices show (`AuctionNotStarted` in `ended`). Fixed by the mapping. lob-ap did not need it: its names are of the form "not X", which is true everywhere outside X.
- **Rule 6 and the fixed guard order reach into existing scenarios.** A scenario on the empty state that expects a rejection of the body (`NothingSelected`, `NoPaymentsDue`) cannot be kept: in `absent` the guard has already answered. DESIGN.md's rule 8 ("existing scenarios may stay; they must agree") reads as if agreement were the normal case; in lob-ap 2 of 14 refusal scenarios in a refused position did not agree and had to be moved, and both moves are a change of meaning ("nothing is due" is now said about an invoice, not about no invoice).
- **Rule 6 makes names exclusive per command, and that forces new vocabulary.** A command cannot use one name both for "wrong phase" and for a refusal of its body, so `ExecutePaymentRun` needed `InvoiceNotScheduled` beside `NoPaymentsDue`. Two commands may share a name; the text now says so.
- **`em-during-uncovered` as an error has a cost DESIGN.md does not mention**: a command cannot be "taken" in a position only to be refused there by its body, because every position in `during:` needs a success scenario. That is right, but it is why decisions 6 and 7 could not be avoided by widening `during:`.
- **The default `during: present` makes every document without phases fail until its opening command says `during: absent`** (`backwards` gets four findings from the default alone). Correct by the rules; noisy on first contact.
- DESIGN.md does not say what `em matrix` prints for a cell the document does not declare. It prints `?`, followed by what scenarios show there, so the command is useful on a half-annotated document.

## 9. Smoke test on the application's specs (read-only)

`C:\code\GitHub\kvissig-work\specs\*.em.yaml` at 19:24, files last written 19:18. Not edited.

| Spec | Keys | New linter | Matrix |
| --- | ---: | --- | --- |
| blindbudet | 25 | 0 errors, 8 warnings (`em-view-prop-untraced`) | 7 commands x 4 positions = 28 cells: 7 taken, 21 refused, 0 not declared; 14 have a scenario, 14 have none |
| mer-eller-mindre | 33 | 0 errors, 10 warnings | 9 x 4 = 36 cells: 9 taken, 27 refused, 0 not declared; 16 have a scenario, 20 have none |
| tank-till-tusen | 25 | 0 errors, 7 warnings | 7 x 4 = 28 cells: 7 taken, 21 refused, 0 not declared; 14 have a scenario, 14 have none |

The old linter gave 11, 15 and 11 `em-phase-transition-uncovered` on these specs. Now all 92 cells are answered and 48 of them by declaration alone.

**The two builders read DESIGN.md the same way**: no finding of any lifecycle rule on any of the three, including the two rules I added (an `enters:` on the opening event; every `during:` position with a success scenario) and the walk over steps of several events (`RevealLot`, `ScoreRound`: six success scenarios each, with runs of `RoundScored`). The specs do not use the `otherwise:` mapping yet (0 occurrences); their matrices show the case it was added for, for example `PlaceBid` in `ended`: `AuctionNotStarted`. Their fold tests list `LobbyOpened, PlayerJoined, GameStarted, ...` and are all producible from `absent`.

## 10. Tests and snapshots

| | Before | After |
| --- | --- | --- |
| Emlang.Tests | 31 tests: 25 passed, **6 failed** on this machine | 107 passed |
| Xmlang.Tests | 69 passed | 87 passed |
| Total | 100 (94 passed) | 194 passed, 0 failed, 0 skipped |

The six failures before were not caused by anything in this run and are fixed: `LintingTests.cs` is checked out with CRLF on Windows (`core.autocrlf=true`), its raw string literal therefore held `\r\n`, and six tests replaced fragments written with `\n`, so the replacement silently did nothing. CI runs on Linux and never saw it. The document is now normalized once (`ReplaceLineEndings("\n")`), and the new tests fail loudly if a fragment to replace is not there.

Snapshots: **1 changed, 0 added** (`ApprovalTests.EmSpecShape.verified.txt`, +10 lines: `Lifecycles` with the fixture's one model and its positions). The eight spec-example snapshots and the two lint-report snapshots are unchanged.

Existing tests changed deliberately: `Clean` in `LintingTests` (it now declares its lifecycle, and its third rejection is `GameAlreadyStarted` instead of a second `GameNotFound`); six tests adjusted to it (the anchor of three mutations, two expectations that now also see a lifecycle finding, the retired rule's test replaced); the vacuous `Ignored_rules_are_dropped`.

## 11. What I could not do, or did not

- **Two parsers remain.** `EmAst` (strict, with positions) and `EmParser` (lenient, for xm) both read the four keys. A test holds their reading of lob-ap, time-off, the two counterexamples and a mapping document equal, but it is two implementations. Putting `EmParser` on top of `EmAst` would change what xm accepts, which was out of bounds.
- **`time-off.xm.yaml` still has one error**, `xm-surface-without-view` on `SubmitForm`, as before this run. It is an experience judgment (which view a blank form composes), not a consequence of the lifecycle. Its one `xm-command-trigger-mismatch` disappeared with the split slice.
- **The sample's README** still claims a generator, approval tests and a Razor interpreter the sample does not have. I changed only the spec excerpt and the rejection names.
- **RequestSample references the NuGet package `Xmlang 0.6.0`**, not the source. Its `Program.cs` only parses the xm document, so it runs; it does not exercise the new parser.
- **No instance identity.** A fold test `[InvoiceDrafted, InvoiceDrafted]` is accepted, because a run of one event type may be of any length (that is what lets `RoundScored` appear once per player). Telling "once per player" from "the command issued twice" needs the identity props.
- **The 38 `em-view-prop-untraced` warnings on lob-ap** are untouched.
- **`em fmt` drops comments**, as before; run on lob-ap it would lose the `# DECISION:` marks. Its output keeps all 50 keys and lints the same (checked).
- The installed global tools (`em` 0.5.0, `xm`) are the old ones; kvissig's generator and its `.emlang.yaml` (which ignores the retired rule by id) are not mine to change. The dialect's frontmatter still says `release: emlang-v0.5.0`.
- CI was not run; it builds with .NET 10 on Linux, and I built with the 11.0.101 SDK on Windows.

## 12. For the article

What surprised me is how little the declaration costs against what it settles: 50 key lines in a 1 525-line document answered 130 cells that 54 tests had left to whoever wrote the body, and no scenario had to be added. What it made trivially checkable is exactly the property the Lean spike concluded could not be stated the day before: "the phase each decision needs is the phase the history has reached" is now a forty-line walk, because an event finally says where it leads, and the two documents that linted clean on 19 December are refused by name, one of them by a declaration no author can write without also showing a history that begins. A reader would not expect the declaration to argue with the examples, but it did: two of lob-ap's scenarios expected a rejection of the body on an invoice that does not exist, and with the guard order fixed that answer cannot occur, so the examples had been describing a decider nobody could generate. The second thing a reader would not expect is that the test suite of the linter itself had six tests that had been failing on Windows for a line-ending reason while CI on Linux stayed green, and one test that asserted nothing because the rule it ignored no longer existed: the tooling had the same disease as the specs, examples that looked like coverage. And the first design correction came from the matrix within an hour of its existence: printed as a row, one `otherwise:` name told an ended auction that it "has not started", which no one had noticed in three specs of scenarios.
