# S5: a line-of-business decider written in Lean first (RESULTS)

Spike S5 of `../PROTOCOL-2.md`, 2026-12-19, about 19:10 to 19:55. Testbed: the `Invoice` decision model of
`xmlang/rfcs/0001-evidence/lob-ap.em.yaml` (accounts payable: 16 commands, 17 event types, nine phases). No C#
exists for it, so nothing here is a transcription.

All seven steps are done and build. P14 to P18 all held. Seven of the eight registered invariants are proved for
the body written from the spec (B1) on every reachable state; six of those seven are refuted, each by a history
of two to four accepted commands, for a second body (B0) that passes the same 54 tests. The eighth invariant
fails for both bodies, and the reason is a test of the spec. No defect was found by a proof alone.

## 1. What was built

A Lake project, 14 Lean files, 3,532 lines (2,571 that are neither blank nor comment), 360 theorems.

| File | Raw | Code | What it is |
| --- | ---: | ---: | --- |
| `DEFINITION.md` | 186 | | Invariants, "reachable", the counting rule, the rule for B0: written 19:21, before any Lean file |
| `S5/Vocabulary.lean` | 456 | 343 | Types by hand from the spec: 16 commands, 17 events, 20 rejections, the state, the context |
| `S5/Decider.lean` | 365 | 262 | **B1**: `evolve`, the money functions, the phase table, `decide` for the 16 commands |
| `S5/Alternatives.lean` | 123 | 71 | **B0** (15 lines of it), E0, E1, and five theorems relating the two phase tables to the scenarios |
| `S5/Mutant.lean` | 225 | 155 | **M**: a body that takes the other branch wherever the list of step 3 says there is one |
| `S5/Fixtures.lean` | 64 | 38 | The fixtures the tests name |
| `S5/SpecTests.lean` | 412 | 305 | The spec's 54 tests, each a check on a body |
| `S5/SpecTheorems.lean` | 299 | 275 | Generated: 54 theorems for each of B1, B0, E0, E1, M (270), by kernel `decide` |
| `S5/Reachable.lean` | 69 | 39 | The log of decisions, `Reachable`, `play` |
| `S5/Invariants.lean` | 117 | 63 | The nine registered statements, nothing proved |
| `S5/Moves.lean` | 364 | 317 | What an accepted decision is: `Move` (15 shapes, any table), `Step1` (B1's 18 transitions) |
| `S5/Proofs.lean` | 291 | 212 | I1 to I7 for B1 on every reachable state; I8 under its hypothesis |
| `S5/Refutations.lean` | 255 | 138 | Counterexample histories for B1, B0, E1; E0 proved dead |
| `S5/Lifecycle.lean` | 202 | 129 | The finite phase machine, tied to B1 both ways, and its three facts |
| `S5/Progress.lean` | 122 | 95 | No reachable invoice is stuck (not in the brief) |
| `scripts/` | | | `gen-spec-theorems.sh`, `Matrix.lean` (the cell matrix from the bodies), `Axioms.lean`, `count-lines.py` |

Build, from this folder:

```bash
export PATH="$HOME/.elan/bin:$PATH"; LEAN_NUM_THREADS=2 lake build
```

Outcome: `Build completed successfully (32 jobs)`, no warning (warnings are errors). Toolchain
`leanprover/lean4:v4.36.0`, no dependency, the four options of the protocol in `lakefile.toml`. No `sorry`, no
`axiom`, no `native_decide` (grep: 0). `#print axioms` on 46 theorems: 38 `[propext, Classical.choice,
Quot.sound]`, 2 `[propext, Quot.sound]`, 2 `[propext]`, 4 none.

`DEFINITION.md` has SHA-256 `135cb359ca8a40c0e1de7fec480e5945f8c11dfcca6ac1c70932dceaa253cb4a`, recorded at
19:22:14 and unchanged. `S5/Decider.lean` (B1) was written at 19:24 and has not been edited since: B1 was not
changed by any test or proof.

## 2. Step 1: vocabulary and B1

Hand-written from the spec. One structure per command and per event with the spec's props in order; every field
has a default, so a test writes only the props it pins, as the YAML does. A body is `decide : Invoice → Command →
Context → Except Rejection (List Event)` and `evolve : Invoice → Event → Invoice`. The context carries the acting
user, the clock, the id source, each user's approval limit, and the three views a decision test gives beside the
state (`Supplier details`, `Todo / Due payments`, `Todo / Stale approvals`). Of `Supplier` nothing else is needed.

The brief says 13 commands. The model has 16 that give an `s: Invoice`: `DraftInvoice`, `ExecutePaymentRun` and
`RemindApprovers` give one too (with a view). All 16 are done.

B1 is one function, `decideWith`, of a table that says in which phase each kind of command is let through. B1's
table is the spec's header diagram and comments. Guard order for a command on an existing invoice: does it exist,
is it the invoice named, is the phase one it is allowed in, is the version the expected one, then the command's
own guards.

**Could S2's `em_model` notation have expressed this document?** Not as it stands, by reading its source and
without running it: it stops with "exactly one decision model (one s: name) is supported" (`Notation.lean:580`)
and this document has two, `Supplier` and `Invoice`. That is the only construct of lob-ap it refuses: a view
beside the state in a `given` is accepted (`:430`), `auto:` is parsed (`:60`), and lob-ap has no legacy `t:` and
no `(@param)` note. What it lacks beyond the parser is a place for what this decider reads besides its state: the
generated obligations take a state, a command and a context, and here three given views and one state prop
(`supplierStatus`, which no Invoice event carries) are inputs of a decision. I put them in the context by hand.
Had the notation carried two models, the 343 lines of `Vocabulary.lean` would have been generated.

## 3. Step 2: tests as theorems

| | Count |
| --- | ---: |
| Tests in the document (`em parse`) | 78 |
| Of the `Invoice` model: decision tests, fold tests | 41, 13 |
| Ported | 54 of 54 |
| Hold for B1 as kernel-checked theorems, plain `decide`, no `native_decide` | 54 of 54, on the first build |
| Not ported | 24: 11 projections, 13 decisions and folds of `Supplier` |

No test was inexpressible. One needed a reading: `cannot submit if supplier went inactive meanwhile` gives a
state no fold of Invoice events produces (see `Reachable`, section 6). The whole file of 270 theorems (five
bodies) builds in 5.5 s.

## 4. Step 3: the choices no scenario pins (P15)

Counted by the rule of `DEFINITION.md` (c). **85 choices** with the cells counted by rule (the registered
headline), **186** with the cells counted one by one.

| Class | Items | Checked by a body in the build that takes the other branch and passes all 54 tests |
| --- | ---: | --- |
| C1 cells, by rule: one per command for its uncovered phases (16), one per command for the uncovered empty state (13) | 29 | see the matrix |
| C1 cells, one by one | 130 | 116: B0 94, M 22 |
| C2 guard order | 14 | 14: M |
| C3 fold effects | 13 | 13: E0 9, M 4 |
| C4 numbers and comparisons | 7 | 7: M |
| C5 sources and inputs | 22 | 18: M |

**C1, against the linter.** With no rule ignored, `em lint` prints 117 `em-phase-transition-uncovered` warnings
for `Invoice`: 16 commands by 9 phases, less the 27 cells a scenario gives. My count is the same 117 cells plus
13 of the 16 empty-state cells (the linter does not count that column): 130 of 160. (RFC emlang-0004 says 94 of
117 pairs for 13 commands; CLI 0.5.0 counts the three commands that give a view as well.) The matrix, computed
from the bodies by `scripts/Matrix.lean`: `S` a scenario shows the command accepted, `R` a scenario shows it
refused, `.` no scenario, B1 refuses and B0 accepts, `x` no scenario, both refuse.

| command | (empty) | draft | submitted | onHold | approved | rejected | scheduled | paid | voided | discarded |
|---|---|---|---|---|---|---|---|---|---|---|
| DraftInvoice | S | x | x | x | x | x | x | x | x | x |
| EditDraft | x | S | R | . | . | . | . | . | . | . |
| DiscardDraft | x | S | R | . | . | . | . | . | . | . |
| SubmitInvoice | x | S | . | . | . | . | . | . | . | . |
| WithdrawSubmission | x | . | S | . | R | . | . | . | . | . |
| ReopenInvoice | x | . | . | . | . | S | . | . | . | . |
| ApproveInvoice | x | R | S | . | . | . | . | . | . | . |
| RejectInvoice | x | . | S | . | . | . | . | . | . | . |
| ApproveInvoices | R | . | S | . | . | . | . | . | . | . |
| HoldInvoice | x | . | S | . | S | . | . | R | . | . |
| ReleaseHold | x | x | x | S | R | x | x | x | x | x |
| SchedulePayment | x | . | R | . | S | . | . | . | . | . |
| ExecutePaymentRun | R | . | . | . | . | . | S | . | . | . |
| ReversePayment | x | x | x | x | x | x | R | S | x | x |
| VoidInvoice | x | R | . | . | S | . | S | R | . | . |
| RemindApprovers | x | . | S | . | . | . | . | . | . | . |

In every `.` and `x` cell B1 had to choose. What it chose: the command's own "wrong phase" rejection in the nine
phase columns, `InvoiceNotFound` on the empty state. Proved (`lifecycle_is_the_accepted_cells`,
`the_tables_differ_exactly_where_no_scenario_looks`): B1 lets a command through in exactly the 17 cells where a
scenario shows it accepted, B0 refuses it for its phase in exactly the 10 where a scenario shows that, and the
two tables differ in exactly the 108 cells no scenario looks at. Of the 29 rule items, 24 are settled by the
spec's prose (a rejection named `InvoiceNotDraft` says which phase is meant; "only submitted|approved can be
held") and 5 are not settled by anything:

| Open cell rule | B1 chose | Also passes every test |
| --- | --- | --- |
| `DraftInvoice` on an invoice that exists (9 cells; the slice declares no rejection for it) | `ConcurrentEdit` | Draft over it (M) |
| `ApproveInvoices` in a wrong phase (the slice declares no phase rejection) | `InvoiceNotSubmitted` | `NothingSelected` (M); approve (B0) |
| `ExecutePaymentRun` on an invoice that is not scheduled (one rejection declared) | `NoPaymentsDue` | Pay it (B0) |
| `RemindApprovers` on an invoice that is not submitted | `NothingStale` | Remind (B0) |
| `RemindApprovers` on the empty state | `NothingStale` | `InvoiceNotFound` (M) |

Not checked by a body: the 14 `x` cells of `ReleaseHold` and `ReversePayment`, where B0's table lets the command
through but there is no held-from phase or payment run to build the event with.

**C2, guard order (14 commands; all but the two automations, whose refusals are one rejection).** B1: existence,
phase, version, then the command's own guards in the order the slice lists its `x:` elements. M: the command's
own guards, then version, then phase, and inside an approval the limit before the own invoice. M passes every
test, so no order is pinned, with one exception: an empty selection is refused before existence is looked at
(`empty selection is rejected` gives the empty state). A second order looked pinned and is not: B1 looks at the
supplier before completeness because `cannot submit if supplier went inactive meanwhile` gives no due date; M
does not count a missing due date as incomplete, and then that test fixes no order.

**C3, fold effects (13).** Nine writes of `evolve` can be deleted with all 13 fold tests still passing (E0):
`InvoiceDrafted` writing `invoiceId`, `supplierId`, `supplierStatus`, `createdBy`, `currency`, `lines`,
`dueDate`, and `DraftEdited` writing `currency` and `dueDate`. Four more have an alternative that passes (M): the
held-from phase and the phase returned to are taken from the event (or from the state); an edit leaves the phase
alone (or sets draft); the version counts up from the empty state (or is set to 1 by the draft).

**C4, numbers and comparisons (7), all checked by M.**

| Choice | B1 | Also passes |
| --- | --- | --- |
| Is the approval limit inclusive? | Yes: refused when limit < total (the header says "amount > the approver's limit") | Exclusive. The tests have 12500, 120000 and 900000 against 50000 |
| Is a payment date of today in the past? | No | Yes |
| Is a draft without a due date incomplete? | Yes (a comment says so) | No: the one refusal scenario has no lines |
| Is a draft with a total of zero or less incomplete? | Yes (the same comment) | No |
| VAT rounding | Per line, to the minor unit, half away from zero | Cut off. `line1` is exact |
| What is no reason? | Empty or white space only | Only the empty string |
| `ConcurrentEdit` | When the version differs from the expected one | Only when the state is newer |

**C5, sources and inputs (22).** Checked by M (18): every `*At` timestamp is the context's clock (no test pins
one); `LiabilityReversed.reversedBy`; the approval's `comment`; event ids from the state or from the command; a
command naming another invoice than the one given is refused as not found; which props `InvoiceDrafted` copies
beyond the four a test pins; which props `DraftEdited` copies (the test pins `costCenter` only: an edit that
emits no lines passes); the run event lists every due row and sums them, or this invoice's rows only; one payment
run id for both events of a run, or two; an invoice that is not in the bulk selection; the empty state with a
non-empty selection; an invoice that is not among the due rows; an invoice that is not among the stale rows; the
own-invoice check on `RejectInvoice` (declared by the slice, shown by no test); whether a release needs a
resolution; a hold that remembers no phase; a paid invoice that remembers no run; an unknown supplier. Argued
only (4): an edit replaces the document and is not a patch; the run date is not compared with the row's date or
the view's `asOf` (the state has no payment date to check against); a user with no limit has limit 0; the bank
reference comes from the context.

