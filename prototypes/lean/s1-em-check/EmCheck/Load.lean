import Lean.Data.Json
import EmCheck.Model

/-!
# A document read from JSON

`tools/yaml2json.py` turns an emlang YAML file into JSON and keeps where each element stood.
This file turns that JSON into the model, or says why it is none: an element of a kind its
section does not allow is refused here, as the reference parser refuses it.
-/

open Lean (Json)

namespace EmCheck

abbrev R := Except String

partial def Value.read : Json → R Value
  | .null => .ok .null
  | .str s => .ok (.scalar s)
  | .arr xs => .seq <$> xs.toList.mapM Value.read
  | j@(.obj _) => do
    let fs ← (← j.getObjVal? "map").getArr?
    .map <$> fs.toList.mapM fun f => do
      return (← (← f.getObjVal? "k").getStr?, ← Value.read (← f.getObjVal? "v"))
  | _ => .error "a prop is nothing, a text, a list or a map"

def Kind.read : String → R Kind
  | "actor" => .ok .actor
  | "automation" => .ok .automation
  | "trigger" => .ok .trigger
  | "command" => .ok .command
  | "event" => .ok .event
  | "exception" => .ok .exception
  | "view" => .ok .view
  | "state" => .ok .state
  | s => .error s!"{s} is no element kind"

def text (j : Json) (k : String) : R String := do (← j.getObjVal? k).getStr?

def items (j : Json) (k : String) : R (List Json) := do return (← (← j.getObjVal? k).getArr?).toList

def Element.read (j : Json) : R Element := do
  let props ← (← items j "props").mapM fun p => do
    return (← text p "k", ← Value.read (← p.getObjVal? "v"))
  let pos : Pos := { line := ← (← j.getObjVal? "line").getNat?, col := ← (← j.getObjVal? "col").getNat? }
  return { kind := ← Kind.read (← text j "kind"), item := { lane := ← text j "lane", name := ← text j "name", props, pos } }

def Given.read (j : Json) : R Given := do
  let e ← Element.read j
  match e.kind with
  | .event => return .event e.item
  | .view => return .view e.item
  | .state => return .state e.item
  | k => .error s!"given: {k.say} not allowed at line {e.item.pos.line}"

def commandRead (j : Json) : R Item := do
  let e ← Element.read j
  match e.kind with
  | .command => return e.item
  | k => .error s!"when: {k.say} not allowed at line {e.item.pos.line}"

def Then.read (j : Json) : R Then := do
  let e ← Element.read j
  match e.kind with
  | .event => return .event e.item
  | .view => return .view e.item
  | .exception => return .exception e.item
  | .state => return .state e.item
  | k => .error s!"then: {k.say} not allowed at line {e.item.pos.line}"

def Test.read (j : Json) : R Test := do
  return { name := ← text j "name", given := ← (← items j "given").mapM Given.read,
           commands := ← (← items j "when").mapM commandRead, outcome := ← (← items j "then").mapM Then.read }

def Slice.read (j : Json) : R Slice := do
  return { name := ← text j "name", steps := ← (← items j "steps").mapM Element.read,
           tests := ← (← items j "tests").mapM Test.read }

def Document.read (j : Json) : R Document := do
  return { slices := ← (← items j "slices").mapM Slice.read }

/-- A file: the name it is reported under, and its YAML documents. -/
def fileRead (s : String) : R (String × List Document) := do
  let j ← Json.parse s
  return (← text j "file", ← (← items j "docs").mapM Document.read)

end EmCheck
