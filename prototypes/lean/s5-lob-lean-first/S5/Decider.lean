import S5.Vocabulary

/-!
# lob-ap `Invoice`: the body B1 (stratum 2), written from the spec alone

`evolve` and `decide` for the sixteen commands that give an `s: Invoice`. No C# exists for this model. Where the
spec does not say, the line says `CHOSEN`, and `RESULTS.md` lists every such choice with an alternative that
passes the same tests.

The decider is one function, `decideWith`, of a table that says in which phase each kind of command is allowed.
B1 is `decideWith lifecycle`: the table read off the spec's header diagram and comments. `S5/Alternatives.lean`
applies the same function to another table (B0).

Guard order, CHOSEN for every command that addresses an existing invoice (`onInvoice`): does it exist, is it the
invoice the command names, is the command allowed in its phase, is the version the expected one; then the
command's own guards. The spec's `x:` elements are listed in that order, but "document order carries no meaning".
-/

namespace AP

/-! ## Evolve -/

/-- Fold one event. Every event of the stream adds one to the version (the fold tests count 6 for six events, 5
for a void with its `LiabilityReversed`). -/
def evolve (s : Invoice) : Event → Invoice
  | .InvoiceDrafted e =>
    { s with
      invoiceId := e.invoiceId
      phase := some .draft
      supplierId := e.supplierId
      -- CHOSEN: `DraftInvoice` is accepted for an active supplier only, so a fresh draft's supplier is active.
      supplierStatus := .active
      createdBy := e.draftedBy
      currency := e.currency
      lines := e.lines
      dueDate := e.dueDate
      version := s.version + 1 }
  -- CHOSEN: an edit replaces the document (it is not a patch), and leaves the phase alone.
  | .DraftEdited e =>
    { s with currency := e.currency, lines := e.lines, dueDate := e.dueDate, version := s.version + 1 }
  | .DraftDiscarded _ => { s with phase := some .discarded, version := s.version + 1 }
  | .InvoiceSubmitted e => { s with phase := some .submitted, totalAmount := e.totalAmount, version := s.version + 1 }
  | .SubmissionWithdrawn _ => { s with phase := some .draft, version := s.version + 1 }
  | .InvoiceReopened _ => { s with phase := some .draft, version := s.version + 1 }
  | .InvoiceApproved _ => { s with phase := some .approved, version := s.version + 1 }
  | .InvoiceRejected _ => { s with phase := some .rejected, version := s.version + 1 }
  -- CHOSEN: the held-from phase and the phase returned to are taken from the event, not from the state.
  | .InvoiceHeld e =>
    { s with phase := some .onHold, heldFromPhase := some e.heldFromPhase, version := s.version + 1 }
  | .HoldReleased e =>
    { s with phase := some e.returnedToPhase, heldFromPhase := none, version := s.version + 1 }
  | .PaymentScheduled _ => { s with phase := some .scheduled, version := s.version + 1 }
  | .PaymentRunExecuted _ => { s with version := s.version + 1 }
  | .InvoicePaid e => { s with phase := some .paid, paymentRunId := some e.paymentRunId, version := s.version + 1 }
  | .PaymentReversed _ => { s with phase := some .approved, paymentRunId := none, version := s.version + 1 }
  | .InvoiceVoided _ => { s with phase := some .voided, version := s.version + 1 }
  | .LiabilityReversed _ => { s with version := s.version + 1 }
  | .ApprovalReminderSent _ => { s with version := s.version + 1 }

/-! ## Money -/

/-- The nearest integer to `n / d`, a half going away from zero (the function of S2). -/
def roundHalfAway (n d : Int) : Int :=
  let an : Int := n.natAbs
  let ad : Int := d.natAbs
  let q := (2 * an + ad) / (2 * ad)
  if (n < 0 ∧ 0 < d) ∨ (0 < n ∧ d < 0) then -q else q

/-- A line with its VAT. CHOSEN: rounded per line to the minor unit, half away from zero. -/
def lineTotal (line : InvoiceLine) : Int :=
  roundHalfAway (line.quantity * line.unitPrice * (100 + line.vatRate)) 100

