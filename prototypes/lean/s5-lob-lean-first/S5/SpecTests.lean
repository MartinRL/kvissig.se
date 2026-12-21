import S5.Decider
import S5.Fixtures

/-!
# lob-ap `Invoice`: the spec's 54 tests, as checks on a body

Every decision test (41) and fold test (13) of the `Invoice` model, in document order, each a function from a
body to `Bool`. `S5/SpecTheorems.lean` states each one as a theorem for B1, for B0 and for E0.

How a test is read (`DEFINITION.md`, section (c)): the given state is the empty state with the pinned props; a
given view goes into the context; a prop the test leaves out is the default; the acting user is the fixture user
of the slice's role; `then` is one rejection, or the whole event list in order with the pinned props equal;
`minted` is "not the default id".

The 24 other tests of the document are projections (11), and decisions and folds of `Supplier` (13): not ported.
-/

namespace AP.SpecTest

open Fixtures

def rejectedWith (result : Result) (rejection : Rejection) : Bool :=
  match result with
  | .error r => r == rejection
  | .ok _ => false

/-! ### ✍️ Draft Invoice -/

def draft_can_be_saved_for_an_active_supplier (b : Body) : Bool :=
  match b.decide {}
      (.DraftInvoice
        { supplierId := acmeId, invoiceNumber := "A-2026-0042", invoiceDate := some (date 20260901),
          dueDate := some (date 20261001), currency := "SEK", lines := [line1], costCenter := "CC-100" })
      { clerk with supplier := supplierView acmeId .active } with
  | .ok [.InvoiceDrafted e] =>
    e.invoiceId != default && e.supplierId == acmeId && e.invoiceNumber == "A-2026-0042" && e.currency == "SEK" &&
      e.lines == [line1] && e.draftedBy == annaId
  | _ => false

def cannot_draft_against_an_inactive_supplier (b : Body) : Bool :=
  rejectedWith
    (b.decide {} (.DraftInvoice { supplierId := acmeId, invoiceNumber := "A-2026-0043" })
      { clerk with supplier := supplierView acmeId .inactive })
    .SupplierInactive

/-! ### ✍️ Edit Draft -/

def draft_can_be_edited (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .draft, version := 1 }
      (.EditDraft { invoiceId := inv1, expectedVersion := 1, costCenter := "CC-200" }) clerk with
  | .ok [.DraftEdited e] => e.invoiceId == inv1 && e.costCenter == "CC-200" && e.editedBy == annaId
  | _ => false

def cannot_edit_a_submitted_invoice_as_a_draft (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .submitted, version := 2 }
      (.EditDraft { invoiceId := inv1, expectedVersion := 2, costCenter := "CC-200" }) clerk)
    .InvoiceNotDraft

def concurrent_draft_edit_is_rejected (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .draft, version := 2 }
      (.EditDraft { invoiceId := inv1, expectedVersion := 1, costCenter := "CC-200" }) clerk)
    .ConcurrentEdit

/-! ### ✍️ Discard Draft -/

def draft_can_be_discarded (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .draft, version := 1 }
      (.DiscardDraft { invoiceId := inv1, expectedVersion := 1 }) clerk with
  | .ok [.DraftDiscarded e] => e.invoiceId == inv1 && e.discardedBy == annaId
  | _ => false

def cannot_discard_a_submitted_invoice (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .submitted, version := 2 }
      (.DiscardDraft { invoiceId := inv1, expectedVersion := 2 }) clerk)
    .InvoiceNotDraft

/-! ### ✍️ Submit Invoice -/

def complete_draft_can_be_submitted (b : Body) : Bool :=
  match b.decide
      { invoiceId := inv1, phase := some .draft, version := 2, lines := [line1], dueDate := some (date 20261001),
        supplierStatus := .active }
      (.SubmitInvoice { invoiceId := inv1, expectedVersion := 2 }) clerk with
  | .ok [.InvoiceSubmitted e] => e.invoiceId == inv1 && e.totalAmount == 12500 && e.submittedBy == annaId
  | _ => false