Two things a test DOES pin, against what I would have written: the amount a run pays is the view row's amount
(section 6, I8), and nothing in the bulk command lets the decider notice that the invoice changed since the
approver's list was drawn (it carries no expected version).

## 5. Step 4: B0, and what the examples pin (P17)

**Rule** (`DEFINITION.md` (d), fixed before any body was run): B0 is B1 with every phase guard relaxed to what a
scenario shows. A command is refused for its phase only in the cells where a decision test shows that refusal;
everything else is B1 (the same fold, the same guards on existence, version, acting user, amounts, reasons and
dates, the same events). In Lean: `B0 = bodyOf asScenariosShow`, `B1 = bodyOf lifecycle`, one function, two
tables, 15 lines. I chose this over the brief's more permissive suggestion (every guard relaxed to its test's
phase) because it is the body an implementer plausibly writes, and it is less favourable to P17. B0 was not
changed after it was first run.

B0 passes all 54 tests, on its first build. Then, for each registered invariant:

| # | Invariant | B1 | B0 | History that refutes it (every command accepted; checked by `decide`) |
| --- | --- | --- | --- | --- |
| I1 | Nobody who drafted an invoice has approved it | proved | proved | Holds for every phase table (`segregationOfDuties_for_every_table`): the life cycle plays no part |
| I1b | Nobody who drafted, edited or submitted it has approved it | REFUTED | REFUTED | Anna drafts 12500, Bo submits it, Bo approves it. Worse: Anna drafts 12500, Bo edits it to 37500, Anna submits, Bo approves his own figures |
| I2 | An invoice that stands approved has an approval behind it, by another than its creator, on its present total, within the approver's limit | proved | REFUTED | Anna drafts an invoice and schedules its payment. It is `scheduled`; nobody submitted or approved it |
| I3 | Outside draft and discarded the total is positive | proved | REFUTED | The same two commands: scheduled for payment with a total of 0 |
| I4 | Voided and discarded are final | proved | REFUTED | Anna drafts and submits, Bo approves, Bo voids it as a duplicate; `SubmitInvoice` is accepted on the voided invoice. Carried on: Bo approves again, Anna schedules, the run pays. An invoice whose liability was reversed is paid, in eight accepted commands |
| I5 | A hold remembers submitted or approved | proved | REFUTED | Anna drafts; the controller puts the draft on hold. It remembers `draft` |
| I6 | Paid only after approved and scheduled | proved | REFUTED | Anna drafts; the nightly run, whose `Todo` view lists the invoice, pays the draft |
| I7 | A compensation carries the invoice's total and has something to compensate | proved | REFUTED | Anna drafts and submits; Bo voids the submitted invoice: a `LiabilityReversed` of 12500 for a liability never booked |
| I8 | A run pays the invoice its total | REFUTED | REFUTED | Approved at 12500 and scheduled; the `Todo` view lists it at 99999; the run pays 99999 |

