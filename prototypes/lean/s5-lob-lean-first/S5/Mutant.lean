import S5.Decider

/-!
# lob-ap `Invoice`: M, a body that takes the other branch wherever the list says there is one

Not registered in `DEFINITION.md`: M was written after the list of choices (`RESULTS.md`, step 3), to check it.
The list says, item by item, that another behaviour passes every test. M is B1's life cycle (the same phase
table) with the other behaviour in every item it could carry at once. If M passes all 54 tests, those items are
unpinned, jointly; an item M had to give up to pass a test is pinned, and the list says so.

What M does differently is marked with the item's class: C1 (a cell), C2 (guard order), C3 (fold), C4 (number),
C5 (source or input).
-/

namespace AP.Mutant

/-! ## Fold -/

def evolve (s : Invoice) : Event → Invoice
  -- C3: the version of a fresh draft is set to 1, not counted up.
  | .InvoiceDrafted e =>
    { s with
      invoiceId := e.invoiceId
      phase := some .draft
      supplierId := e.supplierId
      supplierStatus := .active
      createdBy := e.draftedBy
      currency := e.currency
      lines := e.lines
      dueDate := e.dueDate
      version := 1 }
  -- C3: an edit sets the phase to draft.
  | .DraftEdited e =>
    { s with phase := some .draft, currency := e.currency, lines := e.lines, dueDate := e.dueDate,
             version := s.version + 1 }
  -- C3: the held-from phase is the state's phase, and a release returns to the state's held-from phase: the
  -- event's props are not read.
  | .InvoiceHeld _ => { s with phase := some .onHold, heldFromPhase := s.phase, version := s.version + 1 }
  | .HoldReleased _ => { s with phase := s.heldFromPhase, heldFromPhase := none, version := s.version + 1 }
  | ev => AP.evolve s ev

/-! ## Money -/

/-- C4: VAT is cut off, not rounded. -/
def lineTotal (line : InvoiceLine) : Int :=
  line.quantity * line.unitPrice * (100 + line.vatRate) / 100

def total (lines : List InvoiceLine) : Int :=
  (lines.map lineTotal).sum

/-- C4: a draft without a due date, or with a total of zero or less, is complete. -/
def incomplete (s : Invoice) : Bool :=
  s.lines.isEmpty

/-! ## Decide -/

/-- C2: the command's own guards first, then the version, then the phase. C1: the empty state is answered as a
wrong phase. C4: `ConcurrentEdit` when the state is newer than expected, not when it differs. C5: a command that
names another invoice than the one given is not refused. -/
def onInvoice (kind : Kind) (s : Invoice) (expectedVersion : Int) (body : Phase → Result) : Result :=
  match s.phase with
  | none => .error kind.wrongPhase
  | some p =>
    match body p with
    | .error r => .error r
    | .ok es =>
      if s.version > expectedVersion then .error .ConcurrentEdit
      else if lifecycle kind p = false then .error kind.wrongPhase
      else .ok es

/-- C1: an invoice that already exists is drafted over. C5: an unknown supplier is accepted; the event carries
only the props a test pins, and the due date; no timestamp. -/
def draftInvoice (c : DraftInvoice) (ctx : Context) : Result :=
  match ctx.supplier c.supplierId with
  | some .inactive => .error .SupplierInactive
  | _ =>
    .ok [.InvoiceDrafted
      { invoiceId := ctx.newGuid 0, supplierId := c.supplierId, invoiceNumber := c.invoiceNumber,
        dueDate := c.dueDate, currency := c.currency, lines := c.lines, draftedBy := ctx.actor }]

/-- C5: the event carries the cost center and nothing else of the document; ids come from the command. -/
def editDraft (s : Invoice) (c : EditDraft) (ctx : Context) : Result :=
  onInvoice .EditDraft s c.expectedVersion fun _ =>
    .ok [.DraftEdited { invoiceId := c.invoiceId, costCenter := c.costCenter, editedBy := ctx.actor }]

def discardDraft (s : Invoice) (c : DiscardDraft) (ctx : Context) : Result :=
  onInvoice .DiscardDraft s c.expectedVersion fun _ =>
    .ok [.DraftDiscarded { invoiceId := c.invoiceId, discardedBy := ctx.actor }]

