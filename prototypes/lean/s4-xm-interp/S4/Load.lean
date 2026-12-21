import Lean.Data.Json
import S4.Model

/-!
# A document pair read from JSON

`yaml2json.py` writes each YAML map as a list that keeps its order and the line of each key. All
reading of what a key means happens here, following `EmParser.cs` and `XmParser.cs`, with the
element and initiator kinds of `emlang-dialect.md` (DEFINITION.md, D17).
-/

open Lean (Json)

namespace S4

inductive Tree where
  | str (s : String)
  | arr (xs : List Tree)
  | obj (fs : List (String × Tree × Nat))
  deriving Inhabited

namespace Tree

partial def ofWire : Json → Tree
  | .str s => .str s
  | .arr xs =>
    match xs.toList with
    | .str "a" :: rest => .arr (rest.map ofWire)
    | .str "o" :: rest => .obj (rest.filterMap fun
        | .arr #[.str k, v, n] => some (k, ofWire v, n.getNat?.toOption.getD 0)
        | _ => none)
    | _ => .str ""
  | _ => .str ""

def entries : Tree → List (String × Tree × Nat)
  | .obj fs => fs
  | _ => []

def items : Tree → List Tree
  | .arr xs => xs
  | _ => []

def text? : Tree → Option String
  | .str s => some s
  | _ => none

def get? (t : Tree) (k : String) : Option Tree := (t.entries.find? (·.1 == k)).map (·.2.1)

def textAt? (t : Tree) (k : String) : Option String := (t.get? k).bind text?

def listAt (t : Tree) (k : String) : List String := ((t.get? k).map fun v => v.items.filterMap text?).getD []

def entriesAt (t : Tree) (k : String) : List (String × Tree × Nat) := ((t.get? k).map entries).getD []

/-- A text that is the same for two trees exactly when they are the same up to key order. -/
partial def canon : Tree → String
  | .str s => "\"" ++ s ++ "\""
  | .arr xs => "[" ++ ",".intercalate (xs.map canon) ++ "]"
  | .obj fs =>
    "{" ++ ",".intercalate ((fs.mergeSort fun a b => !decide (b.1 < a.1)).map fun e => e.1 ++ ":" ++ canon e.2.1) ++ "}"

end Tree

/-! ## Event Model -/

def elementKind : String → Option Char
  | "c" | "cmd" | "command" => some 'c'
  | "e" | "evt" | "event" => some 'e'
  | "x" | "err" | "exception" => some 'x'
  | "v" | "view" => some 'v'
  | "s" | "st" | "state" => some 's'
  | _ => none

/-- `some (some auto)`: an initiator of a fixed kind; `some none`: a legacy trigger. -/
def initiatorKind : String → Option (Option Bool)
  | "a" | "actor" => some (some false)
  | "auto" | "automation" => some (some true)
  | "t" | "trg" | "trigger" => some none
  | _ => none

inductive Step where
  | initiator (i : Initiator)
  | element (kind : Char) (lane name : String) (fields : List Field)

def readFields (step : Tree) : List Field :=
  (step.entriesAt "props").map fun e =>
    let note := e.2.1.text?.getD ""
    { name := e.1, note, param := (note.splitOn "(@param)").length > 1 }

/-- The first key of a step that is an initiator or an element decides what the step is. -/
def readStep (step : Tree) : Option Step :=
  step.entries.findSome? fun e =>
    let raw := e.2.1.text?.getD ""
    match initiatorKind e.1 with
    | some fixed =>
      let (role, origin) := splitRef raw
      let norm := normRole role
      let auto := fixed.getD (norm == "system" || (role.toList.head?.map (·.val == 0x2699)).getD false)
      some (.initiator { role, norm, origin, auto })
    | none =>
      (elementKind e.1).map fun kind =>
        let (lane, name) := splitRef raw
        .element kind (if kind == 's' then "" else lane) name (readFields step)

def sliceSteps : Tree → List Tree
  | .arr xs => xs
  | t => ((t.get? "steps").map Tree.items).getD []

/-- The elements of one section of a test, each with its step. -/
def part (test : Tree) (key : String) : List (Char × String × Tree) :=
  (((test.get? key).map Tree.items).getD []).filterMap fun step =>
    step.entries.findSome? fun e =>
      (elementKind e.1).map fun kind => (kind, (splitRef (e.2.1.text?.getD "")).2, step)

def readScenarios (slice : String) (body : Tree) : List Scenario :=
  (body.entriesAt "tests").filterMap fun t =>
    let test := t.2.1
    match (part test "when").filter (·.1 == 'c') with
    | [] => none
    | (_, command, step) :: _ =>
      let state := match (part test "given").filter (·.1 == 's') with
        | [s] => some s
        | _ => none
      let outcome := part test "then"
      some { slice, command, state := state.map (·.2.1),
             phase := state.bind fun s => (s.2.2.get? "props").bind (·.textAt? "phase"),
             given := ((test.get? "given").map Tree.canon).getD "",
             whenProps := ((step.get? "props").map Tree.canon).getD "",
             rejection := (outcome.find? (·.1 == 'x')).map (·.2.1),
             success := !outcome.isEmpty && outcome.all (·.1 != 'x') }

