/-!
# An em document as a Lean value, and its YAML

`em_model` (see `Notation.lean`) elaborates a document written in the Lean notation into declarations, and also
into a value of `Em.Model`: the document itself, as data. `Model.toYaml` writes that value as an em YAML document
in the decider dialect, the form the existing .NET tool chain (`em lint`, the Roslyn generator) reads.

This file imports nothing: a program that only emits YAML does not need the elaborator.
-/

namespace Em

/-- The element kinds of the decider dialect that the notation writes. (`t:`, the legacy trigger, is left out.) -/
inductive Kind where
  | actor | automation | command | event | exception | view | state
  deriving Repr, DecidableEq, Inhabited

/-- The short YAML key of a kind. -/
def Kind.key : Kind → String
  | .actor => "a"
  | .automation => "auto"
  | .command => "c"
  | .event => "e"
  | .exception => "x"
  | .view => "v"
  | .state => "s"

/-- One element of a slice's steps or of a test. For an initiator the lane is the role and the name the origin. In
`steps` a prop's text is its type annotation; in a test it is its value. `keys` are the lifecycle keys of a step
(`during`, `otherwise`, `enters`, `absent`), written as siblings of `props`. -/
structure Element where
  kind : Kind
  lane : String
  name : String
  props : List (String × String)
  keys : List (String × String) := []
  deriving Repr

structure Test where
  name : String
  given : List Element
  when_ : List Element
  then_ : List Element
  deriving Repr

structure Slice where
  name : String
  steps : List Element
  tests : List Test
  deriving Repr

structure Model where
  name : String
  /-- The header of the document: which Lean type each primitive annotation is read as. Not part of the YAML. -/
  types : List (String × String)
  slices : List Slice
  deriving Repr

/-! ## YAML -/

def pad (n : Nat) : String :=
  "".pushn ' ' n

/-- A plain scalar where YAML allows one, a double-quoted one otherwise. -/
def scalar (s : String) : String :=
  let risky := s.isEmpty || s.startsWith " " || s.endsWith " " || s.startsWith "- " || s.startsWith "? " ||
    (s.splitOn ": ").length > 1 || (s.splitOn " #").length > 1 || s.endsWith ":" ||
    (s.toList.head?.map fun c => "!&*{}|>'\"%@`#,".toList.contains c).getD false
  if risky then "\"" ++ (s.replace "\\" "\\\\").replace "\"" "\\\"" ++ "\"" else s

def Element.title (e : Element) : String :=
  if e.lane.isEmpty then e.name else e.lane ++ " / " ++ e.name

def Element.yaml (indent : Nat) (e : Element) : List String :=
  (pad indent ++ "- " ++ e.kind.key ++ ": " ++ scalar e.title) ::
    ((if e.props.isEmpty then []
      else (pad (indent + 2) ++ "props:") :: e.props.map fun kv => pad (indent + 4) ++ kv.1 ++ ": " ++ kv.2) ++
     e.keys.map fun kv => pad (indent + 2) ++ kv.1 ++ ": " ++ kv.2)

def block (indent : Nat) (key : String) (elements : List Element) : List String :=
  if elements.isEmpty then []
  else (pad indent ++ key ++ ":") :: (elements.map (Element.yaml (indent + 2))).flatten

def Test.yaml (t : Test) : List String :=
  (pad 6 ++ scalar t.name ++ ":") ::
    (block 8 "given" t.given ++ block 8 "when" t.when_ ++ block 8 "then" t.then_)

/-- A slice without tests is written in the direct form (a list of steps), as the source documents do. -/
def Slice.yaml (s : Slice) : List String :=
  if s.tests.isEmpty then
    (pad 2 ++ scalar s.name ++ ":") :: (s.steps.map (Element.yaml 4)).flatten
  else
    [pad 2 ++ scalar s.name ++ ":", pad 4 ++ "steps:"] ++ (s.steps.map (Element.yaml 6)).flatten ++
      [pad 4 ++ "tests:"] ++ (s.tests.map Test.yaml).flatten

def Model.toYaml (m : Model) : String :=
  let head :=
    ["# " ++ m.name ++ ": emitted from the Lean form of the document (em_model). Do not edit; edit the Lean.",
     "slices:"]
  "\n".intercalate (head ++ (m.slices.map fun s => "" :: s.yaml).flatten) ++ "\n"

end Em
