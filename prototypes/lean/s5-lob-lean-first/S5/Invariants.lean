import S5.Reachable

/-!
# lob-ap `Invoice`: the registered invariants, as statements

`DEFINITION.md`, section (a), word for word. Nothing is proved here. Each statement is about a log of accepted
decisions and the state folded from it; all but I4 are decidable, so that a counterexample can be checked by
`decide` on a state played from the empty state.
-/

namespace AP

/-! ## What is read off the log -/

def Event.drafter? : Event → Option Guid
  | .InvoiceDrafted e => some e.draftedBy
  | _ => none

/-- Who wrote content into the invoice: drafted it, edited it or submitted it. -/
def Event.writer? : Event → Option Guid
  | .InvoiceDrafted e => some e.draftedBy
  | .DraftEdited e => some e.editedBy
  | .InvoiceSubmitted e => some e.submittedBy
  | _ => none

def Event.approver? : Event → Option Guid
  | .InvoiceApproved e => some e.approvedBy
  | _ => none

def drafters (log : List Decision) : List Guid :=
  log.flatMap fun d => d.events.filterMap Event.drafter?

def writers (log : List Decision) : List Guid :=
  log.flatMap fun d => d.events.filterMap Event.writer?

def approvers (log : List Decision) : List Guid :=
  log.flatMap fun d => d.events.filterMap Event.approver?

/-- The event types of the stream, in order. -/
def tags (log : List Decision) : List Tag :=
  log.flatMap fun d => d.events.map Event.tag

def Decision.approves (d : Decision) : Bool :=
  d.events.any fun ev => ev.tag == .InvoiceApproved

def Decision.schedules (d : Decision) : Bool :=
  d.events.any fun ev => ev.tag == .PaymentScheduled

def Decision.pays (d : Decision) : Bool :=
  d.events.any fun ev => ev.tag == .InvoicePaid

/-- The phases in which the business relies on an approval. -/
abbrev standsApproved (s : Invoice) : Prop :=
  s.phase = some .approved ∨ s.phase = some .scheduled ∨ s.phase = some .paid ∨
    (s.phase = some .onHold ∧ s.heldFromPhase = some .approved)

/-! ## The invariants -/

/-- **I1** (authority). Nobody who drafted an invoice has ever approved it. -/
abbrev SegregationOfDuties (log : List Decision) : Prop :=
  ∀ a ∈ approvers log, a ∉ drafters log

/-- **I1b** (authority). Nobody who drafted, edited or submitted an invoice has ever approved it. -/
abbrev FourEyes (log : List Decision) : Prop :=
  ∀ a ∈ approvers log, a ∉ writers log

/-- **I2** (money, authority). Whenever an invoice stands approved, the log holds an approval decision taken by
someone other than its creator, on the total it has now, and that total was within that approver's limit when
she decided. -/
abbrev ApprovedWithinLimit (log : List Decision) (s : Invoice) : Prop :=
  standsApproved s → ∃ d ∈ log, d.approves = true ∧ d.actor ≠ s.createdBy ∧
    d.before.totalAmount = s.totalAmount ∧ s.totalAmount ≤ d.actorLimit

/-- **I3** (money). Outside draft and discarded, an invoice's total is positive. -/
abbrev PositiveTotal (s : Invoice) : Prop :=
  s.phase ≠ none → s.phase ≠ some .draft → s.phase ≠ some .discarded → 0 < s.totalAmount

/-- **I4** (life cycle). Voided and discarded are final: in either, every command is rejected. -/
abbrev TerminalIsFinal (b : Body) (s : Invoice) : Prop :=
  (s.phase = some .voided ∨ s.phase = some .discarded) → ∀ c ctx, ∃ r, b.decide s c ctx = .error r

/-- **I5** (life cycle). An invoice on hold remembers the phase it was held from, which is submitted or approved;
an invoice not on hold remembers none. -/
abbrev HoldRemembers (s : Invoice) : Prop :=
  (s.phase = some .onHold → s.heldFromPhase = some .submitted ∨ s.heldFromPhase = some .approved) ∧
  (s.phase ≠ some .onHold → s.heldFromPhase = none)

/-- **I6** (life cycle). An invoice is paid only after it was approved and scheduled. -/
abbrev PaidAfterApprovedAndScheduled (log : List Decision) (s : Invoice) : Prop :=
  (∀ d ∈ log, (d.pays = true → d.before.phase = some .scheduled) ∧
              (d.schedules = true → d.before.phase = some .approved)) ∧
  (s.phase = some .paid → List.Sublist [Tag.InvoiceApproved, .PaymentScheduled, .InvoicePaid] (tags log))

/-- Is this event, if it is a compensation, one the state it was decided on calls for? -/
def compensationOk (s : Invoice) : Event → Bool
  | .PaymentReversed e =>
    s.phase == some .paid && s.paymentRunId == some e.paymentRunId && e.amount == s.totalAmount &&
      decide (0 < e.amount)
  | .LiabilityReversed e =>
    (s.phase == some .approved || s.phase == some .scheduled) && e.amount == s.totalAmount && decide (0 < e.amount)
  | _ => true

/-- **I7** (money). A compensation carries the invoice's own total, which is positive, and is taken only where
there is something to compensate. -/
abbrev CompensationsCarryTheTotal (log : List Decision) : Prop :=
  ∀ d ∈ log, ∀ ev ∈ d.events, compensationOk d.before ev = true

/-- Does this event, if it is a payment run, pay the invoice it was decided on its own total? -/
def paysOwnTotal (s : Invoice) : Event → Bool
  | .PaymentRunExecuted e => e.payments.all fun p => p.invoiceId != s.invoiceId || p.amount == s.totalAmount
  | _ => true

/-- **I8** (money). What a payment run pays for an invoice is that invoice's total. -/
abbrev PaymentsEqualTheTotal (log : List Decision) : Prop :=
  ∀ d ∈ log, ∀ ev ∈ d.events, paysOwnTotal d.before ev = true

end AP
