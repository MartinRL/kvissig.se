/-!
# lob-ap, the `Invoice` decision model: vocabulary (stratum 1)

Types for the commands, events, rejections and state of the `Invoice` model of
`xmlang/rfcs/0001-evidence/lob-ap.em.yaml`, written by hand from the spec. One structure per command and per
event, with the props the spec declares, in its order. Every field has a default, so that a test can write only
the props it pins, as the YAML does: a prop a test leaves out is the default (0, "", [], none).

Of the `Supplier` model only what an Invoice decision reads is here: `SupplierStatus`, through the context.

Where the spec's type and Lean's differ, the line says `CHOSEN`.
-/

namespace AP

/-- C# `Guid`. Any natural number; `default` is `Guid.Empty`. Freshness is not modelled. -/
structure Guid where
  val : Nat
  deriving DecidableEq, Repr, Inhabited

/-- C# `DateOnly`. CHOSEN: an integer that orders like the calendar (the fixtures write yyyymmdd). Only compared. -/
structure Date where
  ordinal : Int
  deriving DecidableEq, Repr, Inhabited

/-- C# `DateTimeOffset`. Only copied. -/
structure Instant where
  ticks : Int
  deriving DecidableEq, Repr, Inhabited

/-- `InvoicePhase (draft|submitted|onHold|approved|rejected|scheduled|paid|voided|discarded)`. -/
inductive Phase where
  | draft | submitted | onHold | approved | rejected | scheduled | paid | voided | discarded
  deriving DecidableEq, Repr, Inhabited

/-- `SupplierStatus (active|inactive)`. -/
inductive SupplierStatus where
  | active | inactive
  deriving DecidableEq, Repr, Inhabited

/-- `InvoiceLine { description, quantity: decimal, unitPrice: decimal, vatRate: decimal }`. CHOSEN: `quantity` is a
whole count, `unitPrice` a count of the minor unit, `vatRate` whole percent. -/
structure InvoiceLine where
  description : String := ""
  quantity : Int := 0
  unitPrice : Int := 0
  vatRate : Int := 0
  deriving DecidableEq, Repr

/-- A row of the `Todo / Due payments` view. -/
structure DuePayment where
  invoiceId : Guid := default
  bankAccountId : Guid := default
  amount : Int := 0
  currency : String := ""
  paymentDate : Date := default
  deriving DecidableEq, Repr

/-- `ExecutedPayment { invoiceId, bankAccountId, amount, currency, bankReference }`. -/
structure ExecutedPayment where
  invoiceId : Guid := default
  bankAccountId : Guid := default
  amount : Int := 0
  currency : String := ""
  bankReference : String := ""
  deriving DecidableEq, Repr

/-- A row of the `Todo / Stale approvals` view. -/
structure StaleApproval where
  invoiceId : Guid := default
  submittedAt : Instant := default
  waitingDays : Int := 0
  lastRemindedAt : Option Instant := none
  deriving DecidableEq, Repr

/-! ## Commands (16)

CHOSEN: `invoiceDate` and `dueDate` are optional on a draft. The spec types them `DateOnly`, and also says a draft
is lenient and that "missing due date" is what `InvoiceIncomplete` catches at submission. -/

structure DraftInvoice where
  supplierId : Guid := default
  invoiceNumber : String := ""
  invoiceDate : Option Date := none
  dueDate : Option Date := none
  currency : String := ""
  lines : List InvoiceLine := []
  costCenter : String := ""
  attachmentIds : List Guid := []
  deriving DecidableEq, Repr

structure EditDraft where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  invoiceNumber : String := ""
  invoiceDate : Option Date := none
  dueDate : Option Date := none
  currency : String := ""
  lines : List InvoiceLine := []
  costCenter : String := ""
  attachmentIds : List Guid := []
  deriving DecidableEq, Repr

structure DiscardDraft where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  deriving DecidableEq, Repr

structure SubmitInvoice where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  deriving DecidableEq, Repr

structure WithdrawSubmission where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  deriving DecidableEq, Repr

