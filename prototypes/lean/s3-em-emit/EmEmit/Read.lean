import Lean.Data.Json
import EmEmit.Model

/-!
# Pass 1: wire JSON to the model

`yaml2json.py` hands over the YAML tree with every scalar as text, a map as
`["o", [key, value], ...]` and a list as `["a", value, ...]` (order kept). This file walks
`slices` the way `SpecModel.Parse` does and returns the resolved elements, or says why not.
-/

open Lean (Json)

namespace EmEmit

inductive Tree where
  | str (s : String)
  | arr (items : List Tree)
  | obj (fields : List (String × Tree))

abbrev R := Except String

partial def Tree.ofWire : Json → R Tree
  | .str s => pure (.str s)
  | .arr xs =>
    match xs.toList with
    | .str "a" :: rest => .arr <$> rest.mapM ofWire
    | .str "o" :: rest => .obj <$> rest.mapM fun
      | .arr #[.str k, v] => do return (k, ← ofWire v)
      | _ => throw "wire: a map entry is [key, value]"
    | _ => throw "wire: a list starts with \"a\" or \"o\""
  | _ => throw "wire: only texts, lists and maps are expected"

/-- The element keys of a slice step (`SpecModel.Kinds`). -/
def Kind.ofKey? : String → Option Kind
  | "c" | "command" => some .command
  | "e" | "event" => some .event
  | "x" | "exception" => some .exception
  | "v" | "view" => some .view
  | "s" | "st" | "state" => some .state
  | _ => none

abbrev Step := List (String × Tree)

/-- The steps of a slice: the direct list form, or the `steps:` of the extended form. -/
def steps (slice : String) : Tree → R (List Step)
  | .arr items => pure (maps items)
  | .obj fields =>
    match fields.lookup "steps" with
    | some (.arr items) => pure (maps items)
    | some _ => throw s!"slice '{slice}': steps is not a list"
    | none => pure []
  | .str _ => pure []
where
  maps (items : List Tree) : List Step := items.filterMap fun | .obj fields => some fields | _ => none

def fields (owner : String) (step : Step) : R (List Field) :=
  match step.lookup "props" with
  | some (.obj props) => props.mapM fun
    | (name, .str annotation) => pure (Field.parse name annotation)
    | (name, _) => throw s!"{owner}: prop '{name}' is not a type annotation"
  | _ => pure []

/-- A step's element: its first key that names a kind. A step with none (an initiator) is skipped. -/
def element? (step : Step) : R (Option Element) :=
  let found : Option (Kind × Tree) := step.findSome? fun (key, value) => (Kind.ofKey? key).map (·, value)
  match found with
  | none => pure none
  | some (kind, .str raw) => do
    return some { kind, lane := lane kind raw, name := bareName raw, props := ← fields raw step }
  | some _ => throw "a step's element name is not a text"

/-- Every element occurrence of the document's slice steps, in document order. -/
def occurrences (document : Tree) : R (List Element) := do
  let .obj root := document | throw "the document is not a map"
  let some (.obj slices) := root.lookup "slices" | throw "the document has no slices map"
  let all ← slices.mapM fun (name, slice) => steps name slice
  all.flatten.filterMapM element?

def read (document : Tree) : R (List Element) := resolve <$> occurrences document

end EmEmit
