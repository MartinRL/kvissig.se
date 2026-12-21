import S5.Moves
import S5.Invariants

/-!
# lob-ap `Invoice`: the invariants, proved for B1 on every reachable state

For every log and state reachable for B1 (`DEFINITION.md`, section (b)): I1, I2, I3, I4, I5, I6 and I7.
I1 is proved for every phase table, so it holds for B0 as well. I4 holds for every state, reachable or not.
I1b and I8 are not here: `S5/Refutations.lean` refutes both for B1.

The shape is that of S2: one invariant strong enough to be inductive (`Good`), kept by every move (`Step1`,
eighteen cases, each closed by `simp_all`), and the registered statements read off it.
-/

namespace AP

/-! ## The log grows at the end -/

theorem drafters_snoc (log : List Decision) (d : Decision) :
    drafters (log ++ [d]) = drafters log ++ d.events.filterMap Event.drafter? := by
  simp [drafters]

theorem approvers_snoc (log : List Decision) (d : Decision) :
    approvers (log ++ [d]) = approvers log ++ d.events.filterMap Event.approver? := by
  simp [approvers]

theorem tags_snoc (log : List Decision) (d : Decision) :
    tags (log ++ [d]) = tags log ++ d.events.map Event.tag := by
  simp [tags]

/-! ## I1, for every phase table: who created the invoice is fixed by its first event -/

/-- Inductive form of I1: every `InvoiceDrafted` of the log names the creator the state holds, and no
`InvoiceApproved` does. -/
structure Origin (log : List Decision) (s : Invoice) : Prop where
  nothing_yet : s.phase = none → drafters log = [] ∧ approvers log = []
  drafter : ∀ a ∈ drafters log, a = s.createdBy
  approver : ∀ a ∈ approvers log, a ≠ s.createdBy

theorem origin_step {pol : Policy} {log : List Decision} {s : Invoice} {c : Command} {ctx : Context}
    {es : List Event} (ih : Origin log s) (hm : Move pol s ctx es) :
    Origin (log ++ [Decision.of s c ctx es]) (es.foldl evolve s) := by
  obtain ⟨h0, h1, h2⟩ := ih
  cases hm with
  | drafted e hp he =>
    obtain ⟨hd, ha⟩ := h0 hp
    refine ⟨?_, ?_, ?_⟩
    · intro h
      simp [List.foldl, evolve] at h
    · simp [drafters_snoc, hd, Decision.of, Event.drafter?, List.foldl, evolve]
    · simp [approvers_snoc, ha, Decision.of, Event.approver?]
  | approved p e hp hpol he hown hlimit =>
    refine ⟨?_, ?_, ?_⟩
    · intro h
      simp [List.foldl, evolve] at h
    · simpa [drafters_snoc, Decision.of, Event.drafter?, List.foldl, evolve] using h1
    · intro a ha
      have hmem : a ∈ approvers log ∨ a = ctx.actor := by
        simpa [approvers_snoc, Decision.of, Event.approver?, he] using ha
      rcases hmem with hmem | rfl
      · exact h2 a hmem
      · exact hown
  | _ =>
    refine ⟨?_, ?_, ?_⟩
    · intro h
      simp_all [List.foldl, evolve]
    · simpa [drafters_snoc, Decision.of, Event.drafter?, List.foldl, evolve] using h1
    · simpa [approvers_snoc, Decision.of, Event.approver?, List.foldl, evolve] using h2

theorem origin_reachable {pol : Policy} {log : List Decision} {s : Invoice}
    (h : Reachable (bodyOf pol) log s) : Origin log s := by
  induction h with
  | empty => exact ⟨fun _ => ⟨rfl, rfl⟩, by simp [drafters], by simp [approvers]⟩
  | step _ hd ih => exact origin_step ih (move_of_ok hd)
  | supplierChanged _ _ ih => exact ⟨ih.nothing_yet, ih.drafter, ih.approver⟩

/-- **I1**, for any phase table whatever: nobody who drafted an invoice has ever approved it. The life cycle plays
no part: the guard on the acting user and the fact that only the first event writes `createdBy` are enough. -/
theorem segregationOfDuties_for_every_table {pol : Policy} {log : List Decision} {s : Invoice}
    (h : Reachable (bodyOf pol) log s) : SegregationOfDuties log := by
  have ho := origin_reachable h
  intro a ha hd
  exact ho.approver a ha (ho.drafter a hd)

/-! ## The inductive invariant of B1 -/

/-- What is true of one logged decision of B1: the two halves of I6 about decisions, and I7. -/
abbrev DecisionOk (d : Decision) : Prop :=
  (d.pays = true → d.before.phase = some .scheduled) ∧ (d.schedules = true → d.before.phase = some .approved) ∧
    ∀ ev ∈ d.events, compensationOk d.before ev = true

/-- The event types a state must have behind it, in order: an approval while it stands approved, then a
scheduling while it is scheduled, then a payment while it is paid. -/
abbrev Owes (log : List Decision) (s : Invoice) : Prop :=
  (standsApproved s → List.Sublist [Tag.InvoiceApproved] (tags log)) ∧
  (s.phase = some .scheduled → List.Sublist [Tag.InvoiceApproved, .PaymentScheduled] (tags log)) ∧
  (s.phase = some .paid → List.Sublist [Tag.InvoiceApproved, .PaymentScheduled, .InvoicePaid] (tags log))

