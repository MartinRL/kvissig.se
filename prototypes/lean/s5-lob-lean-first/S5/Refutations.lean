import S5.Proofs
import S5.Alternatives
import S5.Fixtures

/-!
# lob-ap `Invoice`: counterexamples

Each theorem is a concrete history: a script of commands played from the empty state through a body's own
`decide` and `evolve` (`play`), so the log and the state it ends in are reachable by construction
(`reachable_play`), and a registered invariant that fails on them, checked by the kernel (`decide`). Every
theorem also says how many of the script's commands were accepted: all of them.

- For **B1**: I1b and I8 fail. Both were expected to (`DEFINITION.md`).
- For **B0**: I1 holds (it is proved for every phase table). I1b, I2, I3, I4, I5, I6, I7 and I8 fail.
- For **E0**: it cannot be used to test I1, because under it no invoice ever leaves draft. That is proved.
- **E1** is not registered: it was written after E0 turned out to be dead. It is B1 with one write of `evolve`
  removed, and I1 fails for it.
-/

namespace AP.Refutations

open Fixtures

/-- The id the fixture context mints for the invoice of every script. -/
def inv : Guid := ⟨900⟩

/-! ## The moves of a script -/

def drafts (ctx : Context) (lines : List InvoiceLine) : Context × Command :=
  ({ ctx with supplier := supplierView acmeId .active },
   .DraftInvoice
    { supplierId := acmeId, invoiceNumber := "A-2026-0042", dueDate := some (date 20261001), currency := "SEK",
      lines := lines })

def edits (ctx : Context) (version : Int) (lines : List InvoiceLine) : Context × Command :=
  (ctx,
   .EditDraft
    { invoiceId := inv, expectedVersion := version, invoiceNumber := "A-2026-0042",
      dueDate := some (date 20261001), currency := "SEK", lines := lines })

def discards (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .DiscardDraft { invoiceId := inv, expectedVersion := version })

def submits (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .SubmitInvoice { invoiceId := inv, expectedVersion := version })

def withdraws (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .WithdrawSubmission { invoiceId := inv, expectedVersion := version })

def reopens (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .ReopenInvoice { invoiceId := inv, expectedVersion := version })

def approves (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .ApproveInvoice { invoiceId := inv, expectedVersion := version })

def rejects (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .RejectInvoice { invoiceId := inv, expectedVersion := version, reason := "Wrong cost center" })

def holds (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .HoldInvoice { invoiceId := inv, expectedVersion := version, reason := "Supplier disputes quantity" })

def releases (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .ReleaseHold { invoiceId := inv, expectedVersion := version, resolution := "Credit note received" })

def schedules (ctx : Context) (version : Int) : Context × Command :=
  (ctx,
   .SchedulePayment
    { invoiceId := inv, expectedVersion := version, paymentDate := date 20260930, bankAccountId := mainAccount })

/-- The nightly run, with a `Todo / Due payments` view that lists the invoice at `amount`. -/
def runs (amount : Int) : Context × Command :=
  ({ system with
      due := [{ invoiceId := inv, bankAccountId := mainAccount, amount := amount, currency := "SEK",
                paymentDate := date 20260930 }] },
   .ExecutePaymentRun { runDate := date 20260930 })

def reverses (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .ReversePayment { invoiceId := inv, expectedVersion := version, reason := "Bank rejected IBAN" })

def voids (ctx : Context) (version : Int) : Context × Command :=
  (ctx, .VoidInvoice { invoiceId := inv, expectedVersion := version, reason := "Duplicate of A-2026-0041" })

/-- The reminder automation, with a `Todo / Stale approvals` view that lists the invoice. -/
def reminds : Context × Command :=
  ({ system with stale := [{ invoiceId := inv, waitingDays := 7 }] }, .RemindApprovers { asOf := date 20260910 })

/-! ## B1 -/

/-- Anna drafts an invoice of 12500. Bo submits it. Bo approves it. -/
def submitterApproves : List (Context × Command) :=
  [drafts clerk [line1], submits approver 1, approves approver 2]

/-- Anna drafts an invoice of 12500. Bo edits it to 37500. Anna submits it. Bo approves his own figures. -/
def editorApproves : List (Context × Command) :=
  [drafts clerk [line1], edits approver 1 [line1, line1, line1], submits clerk 2, approves approver 3]

/-- **I1b fails for B1**: the spec's rule is "(approver == createdBy)", and the creator is whoever drafted. The
user who submitted the invoice approves it. -/
theorem B1_refutes_fourEyes_by_the_submitter :
    ∃ log s, Reachable B1 log s ∧ log.length = 3 ∧ s.phase = some .approved ∧ ¬FourEyes log :=
  ⟨_, _, reachable_play B1 submitterApproves, by decide, by decide, by decide⟩

