import S5.Reachable

/-!
# lob-ap `Invoice`: what an accepted decision is

`Move pol s ctx es` lists the fifteen shapes an accepted decision can have, for any phase table: which events it
appends, and what was true of the state and the context when it was taken. `move_of_ok` proves the list complete:
whenever `decideWith` accepts, the events are one of these. Every theorem about every reachable state goes through
it, so the sixteen commands are opened once.

`Step1` is the same list for B1's table, with the phases written out.
-/

namespace AP

/-! ## Opening the shared guards -/

theorem onInvoice_ok {pol : Policy} {kind : Kind} {s : Invoice} {invoiceId : Guid} {expectedVersion : Int}
    {body : Phase → Result} {es : List Event}
    (h : onInvoice pol kind s invoiceId expectedVersion body = .ok es) :
    ∃ p, s.phase = some p ∧ s.invoiceId = invoiceId ∧ pol kind p = true ∧ s.version = expectedVersion ∧
      body p = .ok es := by
  unfold onInvoice at h
  split at h
  · cases h
  · next p hp =>
    split at h
    · cases h
    · next hid =>
      split at h
      · cases h
      · next hpol =>
        split at h
        · cases h
        · next hversion =>
          exact ⟨p, hp, by simpa using hid, by simpa using hpol, by simpa using hversion, h⟩

theorem approvalGuards_ok {s : Invoice} {ctx : Context} {comment : String} {es : List Event}
    (h : approvalGuards s ctx comment = .ok es) :
    ctx.actor ≠ s.createdBy ∧ s.totalAmount ≤ ctx.approvalLimit ctx.actor ∧
      ∃ e : InvoiceApproved, e.approvedBy = ctx.actor ∧ es = [.InvoiceApproved e] := by
  unfold approvalGuards at h
  split at h
  · cases h
  · next hown =>
    split at h
    · cases h
    · next hlimit =>
      cases h
      exact ⟨hown, by omega, _, rfl, rfl⟩

theorem total_pos_of_complete {s : Invoice} (h : ¬incomplete s = true) : 0 < total s.lines := by
  unfold incomplete at h
  simp at h
  omega

/-! ## The shapes of an accepted decision, for any phase table -/

inductive Move (pol : Policy) (s : Invoice) (ctx : Context) : List Event → Prop
  | drafted (e : InvoiceDrafted) : s.phase = none → e.draftedBy = ctx.actor → Move pol s ctx [.InvoiceDrafted e]
  | edited (p : Phase) (e : DraftEdited) : s.phase = some p → pol .EditDraft p = true →
      Move pol s ctx [.DraftEdited e]
  | discarded (p : Phase) (e : DraftDiscarded) : s.phase = some p → pol .DiscardDraft p = true →
      Move pol s ctx [.DraftDiscarded e]
  | submitted (p : Phase) (e : InvoiceSubmitted) : s.phase = some p → pol .SubmitInvoice p = true →
      incomplete s = false → e.totalAmount = total s.lines → 0 < total s.lines →
      Move pol s ctx [.InvoiceSubmitted e]
  | withdrawn (p : Phase) (e : SubmissionWithdrawn) : s.phase = some p → pol .WithdrawSubmission p = true →
      Move pol s ctx [.SubmissionWithdrawn e]
  | reopened (p : Phase) (e : InvoiceReopened) : s.phase = some p → pol .ReopenInvoice p = true →
      Move pol s ctx [.InvoiceReopened e]
  | approved (p : Phase) (e : InvoiceApproved) : s.phase = some p →
      (pol .ApproveInvoice p = true ∨ pol .ApproveInvoices p = true) → e.approvedBy = ctx.actor →
      ctx.actor ≠ s.createdBy → s.totalAmount ≤ ctx.approvalLimit ctx.actor → Move pol s ctx [.InvoiceApproved e]
  | rejected (p : Phase) (e : InvoiceRejected) : s.phase = some p → pol .RejectInvoice p = true →
      Move pol s ctx [.InvoiceRejected e]
  | held (p : Phase) (e : InvoiceHeld) : s.phase = some p → pol .HoldInvoice p = true → e.heldFromPhase = p →
      Move pol s ctx [.InvoiceHeld e]
  | released (p q : Phase) (e : HoldReleased) : s.phase = some p → pol .ReleaseHold p = true →
      s.heldFromPhase = some q → e.returnedToPhase = q → Move pol s ctx [.HoldReleased e]
  | scheduled (p : Phase) (e : PaymentScheduled) : s.phase = some p → pol .SchedulePayment p = true →
      Move pol s ctx [.PaymentScheduled e]
  | paid (p : Phase) (run : PaymentRunExecuted) (e : InvoicePaid) : s.phase = some p →
      pol .ExecutePaymentRun p = true → run.payments = ctx.due.map (executedPayment ctx) →
      Move pol s ctx [.PaymentRunExecuted run, .InvoicePaid e]
  | reversed (p : Phase) (e : PaymentReversed) : s.phase = some p → pol .ReversePayment p = true →
      s.paymentRunId = some e.paymentRunId → e.amount = s.totalAmount → Move pol s ctx [.PaymentReversed e]
  | voided (p : Phase) (v : InvoiceVoided) (e : LiabilityReversed) : s.phase = some p →
      pol .VoidInvoice p = true → e.amount = s.totalAmount →
      Move pol s ctx [.InvoiceVoided v, .LiabilityReversed e]
  | reminded (p : Phase) (e : ApprovalReminderSent) : s.phase = some p → pol .RemindApprovers p = true →
      Move pol s ctx [.ApprovalReminderSent e]