So: **six invariants hold for B1 and are refuted for B0, by histories of two to four commands.** The examples do
not pin what those invariants pin. One invariant (I1) is pinned without the life cycle. Two fail for both bodies.
Every counterexample of B0 sits in a cell the linter already warns about: the same 117 warnings say where, and
not what happens there.

**E0** (registered for class C3: B1's `decide` on a fold that keeps only the writes a fold test asserts) passes
all 54 tests, and my registered expectation about it was wrong. I expected I1 to fail for it. It cannot: under E0
no invoice ever leaves draft (`E0_never_leaves_draft`, proved), because nothing folds a due date and
`SubmitInvoice` refuses a draft without one. That is the blunter result: a body in which the main path is dead
passes every test of the spec, because no test folds what `DraftInvoice` emits and then decides on it. I saw it
while writing the counterexample script, not through a proof.

**E1** (NOT registered; written after E0 turned out dead): B1 with one write removed from `evolve`,
`createdBy := e.draftedBy`. It passes all 54 tests. I1 is refuted for it: Bo drafts an invoice, submits it and
approves it, with every guard of B1's `decide` in place, because the fold never told the state who created it.
The 41 decision tests are given `createdBy` in the state and the 13 fold tests never assert it.

**M** (NOT registered; written to check the list of section 4) passes all 54 tests.

## 6. Step 5: the invariants for B1 (P16)

"Reachable" is `DEFINITION.md` (b): the empty state; whatever folding an accepted decision leads to, for any
command and any context; and a change of the supplier's status at any time (the one state prop no Invoice event
carries). The context is arbitrary at every step: no fresh ids, no stable limits, no truthful `Todo` view.