def cannot_submit_an_incomplete_draft (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .draft, version := 1, lines := [], supplierStatus := .active }
      (.SubmitInvoice { invoiceId := inv1, expectedVersion := 1 }) clerk)
    .InvoiceIncomplete

def cannot_submit_if_supplier_went_inactive_meanwhile (b : Body) : Bool :=
  rejectedWith
    (b.decide
      { invoiceId := inv1, phase := some .draft, version := 2, lines := [line1], supplierStatus := .inactive }
      (.SubmitInvoice { invoiceId := inv1, expectedVersion := 2 }) clerk)
    .SupplierInactive

/-! ### ✍️ Withdraw Submission -/

def submitted_invoice_can_be_withdrawn_back_to_draft (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .submitted, version := 3 }
      (.WithdrawSubmission { invoiceId := inv1, expectedVersion := 3 }) clerk with
  | .ok [.SubmissionWithdrawn e] => e.invoiceId == inv1 && e.withdrawnBy == annaId
  | _ => false

def cannot_withdraw_an_approved_invoice (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .approved, version := 4 }
      (.WithdrawSubmission { invoiceId := inv1, expectedVersion := 4 }) clerk)
    .InvoiceNotSubmitted

/-! ### ✍️ Reopen Rejected Invoice -/

def rejected_invoice_can_be_reopened_as_draft (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .rejected, version := 4 }
      (.ReopenInvoice { invoiceId := inv1, expectedVersion := 4 }) clerk with
  | .ok [.InvoiceReopened e] => e.invoiceId == inv1 && e.reopenedBy == annaId
  | _ => false

/-! ### ✍️ Approve Invoice -/

def submitted_invoice_within_limit_can_be_approved (b : Body) : Bool :=
  match b.decide
      { invoiceId := inv1, phase := some .submitted, version := 3, totalAmount := 12500, createdBy := annaId }
      (.ApproveInvoice { invoiceId := inv1, expectedVersion := 3 }) approver with
  | .ok [.InvoiceApproved e] => e.invoiceId == inv1 && e.approvedBy == boId
  | _ => false

def cannot_approve_own_invoice (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .submitted, version := 3, totalAmount := 12500, createdBy := boId }
      (.ApproveInvoice { invoiceId := inv1, expectedVersion := 3 }) approver)
    .CannotApproveOwnInvoice

def cannot_approve_above_own_limit (b : Body) : Bool :=
  rejectedWith
    (b.decide
      { invoiceId := inv1, phase := some .submitted, version := 3, totalAmount := 120000, createdBy := annaId }
      (.ApproveInvoice { invoiceId := inv1, expectedVersion := 3 }) approver)
    .ExceedsApprovalLimit

def cannot_approve_a_draft (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .draft, version := 1, createdBy := annaId }
      (.ApproveInvoice { invoiceId := inv1, expectedVersion := 1 }) approver)
    .InvoiceNotSubmitted

/-! ### ✍️ Reject Invoice -/

def submitted_invoice_can_be_rejected_with_a_reason (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .submitted, version := 3, createdBy := annaId }
      (.RejectInvoice { invoiceId := inv1, expectedVersion := 3, reason := "Wrong cost center" }) approver with
  | .ok [.InvoiceRejected e] => e.invoiceId == inv1 && e.rejectedBy == boId && e.reason == "Wrong cost center"
  | _ => false

def cannot_reject_without_a_reason (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .submitted, version := 3, createdBy := annaId }
      (.RejectInvoice { invoiceId := inv1, expectedVersion := 3, reason := "" }) approver)
    .ReasonRequired

/-! ### ✍️ Bulk Approve -/

def a_selected_eligible_invoice_is_approved (b : Body) : Bool :=
  match b.decide
      { invoiceId := inv1, phase := some .submitted, version := 3, totalAmount := 12500, createdBy := annaId }
      (.ApproveInvoices { invoiceIds := [inv1, inv2, inv3] }) approver with
  | .ok [.InvoiceApproved e] => e.invoiceId == inv1 && e.approvedBy == boId
  | _ => false