structure ReopenInvoice where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  deriving DecidableEq, Repr

structure ApproveInvoice where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  comment : String := ""
  deriving DecidableEq, Repr

structure RejectInvoice where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  reason : String := ""
  deriving DecidableEq, Repr

structure ApproveInvoices where
  invoiceIds : List Guid := []
  comment : String := ""
  deriving DecidableEq, Repr

structure HoldInvoice where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  reason : String := ""
  deriving DecidableEq, Repr

structure ReleaseHold where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  resolution : String := ""
  deriving DecidableEq, Repr

structure SchedulePayment where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  paymentDate : Date := default
  bankAccountId : Guid := default
  deriving DecidableEq, Repr

structure ExecutePaymentRun where
  runDate : Date := default
  deriving DecidableEq, Repr

structure ReversePayment where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  reason : String := ""
  deriving DecidableEq, Repr

structure VoidInvoice where
  invoiceId : Guid := default
  expectedVersion : Int := 0
  reason : String := ""
  deriving DecidableEq, Repr

structure RemindApprovers where
  asOf : Date := default
  deriving DecidableEq, Repr

inductive Command where
  | DraftInvoice (c : DraftInvoice)
  | EditDraft (c : EditDraft)
  | DiscardDraft (c : DiscardDraft)
  | SubmitInvoice (c : SubmitInvoice)
  | WithdrawSubmission (c : WithdrawSubmission)
  | ReopenInvoice (c : ReopenInvoice)
  | ApproveInvoice (c : ApproveInvoice)
  | RejectInvoice (c : RejectInvoice)
  | ApproveInvoices (c : ApproveInvoices)
  | HoldInvoice (c : HoldInvoice)
  | ReleaseHold (c : ReleaseHold)
  | SchedulePayment (c : SchedulePayment)
  | ExecutePaymentRun (c : ExecutePaymentRun)
  | ReversePayment (c : ReversePayment)
  | VoidInvoice (c : VoidInvoice)
  | RemindApprovers (c : RemindApprovers)
  deriving DecidableEq, Repr

/-! ## Events (17): every event type a fold test of `Invoice` reads -/

structure InvoiceDrafted where
  invoiceId : Guid := default
  supplierId : Guid := default
  invoiceNumber : String := ""
  invoiceDate : Option Date := none
  dueDate : Option Date := none
  currency : String := ""
  lines : List InvoiceLine := []
  costCenter : String := ""
  attachmentIds : List Guid := []
  draftedBy : Guid := default
  createdAt : Instant := default
  deriving DecidableEq, Repr

structure DraftEdited where
  invoiceId : Guid := default
  invoiceNumber : String := ""
  invoiceDate : Option Date := none
  dueDate : Option Date := none
  currency : String := ""
  lines : List InvoiceLine := []
  costCenter : String := ""
  attachmentIds : List Guid := []
  editedBy : Guid := default
  editedAt : Instant := default
  deriving DecidableEq, Repr

structure DraftDiscarded where
  invoiceId : Guid := default
  discardedBy : Guid := default
  discardedAt : Instant := default
  deriving DecidableEq, Repr

structure InvoiceSubmitted where
  invoiceId : Guid := default
  totalAmount : Int := 0
  submittedBy : Guid := default
  submittedAt : Instant := default
  deriving DecidableEq, Repr

structure SubmissionWithdrawn where
  invoiceId : Guid := default
  withdrawnBy : Guid := default
  withdrawnAt : Instant := default
  deriving DecidableEq, Repr

structure InvoiceReopened where
  invoiceId : Guid := default
  reopenedBy : Guid := default
  reopenedAt : Instant := default
  deriving DecidableEq, Repr

/-- Declared twice in the spec (`Approve Invoice` with a `comment`, `Bulk Approve` without): one type, with it. -/
structure InvoiceApproved where
  invoiceId : Guid := default
  approvedBy : Guid := default
  comment : String := ""
  approvedAt : Instant := default
  deriving DecidableEq, Repr

structure InvoiceRejected where
  invoiceId : Guid := default
  rejectedBy : Guid := default
  reason : String := ""
  rejectedAt : Instant := default
  deriving DecidableEq, Repr