| # | In plain words | Theorem | Status | Hypotheses beyond `Reachable` | Tactics |
| --- | --- | --- | --- | --- | --- |
| I1 | Nobody who drafted an invoice has ever approved it | `B1_segregationOfDuties` | proved, and for every phase table | none | Induction on `Reachable` with `Origin` (the creator is written once, by the first event); `cases` on `Move`, `simp`, `simpa` |
| I2 | Whenever an invoice stands approved (approved, scheduled, paid, or held from approved) the log holds an approval decision by another than its creator, on the total it has now, within that approver's limit at that moment | `B1_approvedWithinLimit` | proved | none | `Good` (the inductive invariant), `cases` on `Step1`: the approval is the new decision, or the old one is kept (`rfl` for creator and total), or the new state does not stand approved (`simp_all`) |
| I3 | Outside draft and discarded the total is positive | `B1_positiveTotal` | proved | none | `cases hs <;> simp_all` |
| I4 | In voided and discarded every command is rejected | `B1_terminalIsFinal` | proved, for EVERY state, reachable or not | none | `cases` on the result, `move_of_ok`, `simp_all` with the table read as phases |
| I5 | A hold remembers submitted or approved; no hold, nothing remembered | `B1_holdRemembers` | proved | none | `cases hs <;> simp_all` |
| I6 | Every payment was decided on a scheduled invoice, every scheduling on an approved one, and the stream of a paid invoice holds an approval, a scheduling and a payment in that order | `B1_paidAfterApprovedAndScheduled` | proved | none | `List.Sublist.append`, `.trans`, `sublist_append_left`, per transition |
| I7 | A payment reversal is taken on a paid invoice, names the run that paid it and carries its positive total; a liability reversal is taken on an approved or scheduled invoice and carries its positive total | `B1_compensationsCarryTheTotal` | proved | none | `cases hs <;> simp_all` (uses I3) |
| I8 | What a run pays for an invoice is its total | `B1_refutes_paymentsEqualTheTotal` | REFUTED as stated; proved under a hypothesis (`pays_the_total_if_the_view_is_right`) | The `Todo / Due payments` row of this invoice carries the invoice's total. The spec does not justify it and cannot state it: the amount is a prop of a view row, and `due invoices are paid by the run` gives the state no total and expects the row's amount | `move_of_ok`, `List.all_map` |
| I1b | Nobody who drafted, edited or submitted an invoice has approved it | `B1_refutes_fourEyes_by_an_editor` | REFUTED | | `decide` |

