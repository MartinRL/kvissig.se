import S5.Alternatives
import S5.Fixtures

/-!
The command-by-phase matrix of B1 and of B0, computed from the bodies (step 3 of the brief).
Run from the spike's folder: `lake env lean scripts/Matrix.lean`.

Each cell is what the body answers to a well-formed command (right id, right version, a reason, a payment date
in the future, an approver within her limit who did not create the invoice, a `Todo` view that lists the invoice)
on a state in that phase that lacks nothing (lines, due date, total; a held-from phase when on hold; a payment
run when paid). So a refusal in a cell is a refusal for the phase. `*` marks a cell some decision test of the
spec gives.
-/

open AP AP.Fixtures

def willing (phase : Option Phase) : Invoice :=
  { invoiceId := inv1, phase := phase, version := 1, lines := [line1], dueDate := some (date 20261001),
    createdBy := annaId, totalAmount := 12500, currency := "SEK",
    heldFromPhase := if phase = some .onHold then some .submitted else none,
    paymentRunId := if phase = some .paid then some run1 else none }

def commands : List (String × Context × Command) :=
  [ ("DraftInvoice", { clerk with supplier := supplierView acmeId .active },
      .DraftInvoice { supplierId := acmeId, invoiceNumber := "A-1" }),
    ("EditDraft", clerk, .EditDraft { invoiceId := inv1, expectedVersion := 1 }),
    ("DiscardDraft", clerk, .DiscardDraft { invoiceId := inv1, expectedVersion := 1 }),
    ("SubmitInvoice", clerk, .SubmitInvoice { invoiceId := inv1, expectedVersion := 1 }),
    ("WithdrawSubmission", clerk, .WithdrawSubmission { invoiceId := inv1, expectedVersion := 1 }),
    ("ReopenInvoice", clerk, .ReopenInvoice { invoiceId := inv1, expectedVersion := 1 }),
    ("ApproveInvoice", approver, .ApproveInvoice { invoiceId := inv1, expectedVersion := 1 }),
    ("RejectInvoice", approver, .RejectInvoice { invoiceId := inv1, expectedVersion := 1, reason := "r" }),
    ("ApproveInvoices", approver, .ApproveInvoices { invoiceIds := [inv1] }),
    ("HoldInvoice", controller, .HoldInvoice { invoiceId := inv1, expectedVersion := 1, reason := "r" }),
    ("ReleaseHold", controller, .ReleaseHold { invoiceId := inv1, expectedVersion := 1 }),
    ("SchedulePayment", clerk,
      .SchedulePayment { invoiceId := inv1, expectedVersion := 1, paymentDate := date 20260930 }),
    ("ExecutePaymentRun", { system with due := [dueInv1] }, .ExecutePaymentRun { runDate := date 20260930 }),
    ("ReversePayment", clerk, .ReversePayment { invoiceId := inv1, expectedVersion := 1, reason := "r" }),
    ("VoidInvoice", approver, .VoidInvoice { invoiceId := inv1, expectedVersion := 1, reason := "r" }),
    ("RemindApprovers", { system with stale := [staleInv1] }, .RemindApprovers { asOf := date 20260910 }) ]

def columns : List (String × Option Phase) :=
  [("(empty)", none), ("draft", some .draft), ("submitted", some .submitted), ("onHold", some .onHold),
   ("approved", some .approved), ("rejected", some .rejected), ("scheduled", some .scheduled),
   ("paid", some .paid), ("voided", some .voided), ("discarded", some .discarded)]

/-- The cells some decision test gives: command name and column name. -/
def covered : List (String × String) :=
  [ ("DraftInvoice", "(empty)"), ("ApproveInvoices", "(empty)"), ("ExecutePaymentRun", "(empty)"),
    ("EditDraft", "draft"), ("EditDraft", "submitted"), ("DiscardDraft", "draft"), ("DiscardDraft", "submitted"),
    ("SubmitInvoice", "draft"), ("WithdrawSubmission", "submitted"), ("WithdrawSubmission", "approved"),
    ("ReopenInvoice", "rejected"), ("ApproveInvoice", "submitted"), ("ApproveInvoice", "draft"),
    ("RejectInvoice", "submitted"), ("ApproveInvoices", "submitted"), ("HoldInvoice", "approved"),
    ("HoldInvoice", "submitted"), ("HoldInvoice", "paid"), ("ReleaseHold", "onHold"), ("ReleaseHold", "approved"),
    ("SchedulePayment", "approved"), ("SchedulePayment", "submitted"), ("ExecutePaymentRun", "scheduled"),
    ("ReversePayment", "paid"), ("ReversePayment", "scheduled"), ("VoidInvoice", "approved"),
    ("VoidInvoice", "scheduled"), ("VoidInvoice", "paid"), ("VoidInvoice", "draft"),
    ("RemindApprovers", "submitted") ]

def answer (result : Result) : String :=
  match result with
  | .ok _ => "ok"
  | .error r => (toString (repr r)).replace "AP.Rejection." ""

def table (name : String) (b : Body) : IO Unit := do
  IO.println s!"### {name}"
  IO.println ("| command | " ++ " | ".intercalate (columns.map (·.1)) ++ " |")
  IO.println ("|---|" ++ String.join (columns.map fun _ => "---|"))
  for (commandName, ctx, command) in commands do
    let cells := columns.map fun (columnName, phase) =>
      let mark := if covered.contains (commandName, columnName) then "*" else ""
      answer (b.decide (willing phase) command ctx) ++ mark
    IO.println (s!"| {commandName} | " ++ " | ".intercalate cells ++ " |")
  IO.println ""

def count (b : Body) : Nat × Nat :=
  let cells := commands.flatMap fun (commandName, ctx, command) =>
    columns.map fun (columnName, phase) =>
      (covered.contains (commandName, columnName), (b.decide (willing phase) command ctx).toBool)
  ((cells.filter fun cell => !cell.1).length, (cells.filter fun cell => !cell.1 && cell.2).length)

#eval do
  table "B1" B1
  table "B0" B0
  IO.println s!"cells: {commands.length * columns.length}; with a scenario: {covered.length}"
  IO.println s!"B1: cells without a scenario, and of those accepted: {count B1}"
  IO.println s!"B0: cells without a scenario, and of those accepted: {count B0}"