structure InvoiceHeld where
  invoiceId : Guid := default
  heldFromPhase : Phase := default
  reason : String := ""
  heldBy : Guid := default
  heldAt : Instant := default
  deriving DecidableEq, Repr

structure HoldReleased where
  invoiceId : Guid := default
  returnedToPhase : Phase := default
  resolution : String := ""
  releasedBy : Guid := default
  releasedAt : Instant := default
  deriving DecidableEq, Repr

structure PaymentScheduled where
  invoiceId : Guid := default
  paymentDate : Date := default
  bankAccountId : Guid := default
  scheduledBy : Guid := default
  scheduledAt : Instant := default
  deriving DecidableEq, Repr

structure PaymentRunExecuted where
  paymentRunId : Guid := default
  runDate : Date := default
  payments : List ExecutedPayment := []
  totalAmount : Int := 0
  executedAt : Instant := default
  deriving DecidableEq, Repr

structure InvoicePaid where
  invoiceId : Guid := default
  paymentRunId : Guid := default
  bankReference : String := ""
  paidAt : Instant := default
  deriving DecidableEq, Repr

structure PaymentReversed where
  invoiceId : Guid := default
  paymentRunId : Guid := default
  amount : Int := 0
  reason : String := ""
  reversedBy : Guid := default
  reversedAt : Instant := default
  deriving DecidableEq, Repr

structure InvoiceVoided where
  invoiceId : Guid := default
  reason : String := ""
  voidedBy : Guid := default
  voidedAt : Instant := default
  deriving DecidableEq, Repr

structure LiabilityReversed where
  invoiceId : Guid := default
  amount : Int := 0
  currency : String := ""
  reversedBy : Guid := default
  reversedAt : Instant := default
  deriving DecidableEq, Repr

structure ApprovalReminderSent where
  invoiceId : Guid := default
  remindedAt : Instant := default
  deriving DecidableEq, Repr

inductive Event where
  | InvoiceDrafted (e : InvoiceDrafted)
  | DraftEdited (e : DraftEdited)
  | DraftDiscarded (e : DraftDiscarded)
  | InvoiceSubmitted (e : InvoiceSubmitted)
  | SubmissionWithdrawn (e : SubmissionWithdrawn)
  | InvoiceReopened (e : InvoiceReopened)
  | InvoiceApproved (e : InvoiceApproved)
  | InvoiceRejected (e : InvoiceRejected)
  | InvoiceHeld (e : InvoiceHeld)
  | HoldReleased (e : HoldReleased)
  | PaymentScheduled (e : PaymentScheduled)
  | PaymentRunExecuted (e : PaymentRunExecuted)
  | InvoicePaid (e : InvoicePaid)
  | PaymentReversed (e : PaymentReversed)
  | InvoiceVoided (e : InvoiceVoided)
  | LiabilityReversed (e : LiabilityReversed)
  | ApprovalReminderSent (e : ApprovalReminderSent)
  deriving DecidableEq, Repr

/-- The type of an event, without its props. -/
inductive Tag where
  | InvoiceDrafted | DraftEdited | DraftDiscarded | InvoiceSubmitted | SubmissionWithdrawn | InvoiceReopened
  | InvoiceApproved | InvoiceRejected | InvoiceHeld | HoldReleased | PaymentScheduled | PaymentRunExecuted
  | InvoicePaid | PaymentReversed | InvoiceVoided | LiabilityReversed | ApprovalReminderSent
  deriving DecidableEq, Repr

