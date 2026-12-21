# S5: definitions, registered before any proof

Spike S5 of `../PROTOCOL-2.md`. Written 2026-12-19, after reading `lob-ap.em.yaml`, the dialect and the S2
precedent, after designing body B1 on paper, and before any Lean file of this spike existed (the only Lean run so
far is a seven-line probe of what `decide` evaluates in 4.36). This file is not changed after the first proof
attempt. Anything that has to change is listed in `RESULTS.md` as a departure. Its SHA-256 is recorded there.

What I already believe when writing this, said so that it cannot pass for a discovery later: I expect I1b and I8
below NOT to hold for a body written from the spec (the reason is given at each), and I chose the rule for B0 in
section (d) after reasoning on paper about what two candidate rules would let through. No Lean was run on either.

## The model in one paragraph

One decision model, `Invoice`. A body is a pair `decide : Invoice → Command → Context → Except Rejection (List Event)`
and `evolve : Invoice → Event → Invoice`. The empty state is the state with no props (`phase = none`). The
`Context` carries what the spec calls dependencies and the views a decision test gives beside the state: the
acting user (`actor`), the clock (`now`, `today`), the id source, each user's approval limit (ApproverContext), the
supplier's status by id (the `Supplier details` view, the only thing of the `Supplier` model an Invoice decision
reads), the `Todo / Due payments` rows, the `Todo / Stale approvals` rows and the bank's reference per payment.
Money is `Int`, a count of the currency's minor unit; the spec's numbers are taken as such counts.

## (a) Invariants

Each is taken from a rejection or a comment of the spec. `log` is the list of accepted decisions since the empty
state, oldest first; each entry records the state the decision read, the command, who acted, that user's approval
limit as the context gave it at that moment, and the events it appended. `s` is the state folded from them.

```lean
structure Decision where
  before : Invoice      -- the state the decision read
  command : Command
  actor : Guid          -- context.actor
  actorLimit : Int      -- context.approvalLimit context.actor, at that moment
  events : List Event   -- what it appended
```

Read off the log: `drafters log` (the `draftedBy` of every `InvoiceDrafted`), `writers log` (every `draftedBy`,
`editedBy` and `submittedBy`), `approvers log` (the `approvedBy` of every `InvoiceApproved`), `tags log` (the
event types in order), and per decision `d.approves`, `d.schedules`, `d.pays` (it appended an `InvoiceApproved`,
a `PaymentScheduled`, an `InvoicePaid`).

"Stands approved" is the set of phases in which the business relies on an approval:

```lean
def standsApproved (s : Invoice) : Prop :=
  s.phase = some .approved ∨ s.phase = some .scheduled ∨ s.phase = some .paid ∨
    (s.phase = some .onHold ∧ s.heldFromPhase = some .approved)
```