/-- "totals are computed ... from lines". -/
def total (lines : List InvoiceLine) : Int :=
  (lines.map lineTotal).sum

/-- `InvoiceIncomplete`: "no lines, missing due date, non-positive total". -/
def incomplete (s : Invoice) : Bool :=
  s.lines.isEmpty || s.dueDate.isNone || decide (total s.lines ≤ 0)

/-- `ReasonRequired` "when empty". CHOSEN: a reason of white space only is no reason. -/
def isBlank (text : String) : Bool :=
  text.toList.all Char.isWhitespace

/-! ## The phase table -/

/-- The fifteen commands that address an invoice which exists. `DraftInvoice` is the sixteenth: it creates one. -/
inductive Kind where
  | EditDraft | DiscardDraft | SubmitInvoice | WithdrawSubmission | ReopenInvoice | ApproveInvoice
  | RejectInvoice | ApproveInvoices | HoldInvoice | ReleaseHold | SchedulePayment | ExecutePaymentRun
  | ReversePayment | VoidInvoice | RemindApprovers
  deriving DecidableEq, Repr

/-- In which phase a kind of command is let through. -/
abbrev Policy := Kind → Phase → Bool

/-- The rejection a command answers when the phase is not one it is allowed in. The spec declares one per slice,
except: CHOSEN `ApproveInvoices` answers `InvoiceNotSubmitted` ("the same guards as ApproveInvoice"; the slice
declares none), and the two automations have only `NoPaymentsDue` and `NothingStale` to answer with. -/
def Kind.wrongPhase : Kind → Rejection
  | .EditDraft | .DiscardDraft | .SubmitInvoice => .InvoiceNotDraft
  | .WithdrawSubmission | .ApproveInvoice | .RejectInvoice | .ApproveInvoices => .InvoiceNotSubmitted
  | .ReopenInvoice => .InvoiceNotRejected
  | .HoldInvoice => .InvoiceNotHoldable
  | .ReleaseHold => .InvoiceNotOnHold
  | .SchedulePayment => .InvoiceNotApproved
  | .ExecutePaymentRun => .NoPaymentsDue
  | .ReversePayment => .InvoiceNotPaid
  | .VoidInvoice => .InvoiceNotVoidable
  | .RemindApprovers => .NothingStale