Seven of eight proved with no added hypothesis (I1b is counted apart, as registered). The proofs share one
structure, that of S2: `move_of_ok` opens the 16 commands once and says an accepted decision is one of 15
shapes; `Step1` writes B1's 18 transitions with their phases; `Good` is kept by each of them.

**Did proving an invariant change B1?** No. `Decider.lean` was not edited after its first build; all 54 tests
passed on that build and so did the invariants once their proofs compiled. What the proofs changed was their own
scaffolding (`Move` gained two facts: a submitted draft is complete; a run's payments are the view's rows).
But the invariants did work before the first build, when I wrote DEFINITION.md and the body together. No test
asks for any of these, and each is in B1 because an invariant needs it: the guard that refuses `DraftInvoice` on
an invoice that exists (without it I1, I2 and I4 fall: M drafts over a voided invoice), the refusal of the
payment run on an invoice that is not scheduled (I6), the 108 "not allowed" cells (I2 to I7), and the refusal to
release a hold that remembers nothing or to reverse a payment with no run on record (both proved dead:
`B1_holdRemembers`, `B1_paid_has_run`).

**What the two refutations say about the spec.** They are the spike's findings about the document, and both came
from writing the statement down, before any proof:

- I1b. The spec's segregation of duties is "(approver == createdBy)", and the creator is whoever drafted. The
  user who submits an invoice, or who rewrites its amounts, may approve it. The decider cannot do better with the
  state the spec declares: it holds `createdBy` and nothing about who edited or submitted.
