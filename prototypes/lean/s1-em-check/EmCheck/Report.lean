import EmCheck.Rules
import EmCheck.Abstract

/-!
# From a document to its steps and folds, and what is said of each fold test

`Document.abstract` is the abstraction of `DEFINITION.md`, part B. The rest is the report:
for each fold test, whether its events are producible, weakly and strongly, and where the
search stops when they are not.
-/

namespace EmCheck

/-- Something of a document, with the slice and test it came from. -/
structure Labeled (α : Type) where
  slice : String
  test : String
  pos : Pos
  val : α

/--
A step for every decision test that gives exactly one state and expects at least one event and
no exception.
-/
def Document.steps (d : Document) : List (Labeled (Step String)) :=
  d.decisions.filterMap fun (slice, t) =>
    match t.givenStates with
    | [state] =>
      if t.emitted.isEmpty || t.outcome.any Then.isException then none else
      some { slice, test := t.name, pos := state.pos,
             val := { model := state.name, empty := state.props.isEmpty, phase := state.scalar? "phase",
                      emits := t.emitted.map (·.name) } }
    | _ => none

def Document.folds (d : Document) : List (Labeled (Fold String)) :=
  d.foldTests.map fun f =>
    { slice := f.slice, test := f.test, pos := f.state.pos,
      val := { model := f.state.name, phase := f.state.scalar? "phase", events := f.events.map (·.name) } }

/-- The document as far as histories go. Two decision tests that say the same are one step. -/
def Document.abstract (d : Document) : Abstract String :=
  { steps := (d.steps.map (·.val)).eraseDups, folds := d.folds.map (·.val) }

/-- How many events of the fold the check accepts at most, counted from the front. -/
def Abstract.reach (a : Abstract String) (s : Strength) (ft : Fit) (f : Fold String) : Nat :=
  ((List.range (f.events.length + 1)).reverse.find? fun k => a.accepts s ft { f with events := f.events.take k }).getD 0

def sayGiven (d : Step String) : String :=
  if d.empty then s!"{d.model} (empty)" else
  match d.phase with
  | some p => s!"{d.model} (phase {p})"
  | none => s!"{d.model} (props, no phase)"

/-- Where the search stops, and which decision tests write the event it stops at. -/
def stuck (doc : Document) (a : Abstract String) (s : Strength) (ft : Fit) (f : Fold String) : String :=
  let k := a.reach s ft f
  match f.events[k]? with
  | none => "    every prefix is accepted but the whole is not"
  | some e =>
    let writers := doc.steps.filter (·.val.emits.contains e)
    let said := if writers.isEmpty then "no successful decision test writes it"
      else "written by: " ++ "; ".intercalate (writers.map fun w => s!"\"{w.test}\" given {sayGiven w.val} emits {w.val.emits}")
    s!"    accepted up to {k} of {f.events.length}: {f.events.take k}\n    stops at {e}: {said}"

def mark (b : Bool) : String := if b then "ok" else "FAIL"

/-- What is said of one fold test, and whether it is weakly and strongly producible. -/
def foldReport (doc : Document) (a : Abstract String) (f : Labeled (Fold String)) : String × Bool × Bool :=
  let v := f.val
  let weak := a.accepts .weak .runs v
  let strong := a.accepts .strong .runs v
  let weakExact := a.accepts .weak .exact v
  let strongExact := a.accepts .strong .exact v
  let firstOnly := a.accepts .firstOnly .runs v
  let side := (if weakExact != weak then s!" [exact: weak {mark weakExact}]" else "")
    ++ (if strongExact != strong then s!" [exact: strong {mark strongExact}]" else "")
    ++ (if firstOnly != weak then s!" [first-only: {mark firstOnly}]" else "")
  let phase := match v.phase with
    | some p => s!" (phase {p})"
    | none => ""
  let head := s!"fold {f.pos.line} \"{f.slice}\" / \"{f.test}\"\n    {v.model}{phase} <- {v.events}\n    weak {mark weak}, strong {mark strong}{side}"
  let why := (if weak then "" else "\n  weak:\n" ++ stuck doc a .weak .runs v)
    ++ (if strong then "" else "\n  strong:\n" ++ stuck doc a .strong .runs v)
  (head ++ why, weak, strong)

end EmCheck