def a_selected_invoice_over_the_approvers_limit_is_skipped (b : Body) : Bool :=
  rejectedWith
    (b.decide
      { invoiceId := inv2, phase := some .submitted, version := 2, totalAmount := 900000, createdBy := annaId }
      (.ApproveInvoices { invoiceIds := [inv1, inv2, inv3] }) approver)
    .ExceedsApprovalLimit

def a_selected_own_invoice_is_skipped (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv3, phase := some .submitted, version := 1, totalAmount := 100, createdBy := boId }
      (.ApproveInvoices { invoiceIds := [inv1, inv2, inv3] }) approver)
    .CannotApproveOwnInvoice

def empty_selection_is_rejected (b : Body) : Bool :=
  rejectedWith (b.decide {} (.ApproveInvoices { invoiceIds := [] }) approver) .NothingSelected

/-! ### ✍️ Place On Hold -/

def approved_invoice_can_be_put_on_hold (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .approved, version := 4 }
      (.HoldInvoice { invoiceId := inv1, expectedVersion := 4, reason := "Supplier disputes quantity" })
      controller with
  | .ok [.InvoiceHeld e] =>
    e.invoiceId == inv1 && e.heldFromPhase == .approved && e.reason == "Supplier disputes quantity" &&
      e.heldBy == dinaId
  | _ => false

def submitted_invoice_can_be_put_on_hold (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .submitted, version := 3 }
      (.HoldInvoice { invoiceId := inv1, expectedVersion := 3, reason := "Supplier disputes quantity" })
      controller with
  | .ok [.InvoiceHeld e] =>
    e.invoiceId == inv1 && e.heldFromPhase == .submitted && e.reason == "Supplier disputes quantity" &&
      e.heldBy == dinaId
  | _ => false

def cannot_hold_a_paid_invoice (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .paid, version := 7 }
      (.HoldInvoice { invoiceId := inv1, expectedVersion := 7, reason := "too late" }) controller)
    .InvoiceNotHoldable

def cannot_hold_without_a_reason (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .approved, version := 4 }
      (.HoldInvoice { invoiceId := inv1, expectedVersion := 4, reason := "" }) controller)
    .ReasonRequired

/-! ### ✍️ Release Hold -/

def released_invoice_returns_to_the_phase_it_was_held_from (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .onHold, heldFromPhase := some .approved, version := 5 }
      (.ReleaseHold { invoiceId := inv1, expectedVersion := 5, resolution := "Credit note received" })
      controller with
  | .ok [.HoldReleased e] =>
    e.invoiceId == inv1 && e.returnedToPhase == .approved && e.resolution == "Credit note received" &&
      e.releasedBy == dinaId
  | _ => false

def cannot_release_an_invoice_that_is_not_on_hold (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .approved, version := 4 }
      (.ReleaseHold { invoiceId := inv1, expectedVersion := 4, resolution := "n/a" }) controller)
    .InvoiceNotOnHold

/-! ### ✍️ Schedule Payment -/

def approved_invoice_can_be_scheduled (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .approved, version := 4 }
      (.SchedulePayment
        { invoiceId := inv1, expectedVersion := 4, paymentDate := date 20260930, bankAccountId := mainAccount })
      clerk with
  | .ok [.PaymentScheduled e] =>
    e.invoiceId == inv1 && e.paymentDate == date 20260930 && e.bankAccountId == mainAccount &&
      e.scheduledBy == annaId
  | _ => false

def cannot_schedule_a_submitted_invoice (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .submitted, version := 3 }
      (.SchedulePayment
        { invoiceId := inv1, expectedVersion := 3, paymentDate := date 20260930, bankAccountId := mainAccount })
      clerk)
    .InvoiceNotApproved

def cannot_schedule_in_the_past (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .approved, version := 4 }
      (.SchedulePayment
        { invoiceId := inv1, expectedVersion := 4, paymentDate := date 20200101, bankAccountId := mainAccount })
      clerk)
    .PaymentDateInPast

/-! ### ✍️ Execute Payment Run -/

