import S5.Lifecycle

/-!
# lob-ap `Invoice`: no reachable invoice is stuck

The facts of `S5/Lifecycle.lean` are about phases: an edge of the machine is taken by SOME state in its phase.
This file says the same of states. From every reachable invoice that is not voided or discarded, some command is
accepted and brings it strictly closer to a terminal phase (`B1_can_always_move_on`), so every reachable invoice
has a future, of at most three accepted decisions, that ends voided or discarded (`B1_can_always_finish`).

The commands used need nobody's approval limit and no `Todo` view: discard, withdraw, reopen, release, void,
reverse. This is not in the brief; it is what "from every non-terminal phase a terminal phase is reachable"
means for an invoice and not for a diagram.
-/

namespace AP

/-- How many accepted decisions a phase is from a terminal one, at most. -/
def Phase.rank : Phase → Nat
  | .voided | .discarded => 0
  | .draft | .approved | .scheduled => 1
  | .submitted | .rejected | .paid => 2
  | .onHold => 3

theorem rank_zero_iff_terminal (p : Phase) : p.rank = 0 ↔ terminal lifecycle p = true := by
  cases p <;> decide

theorem isBlank_x : isBlank "x" = false := by
  decide

/-- A paid invoice remembers the run that paid it, so `ReversePayment` never meets its dead branch. -/
theorem B1_paid_has_run {log : List Decision} {s : Invoice} (h : Reachable B1 log s) :
    s.phase = some .paid → s.paymentRunId ≠ none := by
  induction h with
  | empty => decide
  | step hr hd ih =>
    have hs := step1_of_move (good_reachable hr).hold.1 (move_of_ok hd)
    show (List.foldl evolve _ _).phase = some .paid → (List.foldl evolve _ _).paymentRunId ≠ none
    cases hs <;> simp_all [List.foldl, evolve]
  | supplierChanged _ _ ih => exact ih