- I8. The amount a payment run pays is not the invoice's. The test forces a body to pay what the `Todo` view
  says, and the state the test gives has no total to compare with. A stale or wrong view row pays a wrong amount
  and no guard can exist. Likewise the state has no payment date, so nothing checks the run date.

## 7. Step 6: life-cycle facts (P18)

The machine (`S5/Lifecycle.lean`): an edge from phase p to phase q when B1's table lets some kind of command
through in p and its accepted decision can lead to q. It has 19 edges labelled by a kind of command, between 18
distinct pairs of phases (both ways of approving lead from submitted to approved).

Tied to B1 in both directions:
- `B1_follows_the_machine`: for every reachable state, command and context, an accepted decision leads along an
  edge (symbolic; it needs I5, because a release returns to the phase held from).
- `every_edge_is_taken`: each of the 18 is taken by a decision of B1 on a state played from the empty state
  (18 scripts, kernel `decide`).

The three facts, each by kernel `decide` on the machine:
- **Every phase is reachable from the empty state** (`every_phase_is_reachable`).
- **From every non-terminal phase a terminal phase is reachable** (`a_terminal_phase_is_reachable`).
- **The terminal phases are exactly voided and discarded** (`the_terminal_phases`). Paid is not terminal
  (`ReversePayment`), rejected is not (`ReopenInvoice`).

`decide` computes the list of reachable phases (nine rounds of adding successors); a 20-line induction
(`closure_sound`) says that what the list holds is reachable by a path. Nothing here needed `native_decide`.
Plain `decide` did choke once, elsewhere: on the three theorems over all 135 cells of the table
(`S5/Alternatives.lean`) it hit the elaborator's recursion limit, and `set_option maxRecDepth 8192` was enough;
it is still the kernel that checks them. For contrast, B0's table has no terminal phase at all
(`B0_has_no_terminal_phase`).

The facts above are about phases: an edge is taken by SOME state in its phase. `S5/Progress.lean` says it of
states: from every reachable invoice that is not voided or discarded, some command is accepted that brings it
strictly closer to a terminal phase (`B1_can_always_move_on`), so every reachable invoice can be finished in at
most three more accepted decisions (`B1_can_always_finish`). The commands used need nobody's limit and no view.

## 8. Step 7: measures

Lines that are neither blank nor comment:

| | Lines |
| --- | ---: |
| Types (`Vocabulary.lean`) | 343 |
| B1 (`Decider.lean`: fold 31, money 13, table 28, decide 188, header 2) | 262 |
| B0 (its table and definition; everything else is shared with B1) | 15 |
| E0, E1, M | 6, 15, 155 |
| Statements (`Invariants.lean`, and the definitions of `Reachable.lean`) | 63 + 22 |
| Tests: the 54 checks, the 270 generated theorems | 305, 275 |
| Fixtures | 38 |
| Proofs of the invariants for B1 (`Moves.lean` 317, `Proofs.lean` 212) | 529 |
| Refutations, life cycle, progress | 138, 129, 95 |

Proof lines per line of body: **2.0** for the seven invariants (529 over 262); **3.4** with the refutations, the
life cycle and the progress theorems (891 over 262). Round one's figure for BlindBudet was 3.6. The kill
criterion of PROTOCOL-2 is ten.

Cold build (`rm -rf .lake/build`, then one `lake build` under `LEAN_NUM_THREADS=2`): 42 s wall, under load
(another agent was building; Lake may run more than one Lean process at a time). Per file: `Vocabulary` 13 s
(the derived instances of 47 types), `Proofs` 8.2 s, `Alternatives` 7.3 s, `SpecTheorems` 5.5 s (270 theorems),
`Lifecycle` 3.4 s, the rest about 2 s or less. A rebuild with nothing changed: 0.3 s.

`#print axioms` (`scripts/Axioms.lean`, 46 theorems): the seven invariants, `move_of_ok`, `good_reachable`, the
refutations, the test theorems, `B1_follows_the_machine`, `every_edge_is_taken` and the progress theorems depend
on `propext`, `Classical.choice`, `Quot.sound`; `every_phase_is_reachable` and `a_terminal_phase_is_reachable`
on `propext`, `Quot.sound`; `the_terminal_phases`, `the_machine_has_18_edges`, `B0_has_no_terminal_phase` and
`lifecycle_is_the_accepted_cells` on none. No `sorryAx`, no `Lean.ofReduceBool`.