def due_invoices_are_paid_by_the_run (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .scheduled, version := 4 }
      (.ExecutePaymentRun { runDate := date 20260930 }) { system with due := [dueInv1] } with
  | .ok [.PaymentRunExecuted run, .InvoicePaid e] =>
    run.paymentRunId != default && run.runDate == date 20260930 && run.payments == [paidInv1] &&
      run.totalAmount == 12500 && e.invoiceId == inv1 && e.paymentRunId != default && e.bankReference == "ref1"
  | _ => false

def nothing_due_means_no_run (b : Body) : Bool :=
  rejectedWith (b.decide {} (.ExecutePaymentRun { runDate := date 20260930 }) { system with due := [] })
    .NoPaymentsDue

/-! ### ✍️ Reverse Payment -/

def paid_invoice_can_be_reversed_back_to_approved (b : Body) : Bool :=
  match b.decide
      { invoiceId := inv1, phase := some .paid, version := 7, paymentRunId := some run1, totalAmount := 12500 }
      (.ReversePayment { invoiceId := inv1, expectedVersion := 7, reason := "Bank rejected IBAN" }) clerk with
  | .ok [.PaymentReversed e] =>
    e.invoiceId == inv1 && e.paymentRunId == run1 && e.amount == 12500 && e.reason == "Bank rejected IBAN" &&
      e.reversedBy == annaId
  | _ => false

def cannot_reverse_an_unpaid_invoice (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .scheduled, version := 5 }
      (.ReversePayment { invoiceId := inv1, expectedVersion := 5, reason := "n/a" }) clerk)
    .InvoiceNotPaid

/-! ### ✍️ Void Invoice -/

def approved_invoice_can_be_voided_with_compensating_reversal (b : Body) : Bool :=
  match b.decide
      { invoiceId := inv1, phase := some .approved, version := 4, totalAmount := 12500, currency := "SEK" }
      (.VoidInvoice { invoiceId := inv1, expectedVersion := 4, reason := "Duplicate of A-2026-0041" })
      approver with
  | .ok [.InvoiceVoided v, .LiabilityReversed e] =>
    v.invoiceId == inv1 && v.reason == "Duplicate of A-2026-0041" && v.voidedBy == boId && e.invoiceId == inv1 &&
      e.amount == 12500 && e.currency == "SEK"
  | _ => false

def scheduled_invoice_can_be_voided_before_the_run (b : Body) : Bool :=
  match b.decide
      { invoiceId := inv1, phase := some .scheduled, version := 5, totalAmount := 12500, currency := "SEK" }
      (.VoidInvoice { invoiceId := inv1, expectedVersion := 5, reason := "Duplicate of A-2026-0041" })
      approver with
  | .ok [.InvoiceVoided v, .LiabilityReversed e] =>
    v.invoiceId == inv1 && v.reason == "Duplicate of A-2026-0041" && v.voidedBy == boId && e.invoiceId == inv1 &&
      e.amount == 12500 && e.currency == "SEK"
  | _ => false

def cannot_void_a_paid_invoice (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .paid, version := 7 }
      (.VoidInvoice { invoiceId := inv1, expectedVersion := 7, reason := "too late" }) approver)
    .InvoiceNotVoidable

def cannot_void_a_draft (b : Body) : Bool :=
  rejectedWith
    (b.decide { invoiceId := inv1, phase := some .draft, version := 1 }
      (.VoidInvoice { invoiceId := inv1, expectedVersion := 1, reason := "n/a" }) approver)
    .InvoiceNotVoidable

/-! ### ✍️ Remind Approvers -/

def stale_invoices_get_a_reminder (b : Body) : Bool :=
  match b.decide { invoiceId := inv1, phase := some .submitted, version := 2 }
      (.RemindApprovers { asOf := date 20260910 }) { system with stale := [staleInv1] } with
  | .ok [.ApprovalReminderSent e] => e.invoiceId == inv1
  | _ => false

/-! ### 👀 Invoice Decision Model: the thirteen fold tests -/