/-- B1's table: the life cycle of the spec's header (`:27-33`) and of its comments ("only submitted|approved can be
held", "only approved|scheduled", "discarded (from draft only, irreversible)"). Of its 135 cells the scenarios
show 27; the other 108 are CHOSEN here, all as "not allowed". -/
def lifecycle : Policy
  | .EditDraft, p | .DiscardDraft, p | .SubmitInvoice, p => p == .draft
  | .WithdrawSubmission, p | .ApproveInvoice, p | .RejectInvoice, p | .ApproveInvoices, p
  | .RemindApprovers, p => p == .submitted
  | .ReopenInvoice, p => p == .rejected
  | .HoldInvoice, p => p == .submitted || p == .approved
  | .ReleaseHold, p => p == .onHold
  | .SchedulePayment, p => p == .approved
  | .ExecutePaymentRun, p => p == .scheduled
  | .ReversePayment, p => p == .paid
  | .VoidInvoice, p => p == .approved || p == .scheduled

/-! ## Decide -/

/-- The guards every command on an existing invoice shares, in the order CHOSEN above. -/
def onInvoice (pol : Policy) (kind : Kind) (s : Invoice) (invoiceId : Guid) (expectedVersion : Int)
    (body : Phase → Result) : Result :=
  match s.phase with
  | none => .error .InvoiceNotFound
  | some p =>
    -- CHOSEN: a command naming another invoice than the one given is answered as "not found".
    if s.invoiceId ≠ invoiceId then .error .InvoiceNotFound
    else if pol kind p = false then .error kind.wrongPhase
    else if s.version ≠ expectedVersion then .error .ConcurrentEdit
    else body p

/-- CHOSEN: the spec declares no rejection for drafting an invoice that already exists (its 9 cells have no
scenario). The stream is not empty where version 0 was expected, so: `ConcurrentEdit`. -/
def draftInvoice (s : Invoice) (c : DraftInvoice) (ctx : Context) : Result :=
  match s.phase with
  | some _ => .error .ConcurrentEdit
  | none =>
    match ctx.supplier c.supplierId with
    | none => .error .SupplierNotFound
    | some .inactive => .error .SupplierInactive
    | some .active =>
      .ok [.InvoiceDrafted
        { invoiceId := ctx.newGuid 0
          supplierId := c.supplierId
          invoiceNumber := c.invoiceNumber
          invoiceDate := c.invoiceDate
          dueDate := c.dueDate
          currency := c.currency
          lines := c.lines
          costCenter := c.costCenter
          attachmentIds := c.attachmentIds
          draftedBy := ctx.actor
          createdAt := ctx.now }]

def editDraft (pol : Policy) (s : Invoice) (c : EditDraft) (ctx : Context) : Result :=
  onInvoice pol .EditDraft s c.invoiceId c.expectedVersion fun _ =>
    .ok [.DraftEdited
      { invoiceId := s.invoiceId
        invoiceNumber := c.invoiceNumber
        invoiceDate := c.invoiceDate
        dueDate := c.dueDate
        currency := c.currency
        lines := c.lines
        costCenter := c.costCenter
        attachmentIds := c.attachmentIds
        editedBy := ctx.actor
        editedAt := ctx.now }]

def discardDraft (pol : Policy) (s : Invoice) (c : DiscardDraft) (ctx : Context) : Result :=
  onInvoice pol .DiscardDraft s c.invoiceId c.expectedVersion fun _ =>
    .ok [.DraftDiscarded { invoiceId := s.invoiceId, discardedBy := ctx.actor, discardedAt := ctx.now }]

/-- "Submission is where completeness is enforced." The supplier is looked at before completeness: the test
`cannot submit if supplier went inactive meanwhile` gives no due date and expects `SupplierInactive`. -/
def submitInvoice (pol : Policy) (s : Invoice) (c : SubmitInvoice) (ctx : Context) : Result :=
  onInvoice pol .SubmitInvoice s c.invoiceId c.expectedVersion fun _ =>
    if s.supplierStatus = .inactive then .error .SupplierInactive
    else if incomplete s = true then .error .InvoiceIncomplete
    else
      .ok [.InvoiceSubmitted
        { invoiceId := s.invoiceId, totalAmount := total s.lines, submittedBy := ctx.actor, submittedAt := ctx.now }]

def withdrawSubmission (pol : Policy) (s : Invoice) (c : WithdrawSubmission) (ctx : Context) : Result :=
  onInvoice pol .WithdrawSubmission s c.invoiceId c.expectedVersion fun _ =>
    .ok [.SubmissionWithdrawn { invoiceId := s.invoiceId, withdrawnBy := ctx.actor, withdrawnAt := ctx.now }]

def reopenInvoice (pol : Policy) (s : Invoice) (c : ReopenInvoice) (ctx : Context) : Result :=
  onInvoice pol .ReopenInvoice s c.invoiceId c.expectedVersion fun _ =>
    .ok [.InvoiceReopened { invoiceId := s.invoiceId, reopenedBy := ctx.actor, reopenedAt := ctx.now }]

/-- The two "per-viewer guards" of an approval. CHOSEN: own invoice before limit; the limit is inclusive
("amount > the approver's limit" is what is refused). -/
def approvalGuards (s : Invoice) (ctx : Context) (comment : String) : Result :=
  if ctx.actor = s.createdBy then .error .CannotApproveOwnInvoice
  else if ctx.approvalLimit ctx.actor < s.totalAmount then .error .ExceedsApprovalLimit
  else
    .ok [.InvoiceApproved
      { invoiceId := s.invoiceId, approvedBy := ctx.actor, comment := comment, approvedAt := ctx.now }]

def approveInvoice (pol : Policy) (s : Invoice) (c : ApproveInvoice) (ctx : Context) : Result :=
  onInvoice pol .ApproveInvoice s c.invoiceId c.expectedVersion fun _ => approvalGuards s ctx c.comment

/-- The slice declares `CannotApproveOwnInvoice` for a rejection too. CHOSEN: checked before the reason. -/
def rejectInvoice (pol : Policy) (s : Invoice) (c : RejectInvoice) (ctx : Context) : Result :=
  onInvoice pol .RejectInvoice s c.invoiceId c.expectedVersion fun _ =>
    if ctx.actor = s.createdBy then .error .CannotApproveOwnInvoice
    else if isBlank c.reason = true then .error .ReasonRequired
    else
      .ok [.InvoiceRejected
        { invoiceId := s.invoiceId, rejectedBy := ctx.actor, reason := c.reason, rejectedAt := ctx.now }]

/-- "A bulk approval is one decision per selected invoice", "with the same guards as ApproveInvoice". The command
carries no expected version, so there is no `ConcurrentEdit` guard. CHOSEN: an empty selection is refused first
(the test gives the empty state); an invoice that is not in the selection answers `NothingSelected`. -/
def approveInvoices (pol : Policy) (s : Invoice) (c : ApproveInvoices) (ctx : Context) : Result :=
  if c.invoiceIds.isEmpty = true then .error .NothingSelected
  else
    match s.phase with
    | none => .error .InvoiceNotFound
    | some p =>
      if c.invoiceIds.contains s.invoiceId = false then .error .NothingSelected
      else if pol .ApproveInvoices p = false then .error Kind.ApproveInvoices.wrongPhase
      else approvalGuards s ctx c.comment

def holdInvoice (pol : Policy) (s : Invoice) (c : HoldInvoice) (ctx : Context) : Result :=
  onInvoice pol .HoldInvoice s c.invoiceId c.expectedVersion fun p =>
    if isBlank c.reason = true then .error .ReasonRequired
    else
      .ok [.InvoiceHeld
        { invoiceId := s.invoiceId, heldFromPhase := p, reason := c.reason, heldBy := ctx.actor, heldAt := ctx.now }]

/-- CHOSEN: an invoice on hold that remembers no phase cannot be released (`InvoiceNotOnHold`). `HoldRemembers`
proves the case never arises. The `resolution` is not required: the spec marks no `ReasonRequired` here. -/
def releaseHold (pol : Policy) (s : Invoice) (c : ReleaseHold) (ctx : Context) : Result :=
  onInvoice pol .ReleaseHold s c.invoiceId c.expectedVersion fun _ =>
    match s.heldFromPhase with
    | none => .error .InvoiceNotOnHold
    | some heldFrom =>
      .ok [.HoldReleased
        { invoiceId := s.invoiceId
          returnedToPhase := heldFrom
          resolution := c.resolution
          releasedBy := ctx.actor
          releasedAt := ctx.now }]

/-- CHOSEN: a payment date of today is not in the past. -/
def schedulePayment (pol : Policy) (s : Invoice) (c : SchedulePayment) (ctx : Context) : Result :=
  onInvoice pol .SchedulePayment s c.invoiceId c.expectedVersion fun _ =>
    if c.paymentDate.ordinal < ctx.today.ordinal then .error .PaymentDateInPast
    else
      .ok [.PaymentScheduled
        { invoiceId := s.invoiceId
          paymentDate := c.paymentDate
          bankAccountId := c.bankAccountId
          scheduledBy := ctx.actor
          scheduledAt := ctx.now }]

def executedPayment (ctx : Context) (row : DuePayment) : ExecutedPayment :=
  { invoiceId := row.invoiceId
    bankAccountId := row.bankAccountId
    amount := row.amount
    currency := row.currency
    bankReference := ctx.bankReference row.invoiceId }

/-- One decision per invoice, as for the bulk approval: the run event names every due payment of the view, the
`InvoicePaid` is for the invoice given. The slice declares one rejection, `NoPaymentsDue`; CHOSEN: it is the
answer for the empty state, for an invoice that is not among the due rows, and for one that is not scheduled.

The amounts are the view's: the test gives the state no total and expects the row's amount. The state has no
payment date either, so the run date cannot be checked against anything the decider owns. -/
def executePaymentRun (pol : Policy) (s : Invoice) (c : ExecutePaymentRun) (ctx : Context) : Result :=
  match s.phase with
  | none => .error .NoPaymentsDue
  | some p =>
    if ctx.due.any (fun row => row.invoiceId == s.invoiceId) = false then .error .NoPaymentsDue
    else if pol .ExecutePaymentRun p = false then .error Kind.ExecutePaymentRun.wrongPhase
    else
      .ok [.PaymentRunExecuted
            { paymentRunId := ctx.newGuid 0
              runDate := c.runDate
              payments := ctx.due.map (executedPayment ctx)
              totalAmount := (ctx.due.map (·.amount)).sum
              executedAt := ctx.now },
           .InvoicePaid
            { invoiceId := s.invoiceId
              paymentRunId := ctx.newGuid 0
              bankReference := ctx.bankReference s.invoiceId
              paidAt := ctx.now }]

/-- CHOSEN: a paid invoice that remembers no payment run cannot be reversed (`InvoiceNotPaid`); the amount
reversed is the invoice's total. -/
def reversePayment (pol : Policy) (s : Invoice) (c : ReversePayment) (ctx : Context) : Result :=
  onInvoice pol .ReversePayment s c.invoiceId c.expectedVersion fun _ =>
    if isBlank c.reason = true then .error .ReasonRequired
    else
      match s.paymentRunId with
      | none => .error .InvoiceNotPaid
      | some paymentRunId =>
        .ok [.PaymentReversed
          { invoiceId := s.invoiceId
            paymentRunId := paymentRunId
            amount := s.totalAmount
            reason := c.reason
            reversedBy := ctx.actor
            reversedAt := ctx.now }]

def voidInvoice (pol : Policy) (s : Invoice) (c : VoidInvoice) (ctx : Context) : Result :=
  onInvoice pol .VoidInvoice s c.invoiceId c.expectedVersion fun _ =>
    if isBlank c.reason = true then .error .ReasonRequired
    else
      .ok [.InvoiceVoided { invoiceId := s.invoiceId, reason := c.reason, voidedBy := ctx.actor, voidedAt := ctx.now },
           .LiabilityReversed
            { invoiceId := s.invoiceId
              amount := s.totalAmount
              currency := s.currency
              reversedBy := ctx.actor
              reversedAt := ctx.now }]

/-- As the payment run: `NothingStale` is the only rejection declared, and the answer for every refusal. -/
def remindApprovers (pol : Policy) (s : Invoice) (_c : RemindApprovers) (ctx : Context) : Result :=
  match s.phase with
  | none => .error .NothingStale
  | some p =>
    if ctx.stale.any (fun row => row.invoiceId == s.invoiceId) = false then .error .NothingStale
    else if pol .RemindApprovers p = false then .error Kind.RemindApprovers.wrongPhase
    else .ok [.ApprovalReminderSent { invoiceId := s.invoiceId, remindedAt := ctx.now }]

/-- `decide`, for a phase table. -/
def decideWith (pol : Policy) (s : Invoice) (command : Command) (ctx : Context) : Result :=
  match command with
  | .DraftInvoice c => draftInvoice s c ctx
  | .EditDraft c => editDraft pol s c ctx
  | .DiscardDraft c => discardDraft pol s c ctx
  | .SubmitInvoice c => submitInvoice pol s c ctx
  | .WithdrawSubmission c => withdrawSubmission pol s c ctx
  | .ReopenInvoice c => reopenInvoice pol s c ctx
  | .ApproveInvoice c => approveInvoice pol s c ctx
  | .RejectInvoice c => rejectInvoice pol s c ctx
  | .ApproveInvoices c => approveInvoices pol s c ctx
  | .HoldInvoice c => holdInvoice pol s c ctx
  | .ReleaseHold c => releaseHold pol s c ctx
  | .SchedulePayment c => schedulePayment pol s c ctx
  | .ExecutePaymentRun c => executePaymentRun pol s c ctx
  | .ReversePayment c => reversePayment pol s c ctx
  | .VoidInvoice c => voidInvoice pol s c ctx
  | .RemindApprovers c => remindApprovers pol s c ctx

/-- The body a phase table gives. -/
def bodyOf (pol : Policy) : Body :=
  { decide := decideWith pol, evolve := evolve }

/-- **B1**: the body written from the spec. -/
def B1 : Body :=
  bodyOf lifecycle

end AP
