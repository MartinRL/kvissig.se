import S5.Decider

/-!
# lob-ap `Invoice`: the fixtures the tests name

After the header of `lob-ap.em.yaml` (`:48-53`) and the names its tests use. No `Fixtures.cs` exists for this
model. CHOSEN where the spec gives a name and no value: `today` (the tests need a day after 2020-01-01 and not
after 2026-09-30), the bank reference, the stale row.
-/

namespace AP.Fixtures

def date (yyyymmdd : Int) : Date := ⟨yyyymmdd⟩

def annaId : Guid := ⟨101⟩
def boId : Guid := ⟨102⟩
def carlId : Guid := ⟨103⟩
def dinaId : Guid := ⟨104⟩
def erikId : Guid := ⟨105⟩
def acmeId : Guid := ⟨201⟩
def inv1 : Guid := ⟨301⟩
def inv2 : Guid := ⟨302⟩
def inv3 : Guid := ⟨303⟩
def run1 : Guid := ⟨401⟩
def mainAccount : Guid := ⟨501⟩

/-- `line1 = InvoiceLine { description: Consulting, quantity: 10, unitPrice: 1000, vatRate: 25 }`: 12500 in all. -/
def line1 : InvoiceLine :=
  { description := "Consulting", quantity := 10, unitPrice := 1000, vatRate := 25 }

def dueInv1 : DuePayment :=
  { invoiceId := inv1, bankAccountId := mainAccount, amount := 12500, currency := "SEK", paymentDate := date 20260930 }

def paidInv1 : ExecutedPayment :=
  { invoiceId := inv1, bankAccountId := mainAccount, amount := 12500, currency := "SEK", bankReference := "ref1" }

def staleInv1 : StaleApproval :=
  { invoiceId := inv1, submittedAt := ⟨20260901⟩, waitingDays := 7 }

/-- "approverBo = boId (limit 50000) · approverCarl = carlId (limit 500000)". -/
def approvalLimit (user : Guid) : Int :=
  if user = boId then 50000 else if user = carlId then 500000 else 0

/-- The context of a decision taken by `actor`. No supplier is known and no `Todo` view has a row, until a test
gives one. -/
def context (actor : Guid) : Context :=
  { actor := actor
    now := ⟨1000⟩
    today := date 20260901
    newGuid := fun k => ⟨900 + k⟩
    approvalLimit := approvalLimit
    bankReference := fun _ => "ref1" }

/-- The fixture user of each role: "clerkAnna", "approverBo", "controllerDina". An automation has no user. -/
def clerk : Context := context annaId
def approver : Context := context boId
def controller : Context := context dinaId
def system : Context := context default

/-- A `Supplier details` view with one supplier in it. -/
def supplierView (supplierId : Guid) (status : SupplierStatus) : Guid → Option SupplierStatus :=
  fun id => if id = supplierId then some status else none

end AP.Fixtures