def drafted : Event := .InvoiceDrafted { invoiceId := inv1, supplierId := acmeId, draftedBy := annaId }
def submitted : Event := .InvoiceSubmitted { invoiceId := inv1, totalAmount := 12500 }
def approved : Event := .InvoiceApproved { invoiceId := inv1, approvedBy := boId }
def scheduled : Event := .PaymentScheduled { invoiceId := inv1, paymentDate := date 20260930 }
def runExecuted : Event := .PaymentRunExecuted { paymentRunId := run1, runDate := date 20260930 }
def paid : Event := .InvoicePaid { invoiceId := inv1, paymentRunId := run1 }
def held : Event := .InvoiceHeld { invoiceId := inv1, heldFromPhase := .submitted, reason := "Dispute" }
def rejected : Event := .InvoiceRejected { invoiceId := inv1, rejectedBy := boId, reason := "Wrong cost center" }

def state_folds_the_approval_and_payment_path (b : Body) : Bool :=
  let s := b.fold
    [.InvoiceDrafted { invoiceId := inv1, supplierId := acmeId, draftedBy := annaId, lines := [line1] }, submitted,
     approved, scheduled, runExecuted, paid]
  s.phase == some .paid && s.paymentRunId == some run1 && s.version == 6

def hold_remembers_where_it_came_from (b : Body) : Bool :=
  let s := b.fold [drafted, submitted, held]
  s.phase == some .onHold && s.heldFromPhase == some .submitted && s.version == 3

def release_restores_the_held_from_phase (b : Body) : Bool :=
  let s := b.fold [drafted, submitted, held, .HoldReleased { invoiceId := inv1, returnedToPhase := .submitted }]
  s.phase == some .submitted && s.heldFromPhase == none && s.version == 4

def draft_folds_its_edits (b : Body) : Bool :=
  let s := b.fold [drafted, .DraftEdited { invoiceId := inv1, lines := [line1] }]
  s.phase == some .draft && s.lines == [line1] && s.version == 2

def discard_is_terminal (b : Body) : Bool :=
  let s := b.fold [drafted, .DraftDiscarded { invoiceId := inv1 }]
  s.phase == some .discarded && s.version == 2

def withdrawal_returns_the_submission_to_draft (b : Body) : Bool :=
  let s := b.fold [drafted, submitted, .SubmissionWithdrawn { invoiceId := inv1 }]
  s.phase == some .draft && s.version == 3

def rejection_waits_for_the_clerk (b : Body) : Bool :=
  let s := b.fold [drafted, submitted, rejected]
  s.phase == some .rejected && s.version == 3

def reopen_returns_a_rejected_invoice_to_draft (b : Body) : Bool :=
  let s := b.fold [drafted, submitted, rejected, .InvoiceReopened { invoiceId := inv1 }]
  s.phase == some .draft && s.version == 4

def approval_waits_for_scheduling (b : Body) : Bool :=
  let s := b.fold [drafted, submitted, approved]
  s.phase == some .approved && s.totalAmount == 12500 && s.version == 3

def scheduling_waits_for_the_run (b : Body) : Bool :=
  let s := b.fold [drafted, submitted, approved, scheduled]
  s.phase == some .scheduled && s.version == 4

def a_reminder_leaves_the_phase_alone (b : Body) : Bool :=
  let s := b.fold [drafted, submitted, .ApprovalReminderSent { invoiceId := inv1 }]
  s.phase == some .submitted && s.version == 3

def reversal_returns_a_paid_invoice_to_approved (b : Body) : Bool :=
  let s := b.fold
    [drafted, submitted, approved, scheduled, runExecuted, paid,
     .PaymentReversed { invoiceId := inv1, paymentRunId := run1, reversedBy := annaId }]
  s.phase == some .approved && s.paymentRunId == none && s.version == 7

def void_reverses_the_liability (b : Body) : Bool :=
  let s := b.fold
    [drafted, submitted, approved,
     .InvoiceVoided { invoiceId := inv1, voidedBy := boId, reason := "Duplicate of A-2026-0041" },
     .LiabilityReversed { invoiceId := inv1, amount := 12500, currency := "SEK", reversedBy := boId }]
  s.phase == some .voided && s.version == 5

end AP.SpecTest