Wall time for the whole spike: about 45 minutes, of which roughly 10 reading, 10 on DEFINITION.md and B1, 5 on
the tests, 15 on proofs and refutations, 5 on measures.

## 9. Predictions

| # | Prediction | Result |
| --- | --- | --- |
| P14 | Every decision test and fold test of `Invoice` passes as a kernel-checked theorem, without `native_decide`, against bodies written from the spec alone | HELD: 54 of 54 (41 + 13), plain `decide`, on the first build |
| P15 | Writing those bodies forces at least ten choices no scenario pins | HELD: 85 by the conservative count registered beforehand, 186 with the cells counted one by one; 168 of the 186 are checked by a body in the build that takes the other branch and passes every test |
| P16 | At least three invariants about money, authority or life cycle proved for every reachable state | HELD: seven (I1 to I7), none with an added hypothesis. All four of the prediction's candidates are among them, the first in the spec's wording (drafted, not submitted) |
| P17 | Two bodies pass every test, and at least one registered invariant holds for one and is refuted, with a counterexample history, for the other | HELD: six invariants (I2 to I7) hold for B1 and are refuted for B0. One (I1) holds for both |
| P18 | Life-cycle facts of the finite phase machine proved by kernel `decide`, without `native_decide` | HELD: all three, and the machine is tied to B1 by a proof one way and 18 played witnesses the other |

By "What each outcome means": P16 and P17 hold, and the proofs cost 2.0 to 3.4 lines per line of body, so the
claim "a proof says what examples cannot" is shown on a line-of-business decider, as a model beside the spec.

## 10. Departures

- **E0 did not do what it was registered for.** It is dead (section 5), so it says nothing about I1. E1 was
  written afterwards to ask the question E0 could not; it is not registered and is labelled so everywhere.
- **M is not registered.** It was written after the list of choices, to check the list.
- **`S5/Progress.lean` is not in the brief.**
- **16 commands, not 13.**
- The registered statements are `abbrev`s in Lean and `def`s in `DEFINITION.md`, so that `decide` can see through
  them. The text is otherwise the same.
- I4 is proved for every state and not only for reachable ones.
- The cold build was one `lake build`; I did not force Lake to a single job.
- Nothing outside this folder was changed. Nothing was committed. No dotnet was run.

## 11. Limits

- **One author, one sitting.** The invariants are my reading of what the business means. Nobody from the
  business confirmed them, and I wrote them knowing the body I was about to write. I2's reading of "stands
  approved" and I7's of "something to compensate" are mine.
- **B1 is tied to nothing that runs.** There is no C# for this model and no transformer has rendered one.
- **The vocabulary is hand-written.** A slip in its 343 lines is caught by the 54 tests or by nothing.
- **One invoice.** A rule across invoices (a duplicate invoice number, a run over many invoices, a supplier's
  open invoices) is outside one decision model and outside these theorems.
- **Money.** `Int` counts of the minor unit; a quantity is a whole number; one rounding rule, chosen.
- **The convention for an omitted prop** (it is the default) is the Roslyn generator's. Under the dialect's own
  wording ("only the props that test reads or pins") some pins of section 4 read differently.
- **The contexts of the counterexamples are fixtures.** The I6 and I8 histories need a `Todo` view that lists an
  invoice it should not, or at a wrong amount. Whether the shell can produce one was not looked at.
- **The second body is mine too.** B0 follows a rule fixed in advance, but I chose the rule.

## 12. Frankly

**(1) Did writing the body in Lean first, with invariants, feel different from transcribing C#? Where did the
time go?** Yes. Round one's largest item was reading the C# closely enough to port it, and its list was "where
Lean and C# differ" (15 items). Here there was nothing to read and that list does not exist; in its place is the
list of choices, 85 of them, which is a list about the spec and not about two languages. The time went to the
spec: a third of it before any Lean, deciding what the body should do in the 130 cells and what the business
means. The proofs were the smaller part and went quickly, because the body was cut for them from the start:
`Moves.lean` built on its first attempt, `Proofs.lean` on its third (an `abbrev` that `simp` does not unfold,
a `first` that cannot catch an unsolved goal in a nested `by`, one membership shape). The real difference is
the order of events. In round one the invariant found the bug after the fact ("the hypothesis was the bug"). Here
the invariants were written first and the body was written to satisfy them, so there was nothing left for a
proof to find: every guard no test asks for was already in. The findings came earlier and from somewhere else:
I1b and I8 from writing the statement down, E0's dead path from writing a counterexample, the unpinned guard
order of `SubmitInvoice` from building M. What Lean added over careful thought was certainty for B1, and one
construction I would not have reached otherwise: B1 and B0 as one function of two tables, which turns "the
examples under-determine the body" into a theorem about 108 cells.