def Event.tag : Event → Tag
  | .InvoiceDrafted _ => .InvoiceDrafted
  | .DraftEdited _ => .DraftEdited
  | .DraftDiscarded _ => .DraftDiscarded
  | .InvoiceSubmitted _ => .InvoiceSubmitted
  | .SubmissionWithdrawn _ => .SubmissionWithdrawn
  | .InvoiceReopened _ => .InvoiceReopened
  | .InvoiceApproved _ => .InvoiceApproved
  | .InvoiceRejected _ => .InvoiceRejected
  | .InvoiceHeld _ => .InvoiceHeld
  | .HoldReleased _ => .HoldReleased
  | .PaymentScheduled _ => .PaymentScheduled
  | .PaymentRunExecuted _ => .PaymentRunExecuted
  | .InvoicePaid _ => .InvoicePaid
  | .PaymentReversed _ => .PaymentReversed
  | .InvoiceVoided _ => .InvoiceVoided
  | .LiabilityReversed _ => .LiabilityReversed
  | .ApprovalReminderSent _ => .ApprovalReminderSent

/-! ## Rejections: the 20 an Invoice slice declares

The five of the Supplier slices alone (`DuplicateSupplierNumber`, `InvalidBankAccount`, `SupplierAlreadyInactive`,
`SupplierHasOpenInvoices`, `SupplierAlreadyActive`) are not here. -/

inductive Rejection where
  | SupplierNotFound | SupplierInactive
  | InvoiceNotFound | InvoiceNotDraft | ConcurrentEdit | InvoiceIncomplete
  | InvoiceNotSubmitted | InvoiceNotRejected
  | CannotApproveOwnInvoice | ExceedsApprovalLimit | ReasonRequired | NothingSelected
  | InvoiceNotHoldable | InvoiceNotOnHold
  | InvoiceNotApproved | PaymentDateInPast | NoPaymentsDue | InvoiceNotPaid | InvoiceNotVoidable
  | NothingStale
  deriving DecidableEq, Repr

/-! ## State: `s: Invoice`, the twelve props the spec declares -/

structure Invoice where
  invoiceId : Guid := default
  /-- `none` is the empty state: the query matched no events. -/
  phase : Option Phase := none
  /-- "set while onHold". -/
  heldFromPhase : Option Phase := none
  supplierId : Guid := default
  /-- "via SupplierContext dependency, read by SubmitInvoice": no Invoice event carries it. -/
  supplierStatus : SupplierStatus := .active
  /-- "read by CannotApproveOwnInvoice". -/
  createdBy : Guid := default
  /-- "read by ExceedsApprovalLimit". A count of the minor unit. -/
  totalAmount : Int := 0
  currency : String := ""
  lines : List InvoiceLine := []
  /-- CHOSEN: optional, see the commands. -/
  dueDate : Option Date := none
  paymentRunId : Option Guid := none
  /-- "read by every ConcurrentEdit guard". -/
  version : Int := 0
  deriving DecidableEq, Repr

/-- The empty state: a state element with no props. -/
def initial : Invoice := {}

/-! ## Context: the dependencies the spec names, and the views a decision test gives beside the state -/

structure Context where
  /-- The acting user. The spec's events carry `approvedBy`, `submittedBy`, ...; its commands carry no user. -/
  actor : Guid := default
  now : Instant := default
  /-- For `PaymentDateInPast`. -/
  today : Date := default
  /-- The k-th id minted by this decision. -/
  newGuid : Nat → Guid := fun _ => default
  /-- ApproverContext: "the approver's limit". CHOSEN: total; a user who is no approver has limit 0. -/
  approvalLimit : Guid → Int := fun _ => 0
  /-- The `Supplier details` view a `DraftInvoice` test gives: the supplier's status by id, if it exists. -/
  supplier : Guid → Option SupplierStatus := fun _ => none
  /-- The `Todo / Due payments` view. -/
  due : List DuePayment := []
  /-- The `Todo / Stale approvals` view. -/
  stale : List StaleApproval := []
  /-- CHOSEN: the bank's reference for the payment of an invoice comes from the context. -/
  bankReference : Guid → String := fun _ => ""

abbrev Result := Except Rejection (List Event)

/-- A body: what stratum 2 has to supply for the `Invoice` model. -/
structure Body where
  decide : Invoice → Command → Context → Result
  evolve : Invoice → Event → Invoice

/-- Fold events from the empty state. -/
def Body.fold (b : Body) (events : List Event) : Invoice :=
  events.foldl b.evolve initial

end AP