/-- C2: completeness before the supplier. (B1 has the supplier first because it counts a missing due date as
incomplete; M does not, so the test that seemed to fix the order does not.) -/
def submitInvoice (s : Invoice) (c : SubmitInvoice) (ctx : Context) : Result :=
  onInvoice .SubmitInvoice s c.expectedVersion fun _ =>
    if incomplete s = true then .error .InvoiceIncomplete
    else if s.supplierStatus = .inactive then .error .SupplierInactive
    else .ok [.InvoiceSubmitted { invoiceId := c.invoiceId, totalAmount := total s.lines, submittedBy := ctx.actor }]

def withdrawSubmission (s : Invoice) (c : WithdrawSubmission) (ctx : Context) : Result :=
  onInvoice .WithdrawSubmission s c.expectedVersion fun _ =>
    .ok [.SubmissionWithdrawn { invoiceId := c.invoiceId, withdrawnBy := ctx.actor }]

def reopenInvoice (s : Invoice) (c : ReopenInvoice) (ctx : Context) : Result :=
  onInvoice .ReopenInvoice s c.expectedVersion fun _ =>
    .ok [.InvoiceReopened { invoiceId := c.invoiceId, reopenedBy := ctx.actor }]

/-- C2: the limit before the own invoice. C4: an amount equal to the limit is refused. C5: no comment. -/
def approvalGuards (s : Invoice) (ctx : Context) (invoiceId : Guid) : Result :=
  if ctx.approvalLimit ctx.actor ≤ s.totalAmount then .error .ExceedsApprovalLimit
  else if ctx.actor = s.createdBy then .error .CannotApproveOwnInvoice
  else .ok [.InvoiceApproved { invoiceId := invoiceId, approvedBy := ctx.actor }]

def approveInvoice (s : Invoice) (c : ApproveInvoice) (ctx : Context) : Result :=
  onInvoice .ApproveInvoice s c.expectedVersion fun _ => approvalGuards s ctx c.invoiceId

/-- C5: no check that the approver did not create the invoice. C4: only the empty string is no reason. -/
def rejectInvoice (s : Invoice) (c : RejectInvoice) (ctx : Context) : Result :=
  onInvoice .RejectInvoice s c.expectedVersion fun _ =>
    if c.reason = "" then .error .ReasonRequired
    else .ok [.InvoiceRejected { invoiceId := c.invoiceId, rejectedBy := ctx.actor, reason := c.reason }]

/-- C5: the invoice given is approved whether or not it is in the selection; the empty state answers
`NothingSelected`. C1: so does a wrong phase. -/
def approveInvoices (s : Invoice) (c : ApproveInvoices) (ctx : Context) : Result :=
  if c.invoiceIds.isEmpty = true then .error .NothingSelected
  else
    match s.phase with
    | none => .error .NothingSelected
    | some p =>
      match approvalGuards s ctx s.invoiceId with
      | .error r => .error r
      | .ok es => if lifecycle .ApproveInvoices p = false then .error .NothingSelected else .ok es

def holdInvoice (s : Invoice) (c : HoldInvoice) (ctx : Context) : Result :=
  onInvoice .HoldInvoice s c.expectedVersion fun p =>
    if c.reason = "" then .error .ReasonRequired
    else
      .ok [.InvoiceHeld { invoiceId := c.invoiceId, heldFromPhase := p, reason := c.reason, heldBy := ctx.actor }]

/-- C5: a resolution is required; an invoice that remembers no phase is returned to submitted. -/
def releaseHold (s : Invoice) (c : ReleaseHold) (ctx : Context) : Result :=
  onInvoice .ReleaseHold s c.expectedVersion fun _ =>
    if c.resolution = "" then .error .ReasonRequired
    else
      .ok [.HoldReleased
        { invoiceId := c.invoiceId, returnedToPhase := s.heldFromPhase.getD .submitted,
          resolution := c.resolution, releasedBy := ctx.actor }]