def readSlice (name : String) (body : Tree) (line : Nat) : Slice × List Step × List Scenario :=
  let steps := (sliceSteps body).filterMap readStep
  let named (kind : Char) : List (String × String) := steps.filterMap fun
    | .element k lane n _ => if k == kind then some (lane, n) else none
    | _ => none
  let views := named 'v'
  ({ name, line, views, terminal := views.getLast?, command := ((named 'c').head?).map (·.2),
     initiators := steps.filterMap fun | .initiator i => some i | _ => none },
   steps, readScenarios name body)

/-- The occurrence with the most props defines an element; the first wins a tie. -/
def richest (vs : List View) : List View :=
  vs.foldl (init := []) fun acc v =>
    match acc.find? fun w => w.lane == v.lane && w.name == v.name with
    | none => acc ++ [v]
    | some w =>
      if v.fields.length > w.fields.length
      then acc.map fun u => if u.lane == v.lane && u.name == v.name then v else u
      else acc

/-- The values of an enum note: `AuctionPhase (lobby|started|ended)`. -/
def enumValues (note : String) : List String :=
  match note.toList.span (· != '(') with
  | (_, _ :: rest) =>
    match rest.span (· != ')') with
    | (inner, _ :: _) => ((String.ofList inner).splitOn "|").map trim
    | _ => []
  | _ => []

def buildEm (slices : List (String × Tree × Nat)) : Em :=
  let read := slices.map fun s => readSlice s.1 s.2.1 s.2.2
  let steps := read.flatMap (·.2.1)
  let elements (kind : Char) : List View := richest (steps.filterMap fun
    | .element k lane name fields => if k == kind then some { lane, name, fields } else none
    | _ => none)
  let states := elements 's'
  { slices := read.map (·.1), views := elements 'v', states, scenarios := read.flatMap (·.2.2),
    models := states.filterMap fun s =>
      match ((s.fields.filter (·.name == "phase")).flatMap fun f => enumValues f.note).eraseDups with
      | [] => none
      | phases => some { name := s.name, phases } }

/-! ## Experience Model -/

def readItem (item : Tree) : Option Item :=
  match item with
  | .obj fs =>
    let line := (fs.head?.map (·.2.2)).getD 0
    match item.textAt? "v" with
    | some ref =>
      let tiers := (item.get? "fields").getD (.obj [])
      some (.view { ref, line, self := item.textAt? "self", primary := tiers.listAt "primary",
                    secondary := tiers.listAt "secondary", onDemand := tiers.listAt "on-demand" })
    | none =>
      some (.command { name := (item.textAt? "c").getD "", line, prominence := (item.textAt? "prominence").getD "primary",
                       confirm := item.textAt? "confirm", next := item.textAt? "then" })
  | _ => none

def readDuring : Option Tree → During
  | some (.arr xs) => { bare := xs.filterMap Tree.text?, perModel := [] }
  | some (.obj fs) => { bare := [], perModel := fs.map fun e => (e.1, e.2.1.items.filterMap Tree.text?) }
  | _ => { bare := [], perModel := [] }

def readLabel (e : String × Tree × Nat) : LabelEntry :=
  match e.2.1 with
  | .str s => { element := e.1, self := some s, confirm := none }
  | t => { element := e.1, self := t.textAt? "$self", confirm := t.textAt? "$confirm" }

def readXm (t : Tree) : Xm :=
  { version := t.textAt? "xmlang",
    models := match t.get? "model" with
      | some (.str s) => [s]
      | some m => m.items.filterMap Tree.text?
      | none => [],
    personas := (t.entriesAt "personas").map fun e => { name := e.1, role := e.2.1.textAt? "role" },
    surfaces := (t.entriesAt "surfaces").map fun e =>
      { name := e.1, line := e.2.2, audience := e.2.1.listAt "for", during := readDuring (e.2.1.get? "during"),
        compose := (((e.2.1.get? "compose").map Tree.items).getD []).filterMap readItem },
    journeys := (t.entriesAt "journeys").map fun e =>
      { name := e.1, line := e.2.2, audience := e.2.1.listAt "for", slices := e.2.1.listAt "slices" },
    labels := match t.entriesAt "labels" with
      | locale :: _ => (locale.2.1.entries.filter (·.1 != "register")).map readLabel
      | [] => [] }

structure Pair where
  path : String
  em : Em
  xm : Xm

def load (text : String) : Except String Pair := do
  let j ← Json.parse text
  let path ← j.getObjValAs? String "xmPath"
  let xm ← j.getObjVal? "xm"
  let ems ← j.getObjValAs? (Array Json) "em"
  let slices := ems.toList.flatMap fun e => (Tree.ofWire e).entriesAt "slices"
  return { path, em := buildEm slices, xm := readXm (Tree.ofWire xm) }

end S4