/-- **I1b fails for B1**, the worse way: the user who rewrote the amounts approves them. -/
theorem B1_refutes_fourEyes_by_an_editor :
    ∃ log s, Reachable B1 log s ∧ log.length = 4 ∧ s.phase = some .approved ∧ s.totalAmount = 37500 ∧
      ¬FourEyes log :=
  ⟨_, _, reachable_play B1 editorApproves, by decide, by decide, by decide, by decide⟩

/-- Anna drafts 12500 and submits, Bo approves, Anna schedules; the run's `Todo` view lists the invoice at 99999. -/
def runPaysTheViewsAmount : List (Context × Command) :=
  [drafts clerk [line1], submits clerk 1, approves approver 2, schedules clerk 3, runs 99999]

/-- **I8 fails for B1**: an invoice approved at 12500 is paid 99999, because the amount is the view's. The test
`due invoices are paid by the run` leaves a body no other source for it. -/
theorem B1_refutes_paymentsEqualTheTotal :
    ∃ log s, Reachable B1 log s ∧ log.length = 5 ∧ s.phase = some .paid ∧ s.totalAmount = 12500 ∧
      ¬PaymentsEqualTheTotal log :=
  ⟨_, _, reachable_play B1 runPaysTheViewsAmount, by decide, by decide, by decide, by decide⟩

/-! ## B0 -/

/-- **I1 holds for B0**: it holds for every phase table. -/
theorem B0_segregationOfDuties {log : List Decision} {s : Invoice} (h : Reachable B0 log s) :
    SegregationOfDuties log :=
  segregationOfDuties_for_every_table h

/-- **I1b fails for B0**, as for B1. -/
theorem B0_refutes_fourEyes : ∃ log s, Reachable B0 log s ∧ log.length = 3 ∧ ¬FourEyes log :=
  ⟨_, _, reachable_play B0 submitterApproves, by decide, by decide⟩

/-- Anna drafts an invoice and schedules its payment. No scenario shows `SchedulePayment` on a draft. -/
def scheduledFromDraft : List (Context × Command) :=
  [drafts clerk [line1], schedules clerk 1]

/-- **I2 fails for B0**: a scheduled invoice that nobody approved, or even submitted. -/
theorem B0_refutes_approvedWithinLimit :
    ∃ log s, Reachable B0 log s ∧ log.length = 2 ∧ s.phase = some .scheduled ∧ ¬ApprovedWithinLimit log s :=
  ⟨_, _, reachable_play B0 scheduledFromDraft, by decide, by decide, by decide⟩

/-- **I3 fails for B0**: the same invoice is scheduled for payment with a total of 0 (a total is set on
submission, and it was never submitted). -/
theorem B0_refutes_positiveTotal :
    ∃ log s, Reachable B0 log s ∧ log.length = 2 ∧ s.totalAmount = 0 ∧ ¬PositiveTotal s :=
  ⟨_, _, reachable_play B0 scheduledFromDraft, by decide, by decide, by decide⟩

/-- Anna drafts and submits, Bo approves, then voids it as a duplicate. -/
def voided : List (Context × Command) :=
  [drafts clerk [line1], submits clerk 1, approves approver 2, voids approver 3]

def accepts (result : Result) : Bool :=
  match result with
  | .ok _ => true
  | .error _ => false

theorem not_rejected_of_accepts {result : Result} (h : accepts result = true) : ¬∃ r, result = .error r := by
  rintro ⟨r, rfl⟩
  cases h

/-- **I4 fails for B0**: the voided invoice accepts `SubmitInvoice`. No scenario shows a submission of anything
but a draft. -/
theorem B0_refutes_terminalIsFinal :
    ∃ log s, Reachable B0 log s ∧ log.length = 4 ∧ s.phase = some .voided ∧ ¬TerminalIsFinal B0 s :=
  ⟨_, _, reachable_play B0 voided, by decide, by decide, fun h =>
    not_rejected_of_accepts (result := B0.decide (play B0 voided).2 (submits clerk 5).2 (submits clerk 5).1)
      (by decide) (h (by decide) _ _)⟩

/-- ... and then it goes all the way: submitted again, approved, scheduled, paid. -/
def voidedThenPaid : List (Context × Command) :=
  voided ++ [submits clerk 5, approves approver 6, schedules clerk 7, runs 12500]

/-- What I4 is for: under B0 an invoice whose liability was reversed is paid. -/
theorem B0_pays_a_voided_invoice :
    (play B0 voidedThenPaid).1.length = 8 ∧ (play B0 voidedThenPaid).2.phase = some .paid ∧
      Tag.LiabilityReversed ∈ tags (play B0 voidedThenPaid).1 := by
  decide

/-- Anna drafts an invoice; the controller puts the draft on hold. -/
def heldFromDraft : List (Context × Command) :=
  [drafts clerk [line1], holds controller 1]

