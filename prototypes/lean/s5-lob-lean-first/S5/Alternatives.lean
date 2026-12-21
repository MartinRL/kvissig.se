import S5.Decider

/-!
# lob-ap `Invoice`: two other bodies that pass the same tests

**B0** is B1 with every phase guard relaxed to what a scenario shows (`DEFINITION.md`, section (d)). It is the same
function `decideWith`, applied to the table `asScenariosShow` instead of `lifecycle`: a command is refused for its
phase only in the ten cells where a decision test shows that refusal.

**E0** is B1's `decide` with an `evolve` that keeps only the writes a fold test asserts.

Both rules were fixed in `DEFINITION.md` before either body was run.
-/

namespace AP

def Phase.all : List Phase :=
  [.draft, .submitted, .onHold, .approved, .rejected, .scheduled, .paid, .voided, .discarded]

def Kind.all : List Kind :=
  [.EditDraft, .DiscardDraft, .SubmitInvoice, .WithdrawSubmission, .ReopenInvoice, .ApproveInvoice, .RejectInvoice,
   .ApproveInvoices, .HoldInvoice, .ReleaseHold, .SchedulePayment, .ExecutePaymentRun, .ReversePayment,
   .VoidInvoice, .RemindApprovers]

theorem Phase.mem_all (p : Phase) : p ∈ Phase.all := by
  cases p <;> decide

theorem Kind.mem_all (kind : Kind) : kind ∈ Kind.all := by
  cases kind <;> decide

/-- The 135 cells of the table: fifteen kinds of command by nine phases. -/
def allCells : List (Kind × Phase) :=
  Kind.all.flatMap fun kind => Phase.all.map fun p => (kind, p)

/-- The ten cells in which a decision test shows a command refused for its phase, with the test's name. -/
def refusedInAScenario : List (Kind × Phase) :=
  [ (.EditDraft, .submitted),          -- cannot edit a submitted invoice as a draft
    (.DiscardDraft, .submitted),       -- cannot discard a submitted invoice
    (.WithdrawSubmission, .approved),  -- cannot withdraw an approved invoice
    (.ApproveInvoice, .draft),         -- cannot approve a draft
    (.HoldInvoice, .paid),             -- cannot hold a paid invoice
    (.ReleaseHold, .approved),         -- cannot release an invoice that is not on hold
    (.SchedulePayment, .submitted),    -- cannot schedule a submitted invoice
    (.ReversePayment, .scheduled),     -- cannot reverse an unpaid invoice
    (.VoidInvoice, .paid),             -- cannot void a paid invoice
    (.VoidInvoice, .draft) ]           -- cannot void a draft

/-- The seventeen cells in which a decision test shows a command accepted. -/
def acceptedInAScenario : List (Kind × Phase) :=
  [ (.EditDraft, .draft), (.DiscardDraft, .draft), (.SubmitInvoice, .draft), (.WithdrawSubmission, .submitted),
    (.ReopenInvoice, .rejected), (.ApproveInvoice, .submitted), (.RejectInvoice, .submitted),
    (.ApproveInvoices, .submitted), (.HoldInvoice, .approved), (.HoldInvoice, .submitted), (.ReleaseHold, .onHold),
    (.SchedulePayment, .approved), (.ExecutePaymentRun, .scheduled), (.ReversePayment, .paid),
    (.VoidInvoice, .approved), (.VoidInvoice, .scheduled), (.RemindApprovers, .submitted) ]

/-- B0's table: everything is let through, except what a scenario shows refused. -/
def asScenariosShow : Policy :=
  fun kind p => !refusedInAScenario.contains (kind, p)

/-- **B0**: the second body. -/
def B0 : Body :=
  bodyOf asScenariosShow

/-! ## How the two tables relate to the scenarios -/

set_option maxRecDepth 8192 in
/-- B1 lets a command through in exactly the cells where a scenario shows it accepted. -/
theorem lifecycle_is_the_accepted_cells :
    ∀ cell ∈ allCells, lifecycle cell.1 cell.2 = acceptedInAScenario.contains cell := by
  decide

set_option maxRecDepth 8192 in
/-- B0 refuses a command for its phase in exactly the cells where a scenario shows that refusal. -/
theorem asScenariosShow_is_all_but_the_refused_cells :
    ∀ cell ∈ allCells, asScenariosShow cell.1 cell.2 = !refusedInAScenario.contains cell := by
  decide

/-- The cells where the two tables differ. -/
def openCells : List (Kind × Phase) :=
  allCells.filter fun cell => lifecycle cell.1 cell.2 != asScenariosShow cell.1 cell.2

set_option maxRecDepth 8192 in
/-- 135 cells, 27 with a scenario (17 accepted, 10 refused), 108 without: B1 and B0 agree on the 27 and differ on
every one of the 108. With `DraftInvoice`'s nine cells these are the linter's 117 warnings. -/
theorem the_tables_differ_exactly_where_no_scenario_looks :
    allCells.length = 135 ∧ openCells.length = 108 ∧
    (∀ cell ∈ allCells, cell ∈ openCells ↔ ¬(cell ∈ acceptedInAScenario ∨ cell ∈ refusedInAScenario)) := by
  decide

/-! ## E0 -/

/-- `evolve` without the nine writes no fold test asserts: `InvoiceDrafted` sets only the phase, `DraftEdited`
only the lines. Every other event folds as in B1. -/
def evolveAsFoldTestsShow (s : Invoice) : Event → Invoice
  | .InvoiceDrafted _ => { s with phase := some .draft, version := s.version + 1 }
  | .DraftEdited e => { s with lines := e.lines, version := s.version + 1 }
  | ev => evolve s ev

/-- **E0**: B1's `decide` on the thinner fold. -/
def E0 : Body :=
  { decide := decideWith lifecycle, evolve := evolveAsFoldTestsShow }

/-! ## E1 (not registered: written after E0 turned out to be dead, see `S5/Refutations.lean`) -/

/-- The fold of B1, except that `InvoiceDrafted` does not write `createdBy`. No fold test asserts `createdBy`. -/
def evolveForgettingTheCreator (s : Invoice) : Event → Invoice
  | .InvoiceDrafted e =>
    { s with
      invoiceId := e.invoiceId
      phase := some .draft
      supplierId := e.supplierId
      supplierStatus := .active
      currency := e.currency
      lines := e.lines
      dueDate := e.dueDate
      version := s.version + 1 }
  | ev => evolve s ev

/-- **E1**: the `decide` of B1 on a fold that forgets one prop. -/
def E1 : Body :=
  { decide := decideWith lifecycle, evolve := evolveForgettingTheCreator }

end AP