| # | About | In plain words | Source in the spec |
| --- | --- | --- | --- |
| I1 | authority | Nobody who drafted an invoice has ever approved it | `x: CannotApproveOwnInvoice`, "segregation of duties", "(approver == createdBy)" |
| I1b | authority | Nobody who drafted, edited or submitted an invoice has ever approved it (the brief's wording: "nobody approves an invoice they submitted") | The same rule read as four eyes on the content. The spec's state has only `createdBy`, so I expect a body written from the spec to FAIL this: it is registered to find out whether the spec's rule is the business's rule |
| I2 | money, authority | Whenever an invoice stands approved, the log holds an approval decision taken by someone other than its creator, on the total it has now, and that total was within that approver's limit when she decided | `x: ExceedsApprovalLimit`, `x: CannotApproveOwnInvoice`, `totalAmount # read by ExceedsApprovalLimit` |
| I3 | money | Outside draft and discarded, an invoice's total is positive | `x: InvoiceIncomplete # no lines, missing due date, non-positive total` |
| I4 | life cycle | Voided and discarded are final: in either, every command is rejected, so nothing is ever appended again | "discarded (from draft only, irreversible)", "there is no un-void" |
| I5 | life cycle | An invoice on hold remembers the phase it was held from, which is submitted or approved; an invoice not on hold remembers none. So a release returns it where it was, and a hold is no way around an approval | "only submitted\|approved can be held", "Releasing returns it to the phase it was held from" |
| I6 | life cycle | An invoice is paid only after it was approved and scheduled: every payment was decided on a scheduled invoice, every scheduling on an approved one, and the stream of a paid invoice holds an approval, then a scheduling, then a payment, in that order | The life-cycle diagram; `x: InvoiceNotApproved`; "pays every due invoice" |
| I7 | money | A compensation carries the invoice's own total and is taken only where there is something to compensate: a payment reversal on a paid invoice, naming the run that paid it; a liability reversal on an approved or scheduled invoice; the amount is the invoice's total and positive | "Correction: ... The invoice returns to approved"; "voiding an approved/scheduled invoice reverses the booked liability" |
| I8 | money | What a payment run pays for an invoice is that invoice's total | "pays every due invoice". I expect this to FAIL as stated: the test `due invoices are paid by the run` gives the state no `totalAmount` and expects the amount of the view's row, so a body that passes it must take the amount from the `Todo` view and cannot compare it with the state |

As Lean statements-to-be (`b` is the body; `Reachable b log s` is section (b)):

```lean
def SegregationOfDuties (log : List Decision) : Prop :=                                   -- I1
  ∀ a ∈ approvers log, a ∉ drafters log
def FourEyes (log : List Decision) : Prop :=                                              -- I1b
  ∀ a ∈ approvers log, a ∉ writers log
def ApprovedWithinLimit (log : List Decision) (s : Invoice) : Prop :=                     -- I2
  standsApproved s → ∃ d ∈ log, d.approves = true ∧ d.actor ≠ s.createdBy ∧
    d.before.totalAmount = s.totalAmount ∧ s.totalAmount ≤ d.actorLimit
def PositiveTotal (s : Invoice) : Prop :=                                                 -- I3
  s.phase ≠ none → s.phase ≠ some .draft → s.phase ≠ some .discarded → 0 < s.totalAmount
def TerminalIsFinal (b : Body) (s : Invoice) : Prop :=                                    -- I4
  (s.phase = some .voided ∨ s.phase = some .discarded) → ∀ c ctx, ∃ r, b.decide s c ctx = .error r
def HoldRemembers (s : Invoice) : Prop :=                                                 -- I5
  (s.phase = some .onHold → s.heldFromPhase = some .submitted ∨ s.heldFromPhase = some .approved) ∧
  (s.phase ≠ some .onHold → s.heldFromPhase = none)
def PaidAfterApprovedAndScheduled (log : List Decision) (s : Invoice) : Prop :=           -- I6
  (∀ d ∈ log, (d.pays = true → d.before.phase = some .scheduled) ∧
              (d.schedules = true → d.before.phase = some .approved)) ∧
  (s.phase = some .paid → List.Sublist [Tag.InvoiceApproved, .PaymentScheduled, .InvoicePaid] (tags log))
def CompensationsCarryTheTotal (log : List Decision) : Prop :=                            -- I7
  ∀ d ∈ log, ∀ ev ∈ d.events, compensationOk d.before ev = true
  -- compensationOk s (.PaymentReversed e)   = s.phase = paid ∧ s.paymentRunId = some e.paymentRunId ∧
  --                                           e.amount = s.totalAmount ∧ 0 < e.amount
  -- compensationOk s (.LiabilityReversed e) = (s.phase = approved ∨ s.phase = scheduled) ∧
  --                                           e.amount = s.totalAmount ∧ 0 < e.amount
  -- compensationOk s _                      = true
def PaymentsEqualTheTotal (log : List Decision) : Prop :=                                 -- I8
  ∀ d ∈ log, ∀ ev ∈ d.events, paysOwnTotal d.before ev = true
  -- paysOwnTotal s (.PaymentRunExecuted e) = every payment of e naming s.invoiceId has amount s.totalAmount
  -- paysOwnTotal s _                       = true
```

The theorem wanted for each is `Reachable B1 log s → I log s`. "Proved" means that statement with no hypothesis
beyond `Reachable`. A statement that needs more is reported as "proved under a hypothesis", with the hypothesis and
whether the spec justifies it, and does not count toward P16. I1b is counted apart from I1 to I8: it is my
reading of the brief's wording and not a rule the spec states.

## (b) Reachable

A state with its log is reachable for a body when it is the empty state with the empty log, or is obtained from a
reachable one by folding the events of an accepted decision, for any command and any context, or by a change of
the supplier's status:

```lean
inductive Reachable (b : Body) : List Decision → Invoice → Prop
  | empty : Reachable b [] initial
  | step {log s c ctx es} : Reachable b log s → b.decide s c ctx = .ok es →
      Reachable b (log ++ [Decision.of s c ctx es]) (es.foldl b.evolve s)
  | supplierChanged {log s} (status : SupplierStatus) : Reachable b log s →
      Reachable b log { s with supplierStatus := status }
```

The third rule is there because the spec puts `supplierStatus` on the Invoice state "via SupplierContext
dependency" and no Invoice event carries it: the test `cannot submit if supplier went inactive meanwhile` gives a
state no fold of Invoice events can produce. I read it as a prop the shell refreshes before a decision, so every
value of it is reachable at any time. A rejected command changes nothing and adds nothing to the log. The context
is arbitrary at every step: no assumption is made that ids are fresh, that limits are stable, or that a `Todo`
view tells the truth.

Counterexamples are states played from the empty state (`play b script`), so each is reachable by construction.

## (c) A choice no scenario pins

A choice is a point where a body has to do something definite and at least one other behaviour passes all 54
tests of the Invoice model (41 decision tests, 13 fold tests, counted from `em parse`). A comment in the spec
does not pin a choice (only a scenario does), but the list says where a comment settles it. Five classes:

| Class | One item is |
| --- | --- |
| C1 cell | a command and a phase (or the empty state) for which no decision test gives that command a state in that phase. 16 commands by 10 columns. The linter's `em-phase-transition-uncovered` counts the same cells without the empty-state column |
| C2 guard order | a command with two or more guards whose complete order no test fixes (one item per command; the open pairs are listed) |
| C3 fold effect | a write to a state prop in `evolve` that can be deleted with every fold test still passing, or whose source (the event's prop or the state) no fold test tells apart |
| C4 number | a comparison, constant or formula whose neighbour (`<` for `≤`, another rounding, another default) passes every test |
| C5 source or input | a value in an emitted event, a reading of the context or a class of input inside a covered cell, where no test says where the value comes from or what the answer is |

Counting, fixed now. The headline number for P15 counts C1 by rule and not by cell: one item per command for all
its uncovered phases, one more per command for the empty state where that is uncovered. This is the conservative
count. The number with C1 counted per cell is given beside it and related to the linter's count. An alternative
is "demonstrated" when a body that contains it is in the build and passes all 54 tests (B0 and E0 of section (d)
do this for C1 and C3); otherwise it is argued from the tests and marked so.

How a test is ported, since "passes" depends on it: the given state is the empty state with the pinned props; a
given view goes into the context; a prop a test leaves out is the type's default (0, "", [], none); the acting
user is the fixture user of the slice's role (Clerk anna, Approver bo, Controller dina); `then` is one rejection,
or the whole event list in order with the pinned props equal; `minted` is "not the default id".

## (d) B0, the second body

Rule, fixed before any body is run: **B0 is B1 with every phase guard relaxed to what a scenario shows.** A phase
guard is a guard whose condition reads only `state.phase`. For a command C that addresses an existing invoice, B1
rejects C in every phase outside the set the spec's prose allows. B0 rejects C, with the same rejection, only in
the phases where some decision test shows C rejected for its phase, and lets it through in every other phase.
Everything else is B1 by construction: the same `evolve`, the same context, the same order of guards, the same
guards on existence (`InvoiceNotFound` on the empty state or a foreign id; `DraftInvoice` on an invoice that
exists), on version, on the acting user, on amounts, reasons and dates, and the same events built from the same
state props. Where B1's accepted path cannot build its event because the state lacks the value (no held-from
phase, no payment run id), B0 answers as B1 does. In Lean the two are one function applied to two tables.

Two rules were considered. The other, the brief's suggestion, relaxes every guard to the phase its test gives
(a missing reason would be refused only when holding an approved invoice, never a submitted one). I chose the
stricter one because it is the body an implementer plausibly writes: every validation the slice names, and the
phase checks the scenarios show. It is less favourable to P17: it differs from B1 in uncovered cells only, and
each of its counterexamples sits in a cell the linter already warns about. B0 must pass all 54 tests; it is not
adjusted after it is first run against the invariants.

For each invariant of (a), B0 gets either a proof or a refutation: a script played from the empty state and
checked by `decide`.

A second alternative, registered for class C3 and not as P17's body: **E0 is B1's `decide` with an `evolve` that
keeps only the writes a fold test asserts** (phase, `heldFromPhase`, `paymentRunId`, `totalAmount`, the lines of
`DraftEdited`, the version). It drops the writes of `invoiceId`, `supplierId`, `supplierStatus`, `createdBy`,
`currency`, `dueDate` and the lines of `InvoiceDrafted`. Decision tests never fold, so E0 passes them if B1 does.
I expect I1 to fail for E0 (nothing writes `createdBy`): it is there to show whether the 13 fold tests pin who
created an invoice.

## The phase machine (step 6)

The finite machine is read off B1: there is an edge from phase p to phase q when some command kind is allowed in
p by B1's table and its accepted decision can lead to q. It is tied to B1 in both directions: no accepted
decision on a reachable state leaves the edges (proved for every state, command and context), and every edge is
taken by a concrete decision on a state played from the empty state. A phase is terminal when it has no edge to
another phase. The three facts to prove on the machine: every phase is reachable from the empty state; from
every non-terminal phase a terminal phase is reachable; the terminal phases are exactly voided and discarded.