/-- **I5 fails for B0**: an invoice on hold that remembers `draft`. The spec says "only submitted|approved can be
held", in a comment; its one refusal scenario is for a paid invoice. -/
theorem B0_refutes_holdRemembers :
    ∃ log s, Reachable B0 log s ∧ log.length = 2 ∧ s.heldFromPhase = some .draft ∧ ¬HoldRemembers s :=
  ⟨_, _, reachable_play B0 heldFromDraft, by decide, by decide, by decide⟩

/-- Anna drafts an invoice; the nightly run's `Todo` view lists it, and the run pays it. -/
def draftIsPaid : List (Context × Command) :=
  [drafts clerk [line1], runs 12500]

/-- **I6 fails for B0**: a paid invoice that was never submitted, approved or scheduled. The decision test of the
payment run gives a scheduled invoice; nothing shows the run refusing another. The realistic form of this is a
race: the view was computed before the invoice was voided or put on hold. -/
theorem B0_refutes_paidAfterApprovedAndScheduled :
    ∃ log s, Reachable B0 log s ∧ log.length = 2 ∧ s.phase = some .paid ∧
      ¬PaidAfterApprovedAndScheduled log s :=
  ⟨_, _, reachable_play B0 draftIsPaid, by decide, by decide, by decide⟩

/-- Anna drafts and submits; Bo voids the submitted invoice. -/
def voidedBeforeApproval : List (Context × Command) :=
  [drafts clerk [line1], submits clerk 1, voids approver 2]

/-- **I7 fails for B0**: a `LiabilityReversed` of 12500 for a liability that was never booked: the invoice was
not approved. -/
theorem B0_refutes_compensationsCarryTheTotal :
    ∃ log s, Reachable B0 log s ∧ log.length = 3 ∧ s.phase = some .voided ∧ ¬CompensationsCarryTheTotal log :=
  ⟨_, _, reachable_play B0 voidedBeforeApproval, by decide, by decide, by decide⟩

/-- **I8 fails for B0**, as for B1. -/
theorem B0_refutes_paymentsEqualTheTotal :
    ∃ log s, Reachable B0 log s ∧ log.length = 5 ∧ ¬PaymentsEqualTheTotal log :=
  ⟨_, _, reachable_play B0 runPaysTheViewsAmount, by decide, by decide⟩

/-! ## E0: the fold the thirteen fold tests pin

E0 passes all 54 tests. It was registered to see whether the fold tests pin who created an invoice. It answers
a blunter question: under it no invoice can be submitted, because nothing folds a due date, and `SubmitInvoice`
refuses an invoice without one. No test folds what `DraftInvoice` emits and then submits it. -/

theorem evolveAsFoldTestsShow_keeps_dueDate (s : Invoice) (ev : Event) :
    (evolveAsFoldTestsShow s ev).dueDate = s.dueDate := by
  cases ev <;> rfl

/-- Under E0 every reachable invoice is still the empty state, a draft, or discarded, and has no due date. -/
theorem E0_never_leaves_draft {log : List Decision} {s : Invoice} (h : Reachable E0 log s) :
    s.dueDate = none ∧ (s.phase = none ∨ s.phase = some .draft ∨ s.phase = some .discarded) := by
  induction h with
  | empty => exact ⟨rfl, Or.inl rfl⟩
  | step _ hd ih =>
    have hm : Move lifecycle _ _ _ := move_of_ok hd
    obtain ⟨hdue, hphase⟩ := ih
    rcases hphase with hph | hph | hph <;> cases hm <;>
      simp_all [E0, List.foldl, evolveAsFoldTestsShow, evolve, incomplete]
  | supplierChanged _ _ ih => exact ih

/-! ## E1: one write less (not registered; written after E0 turned out dead) -/


/-- Bo drafts an invoice, submits it and approves it. -/
def ownInvoice : List (Context × Command) :=
  [drafts approver [line1], submits approver 1, approves approver 2]

/-- **I1 fails for E1**: B1's `decide`, every guard in place, and the drafter approves his own invoice, because
the fold never told the state who created it. E1 passes all 13 fold tests (`Holds.E1`), and the
41 decision tests do not fold. -/
theorem E1_refutes_segregationOfDuties :
    ∃ log s, Reachable E1 log s ∧ log.length = 3 ∧ s.phase = some .approved ∧ ¬SegregationOfDuties log :=
  ⟨_, _, reachable_play E1 ownInvoice, by decide, by decide, by decide⟩

/-- ... which B1 refuses. -/
theorem B1_refuses_the_own_invoice :
    (play B1 ownInvoice).1.length = 2 ∧ (play B1 ownInvoice).2.phase = some .submitted := by
  decide

end AP.Refutations