/-- Whatever `decideWith` accepts is one of the fifteen moves. -/
theorem move_of_ok {pol : Policy} {s : Invoice} {c : Command} {ctx : Context} {es : List Event}
    (h : decideWith pol s c ctx = .ok es) : Move pol s ctx es := by
  cases c with
  | DraftInvoice c =>
    simp only [decideWith, draftInvoice] at h
    split at h
    · cases h
    · next hp =>
      split at h
      · cases h
      · cases h
      · cases h
        exact .drafted _ hp rfl
  | EditDraft c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : editDraft pol s c ctx = .ok es)
    cases hb
    exact .edited p _ hp hpol
  | DiscardDraft c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : discardDraft pol s c ctx = .ok es)
    cases hb
    exact .discarded p _ hp hpol
  | SubmitInvoice c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : submitInvoice pol s c ctx = .ok es)
    split at hb
    · cases hb
    · split at hb
      · cases hb
      · next hcomplete =>
        cases hb
        exact .submitted p _ hp hpol (by simpa using hcomplete) rfl (total_pos_of_complete hcomplete)
  | WithdrawSubmission c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : withdrawSubmission pol s c ctx = .ok es)
    cases hb
    exact .withdrawn p _ hp hpol
  | ReopenInvoice c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : reopenInvoice pol s c ctx = .ok es)
    cases hb
    exact .reopened p _ hp hpol
  | ApproveInvoice c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : approveInvoice pol s c ctx = .ok es)
    obtain ⟨hown, hlimit, e, he, rfl⟩ := approvalGuards_ok hb
    exact .approved p e hp (Or.inl hpol) he hown hlimit
  | RejectInvoice c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : rejectInvoice pol s c ctx = .ok es)
    split at hb
    · cases hb
    · split at hb
      · cases hb
      · cases hb
        exact .rejected p _ hp hpol
  | ApproveInvoices c =>
    simp only [decideWith, approveInvoices] at h
    split at h
    · cases h
    · split at h
      · cases h
      · next p hp =>
        split at h
        · cases h
        · split at h
          · cases h
          · next hpol =>
            obtain ⟨hown, hlimit, e, he, rfl⟩ := approvalGuards_ok h
            exact .approved p e hp (Or.inr (by simpa using hpol)) he hown hlimit
  | HoldInvoice c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : holdInvoice pol s c ctx = .ok es)
    split at hb
    · cases hb
    · cases hb
      exact .held p _ hp hpol rfl
  | ReleaseHold c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : releaseHold pol s c ctx = .ok es)
    split at hb
    · cases hb
    · next q hq =>
      cases hb
      exact .released p q _ hp hpol hq rfl
  | SchedulePayment c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : schedulePayment pol s c ctx = .ok es)
    split at hb
    · cases hb
    · cases hb
      exact .scheduled p _ hp hpol
  | ExecutePaymentRun c =>
    simp only [decideWith, executePaymentRun] at h
    split at h
    · cases h
    · next p hp =>
      split at h
      · cases h
      · split at h
        · cases h
        · next hpol =>
          cases h
          exact .paid p _ _ hp (by simpa using hpol) rfl
  | ReversePayment c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : reversePayment pol s c ctx = .ok es)
    split at hb
    · cases hb
    · split at hb
      · cases hb
      · next r hr =>
        cases hb
        exact .reversed p _ hp hpol hr rfl
  | VoidInvoice c =>
    obtain ⟨p, hp, -, hpol, -, hb⟩ := onInvoice_ok (h : voidInvoice pol s c ctx = .ok es)
    split at hb
    · cases hb
    · cases hb
      exact .voided p _ _ hp hpol rfl
  | RemindApprovers c =>
    simp only [decideWith, remindApprovers] at h
    split at h
    · cases h
    · next p hp =>
      split at h
      · cases h
      · split at h
        · cases h
        · next hpol =>
          cases h
          exact .reminded p _ hp (by simpa using hpol)