structure Good (log : List Decision) (s : Invoice) : Prop where
  hold : HoldRemembers s
  positive : PositiveTotal s
  approval : ApprovedWithinLimit log s
  owes : Owes log s
  decisions : ∀ d ∈ log, DecisionOk d

section Steps

variable {log : List Decision} {s : Invoice} {c : Command} {ctx : Context} {es : List Event}

theorem hold_step (h : HoldRemembers s) (hs : Step1 s ctx es) : HoldRemembers (es.foldl evolve s) := by
  cases hs <;> simp_all [HoldRemembers, List.foldl, evolve]

theorem positive_step (h : PositiveTotal s) (hs : Step1 s ctx es) : PositiveTotal (es.foldl evolve s) := by
  cases hs <;> simp_all [List.foldl, evolve]

/-- The new state does not stand approved: nothing to show. -/
theorem approval_vacuous {s' : Invoice} {d0 : Decision} (h : ¬standsApproved s') :
    ApprovedWithinLimit (log ++ [d0]) s' :=
  fun h' => absurd h' h

/-- The new state stands approved because the old one did, on the same creator and total. -/
theorem approval_kept {s' : Invoice} {d0 : Decision} (h : ApprovedWithinLimit log s)
    (hst : standsApproved s' → standsApproved s) (hc : s'.createdBy = s.createdBy)
    (ht : s'.totalAmount = s.totalAmount) : ApprovedWithinLimit (log ++ [d0]) s' := by
  intro h'
  obtain ⟨d, hd, h1, h2, h3, h4⟩ := h (hst h')
  exact ⟨d, List.mem_append_left _ hd, h1, by rw [hc]; exact h2, by rw [ht]; exact h3, by rw [ht]; exact h4⟩

/-- The new decision is the approval. -/
theorem approval_new {s' : Invoice} {d0 : Decision} (h1 : d0.approves = true) (h2 : d0.actor ≠ s'.createdBy)
    (h3 : d0.before.totalAmount = s'.totalAmount) (h4 : s'.totalAmount ≤ d0.actorLimit) :
    ApprovedWithinLimit (log ++ [d0]) s' :=
  fun _ => ⟨d0, by simp, h1, h2, h3, h4⟩

theorem approval_step (h : ApprovedWithinLimit log s) (hs : Step1 s ctx es) :
    ApprovedWithinLimit (log ++ [Decision.of s c ctx es]) (es.foldl evolve s) := by
  cases hs with
  | approve e hp he hown hlimit =>
    exact approval_new (by simp [Decision.of, Decision.approves, Event.tag]) hown rfl hlimit
  | holdApproved _ hp _ => exact approval_kept h (fun _ => Or.inl hp) rfl rfl
  | releaseToApproved _ hp hq _ => exact approval_kept h (fun _ => Or.inr (Or.inr (Or.inr ⟨hp, hq⟩))) rfl rfl
  | schedule _ hp => exact approval_kept h (fun _ => Or.inl hp) rfl rfl
  | pay _ _ hp => exact approval_kept h (fun _ => Or.inr (Or.inl hp)) rfl rfl
  | reverse _ hp _ _ => exact approval_kept h (fun _ => Or.inr (Or.inr (Or.inl hp))) rfl rfl
  | _ => exact approval_vacuous (by simp_all [standsApproved, List.foldl, evolve])

theorem owes_step (h : Owes log s) (hs : Step1 s ctx es) :
    Owes (log ++ [Decision.of s c ctx es]) (es.foldl evolve s) := by
  obtain ⟨h1, h2, h3⟩ := h
  refine ⟨?_, ?_, ?_⟩
  · cases hs with
    | approve e hp he hown hlimit =>
      intro _
      rw [tags_snoc]
      exact List.sublist_append_right _ _
    | holdApproved e hp he =>
      intro _
      rw [tags_snoc]
      exact (h1 (Or.inl hp)).trans (List.sublist_append_left _ _)
    | releaseToApproved e hp hq he =>
      intro _
      rw [tags_snoc]
      exact (h1 (Or.inr (Or.inr (Or.inr ⟨hp, hq⟩)))).trans (List.sublist_append_left _ _)
    | schedule e hp =>
      intro _
      rw [tags_snoc]
      exact (h1 (Or.inl hp)).trans (List.sublist_append_left _ _)
    | pay run e hp =>
      intro _
      rw [tags_snoc]
      exact (h1 (Or.inr (Or.inl hp))).trans (List.sublist_append_left _ _)
    | reverse e hp hrun he =>
      intro _
      rw [tags_snoc]
      exact (h1 (Or.inr (Or.inr (Or.inl hp)))).trans (List.sublist_append_left _ _)
    | _ => simp_all [standsApproved, List.foldl, evolve]
  · cases hs with
    | schedule e hp =>
      intro _
      rw [tags_snoc]
      exact (h1 (Or.inl hp)).append (List.Sublist.refl [Tag.PaymentScheduled])
    | _ => simp_all [List.foldl, evolve]
  · cases hs with
    | pay run e hp =>
      intro _
      rw [tags_snoc]
      exact (h2 hp).append (List.Sublist.cons Tag.PaymentRunExecuted (List.Sublist.refl [Tag.InvoicePaid]))
    | _ => simp_all [List.foldl, evolve]

theorem decision_ok_step (hpos : PositiveTotal s) (hs : Step1 s ctx es) :
    DecisionOk (Decision.of s c ctx es) := by
  cases hs <;> simp_all [DecisionOk, Decision.of, Decision.pays, Decision.schedules, Event.tag, compensationOk]

/-- Every move of B1 keeps the invariant. -/
theorem good_step (hg : Good log s) (hm : Move lifecycle s ctx es) :
    Good (log ++ [Decision.of s c ctx es]) (es.foldl evolve s) := by
  have hs := step1_of_move hg.hold.1 hm
  exact
    { hold := hold_step hg.hold hs
      positive := positive_step hg.positive hs
      approval := approval_step hg.approval hs
      owes := owes_step hg.owes hs
      decisions := fun d hd => by
        rcases List.mem_append.mp hd with hd | hd
        · exact hg.decisions d hd
        · rw [List.mem_singleton.mp hd]
          exact decision_ok_step hg.positive hs }

end Steps

/-- The invariant holds of every log and state reachable for B1. -/
theorem good_reachable {log : List Decision} {s : Invoice} (h : Reachable B1 log s) : Good log s := by
  induction h with
  | empty =>
    exact
      { hold := by decide
        positive := by decide
        approval := by decide
        owes := by decide
        decisions := by simp }
  | step _ hd ih => exact good_step ih (move_of_ok hd)
  | supplierChanged _ _ ih => exact ⟨ih.hold, ih.positive, ih.approval, ih.owes, ih.decisions⟩

/-! ## The registered statements, for B1 -/

section Registered

variable {log : List Decision} {s : Invoice}

/-- **I1** for B1. -/
theorem B1_segregationOfDuties (h : Reachable B1 log s) : SegregationOfDuties log :=
  segregationOfDuties_for_every_table h

/-- **I2** for B1. -/
theorem B1_approvedWithinLimit (h : Reachable B1 log s) : ApprovedWithinLimit log s :=
  (good_reachable h).approval

/-- **I3** for B1. -/
theorem B1_positiveTotal (h : Reachable B1 log s) : PositiveTotal s :=
  (good_reachable h).positive

/-- **I4** for B1, and for every state, reachable or not: in voided and discarded no command is accepted. -/
theorem B1_terminalIsFinal (s : Invoice) : TerminalIsFinal B1 s := by
  intro hterm c ctx
  cases hd : B1.decide s c ctx with
  | error r => exact ⟨r, rfl⟩
  | ok es =>
    exfalso
    have hm : Move lifecycle s ctx es := move_of_ok hd
    rcases hterm with ht | ht <;> cases hm <;> simp_all

/-- **I5** for B1. -/
theorem B1_holdRemembers (h : Reachable B1 log s) : HoldRemembers s :=
  (good_reachable h).hold

/-- **I6** for B1. -/
theorem B1_paidAfterApprovedAndScheduled (h : Reachable B1 log s) : PaidAfterApprovedAndScheduled log s :=
  have hg := good_reachable h
  ⟨fun d hd => ⟨(hg.decisions d hd).1, (hg.decisions d hd).2.1⟩, hg.owes.2.2⟩

/-- **I7** for B1. -/
theorem B1_compensationsCarryTheTotal (h : Reachable B1 log s) : CompensationsCarryTheTotal log :=
  fun d hd => ((good_reachable h).decisions d hd).2.2

end Registered

/-! ## I8, under the hypothesis it needs

As stated, I8 is false for B1 (`S5/Refutations.lean`). It holds of a decision whose `Todo / Due payments` view
gives this invoice its own total. The spec has no way to say so: the amount is a prop of a view row. -/

theorem pays_the_total_if_the_view_is_right {pol : Policy} {s : Invoice} {c : Command} {ctx : Context}
    {es : List Event} (h : decideWith pol s c ctx = .ok es)
    (hview : ∀ row ∈ ctx.due, row.invoiceId = s.invoiceId → row.amount = s.totalAmount) :
    ∀ ev ∈ es, paysOwnTotal s ev = true := by
  have hm := move_of_ok h
  cases hm with
  | paid p run e hp hpol hpay =>
    intro ev hev
    rcases List.mem_cons.mp hev with rfl | hev
    · simp only [paysOwnTotal, hpay, List.all_map, List.all_eq_true]
      intro row hrow
      by_cases hid : row.invoiceId = s.invoiceId
      · simp [executedPayment, hview row hrow hid]
      · simp [executedPayment, hid]
    · have : ev = .InvoicePaid e := by simpa using hev
      subst this
      rfl
  | _ => simp [paysOwnTotal]

end AP