/-- **No reachable invoice is stuck**: unless it is voided or discarded, some command is accepted and leads to a
phase strictly closer to a terminal one. -/
theorem B1_can_always_move_on {log : List Decision} {s : Invoice} (h : Reachable B1 log s) {p : Phase}
    (hp : s.phase = some p) (hrank : 0 < p.rank) :
    ∃ c ctx es, B1.decide s c ctx = .ok es ∧ ∃ q, (es.foldl evolve s).phase = some q ∧ q.rank < p.rank := by
  cases p with
  | voided => exact absurd hrank (by decide)
  | discarded => exact absurd hrank (by decide)
  | draft =>
    have hcell : lifecycle .DiscardDraft .draft = true := by decide
    exact ⟨.DiscardDraft { invoiceId := s.invoiceId, expectedVersion := s.version }, {},
      [.DraftDiscarded { invoiceId := s.invoiceId }],
      by simp [B1, bodyOf, decideWith, discardDraft, onInvoice, hp, hcell], .discarded, rfl, by decide⟩
  | submitted =>
    have hcell : lifecycle .WithdrawSubmission .submitted = true := by decide
    exact ⟨.WithdrawSubmission { invoiceId := s.invoiceId, expectedVersion := s.version }, {},
      [.SubmissionWithdrawn { invoiceId := s.invoiceId }],
      by simp [B1, bodyOf, decideWith, withdrawSubmission, onInvoice, hp, hcell], .draft, rfl, by decide⟩
  | rejected =>
    have hcell : lifecycle .ReopenInvoice .rejected = true := by decide
    exact ⟨.ReopenInvoice { invoiceId := s.invoiceId, expectedVersion := s.version }, {},
      [.InvoiceReopened { invoiceId := s.invoiceId }],
      by simp [B1, bodyOf, decideWith, reopenInvoice, onInvoice, hp, hcell], .draft, rfl, by decide⟩
  | approved =>
    have hcell : lifecycle .VoidInvoice .approved = true := by decide
    exact ⟨.VoidInvoice { invoiceId := s.invoiceId, expectedVersion := s.version, reason := "x" }, {},
      [.InvoiceVoided { invoiceId := s.invoiceId, reason := "x" },
       .LiabilityReversed { invoiceId := s.invoiceId, amount := s.totalAmount, currency := s.currency }],
      by simp [B1, bodyOf, decideWith, voidInvoice, onInvoice, hp, hcell, isBlank_x], .voided, rfl, by decide⟩
  | scheduled =>
    have hcell : lifecycle .VoidInvoice .scheduled = true := by decide
    exact ⟨.VoidInvoice { invoiceId := s.invoiceId, expectedVersion := s.version, reason := "x" }, {},
      [.InvoiceVoided { invoiceId := s.invoiceId, reason := "x" },
       .LiabilityReversed { invoiceId := s.invoiceId, amount := s.totalAmount, currency := s.currency }],
      by simp [B1, bodyOf, decideWith, voidInvoice, onInvoice, hp, hcell, isBlank_x], .voided, rfl, by decide⟩
  | paid =>
    have hcell : lifecycle .ReversePayment .paid = true := by decide
    cases hrun : s.paymentRunId with
    | none => exact absurd hrun (B1_paid_has_run h hp)
    | some run =>
      exact ⟨.ReversePayment { invoiceId := s.invoiceId, expectedVersion := s.version, reason := "x" }, {},
        [.PaymentReversed
          { invoiceId := s.invoiceId, paymentRunId := run, amount := s.totalAmount, reason := "x" }],
        by simp [B1, bodyOf, decideWith, reversePayment, onInvoice, hp, hcell, hrun, isBlank_x], .approved, rfl,
        by decide⟩
  | onHold =>
    have hcell : lifecycle .ReleaseHold .onHold = true := by decide
    rcases (B1_holdRemembers h).1 hp with hfrom | hfrom
    · exact ⟨.ReleaseHold { invoiceId := s.invoiceId, expectedVersion := s.version }, {},
        [.HoldReleased { invoiceId := s.invoiceId, returnedToPhase := .submitted }],
        by simp [B1, bodyOf, decideWith, releaseHold, onInvoice, hp, hcell, hfrom], .submitted, rfl, by decide⟩
    · exact ⟨.ReleaseHold { invoiceId := s.invoiceId, expectedVersion := s.version }, {},
        [.HoldReleased { invoiceId := s.invoiceId, returnedToPhase := .approved }],
        by simp [B1, bodyOf, decideWith, releaseHold, onInvoice, hp, hcell, hfrom], .approved, rfl, by decide⟩

theorem B1_can_finish_within :
    ∀ (n : Nat) {log : List Decision} {s : Invoice} {p : Phase}, Reachable B1 log s → s.phase = some p →
      p.rank ≤ n →
      ∃ rest s', Reachable B1 (log ++ rest) s' ∧ rest.length ≤ n ∧
        (s'.phase = some .voided ∨ s'.phase = some .discarded)
  | 0, log, s, p, h, hp, hn => by
    refine ⟨[], s, by simpa using h, Nat.le_refl 0, ?_⟩
    cases p <;> simp_all [Phase.rank]
  | n + 1, log, s, p, h, hp, hn => by
    by_cases hzero : p.rank = 0
    · obtain ⟨rest, s', hr, hlen, hterminal⟩ := B1_can_finish_within n h hp (by omega)
      exact ⟨rest, s', hr, by omega, hterminal⟩
    · obtain ⟨c, ctx, es, hd, q, hq, hlt⟩ := B1_can_always_move_on h hp (by omega)
      obtain ⟨rest, s', hr, hlen, hterminal⟩ :=
        B1_can_finish_within n (Reachable.step h hd) hq (by omega)
      refine ⟨Decision.of s c ctx es :: rest, s', ?_, by simpa using hlen, hterminal⟩
      simpa [List.append_assoc] using hr

/-- **Every reachable invoice can be brought to a terminal phase**, by at most three more accepted decisions. -/
theorem B1_can_always_finish {log : List Decision} {s : Invoice} {p : Phase} (h : Reachable B1 log s)
    (hp : s.phase = some p) :
    ∃ rest s', Reachable B1 (log ++ rest) s' ∧ rest.length ≤ 3 ∧
      (s'.phase = some .voided ∨ s'.phase = some .discarded) :=
  B1_can_finish_within 3 h hp (by cases p <;> decide)

end AP