**(2) Which invariants could a randomized test on a C# body have checked as well, and which need a proof?**
To FIND what B0 gets wrong, none needs a proof. Every counterexample is two to four commands long and sits in an
uncovered cell, so a generator that knows the state (valid id, right version) and draws from the 16 commands has
a short way to each. I did not run one. I4 does not even need histories: it is false of B0 on any voided state
with one command. I6's two halves about decisions and I7's amounts are properties of one decision too. And the
linter already names the cells. What a test cannot give is the other direction, for B1: that I2 survives any
number of hold, release, reversal and reschedule loops with any context; that I1 holds whatever the phase table
is; that no reachable invoice is stuck. Those are absence claims over unbounded histories, and for money and
authority that is the claim an auditor wants. The honest summary is the first round's, confirmed: random
histories find the defects; a proof says there are no more of that kind. And two things neither would have
found: I1b and I8 are true of the body as specified, so a test derived from the spec passes them and a proof
about the spec's rule proves the wrong rule. They were found by asking what the business means.

**(3) What would it take to use this Lean decider as the reference beside an agent-written C# decider for the
same spec?** Four things, in order of cost. First, and before anything else, the choices have to be settled:
two bodies written independently from this spec may differ in up to 85 places, and a differential run would
report mostly those. Either the spec gains the scenarios (117 cells for a start), or the Lean body is declared
the definition of what the scenarios leave open, which is a decision about where the specification lives.
Second, a harness as S6 builds for BlindBudet: states, commands and contexts as data on both sides (the context's
functions become tables: limits, supplier status, the two `Todo` views, bank references, the id source), both
deciders run on the same histories, outcomes compared (accepted or rejected, the same rejection, the same
events). `play` and the 18 witness scripts are the start of the history generator; `Step1` says which commands
are worth drawing in which phase. Third, the vocabulary generated on both sides from the one document, which
needs S2's notation or the Roslyn generator to carry two decision models. Fourth, the number types: `decimal`
against `Int`, and one rounding rule written down. Without the first, the reference is a second opinion and not
a reference.

**(4) Should the spec carry these invariants as named elements, and would that fit the dialect's positions?**
As formal statements, no, and the dialect is right to refuse: an invariant with a predicate is the `when:`
predicate language RFC emlang-0002 rejects ("a state's props are the whole precondition"), and it would be the
first element whose meaning is not carried by an example. Nor can it be turned into examples: a forbidden
history is one rejection scenario in one cell, so "invariants by example" is the matrix, 117 scenarios, and it
would still not have caught E1 (a fold that forgets the creator) or stated I2 (any number of loops). As NAMED
elements with prose, pointers and no predicate, yes, and this spike is the argument: an element that says, in the
business's words, "nobody approves an invoice she drafted", names the model and the props it reads
(`createdBy`), and the rejections that guard it (`CannotApproveOwnInvoice`). That is lintable (the props exist,
the rejections exist, every rejection belongs to some invariant or is plain validation), it fits the strata (the
predicate is hand-written stratum 2, in Lean or as a C# property, exactly as a `decide` body is), and it is an
obligation a generator can emit as a stub, the way a missing body is CS8795 today. It is a new element kind and
needs an RFC, as the red team said. Two results here say it would earn its place even as prose. Writing I8 as a
sentence showed that a test of the spec contradicts it. Writing I1b showed that the spec's rule is narrower than
its own comment ("segregation of duties"). Neither needed Lean. And one result says where the dialect could act
without any new element: six of the eight invariants are broken by B0 only through cells
`em-phase-transition-uncovered` already reports. The rule fires 117 times on this model and is suppressed; what
it lacks is a way to say "refused in every other phase" once, which is the declared form RFC emlang-0002
rejected for drift. The evidence of this spike is on the other side of that trade: the undeclared cells are
where a body that passes every test pays a voided invoice.
