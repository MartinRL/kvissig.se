/-!
# The two models

`Em` is the part of an Event Model that an Experience Model resolves against: slices with their
initiator sets, first command and views, the views' props, the decision models with their phases,
and the decision tests as scenarios. `Xm` is the Experience Model as written: personas, surfaces
(`for`, `during`, `compose` with tiers, prominence, `confirm`, `then`), journeys and the element
labels of one locale. What is left out is in the construct table of RESULTS.md.
-/

namespace S4

/-! ## Text -/

/-- "Letter or digit" without Unicode tables (DEFINITION.md, D2). -/
def isLetterOrDigit (c : Char) : Bool :=
  c.isAlphanum ||
    (c.val ≥ 0xC0 && !(0x2000 ≤ c.val && c.val ≤ 0x2BFF) && !(0xFE00 ≤ c.val && c.val ≤ 0xFE0F)
      && !(0x1F000 ≤ c.val && c.val ≤ 0x1FAFF) && c.val < 0xE0000)

def trimChars (cs : List Char) : List Char :=
  ((cs.dropWhile Char.isWhitespace).reverse.dropWhile Char.isWhitespace).reverse

def trim (s : String) : String := String.ofList (trimChars s.toList)

/-- A role as it is compared: leading non-letters stripped, trimmed, lowercased. -/
def normRole (s : String) : String :=
  String.ofList ((trimChars (s.toList.dropWhile fun c => !isLetterOrDigit c)).map Char.toLower)

/-- The swimlane before the first `/` and the name after it; no `/`: no lane. -/
def splitRef (s : String) : String × String :=
  match s.toList.span (· != '/') with
  | (a, []) => ("", String.ofList (trimChars a))
  | (a, _ :: b) => (String.ofList (trimChars a), String.ofList (trimChars b))

def refOf (v : String × String) : String := if v.1 == "" then v.2 else v.1 ++ " / " ++ v.2

/-! ## Event Model -/

/-- One initiator of a slice: an actor role or an automation, with its origin text. -/
structure Initiator where
  role : String
  norm : String
  origin : String
  auto : Bool

structure Field where
  name : String
  note : String
  /-- A projection argument, the `(@param)` note. -/
  param : Bool

/-- A view, or a decision model where a view is named. -/
structure View where
  lane : String
  name : String
  fields : List Field

/-- A decision test: the command, the one given state and the phase pinned on it, and the outcome. -/
structure Scenario where
  slice : String
  command : String
  state : Option String
  phase : Option String
  /-- The `given` section and the command's props, as canonical text, for comparison only. -/
  given : String
  whenProps : String
  rejection : Option String
  success : Bool

structure Slice where
  name : String
  line : Nat
  initiators : List Initiator
  /-- The first command: the one the initiators attach to. -/
  command : Option String
  /-- Every `v:` step, in step order. -/
  views : List (String × String)
  /-- The last `v:` step. -/
  terminal : Option (String × String)

structure DecisionModel where
  name : String
  phases : List String

structure Em where
  slices : List Slice
  views : List View
  states : List View
  models : List DecisionModel
  scenarios : List Scenario

/-! ## Experience Model -/

structure Persona where
  name : String
  role : Option String
  implicit : Bool := false

structure ViewItem where
  ref : String
  primary : List String
  secondary : List String
  onDemand : List String
  self : Option String
  line : Nat

structure CommandItem where
  name : String
  prominence : String
  /-- The raw scalar, as the C# parser keeps it. -/
  confirm : Option String
  /-- `then`. -/
  next : Option String
  line : Nat

inductive Item where
  | view (v : ViewItem)
  | command (c : CommandItem)

/-- `during` in either form; both empty means all phases. -/
structure During where
  bare : List String
  perModel : List (String × List String)

structure Surface where
  name : String
  /-- `for`; empty means every persona. -/
  audience : List String
  during : During
  compose : List Item
  line : Nat
  /-- Derived from the Event Model by the defaults, not written in the xm. -/
  default : Bool := false

structure Journey where
  name : String
  audience : List String
  slices : List String
  line : Nat

structure LabelEntry where
  element : String
  self : Option String
  confirm : Option String

structure Xm where
  version : Option String
  models : List String
  personas : List Persona
  surfaces : List Surface
  journeys : List Journey
  /-- The element labels of the first locale. -/
  labels : List LabelEntry

end S4