/-- C4: a payment date of today is in the past. -/
def schedulePayment (s : Invoice) (c : SchedulePayment) (ctx : Context) : Result :=
  onInvoice .SchedulePayment s c.expectedVersion fun _ =>
    if c.paymentDate.ordinal ≤ ctx.today.ordinal then .error .PaymentDateInPast
    else
      .ok [.PaymentScheduled
        { invoiceId := c.invoiceId, paymentDate := c.paymentDate, bankAccountId := c.bankAccountId,
          scheduledBy := ctx.actor }]

/-- C5: the run is refused only when the view is empty; an invoice that is not among the due rows is paid all
the same. The run event lists this invoice's rows only, and the two events carry two different ids. -/
def executePaymentRun (s : Invoice) (c : ExecutePaymentRun) (ctx : Context) : Result :=
  if ctx.due.isEmpty = true then .error .NoPaymentsDue
  else
    match s.phase with
    | none => .error .NoPaymentsDue
    | some p =>
      if lifecycle .ExecutePaymentRun p = false then .error .NoPaymentsDue
      else
        let own := ctx.due.filter fun row => row.invoiceId == s.invoiceId
        .ok [.PaymentRunExecuted
              { paymentRunId := ctx.newGuid 0, runDate := c.runDate, payments := own.map (executedPayment ctx),
                totalAmount := (own.map (·.amount)).sum },
             .InvoicePaid
              { invoiceId := s.invoiceId, paymentRunId := ctx.newGuid 1,
                bankReference := ctx.bankReference s.invoiceId }]

/-- C5: a paid invoice that remembers no run is reversed against the empty id. -/
def reversePayment (s : Invoice) (c : ReversePayment) (ctx : Context) : Result :=
  onInvoice .ReversePayment s c.expectedVersion fun _ =>
    if c.reason = "" then .error .ReasonRequired
    else
      .ok [.PaymentReversed
        { invoiceId := c.invoiceId, paymentRunId := s.paymentRunId.getD default, amount := s.totalAmount,
          reason := c.reason, reversedBy := ctx.actor }]

/-- C5: the ledger event does not say who reversed. -/
def voidInvoice (s : Invoice) (c : VoidInvoice) (ctx : Context) : Result :=
  onInvoice .VoidInvoice s c.expectedVersion fun _ =>
    if c.reason = "" then .error .ReasonRequired
    else
      .ok [.InvoiceVoided { invoiceId := c.invoiceId, reason := c.reason, voidedBy := ctx.actor },
           .LiabilityReversed { invoiceId := c.invoiceId, amount := s.totalAmount, currency := s.currency }]

/-- C5: refused only when the view is empty. C1: the empty state answers `InvoiceNotFound`. -/
def remindApprovers (s : Invoice) (ctx : Context) : Result :=
  if ctx.stale.isEmpty = true then .error .NothingStale
  else
    match s.phase with
    | none => .error .InvoiceNotFound
    | some p =>
      if lifecycle .RemindApprovers p = false then .error .NothingStale
      else .ok [.ApprovalReminderSent { invoiceId := s.invoiceId }]

def decide (s : Invoice) (command : Command) (ctx : Context) : Result :=
  match command with
  | .DraftInvoice c => draftInvoice c ctx
  | .EditDraft c => editDraft s c ctx
  | .DiscardDraft c => discardDraft s c ctx
  | .SubmitInvoice c => submitInvoice s c ctx
  | .WithdrawSubmission c => withdrawSubmission s c ctx
  | .ReopenInvoice c => reopenInvoice s c ctx
  | .ApproveInvoice c => approveInvoice s c ctx
  | .RejectInvoice c => rejectInvoice s c ctx
  | .ApproveInvoices c => approveInvoices s c ctx
  | .HoldInvoice c => holdInvoice s c ctx
  | .ReleaseHold c => releaseHold s c ctx
  | .SchedulePayment c => schedulePayment s c ctx
  | .ExecutePaymentRun c => executePaymentRun s c ctx
  | .ReversePayment c => reversePayment s c ctx
  | .VoidInvoice c => voidInvoice s c ctx
  | .RemindApprovers _ => remindApprovers s ctx

/-- **M**. -/
def M : Body :=
  { decide := decide, evolve := evolve }

end AP.Mutant