/-! ## B1's table, read as phases -/

@[simp] theorem lifecycle_editDraft (p : Phase) : lifecycle .EditDraft p = true ↔ p = .draft := by
  cases p <;> decide

@[simp] theorem lifecycle_discardDraft (p : Phase) : lifecycle .DiscardDraft p = true ↔ p = .draft := by
  cases p <;> decide

@[simp] theorem lifecycle_submitInvoice (p : Phase) : lifecycle .SubmitInvoice p = true ↔ p = .draft := by
  cases p <;> decide

@[simp] theorem lifecycle_withdrawSubmission (p : Phase) :
    lifecycle .WithdrawSubmission p = true ↔ p = .submitted := by
  cases p <;> decide

@[simp] theorem lifecycle_reopenInvoice (p : Phase) : lifecycle .ReopenInvoice p = true ↔ p = .rejected := by
  cases p <;> decide

@[simp] theorem lifecycle_approveInvoice (p : Phase) : lifecycle .ApproveInvoice p = true ↔ p = .submitted := by
  cases p <;> decide

@[simp] theorem lifecycle_rejectInvoice (p : Phase) : lifecycle .RejectInvoice p = true ↔ p = .submitted := by
  cases p <;> decide

@[simp] theorem lifecycle_approveInvoices (p : Phase) : lifecycle .ApproveInvoices p = true ↔ p = .submitted := by
  cases p <;> decide

@[simp] theorem lifecycle_holdInvoice (p : Phase) :
    lifecycle .HoldInvoice p = true ↔ p = .submitted ∨ p = .approved := by
  cases p <;> decide

@[simp] theorem lifecycle_releaseHold (p : Phase) : lifecycle .ReleaseHold p = true ↔ p = .onHold := by
  cases p <;> decide

@[simp] theorem lifecycle_schedulePayment (p : Phase) : lifecycle .SchedulePayment p = true ↔ p = .approved := by
  cases p <;> decide

@[simp] theorem lifecycle_executePaymentRun (p : Phase) :
    lifecycle .ExecutePaymentRun p = true ↔ p = .scheduled := by
  cases p <;> decide

@[simp] theorem lifecycle_reversePayment (p : Phase) : lifecycle .ReversePayment p = true ↔ p = .paid := by
  cases p <;> decide

@[simp] theorem lifecycle_voidInvoice (p : Phase) :
    lifecycle .VoidInvoice p = true ↔ p = .approved ∨ p = .scheduled := by
  cases p <;> decide

@[simp] theorem lifecycle_remindApprovers (p : Phase) : lifecycle .RemindApprovers p = true ↔ p = .submitted := by
  cases p <;> decide

/-! ## B1's moves, with the phases written out -/

/-- The eighteen transitions of B1. A release is split by where it returns to, a hold and a void by where they
start: no constructor leaves a phase open. -/
inductive Step1 (s : Invoice) (ctx : Context) : List Event → Prop
  | draft (e : InvoiceDrafted) : s.phase = none → e.draftedBy = ctx.actor → Step1 s ctx [.InvoiceDrafted e]
  | edit (e : DraftEdited) : s.phase = some .draft → Step1 s ctx [.DraftEdited e]
  | discard (e : DraftDiscarded) : s.phase = some .draft → Step1 s ctx [.DraftDiscarded e]
  | submit (e : InvoiceSubmitted) : s.phase = some .draft → e.totalAmount = total s.lines →
      0 < total s.lines → Step1 s ctx [.InvoiceSubmitted e]
  | withdraw (e : SubmissionWithdrawn) : s.phase = some .submitted → Step1 s ctx [.SubmissionWithdrawn e]
  | reopen (e : InvoiceReopened) : s.phase = some .rejected → Step1 s ctx [.InvoiceReopened e]
  | approve (e : InvoiceApproved) : s.phase = some .submitted → e.approvedBy = ctx.actor →
      ctx.actor ≠ s.createdBy → s.totalAmount ≤ ctx.approvalLimit ctx.actor → Step1 s ctx [.InvoiceApproved e]
  | reject (e : InvoiceRejected) : s.phase = some .submitted → Step1 s ctx [.InvoiceRejected e]
  | holdSubmitted (e : InvoiceHeld) : s.phase = some .submitted → e.heldFromPhase = .submitted →
      Step1 s ctx [.InvoiceHeld e]
  | holdApproved (e : InvoiceHeld) : s.phase = some .approved → e.heldFromPhase = .approved →
      Step1 s ctx [.InvoiceHeld e]
  | releaseToSubmitted (e : HoldReleased) : s.phase = some .onHold → s.heldFromPhase = some .submitted →
      e.returnedToPhase = .submitted → Step1 s ctx [.HoldReleased e]
  | releaseToApproved (e : HoldReleased) : s.phase = some .onHold → s.heldFromPhase = some .approved →
      e.returnedToPhase = .approved → Step1 s ctx [.HoldReleased e]
  | schedule (e : PaymentScheduled) : s.phase = some .approved → Step1 s ctx [.PaymentScheduled e]
  | pay (run : PaymentRunExecuted) (e : InvoicePaid) : s.phase = some .scheduled →
      Step1 s ctx [.PaymentRunExecuted run, .InvoicePaid e]
  | reverse (e : PaymentReversed) : s.phase = some .paid → s.paymentRunId = some e.paymentRunId →
      e.amount = s.totalAmount → Step1 s ctx [.PaymentReversed e]
  | voidApproved (v : InvoiceVoided) (e : LiabilityReversed) : s.phase = some .approved →
      e.amount = s.totalAmount → Step1 s ctx [.InvoiceVoided v, .LiabilityReversed e]
  | voidScheduled (v : InvoiceVoided) (e : LiabilityReversed) : s.phase = some .scheduled →
      e.amount = s.totalAmount → Step1 s ctx [.InvoiceVoided v, .LiabilityReversed e]
  | remind (e : ApprovalReminderSent) : s.phase = some .submitted → Step1 s ctx [.ApprovalReminderSent e]

/-- A move under B1's table is one of the eighteen, given that a hold remembers a phase it can return to. -/
theorem step1_of_move {s : Invoice} {ctx : Context} {es : List Event}
    (hold : s.phase = some .onHold → s.heldFromPhase = some .submitted ∨ s.heldFromPhase = some .approved)
    (hm : Move lifecycle s ctx es) : Step1 s ctx es := by
  cases hm with
  | drafted e hp he => exact .draft e hp he
  | edited p e hp hpol =>
    obtain rfl := (lifecycle_editDraft p).mp hpol
    exact .edit e hp
  | discarded p e hp hpol =>
    obtain rfl := (lifecycle_discardDraft p).mp hpol
    exact .discard e hp
  | submitted p e hp hpol _ he hpos =>
    obtain rfl := (lifecycle_submitInvoice p).mp hpol
    exact .submit e hp he hpos
  | withdrawn p e hp hpol =>
    obtain rfl := (lifecycle_withdrawSubmission p).mp hpol
    exact .withdraw e hp
  | reopened p e hp hpol =>
    obtain rfl := (lifecycle_reopenInvoice p).mp hpol
    exact .reopen e hp
  | approved p e hp hpol he hown hlimit =>
    have hsub : p = .submitted := by
      rcases hpol with h | h
      · exact (lifecycle_approveInvoice p).mp h
      · exact (lifecycle_approveInvoices p).mp h
    subst hsub
    exact .approve e hp he hown hlimit
  | rejected p e hp hpol =>
    obtain rfl := (lifecycle_rejectInvoice p).mp hpol
    exact .reject e hp
  | held p e hp hpol he =>
    rcases (lifecycle_holdInvoice p).mp hpol with rfl | rfl
    · exact .holdSubmitted e hp he
    · exact .holdApproved e hp he
  | released p q e hp hpol hq he =>
    obtain rfl := (lifecycle_releaseHold p).mp hpol
    rcases hold hp with h | h
    · have hqs : q = .submitted := by simpa [hq] using h
      subst hqs
      exact .releaseToSubmitted e hp hq he
    · have hqa : q = .approved := by simpa [hq] using h
      subst hqa
      exact .releaseToApproved e hp hq he
  | scheduled p e hp hpol =>
    obtain rfl := (lifecycle_schedulePayment p).mp hpol
    exact .schedule e hp
  | paid p run e hp hpol _ =>
    obtain rfl := (lifecycle_executePaymentRun p).mp hpol
    exact .pay run e hp
  | reversed p e hp hpol hrun he =>
    obtain rfl := (lifecycle_reversePayment p).mp hpol
    exact .reverse e hp hrun he
  | voided p v e hp hpol he =>
    rcases (lifecycle_voidInvoice p).mp hpol with rfl | rfl
    · exact .voidApproved v e hp he
    · exact .voidScheduled v e hp he
  | reminded p e hp hpol =>
    obtain rfl := (lifecycle_remindApprovers p).mp hpol
    exact .remind e hp

end AP
