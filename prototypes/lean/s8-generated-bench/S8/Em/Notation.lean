import Lean
import S8.Em.Prelude

/-!
# em, written in Lean: the notation and its elaborator

`em_model Name where types ... slice ...` is an em document (decider dialect) written in Lean. Since S8 a person
does not write it: `em lean <spec>` (the language's own tool) prints it from the YAML, element for element.
Elaborating it does what `src/Emlang.Generators` does for the C# (ADR 016, 017, 018, 022, 025), with Lean as the
target:

- the vocabulary of the root `types:` section: an `inductive` per enum, a `structure` per record, with the
  defaults the document declares;
- stratum 1: `inductive Command`, `Event`, `Rejection`, `structure State` from the `s:` element, a
  `structure <Name>View` per view with props, and the empty state `initial` (the zero of each prop's type, or its
  declared default);
- the obligations: `structure Bodies Context` with one field per command (`decide<C>`), per event (`evolve<E>`) and
  per tested view (`project<V>`). `Context` is a parameter: the document cannot say what a decider is handed. The
  dispatch `decideWith`, `evolveWith`, `foldWith` is generated; a body that is missing is a missing field of
  `Bodies` (the analogue of CS8795);
- the fixtures, as a second obligation: `structure FixtureSet Context` has one field per name a scenario uses
  where a value is expected, with the type the prop gives it. `em_fixtures Name from Namespace` fills it from
  definitions of the same names;
- each test becomes `def SpecTest.<name> (b : Bodies Context) (f : FixtureSet Context) : Bool`; `em_check Name
  with bodies, fixtures` then states and proves `SpecTest.<name> bodies fixtures = true` by `decide`, once per test;
- the declared lifecycle (`during:` and `otherwise:` on a command, `enters:` on an event, `absent:` on the state),
  as `src/Emlang.Generators/CodeGen/Lifecycle.cs` and `DeciderEmitter.cs` do for the C# (ADR 022): `Lifecycle.refusal`
  is the command-by-position matrix, which `decideWith` consults before any body runs (absent, then the phase, then
  the body); `evolveWith` gives the state the phase an event enters after the hand-written fold, and the phase it had
  before for an event that enters none; a rejection named in `absent:` or `otherwise:` is a case of `Rejection` by
  that. A command without `during:` stops the build. A document may end with the `matrix` the language's own
  library resolved: the elaborator must agree with it cell by cell, or the build stops;
- the slice as the TYPE of a body, which the C# generator does not do: `decide<C>` answers in `<C>Rejection` (the
  `x:` steps of its slice) and `<C>Event` (the events that follow the command in its slice). A body cannot return a
  lifecycle rejection or emit the event of another slice: it would not type-check;
- `em_laws Name` states and proves what follows from the declaration for ANY bodies (the `Lifecycle.*` theorems).

How it is built. Declarations whose shape is fixed (the inductives, the structures, the dispatch) are produced as
Lean source text and parsed, the way the Roslyn emitter produces C# text; `Name.generatedSource` keeps that text.
Tests are built from the document's own syntax nodes, so a value of the wrong type is reported at the token that
is wrong. References (an event a test names, a prop it pins) are checked here, by name, before anything is
generated.
-/

open Lean Elab Command

namespace Em

/-- The element kinds of the decider dialect that the notation writes. (`t:`, the translator, is left out.) -/
inductive Kind where
  | actor | automation | command | event | exception | view | state
  deriving Repr, DecidableEq, Inhabited

/-! ## The slice as the type of a body

A body answers in the vocabulary of its own slice. `lift` carries such an answer into the model's rejections and
events; the generated dispatch applies it. -/

def lift {ρ ε ρ' ε' : Type} (f : ρ → ρ') (g : ε → ε') : Except ρ (List ε) → Except ρ' (List ε')
  | .ok events => .ok (events.map g)
  | .error rejection => .error (f rejection)

theorem lift_ok {ρ ε ρ' ε' : Type} {f : ρ → ρ'} {g : ε → ε'} {x : Except ρ (List ε)} {events : List ε'}
    (h : lift f g x = .ok events) : ∃ own, x = .ok own ∧ events = own.map g := by
  cases x with
  | ok own => exact ⟨own, rfl, by simpa [lift] using h.symm⟩
  | error rejection => simp [lift] at h

theorem lift_error {ρ ε ρ' ε' : Type} {f : ρ → ρ'} {g : ε → ε'} {x : Except ρ (List ε)} {rejection : ρ'}
    (h : lift f g x = .error rejection) : ∃ own, x = .error own ∧ rejection = f own := by
  cases x with
  | ok own => simp [lift] at h
  | error own => exact ⟨own, rfl, by simpa [lift] using h.symm⟩

/-! ## Syntax -/

/-- A range, as em writes it: `(0..)`, `(-1..)`, `(0..100)`. Inclusive; an end may be left open. -/
syntax emBound := ("-")? num
syntax emRange := "(" (emBound)? ".." (emBound)? ")"
/-- A scalar with an optional range, or a name of `types:`. Lean reads `decimal?` as one word: the elaborator
takes the `?` off. -/
syntax emSimple := ident (emRange)?

-- `both`: a type may start with the word `map`, which is no reserved word of Lean.
declare_syntax_cat emType (behavior := both)
/-- `T`, and `T?` where Lean reads the `?` into the word. -/
syntax (name := emTyPlain) emSimple : emType
/-- An optional whose scalar has a range: `decimal (0..)?`. -/
syntax (name := emTyOpt) emSimple "?" : emType
/-- A list: `Lot[]`. -/
syntax (name := emTyList) emSimple "[" "]" : emType
/-- A map: `map<Guid, decimal (0..)>`. -/
syntax (name := emTyMap) &"map" "<" ident "," emSimple ">" : emType

-- `both`: a value may start with the words `ymd` and `utc`, which are no reserved words of Lean.
declare_syntax_cat emVal (behavior := both)
/-- A bare word: a fixture, an enum case, `true`, `false`, `none` or `minted`. -/
syntax (name := emValName) ident : emVal
syntax (name := emValStr) str : emVal
syntax (name := emValNum) num : emVal
syntax (name := emValNeg) "-" num : emVal
syntax (name := emValList) "[" emVal,* "]" : emVal
/-- `{}`: the empty map, as a default. -/
syntax (name := emValEmptyMap) "{" "}" : emVal
/-- A day, and an instant in UTC to the second, as numbers: `ymd(2026, 9, 30)`, `utc(2026, 9, 1, 9, 0, 0)`.
(Not `date(`: Lean's own library keeps that as one token.) -/
syntax (name := emValDate) &"ymd" "(" num "," num "," num ")" : emVal
syntax (name := emValInstant) &"utc" "(" num "," num "," num "," num "," num "," num ")" : emVal

/-- A typed prop: `name: type`, with the default em writes after `=`. `param` marks a projection argument (em's
`(@param)`): an input the projection of a view takes, not a datum it shows. -/
syntax emPropDecl := ident ":" emType ("=" emVal)? (&"param")?
syntax emPropDecls := "{" emPropDecl,*,? "}"
syntax emPropVal := ident ":" emVal
syntax emPropVals := "{" emPropVal,*,? "}"

/-- An entry of the root `types:` section: an enum (`lobby | started | ended`) or a record. -/
syntax emEnumCases := sepBy1(ident, "|")
syntax emTypeDecl := atomic(ident ":") (emPropDecls <|> emEnumCases)
syntax emTypesBlock := &"types" emTypeDecl+

syntax emStepActor := &"a" ":" str "/" str
syntax emStepAuto := &"auto" ":" str "/" str
/-- `during: lobby` or `during: [submitted, approved]`: the positions a command is taken in (`absent`, or a phase). -/
syntax emPosList := "[" ident,+ "]"
syntax emPositions := ident <|> emPosList
syntax emDuring := &"during" ":" emPositions
/-- `otherwise: Name`, or `otherwise: { lobby: TooEarly, ended: TooLate }`: what a command answers in a phase where
it is not taken. -/
syntax emRefusal := ident ":" ident
syntax emRefusalMap := "{" emRefusal,+ "}"
syntax emRefusals := ident <|> emRefusalMap
syntax emOtherwise := &"otherwise" ":" emRefusals
/-- `enters: started` on an event: the phase the model is in after it; `enters: [submitted, approved]`: one of
these, the body picks. `absent: Name` on the state: what a command answers on the empty state when it is not
taken there. -/
syntax emEnters := &"enters" ":" emPositions
syntax emAbsent := &"absent" ":" ident

syntax emStepCommand := &"c" ":" ident (emPropDecls)? (emDuring)? (emOtherwise)?
syntax emStepEvent := &"e" ":" ident "/" ident (emPropDecls)? (emEnters)?
syntax emStepException := &"x" ":" ident
syntax emStepView := &"v" ":" (ident "/")? str (emPropDecls)?
syntax emStepState := &"s" ":" ident (emPropDecls)? (emAbsent)?
syntax emStep :=
  emStepActor <|> emStepAuto <|> emStepCommand <|> emStepEvent <|> emStepException <|> emStepView <|> emStepState

syntax emTestCommand := &"c" ":" ident (emPropVals)?
syntax emTestEvent := &"e" ":" ident "/" ident (emPropVals)?
syntax emTestException := &"x" ":" ident
syntax emTestView := &"v" ":" (ident "/")? str (emPropVals)?
syntax emTestState := &"s" ":" ident (emPropVals)?
syntax emTestElem := emTestCommand <|> emTestEvent <|> emTestException <|> emTestView <|> emTestState

syntax emTest := &"test" str &"given" emTestElem+ (&"when" emTestElem)? "then" emTestElem+
syntax emSlice := &"slice" str emStep* emTest*
syntax emScalar := ident ":=" ident
syntax emScalars := &"scalars" emScalar,+
/-- A row of the command-by-position matrix as the language's library resolved it: for every position (`absent`
first, then the phases) `taken`, or the rejection that answers there. -/
syntax emMatrixRow := atomic(ident ":") ident,+
syntax emMatrix := &"matrix" emMatrixRow+

/-- An em document. `scalars` overrides which Lean type a scalar of em is read as (`scalarTypes` is the default). -/
syntax (name := emModelCmd) "em_model " ident (emScalars)? "where" (emTypesBlock)? emSlice* (emMatrix)? : command

/-- Prove every test of an `em_model` for the given bodies and fixtures, each as a theorem by `decide`. -/
syntax (name := emCheckCmd) "em_check " ident &"with" ident "," ident : command

/-- Fill the fixtures an `em_model` asks for from the definitions of the same names in a namespace. -/
syntax (name := emFixturesCmd) "em_fixtures " ident &"from" ident : command

/-- State and prove what follows from the declared lifecycle of an `em_model`, for any bodies. A lifecycle that
goes back is reported, command and event by name, and the three laws of order are then not stated; `unchecked`
states them regardless (to see what their proof says of a lifecycle that goes back). -/
syntax (name := emLawsCmd) "em_laws " ident (&"unchecked")? : command

/-! ## The document, as parsed -/

/-- The four shapes of the type grammar, one level deep. -/
inductive Shape where
  | plain | optional | list | map (key : String)
  deriving Inhabited, BEq

structure PropDecl where
  ref : Syntax
  name : String
  /-- The scalar or the name of `types:` the type is built on. -/
  base : String
  shape : Shape
  /-- The type as em writes it, for messages. -/
  annotation : String
  /-- The default em writes after `=`, and the Lean text it becomes. -/
  default? : Option Syntax := none
  leanDefault? : Option String := none
  /-- A projection argument of a view. -/
  isParam : Bool := false
  deriving Inhabited

structure ElemDecl where
  kind : Kind
  lane : String
  name : String
  ref : Syntax
  props : Array PropDecl
  /-- `during:` of a command: its positions. Empty: not written. -/
  during : Array Syntax := #[]
  /-- `otherwise:` of a command: one rejection without a key, or a rejection per phase. -/
  otherwise : Array (Option Syntax × Syntax) := #[]
  /-- `enters:` of an event: the phases it may enter (several: the body picks). `absent:` of the state. -/
  enters : Array Syntax := #[]
  absent : Option Syntax := none
  deriving Inhabited

/-- An entry of `types:`: an enum (its cases) or a record (its fields). -/
structure TypeDecl where
  ref : Syntax
  name : String
  cases : Array String := #[]
  fields : Array PropDecl := #[]
  isEnum : Bool
  deriving Inhabited

structure PropVal where
  ref : Syntax
  name : String
  val : Syntax
  deriving Inhabited

structure TestElem where
  kind : Kind
  lane : String
  name : String
  ref : Syntax
  props : Array PropVal
  deriving Inhabited

structure TestDecl where
  ref : Syntax
  name : String
  given : Array TestElem
  when? : Option TestElem
  then_ : Array TestElem
  deriving Inhabited

structure SliceDecl where
  name : String
  steps : Array ElemDecl
  tests : Array TestDecl
  deriving Inhabited

def optNode (stx : Syntax) : Option Syntax :=
  if stx.getNumArgs == 0 then none else some stx[0]

def unwrap (wrapper : Name) (stx : Syntax) : Syntax :=
  if stx.getKind == wrapper then stx[0] else stx

def str! (stx : Syntax) : String :=
  stx.isStrLit?.getD ""

/-- One end of a range, as em writes it; empty when the end is open. -/
def boundText (stx : Syntax) : String :=
  match optNode stx with
  | none => ""
  | some bound => (if bound[0].getNumArgs == 0 then "" else "-") ++ toString (bound[1].isNatLit?.getD 0)

/-- `ident (range)?`: the word without the `?` Lean read into it, whether it had one, and the text em writes. -/
def simpleOf (stx : Syntax) : String × Bool × String :=
  let word := stx[0].getId.toString
  let (name, optional) :=
    if word.endsWith "?" then (word.toList.dropLast.foldl String.push "", true) else (word, false)
  let range :=
    match optNode stx[1] with
    | none => ""
    | some r => " (" ++ boundText r[1] ++ ".." ++ boundText r[3] ++ ")"
  (name, optional, name ++ range)

def parsePropDecl (p : Syntax) : PropDecl :=
  let ty := p[2]
  let default? := (optNode p[3]).map fun _ => p[3][1]
  if ty.getKind == ``emTyMap then
    let (base, _, text) := simpleOf ty[4]
    let key := ty[2].getId.toString
    { ref := p[0], name := p[0].getId.toString, base, shape := .map key, default?, isParam := p[4].getNumArgs != 0
      annotation := "map<" ++ key ++ ", " ++ text ++ ">" }
  else
    let (base, optional, text) := simpleOf ty[0]
    let (shape, suffix) :=
      if ty.getKind == ``emTyList then (Shape.list, "[]")
      else if ty.getKind == ``emTyOpt || optional then (Shape.optional, "?")
      else (Shape.plain, "")
    { ref := p[0], name := p[0].getId.toString, base, shape, default?, annotation := text ++ suffix
      isParam := p[4].getNumArgs != 0 }

def parsePropDecls (stx : Syntax) : Array PropDecl :=
  match optNode stx with
  | none => #[]
  | some decls => decls[1].getSepArgs.map parsePropDecl

def parsePropVals (stx : Syntax) : Array PropVal :=
  match optNode stx with
  | none => #[]
  | some vals => vals[1].getSepArgs.map fun p => { ref := p[0], name := p[0].getId.toString, val := p[2] }

def parseTypeDecl (stx : Syntax) : TypeDecl :=
  let body := stx[2]
  if body.getKind == ``emEnumCases then
    { ref := stx[0], name := stx[0].getId.toString, isEnum := true
      cases := body[0].getSepArgs.map (·.getId.toString) }
  else
    { ref := stx[0], name := stx[0].getId.toString, isEnum := false
      fields := body[1].getSepArgs.map parsePropDecl }

/-- `during: p` or `during: [p, q]`, as its position names. -/
def parsePositions (stx : Syntax) : Array Syntax :=
  match optNode stx with
  | none => #[]
  | some during =>
    let positions := unwrap ``emPositions during[2]
    if positions.isIdent then #[positions] else positions[1].getSepArgs

/-- `otherwise: R` (no key) or `otherwise: { p: R, q: S }`. -/
def parseRefusals (stx : Syntax) : Array (Option Syntax × Syntax) :=
  match optNode stx with
  | none => #[]
  | some otherwise =>
    let refusals := unwrap ``emRefusals otherwise[2]
    if refusals.isIdent then #[(none, refusals)] else refusals[1].getSepArgs.map fun entry => (some entry[0], entry[2])

def viewLane (stx : Syntax) : String :=
  if stx.getNumArgs == 0 then "" else stx[0].getId.toString

def parseStep (stx : Syntax) : CommandElabM ElemDecl := do
  let s := unwrap ``emStep stx
  let k := s.getKind
  if k == ``emStepActor then
    return { kind := .actor, lane := str! s[2], name := str! s[4], ref := s[2], props := #[] }
  else if k == ``emStepAuto then
    return { kind := .automation, lane := str! s[2], name := str! s[4], ref := s[2], props := #[] }
  else if k == ``emStepCommand then
    return { kind := .command, lane := "", name := s[2].getId.toString, ref := s[2], props := parsePropDecls s[3]
             during := parsePositions s[4], otherwise := parseRefusals s[5] }
  else if k == ``emStepEvent then
    return { kind := .event, lane := s[2].getId.toString, name := s[4].getId.toString, ref := s[4]
             props := parsePropDecls s[5], enters := parsePositions s[6] }
  else if k == ``emStepException then
    return { kind := .exception, lane := "", name := s[2].getId.toString, ref := s[2], props := #[] }
  else if k == ``emStepView then
    return { kind := .view, lane := viewLane s[2], name := str! s[3], ref := s[3], props := parsePropDecls s[4] }
  else if k == ``emStepState then
    return { kind := .state, lane := "", name := s[2].getId.toString, ref := s[2], props := parsePropDecls s[3]
             absent := (optNode s[4]).map (·[2]) }
  else throwErrorAt stx "em_model: unexpected step syntax {k}"

def parseTestElem (stx : Syntax) : CommandElabM TestElem := do
  let s := unwrap ``emTestElem stx
  let k := s.getKind
  if k == ``emTestCommand then
    return { kind := .command, lane := "", name := s[2].getId.toString, ref := s[2], props := parsePropVals s[3] }
  else if k == ``emTestEvent then
    return { kind := .event, lane := s[2].getId.toString, name := s[4].getId.toString, ref := s[4]
             props := parsePropVals s[5] }
  else if k == ``emTestException then
    return { kind := .exception, lane := "", name := s[2].getId.toString, ref := s[2], props := #[] }
  else if k == ``emTestView then
    return { kind := .view, lane := viewLane s[2], name := str! s[3], ref := s[3], props := parsePropVals s[4] }
  else if k == ``emTestState then
    return { kind := .state, lane := "", name := s[2].getId.toString, ref := s[2], props := parsePropVals s[3] }
  else throwErrorAt stx "em_model: unexpected test element syntax {k}"

def parseTest (stx : Syntax) : CommandElabM TestDecl := do
  let given ← stx[3].getArgs.mapM parseTestElem
  let when? ← if stx[4].getNumArgs == 0 then pure none else some <$> parseTestElem stx[4][1]
  let then_ ← stx[6].getArgs.mapM parseTestElem
  return { ref := stx[1], name := str! stx[1], given, when?, then_ }

def parseSlice (stx : Syntax) : CommandElabM SliceDecl := do
  let steps ← stx[2].getArgs.mapM parseStep
  let tests ← stx[3].getArgs.mapM parseTest
  return { name := str! stx[1], steps, tests }

/-! ## Names and texts -/

def kindWord : Kind → String
  | .actor => "actor"
  | .automation => "automation"
  | .command => "command"
  | .event => "event"
  | .exception => "exception"
  | .view => "view"
  | .state => "state"

/-- The rule of `TestsEmitter.MethodName`: runs of other characters collapse to one `_`. -/
def methodName (name : String) : String := Id.run do
  let mut out := ""
  let mut pending := false
  for ch in name.toList do
    if ch.isAlphanum then
      if pending && !out.isEmpty then out := out.push '_'
      pending := false
      out := out.push ch
    else pending := true
  return if (out.toList.head?.map Char.isDigit).getD false then "_" ++ out else out

/-- The rule of `TestsEmitter.ProjectionMethod`: "Round scores" is `RoundScores`. -/
def pascalWords (name : String) : String :=
  String.join ((name.splitOn " ").map String.capitalize)

/-- The Lean type each scalar of em is read as (`DEFINITION.md`, decision 2). A range changes nothing here: it is a
law or a domain, not a type. `Guid`, `DateTimeOffset` and `DateOnly` are the structures of `Prelude.lean`. -/
def scalarTypes : List (String × String) :=
  [("string", "String"), ("int", "Int"), ("byte", "Nat"), ("decimal", "Int"), ("bool", "Bool"), ("Guid", "Guid"),
   ("DateTimeOffset", "DateTimeOffset"), ("DateOnly", "DateOnly")]

/-- The declared lifecycle, resolved as `Lifecycle.cs` resolves it: the phase enum and its values, a row per command
of the command-by-position matrix (`absent` first, then the phases; `none` where the command is taken), the phases
each event may enter (none: it cannot move the phase; several: its body picks), and the rejections declared by
being named. -/
structure Lifecycle where
  phaseEnum : String
  phases : Array String
  rows : Array (String × Array (Option String))
  enters : Array (String × Array String)
  named : Array String
  deriving Inhabited

/-- The events whose body picks the phase: `enters:` lists more than one. -/
def Lifecycle.picks (lc : Lifecycle) : Array (String × Array String) :=
  lc.enters.filter (·.2.size > 1)

def Lifecycle.entered (lc : Lifecycle) (event : String) : Array String :=
  ((lc.enters.find? (·.1 == event)).map (·.2)).getD #[]

/-- A command with its own slice: the rejections the slice lists and the events that follow the command in it. -/
structure OwnSlice where
  command : ElemDecl
  rejections : Array ElemDecl
  events : Array ElemDecl
  deriving Inhabited

/-- What the elaborator knows of a document while generating. `fixtures` fills while the tests are read: every
name a scenario uses where a value is expected, with its Lean type. -/
structure Gen where
  scalars : List (String × String)
  enums : Array (String × Array String)
  records : Array (String × Array PropDecl)
  decls : Array ElemDecl
  lifecycle : Lifecycle
  own : Array OwnSlice
  fixtures : IO.Ref (Array (String × String))
  /-- The state element has no `phase` prop: the positions of the model are `absent` and `present`. -/
  phaseless : Bool := false
  /-- Whether a word is one Lean's parser keeps for itself (`at`, `open`, ...). -/
  token : String → Bool := fun _ => false

/-- A name of the document as Lean source: in guillemets when it is a word Lean keeps. -/
def Gen.word (g : Gen) (name : String) : String :=
  if g.token name then "«" ++ name ++ "»" else name

def Gen.leanBase (g : Gen) (base : String) : String :=
  (g.scalars.lookup base).getD base

def Gen.isPhase (g : Gen) (inState : Bool) (p : PropDecl) : Bool :=
  inState && p.name == "phase" && p.base == g.lifecycle.phaseEnum && p.shape == .plain

/-- The Lean type of a prop, as source text. The `phase` of a state is optional: the empty state has none. A map
is an association list in insertion order. -/
def Gen.leanTy (g : Gen) (inState : Bool) (p : PropDecl) : String :=
  let base := g.leanBase p.base
  match p.shape with
  | .list => "(List " ++ base ++ ")"
  | .optional => "(Option " ++ base ++ ")"
  | .map key => "(List (" ++ g.leanBase key ++ " × " ++ base ++ "))"
  | .plain => if g.isPhase inState p then "(Option " ++ base ++ ")" else base

/-- The zero of a prop's type: what a state prop without a default starts as. -/
def Gen.zero (g : Gen) (inState : Bool) (p : PropDecl) : String :=
  match p.shape with
  | .list | .map _ => "[]"
  | .optional => "none"
  | .plain =>
    if g.isPhase inState p then "none"
    else if p.base == "string" then "\"\""
    else if p.base == "bool" then "false"
    else if p.base == "int" || p.base == "byte" || p.base == "decimal" then "0"
    else "default"

def sameElement (kind : Kind) (lane name : String) (d : ElemDecl) : Bool :=
  d.kind == kind && d.name == name && (kind != .view || d.lane == lane)

/-! ## The lifecycle

`during:`, `otherwise:`, `enters:` and `absent:` are read as `src/Emlang.Generators/CodeGen/Lifecycle.cs` reads them
(DESIGN.md, step 1 and its amendments). Closed world: a command is taken in exactly the positions its `during:`
lists. Keys that do not add up stop the build at the key that is wrong. An event whose `enters:` lists several
phases gets an obligation of its own (`pick<E>`), typed by exactly those phases: the body picks, and cannot pick
another. -/

/-- The position of a model whose stream holds no event. -/
def absentPosition : String := "absent"

/-- A model without a `phase` prop has two positions: `absent`, and this one. The elaborator gives such a model
the enum `Position` with this one case, and a `phase` prop of it, so that the rest is one mechanism. -/
def presentPosition : String := "present"
def presentEnum : String := "Position"

/-- Two occurrences of one element: the one with most props defines it (the Roslyn rule); a lifecycle key is kept
from whichever occurrence carries it. -/
def mergeOccurrences (a b : ElemDecl) : ElemDecl :=
  let (main, other) := if b.props.size > a.props.size then (b, a) else (a, b)
  { main with
    during := if main.during.isEmpty then other.during else main.during
    otherwise := if main.otherwise.isEmpty then other.otherwise else main.otherwise
    enters := if main.enters.isEmpty then other.enters else main.enters
    absent := main.absent <|> other.absent }

def resolveLifecycle (enums : Array (String × Array String)) (decls : Array ElemDecl) (phaseless : Bool) :
    CommandElabM Lifecycle := do
  let state := (decls.find? (·.kind == .state)).get!
  let some phase := state.props.find? (fun p => p.name == "phase" && p.shape == .plain && enums.any (·.1 == p.base))
    | throwErrorAt state.ref "em_model: s: {state.name} needs a phase prop typed by an enum of types:, as in \
        `phase: AuctionPhase`: the lifecycle is declared against it"
  let phases := ((enums.find? (·.1 == phase.base)).map (·.2)).getD #[]
  let positions := #[absentPosition] ++ phases
  let mut rows : Array (String × Array (Option String)) := #[]
  let mut named : Array String := #[]
  for c in decls.filter (·.kind == .command) do
    -- A command that says nothing is taken in `present`, on a model without phases; elsewhere it must say.
    if c.during.isEmpty && !phaseless then
      throwErrorAt c.ref "em_model: command '{c.name}' has no during: (required on every command: the positions it \
        is taken in, of {", ".intercalate positions.toList})"
    for p in c.during do
      unless positions.contains p.getId.toString do
        throwErrorAt p "em_model: during: of command '{c.name}' names '{p.getId}', which is not a position of \
          s: {state.name} ({", ".intercalate positions.toList})"
    let taken := if c.during.isEmpty then #[presentPosition] else c.during.map (·.getId.toString)
    let refused := phases.filter fun p => !taken.contains p
    let mut answers : Array (String × String) := #[]
    if c.otherwise.size == 1 && c.otherwise[0]!.1.isNone then
      answers := refused.map fun p => (p, c.otherwise[0]!.2.getId.toString)
    else
      for (key?, rejection) in c.otherwise do
        let key := key?.getD rejection
        let position := key.getId.toString
        unless phases.contains position do
          throwErrorAt key "em_model: otherwise: of command '{c.name}' has the key '{position}', which is not a \
            phase of s: {state.name} ({", ".intercalate phases.toList}); absent is answered by the model's absent:"
        if taken.contains position then
          throwErrorAt key "em_model: otherwise: of command '{c.name}' names a rejection for '{position}', a \
            position in which the command is taken"
        answers := answers.push (position, rejection.getId.toString)
    for p in refused do
      unless answers.any (·.1 == p) do
        throwErrorAt c.ref "em_model: command '{c.name}' is not taken in '{p}', and its otherwise: names no \
          rejection for it"
    if !taken.contains absentPosition && state.absent.isNone then
      throwErrorAt c.ref "em_model: command '{c.name}' is not taken in absent, and s: {state.name} names no \
        absent: rejection"
    for (_, rejection) in answers do
      unless named.contains rejection do named := named.push rejection
    rows := rows.push (c.name, positions.map fun p =>
      if taken.contains p then none
      else if p == absentPosition then state.absent.map (·.getId.toString)
      else (answers.find? (·.1 == p)).map (·.2))
  if let some absent := state.absent then
    unless named.contains absent.getId.toString do named := named.push absent.getId.toString
  let mut enters : Array (String × Array String) := #[]
  for e in decls.filter (·.kind == .event) do
    for p in e.enters do
      unless phases.contains p.getId.toString do
        throwErrorAt p "em_model: enters: of event '{e.name}' names '{p.getId}', which is not a phase \
          ({", ".intercalate phases.toList})"
    -- On a model without phases every event leaves the model present.
    enters := enters.push (e.name, if phaseless then #[presentPosition] else e.enters.map (·.getId.toString))
  return { phaseEnum := phase.base, phases, rows, enters, named }

/-- The matrix the document was emitted with (the language library's resolution) against the elaborator's own:
every command, every position, the same answer. -/
def checkMatrix (lc : Lifecycle) (matrix : Syntax) : CommandElabM Unit := do
  let positions := #[absentPosition] ++ lc.phases
  let rows := matrix[1].getArgs
  for row in rows do
    let command := row[0].getId.toString
    let expected := row[2].getSepArgs
    let some (_, resolved) := lc.rows.find? (·.1 == command)
      | throwErrorAt row[0] "em_model: the matrix has a row for '{command}', which is no command of the document"
    unless expected.size == positions.size do
      throwErrorAt row[0] "em_model: the matrix row of '{command}' has {expected.size} cells for \
        {positions.size} positions ({", ".intercalate positions.toList})"
    for cell in expected, answer in resolved, position in positions do
      let here := match answer with | none => "taken" | some r => r
      unless cell.getId.toString == here do
        throwErrorAt cell "em_model: the matrix says '{cell.getId}' for command '{command}' in '{position}', and \
          the lifecycle keys of this document resolve to '{here}'. The language's library and this elaborator \
          read the declaration differently"
  for (command, _) in lc.rows do
    unless rows.any (·[0].getId.toString == command) do
      throwErrorAt matrix "em_model: the matrix has no row for command '{command}'"

/-! ## Stratum 1 and the obligations, as Lean source -/

def Gen.of (kind : Kind) (g : Gen) : Array ElemDecl :=
  g.decls.filter (·.kind == kind)

def Gen.inductiveOf (g : Gen) (name : String) (cases : Array ElemDecl) : String :=
  let ctor (d : ElemDecl) : String :=
    "  | " ++ d.name ++
      String.join (d.props.map fun p => " (" ++ g.word p.name ++ " : " ++ g.leanTy false p ++ ")").toList
  "inductive " ++ name ++ " where\n" ++ "\n".intercalate (cases.map ctor).toList ++
    (if cases.isEmpty then "" else "\n  deriving DecidableEq, Repr")

def Gen.inductiveText (g : Gen) (name : String) (kind : Kind) : String :=
  g.inductiveOf name (g.of kind)

/-- A structure. A record of `types:` carries the defaults the document declares and is inhabited; the state and
the views carry none. -/
def Gen.structText (g : Gen) (name : String) (inState isRecord : Bool) (props : Array PropDecl) : String :=
  let field (p : PropDecl) : String :=
    "  " ++ g.word p.name ++ " : " ++ g.leanTy inState p ++
      (match isRecord, p.leanDefault? with | true, some d => " := " ++ d | _, _ => "")
  "structure " ++ name ++ " where\n" ++ "\n".intercalate (props.map field).toList ++
    "\n  deriving DecidableEq, Repr" ++ (if isRecord then ", Inhabited" else "")

def Gen.arrows (g : Gen) (props : Array PropDecl) : String :=
  String.join (props.map fun p => "(" ++ g.word p.name ++ " : " ++ g.leanTy false p ++ ") → ").toList

def Gen.argNames (g : Gen) (d : ElemDecl) : String :=
  String.join (d.props.map fun p => " " ++ g.word p.name).toList

/-- A slice's own rejections or events are cases of the model's: the map from the one into the other. -/
def Gen.embedding (g : Gen) (name map whole : String) (cases : Array ElemDecl) : String :=
  if cases.isEmpty then
    "def " ++ name ++ "." ++ map ++ " (em_x : " ++ name ++ ") : " ++ whole ++ " :=\n  nomatch em_x"
  else
    "def " ++ name ++ "." ++ map ++ " : " ++ name ++ " → " ++ whole ++ "\n" ++
      "\n".intercalate (cases.map fun d => "  | ." ++ d.name ++ g.argNames d ++ " => ." ++ d.name ++ g.argNames d).toList

/-- Every declaration of fixed shape, in the order it is elaborated: a title and its source. -/
def Gen.declarations (g : Gen) (testedViews : Array ElemDecl) (fixtures : Array (String × String)) :
    Array (String × String) := Id.run do
  let mut out : Array (String × String) := #[]
  out := out.push ("scalars", "export Em (Guid DateTimeOffset DateOnly)")
  for (name, cases) in g.enums do
    out := out.push ("enum " ++ name,
      "inductive " ++ name ++ " where\n  | " ++ " | ".intercalate (cases.map g.word).toList ++
        "\n  deriving DecidableEq, Repr, Inhabited")
  for (name, fields) in g.records do
    out := out.push ("record " ++ name, g.structText name false true fields)
  out := out.push ("commands", g.inductiveText "Command" .command)
  out := out.push ("events", g.inductiveText "Event" .event)
  out := out.push ("rejections", g.inductiveText "Rejection" .exception)
  for s in g.of .state do
    out := out.push ("state " ++ s.name, g.structText "State" true false s.props)
    out := out.push ("the empty state",
      "/-- The empty state: the zero of each prop's type, or the default the document declares. -/\n" ++
      "def initial : State where\n" ++
      "\n".intercalate (s.props.map fun p =>
        "  " ++ g.word p.name ++ " := " ++ p.leanDefault?.getD (g.zero true p)).toList)
  for v in g.of .view do
    -- A projection argument is an input of the projection, not a field of what it shows.
    let shown := v.props.filter (!·.isParam)
    if !shown.isEmpty then
      out := out.push ("view " ++ v.name, g.structText (pascalWords v.name ++ "View") false false shown)
  for o in g.own do
    let c := o.command.name
    out := out.push ("rejections of " ++ c, g.inductiveOf (c ++ "Rejection") o.rejections)
    out := out.push ("rejections of " ++ c ++ ", as rejections", g.embedding (c ++ "Rejection") "toRejection" "Rejection" o.rejections)
    out := out.push ("events of " ++ c, g.inductiveOf (c ++ "Event") o.events)
    out := out.push ("events of " ++ c ++ ", as events", g.embedding (c ++ "Event") "toEvent" "Event" o.events)
  -- An event that may enter several phases: its body picks one of exactly those.
  for (e, phases) in g.lifecycle.picks do
    out := out.push ("phases of " ++ e,
      "/-- The phases `" ++ e ++ "` may enter. Its body picks one, and cannot pick another. -/\n" ++
      "inductive " ++ e ++ "Pick where\n  | " ++ " | ".intercalate (phases.map g.word).toList ++
        "\n  deriving DecidableEq, Repr")
    out := out.push ("phases of " ++ e ++ ", as phases",
      "def " ++ e ++ "Pick.toPhase : " ++ e ++ "Pick → " ++ g.lifecycle.phaseEnum ++ "\n" ++
      "\n".intercalate (phases.map fun p =>
        "  | ." ++ g.word p ++ " => " ++ g.lifecycle.phaseEnum ++ "." ++ g.word p).toList)
  let fields :=
    (g.own.map fun o =>
      "  decide" ++ o.command.name ++ " : State → " ++ g.arrows o.command.props ++ "Context → Except " ++
        o.command.name ++ "Rejection (List " ++ o.command.name ++ "Event)").toList ++
    ((g.of .event).map fun e => "  evolve" ++ e.name ++ " : State → " ++ g.arrows e.props ++ "State").toList ++
    (testedViews.map fun v =>
      "  project" ++ pascalWords v.name ++ " : State → " ++ g.arrows (v.props.filter (·.isParam)) ++
        pascalWords v.name ++ "View").toList ++
    (g.lifecycle.picks.map fun (e, _) =>
      let props := (((g.of .event).find? (·.name == e)).map (·.props)).getD #[]
      "  pick" ++ e ++ " : State → " ++ g.arrows props ++ e ++ "Pick").toList
  out := out.push ("obligations",
    "/-- What a person owes the document: a body per command, per event and per tested view. `Context` is whatever \
      the decider is handed; the document cannot say. -/\n" ++
    "structure Bodies (Context : Type) where\n" ++ "\n".intercalate fields)
  out := out.push ("fixtures",
    "/-- What the scenarios name: one value per name, with the type the prop gives it. -/\n" ++
    "structure FixtureSet (Context : Type) where\n  context : Context\n" ++
    "\n".intercalate (fixtures.map fun (name, ty) => "  " ++ g.word name ++ " : " ++ ty).toList)
  let lc := g.lifecycle
  let position (p : String) : String :=
    if p == absentPosition then "none" else "some " ++ lc.phaseEnum ++ "." ++ g.word p
  out := out.push ("lifecycle matrix",
    "/-- The command-by-position matrix: what the lifecycle answers before any body runs (`none`: the command is \
      taken there). -/\n" ++
    "def Lifecycle.refusal (em_c : Command) (em_p : Option " ++ lc.phaseEnum ++ ") : Option Rejection :=\n" ++
    "  match em_c, em_p with\n" ++
    "\n".intercalate (lc.rows.map fun (c, answers) =>
      "\n".intercalate ((((#[absentPosition] ++ lc.phases).zip answers).map fun (p, answer) =>
        "  | ." ++ c ++ " .., " ++ position p ++ " => " ++
          (match answer with | none => "none" | some r => "some Rejection." ++ r)).toList)).toList)
  out := out.push ("bodies",
    "def bodyWith {Context : Type} (em_b : Bodies Context) (em_s : State) (em_c : Command) (em_ctx : Context) :\n" ++
    "    Except Rejection (List Event) :=\n  match em_c with\n" ++
    "\n".intercalate ((g.of .command).map fun c =>
      "  | ." ++ c.name ++ g.argNames c ++ " =>\n    Em.lift " ++ c.name ++ "Rejection.toRejection " ++ c.name ++
        "Event.toEvent (em_b.decide" ++ c.name ++ " em_s" ++ g.argNames c ++ " em_ctx)").toList)
  out := out.push ("decide",
    "/-- Absent first, then the phase, then the hand-written body. -/\n" ++
    "def decideWith {Context : Type} (em_b : Bodies Context) (em_s : State) (em_c : Command) (em_ctx : Context) :\n" ++
    "    Except Rejection (List Event) :=\n  match Lifecycle.refusal em_c em_s.phase with\n" ++
    "  | some em_r => .error em_r\n  | none => bodyWith em_b em_s em_c em_ctx")
  out := out.push ("evolve",
    "/-- The hand-written fold, then the phase: the one the event enters, or the one before it. -/\n" ++
    "def evolveWith {Context : Type} (em_b : Bodies Context) (em_s : State) (em_e : Event) : State :=\n" ++
    "  match em_e with\n" ++
    "\n".intercalate ((g.of .event).map fun e =>
      "  | ." ++ e.name ++ g.argNames e ++ " =>\n    { em_b.evolve" ++ e.name ++ " em_s" ++ g.argNames e ++ " with phase := " ++
        (match lc.entered e.name with
         | #[] => "em_s.phase"
         | #[p] => position p
         | _ => "some (em_b.pick" ++ e.name ++ " em_s" ++ g.argNames e ++ ").toPhase") ++ " }").toList)
  out := out.push ("fold",
    "def foldWith {Context : Type} (em_b : Bodies Context) (em_es : List Event) : State :=\n" ++
    "  em_es.foldl (evolveWith em_b) initial")
  -- The declaration as data, for the theorems of `em_laws`.
  if lc.picks.isEmpty then
    out := out.push ("enters",
      "/-- The phase an event enters, by declaration (`none`: it cannot move the phase). -/\n" ++
      "def Lifecycle.enters : Event → Option " ++ lc.phaseEnum ++ "\n" ++
      "\n".intercalate (lc.enters.map fun (e, phases) =>
        "  | ." ++ e ++ " .. => " ++ (match phases[0]? with | some p => position p | none => "none")).toList)
    out := out.push ("after",
      "/-- The phase after an event, given the phase before it. -/\n" ++
      "def Lifecycle.after (em_p : Option " ++ lc.phaseEnum ++ ") (em_e : Event) : Option " ++ lc.phaseEnum ++
        " :=\n" ++
      "  match Lifecycle.enters em_e with\n  | some em_q => some em_q\n  | none => em_p")
  else
    -- An event picks its phase: the phase after an event is then no function of the declaration, and the
    -- declaration is a relation (`After` for one event, `Trail` for a list).
    let phase (p : String) : String := lc.phaseEnum ++ "." ++ g.word p
    out := out.push ("enters",
      "/-- The phases an event may enter, by declaration (none: it cannot move the phase; several: its body \
        picks). -/\n" ++
      "def Lifecycle.enters : Event → List " ++ lc.phaseEnum ++ "\n" ++
      "\n".intercalate (lc.enters.map fun (e, phases) =>
        "  | ." ++ e ++ " .. => [" ++ ", ".intercalate (phases.map phase).toList ++ "]").toList)
    out := out.push ("after",
      "/-- What the phase after an event may be, given the phase before it: one the event may enter, or, for an \
        event that enters none, the phase before. -/\n" ++
      "def Lifecycle.After (em_p : Option " ++ lc.phaseEnum ++ ") (em_e : Event) (em_q : Option " ++ lc.phaseEnum ++
        ") : Prop :=\n" ++
      "  (Lifecycle.enters em_e = [] ∧ em_q = em_p) ∨ ∃ em_x ∈ Lifecycle.enters em_e, em_q = some em_x")
    out := out.push ("trail",
      "/-- What the phase after a list of events may be, given the phase before them. -/\n" ++
      "def Lifecycle.Trail : Option " ++ lc.phaseEnum ++ " → List Event → Option " ++ lc.phaseEnum ++ " → Prop\n" ++
      "  | em_p, [], em_q => em_q = em_p\n" ++
      "  | em_p, em_e :: em_es, em_q => ∃ em_r, Lifecycle.After em_p em_e em_r ∧ Lifecycle.Trail em_r em_es em_q")
    for (e, phases) in lc.picks do
      out := out.push ("picks of " ++ e,
        "theorem " ++ e ++ "Pick.toPhase_mem (em_x : " ++ e ++ "Pick) :\n    em_x.toPhase ∈ [" ++
          ", ".intercalate (phases.map phase).toList ++ "] := by\n  cases em_x <;> simp [" ++ e ++ "Pick.toPhase]")
  out := out.push ("emits",
    "/-- The slices: the events that follow a command in its slice. -/\n" ++
    "def Lifecycle.emits : Command → Event → Bool\n" ++
    "\n".intercalate (g.own.map fun o => "\n".intercalate (o.events.map fun e =>
      "  | ." ++ o.command.name ++ " .., ." ++ e.name ++ " .. => true").toList).toList ++ "\n  | _, _ => false")
  out := out.push ("names",
    "/-- The rejections the lifecycle names (in `absent:` or `otherwise:`). -/\n" ++
    "def Lifecycle.names : Rejection → Bool\n" ++
    "\n".intercalate (lc.named.map fun r => "  | ." ++ r ++ " => true").toList ++ "\n  | _ => false")
  out := out.push ("rank",
    "/-- A position as a number: absent, then the phases in the order the document lists them. -/\n" ++
    "def Lifecycle.rank : Option " ++ lc.phaseEnum ++ " → Nat\n  | none => 0\n" ++
    "\n".intercalate (lc.phases.mapIdx fun i p => "  | " ++ position p ++ " => " ++ toString (i + 1)).toList)
  return out

def errorCount : CommandElabM Nat :=
  return ((← get).messages.toList.filter (·.severity == .error)).length

/-- Parse a generated declaration and elaborate it. Its messages are reported where the document is. -/
def elabText (ref : Syntax) (what text : String) : CommandElabM Unit := do
  match Parser.runParserCategory (← getEnv) `command text "<em_model>" with
  | .error err => throwErrorAt ref "em_model: the generated {what} does not parse: {err}\n{text}"
  | .ok stx =>
    let before ← errorCount
    withRef ref <| elabCommand (stx.rewriteBottomUp fun s => s.setInfo .none)
    if (← errorCount) > before then
      throwErrorAt ref "em_model: the generated {what} does not elaborate (see the messages above):\n{text}"

/-! ## Defaults -/

/-- The default em writes after `=`, as Lean source: a number, a string, `true`, `false`, an enum case, `none`,
`[]` or `{}`. -/
def Gen.defaultText (g : Gen) (p : PropDecl) (v : Syntax) : CommandElabM String := withRef v do
  let k := v.getKind
  let wrap (text : String) : String := if p.shape == .optional then "(some " ++ text ++ ")" else text
  if k == ``emValEmptyMap || (k == ``emValList && v[1].getSepArgs.isEmpty) then
    return "[]"
  else if k == ``emValNum then return wrap (toString (v[0].isNatLit?.getD 0))
  else if k == ``emValNeg then return wrap ("(-" ++ toString (v[1].isNatLit?.getD 0) ++ ")")
  else if k == ``emValStr then return wrap (str! v[0]).quote
  else if k == ``emValName then
    let word := v[0].getId.toString
    if word == "none" then return "none"
    if word == "true" || word == "false" then return wrap word
    match g.enums.find? (·.1 == p.base) with
    | some (_, cases) =>
      unless cases.contains word do
        throwErrorAt v "em_model: '{word}' is not a case of {p.base} ({"|".intercalate cases.toList})"
      return wrap (g.leanBase p.base ++ "." ++ g.word word)
    | none => throwErrorAt v "em_model: '{word}' is no default of {p.annotation}"
  else throwErrorAt v "em_model: a default is a number, a string, true, false, an enum case, none, [] or \{}"

def Gen.withDefaults (g : Gen) (props : Array PropDecl) : CommandElabM (Array PropDecl) :=
  props.mapM fun p => do
    match p.default? with
    | some v => return { p with leanDefault? := some (← g.defaultText p v) }
    | none => return p

/-! ## Tests, from the document's own syntax -/

def Gen.find (g : Gen) (testName place : String) (e : TestElem) : CommandElabM ElemDecl := do
  match g.decls.find? (sameElement e.kind e.lane e.name) with
  | some d =>
    for pv in e.props do
      unless d.props.any (·.name == pv.name) do
        throwErrorAt pv.ref "em_model: prop '{pv.name}' is not declared on {kindWord e.kind} '{e.name}' \
          ({place}: of test '{testName}'). Declared props: {", ".intercalate (d.props.map (·.name)).toList}"
    return d
  | none =>
    throwErrorAt e.ref "em_model: unknown {kindWord e.kind} '{e.name}' in {place}: of test '{testName}'. \
      The document declares these {kindWord e.kind}s: {", ".intercalate ((g.of e.kind).map (·.name)).toList}"

def isMinted (v : Syntax) : Bool :=
  v.getKind == ``emValName && v[0].getId == `minted

/-- A name where a value is expected: a fixture. It becomes a field of `FixtureSet`, of the type the prop gives it. -/
def Gen.fixture (g : Gen) (v : Syntax) (leanTy : String) : CommandElabM Term := do
  let name := v[0].getId.toString
  match (← g.fixtures.get).find? (·.1 == name) with
  | some (_, known) =>
    unless known == leanTy do
      throwErrorAt v "em_model: the fixture '{name}' stands for a {leanTy} here and for a {known} elsewhere"
  | none => g.fixtures.modify (·.push (name, leanTy))
  return mkIdentFrom v (`em_f ++ Name.mkSimple name)

/-- One value of a scalar, an enum or a record: a literal, an enum case, or a fixture. -/
def Gen.scalarTerm (g : Gen) (base : String) (v : Syntax) : CommandElabM Term := withRef v do
  let leanName := g.leanBase base
  let ty : Term := mkIdent leanName.toName
  let k := v.getKind
  if k == ``emValStr then
    unless base == "string" do
      throwErrorAt v "em_model: a string is written here, where a {base} is expected"
    `(($(⟨v[0]⟩) : $ty))
  else if k == ``emValNum then
    `(($(⟨v[0]⟩) : $ty))
  else if k == ``emValNeg then
    `((-$(⟨v[1]⟩) : $ty))
  else if k == ``emValDate then
    `($(mkIdent ``Em.DateOnly.ofYmd) $(⟨v[2]⟩) $(⟨v[4]⟩) $(⟨v[6]⟩))
  else if k == ``emValInstant then
    `($(mkIdent ``Em.DateTimeOffset.ofUtc) $(⟨v[2]⟩) $(⟨v[4]⟩) $(⟨v[6]⟩) $(⟨v[8]⟩) $(⟨v[10]⟩) $(⟨v[12]⟩))
  else if k == ``emValName then
    let id := v[0].getId
    if id == `minted then
      throwErrorAt v "em_model: 'minted' is only valid as a pin in then:"
    match g.enums.find? (·.1 == base) with
    | some (_, cases) =>
      unless cases.contains id.toString do
        throwErrorAt v "em_model: '{id}' is not a case of {base} ({"|".intercalate cases.toList})"
      return mkIdentFrom v (leanName.toName ++ id)
    | none =>
      if base == "bool" && (id == `true || id == `false) then return mkIdentFrom v id
      g.fixture v leanName
  else
    throwErrorAt v "em_model: a list is written here, where one {base} is expected"

def Gen.propTerm (g : Gen) (inState : Bool) (d : PropDecl) (v : Syntax) : CommandElabM Term := withRef v do
  let isName := v.getKind == ``emValName
  match d.shape with
  | .list =>
    if isName then g.fixture v (g.leanTy inState d)
    else
      unless v.getKind == ``emValList do
        throwErrorAt v "em_model: prop '{d.name}' is a list ({d.annotation}); write it as [a, b]"
      let items ← v[1].getSepArgs.mapM (g.scalarTerm d.base)
      let ty : Term := mkIdent (g.leanBase d.base).toName
      `(([$items,*] : List $ty))
  | .map _ =>
    if isName then g.fixture v (g.leanTy inState d)
    else if v.getKind == ``emValEmptyMap then `([])
    else throwErrorAt v "em_model: prop '{d.name}' is a map ({d.annotation}); a scenario names a fixture for it"
  | .optional =>
    if isName && v[0].getId == `none then `(none)
    else
      let t ← g.scalarTerm d.base v
      `(some $t)
  | .plain =>
    let t ← g.scalarTerm d.base v
    if g.isPhase inState d then `(some $t) else pure t

/-- A pinned prop of a `then`: equal to the value, or `minted` (not the default value). -/
def Gen.pinTerm (g : Gen) (inState : Bool) (d : PropDecl) (target : Term) (v : Syntax) : CommandElabM Term := do
  if isMinted v then `($target != default)
  else
    let t ← g.propTerm inState d v
    `($target == $t)

/-- A command or an event of a test: the props it gives, `default` for the ones it leaves out. -/
def Gen.construct (g : Gen) (d : ElemDecl) (ctor : Name) (e : TestElem) : CommandElabM Term := do
  let args ← d.props.mapM fun p =>
    match e.props.find? (·.name == p.name) with
    | some pv => g.propTerm false p pv.val
    | none => `(default)
  return Syntax.mkApp (mkIdentFrom e.ref ctor) args

def mkAnd (terms : Array Term) : CommandElabM Term := do
  if terms.isEmpty then
    `(true)
  else
    let mut acc := terms[0]!
    for t in terms[1:] do
      acc ← `($acc && $t)
    return acc

/-- What a test evaluates, and what it requires of it. -/
structure TestBody where
  shape : String
  actual : Term
  check : Term

def Gen.testBody (g : Gen) (t : TestDecl) : CommandElabM TestBody := do
  let b : Term := mkIdent `em_b
  match t.when? with
  | some w =>
    let states := t.given.filter (·.kind == .state)
    unless states.size == 1 && t.given.all (fun e => e.kind == .state || e.kind == .view) do
      throwErrorAt t.ref "em_model: decision test '{t.name}' must give exactly one s: state, with views at most \
        (em-given-not-one-state)"
    unless w.kind == .command do
      throwErrorAt w.ref "em_model: when: of test '{t.name}' must be a command"
    let st := states[0]!
    let sd ← g.find t.name "given" st
    let initial : Term := mkIdent `initial
    let given ←
      if st.props.isEmpty then pure initial
      else
        let mut fields := st.props.map fun pv => mkIdentFrom pv.ref (Name.mkSimple pv.name)
        let mut vals ← st.props.mapM fun pv => g.propTerm true (sd.props.find? (·.name == pv.name)).get! pv.val
        -- A state given with props is a model that exists: on a model without phases its position is `present`.
        if g.phaseless then
          fields := fields.push (mkIdent `phase)
          vals := vals.push (← `(some $(mkIdent (presentEnum.toName ++ presentPosition.toName))))
        `(({ $initial with $[$fields:ident := $vals:term],* } : $(mkIdent `State)))
    let cd ← g.find t.name "when" w
    let command ← g.construct cd (`Command ++ Name.mkSimple w.name) w
    let actual ← `($(mkIdent `decideWith) $b $given $command $(mkIdent `em_f.context))
    if t.then_.size == 1 && t.then_[0]!.kind == .exception then
      let x := t.then_[0]!
      discard <| g.find t.name "then" x
      let rejection := mkIdentFrom x.ref (`Rejection ++ Name.mkSimple x.name)
      let check ← `(match $actual:term with
        | Except.error $rejection => true
        | _ => false)
      return { shape := "decision", actual, check }
    else
      unless t.then_.all (·.kind == .event) do
        throwErrorAt t.ref "em_model: then: of decision test '{t.name}' must be one exception, or events only"
      let mut patterns : Array Term := #[]
      let mut pins : Array Term := #[]
      let mut i := 0
      for e in t.then_ do
        let ed ← g.find t.name "then" e
        let mut args : Array Term := #[]
        let mut j := 0
        for p in ed.props do
          match e.props.find? (·.name == p.name) with
          | some pv =>
            let x : Term := mkIdent (Name.mkSimple s!"em_p{i}_{j}")
            args := args.push x
            pins := pins.push (← g.pinTerm false p x pv.val)
          | none => args := args.push (← `(_))
          j := j + 1
        patterns := patterns.push (Syntax.mkApp (mkIdentFrom e.ref (`Event ++ Name.mkSimple e.name)) args)
        i := i + 1
      let cond ← mkAnd pins
      let check ← `(match $actual:term with
        | Except.ok [$patterns,*] => $cond
        | _ => false)
      return { shape := "decision", actual, check }
  | none =>
    unless !t.given.isEmpty && t.given.all (·.kind == .event) && t.then_.size == 1 do
      throwErrorAt t.ref "em_model: test '{t.name}' has no when:, so it must give events only and expect exactly \
        one state or one view (em-fold-shape)"
    let events ← t.given.mapM fun e => do
      let ed ← g.find t.name "given" e
      g.construct ed (`Event ++ Name.mkSimple e.name) e
    let folded ← `($(mkIdent `foldWith) $b [$events,*])
    let target := t.then_[0]!
    let td ← g.find t.name "then" target
    if target.kind == .state then
      let s : Term := mkIdent `em_s
      let pins ← target.props.mapM fun pv => do
        let field ← `($(mkIdent (`State ++ Name.mkSimple pv.name)) $s)
        g.pinTerm true (td.props.find? (·.name == pv.name)).get! field pv.val
      let check ← if pins.isEmpty then `(true) else `(let $(mkIdent `em_s) := $folded; $(← mkAnd pins))
      return { shape := "fold", actual := folded, check }
    else if target.kind == .view then
      let view := pascalWords target.name
      let v : Term := mkIdent `em_v
      -- A projection argument is handed to the projection; every other prop of the test is pinned on its result.
      let isParam (name : String) : Bool := td.props.any fun p => p.name == name && p.isParam
      let arguments ← (td.props.filter (·.isParam)).mapM fun p =>
        match target.props.find? (·.name == p.name) with
        | some pv => g.propTerm false p pv.val
        | none => `(default)
      let projected :=
        Syntax.mkApp (← `($(mkIdent (`Bodies ++ Name.mkSimple ("project" ++ view))) $b $folded)) arguments
      let pins ← (target.props.filter fun pv => !isParam pv.name).mapM fun pv => do
        let field ← `($(mkIdent (Name.mkSimple (view ++ "View") ++ Name.mkSimple pv.name)) $v)
        g.pinTerm false (td.props.find? (·.name == pv.name)).get! field pv.val
      let check ← if pins.isEmpty then `(true) else `(let $(mkIdent `em_v) := $projected; $(← mkAnd pins))
      return { shape := "projection", actual := projected, check }
    else
      throwErrorAt target.ref "em_model: then: of test '{t.name}' must be a state or a view (it has no when:)"

/-! ## What `em_check`, `em_fixtures` and `em_laws` need to know of a model -/

structure TestInfo where
  slice : String
  name : String
  shape : String
  defName : Name
  module : Name
  line : Nat
  deriving Inhabited

structure ModelInfo where
  ns : Name
  tests : Array TestInfo
  phaseEnum : String
  /-- The fixtures the scenarios name, with their Lean types (`context` is always the first field beside them). -/
  fixtures : Array (String × String)
  /-- The events that pick their phase (`enters:` lists several). -/
  picks : Array String := #[]
  /-- Where the declared lifecycle goes back, in words; and the first such place as a theorem (Lean source). -/
  backward : Array String := #[]
  goesBack : String := ""
  deriving Inhabited

initialize modelExt : SimplePersistentEnvExtension ModelInfo (Array ModelInfo) ←
  registerSimplePersistentEnvExtension
    { addEntryFn := Array.push, addImportedFn := fun imported => imported.foldl (· ++ ·) #[] }

/-! ## `em_model` -/

def addConstant (name : Name) (type value : Expr) : CommandElabM Unit :=
  liftCoreM <| addAndCompile <| .defnDecl
    { name, levelParams := [], type, value, hints := .abbrev, safety := .safe }

@[command_elab emModelCmd] def elabEmModel : CommandElab := fun stx => do
  let nsId := stx[1]
  let ns := nsId.getId
  let overrides : List (String × String) :=
    match optNode stx[2] with
    | none => []
    | some t => (t[1].getSepArgs.map fun m => (m[0].getId.toString, m[2].getId.toString)).toList
  let scalars := scalarTypes.map fun (em, lean) => (em, (overrides.lookup em).getD lean)
  let types : Array TypeDecl :=
    match optNode stx[4] with
    | none => #[]
    | some block => block[1].getArgs.map parseTypeDecl
  let mut enums := (types.filter (·.isEnum)).map fun t => (t.name, t.cases)
  let slices ← stx[5].getArgs.mapM parseSlice
  -- The surface: of the occurrences of an element, the one with most props defines it (the Roslyn rule).
  let mut decls : Array ElemDecl := #[]
  for s in slices do
    for e in s.steps do
      if e.kind == .actor || e.kind == .automation then continue
      match decls.findIdx? (sameElement e.kind e.lane e.name) with
      | some i => decls := decls.set! i (mergeOccurrences decls[i]! e)
      | none => decls := decls.push e
  unless (decls.filter (·.kind == .state)).size == 1 do
    throwErrorAt nsId "em_model: exactly one decision model (one s: name) is supported, found \
      {", ".intercalate ((decls.filter (·.kind == .state)).map (·.name)).toList}"
  -- A type is a scalar of the grammar or a name of `types:`; `Context` is the parameter of the obligations.
  let known (base : String) : Bool := (scalars.lookup base).isSome || types.any (·.name == base)
  for t in types do
    if t.name == "Context" then
      throwErrorAt t.ref "em_model: `Context` cannot be a type of the document: it is what the decider is handed"
  let check (owner : String) (props : Array PropDecl) : CommandElabM Unit :=
    for p in props do
      let key := match p.shape with | .map key => key | _ => p.base
      unless known p.base && known key do
        throwErrorAt p.ref "em_model: unknown type in '{p.annotation}' for prop '{p.name}' of {owner}. A type is a \
          scalar ({", ".intercalate (scalars.map (·.1))}) or a name the types section declares"
  for t in types do check s!"type '{t.name}'" t.fields
  for d in decls do check s!"{kindWord d.kind} '{d.name}'" d.props
  -- A model without a `phase` prop has the positions `absent` and `present`: it is given the enum `Position` and
  -- a `phase` of it, and is from here on a model with one phase.
  let state := (decls.find? (·.kind == .state)).get!
  let phaseless := !state.props.any fun p => p.name == "phase" && p.shape == .plain && enums.any (·.1 == p.base)
  if phaseless then
    if types.any (·.name == presentEnum) || state.props.any (·.name == "phase") then
      throwErrorAt state.ref "em_model: s: {state.name} has no phase typed by an enum, so its positions are absent \
        and present; the names `{presentEnum}` and `phase` are then the elaborator's, and the document uses one"
    enums := enums.push (presentEnum, #[presentPosition])
    let position : PropDecl :=
      { ref := state.ref, name := "phase", base := presentEnum, shape := .plain, annotation := presentEnum }
    decls := decls.map fun d => if d.kind == .state then { d with props := d.props.push position } else d
  let lifecycle ← resolveLifecycle enums decls phaseless
  if let some matrix := optNode stx[6] then checkMatrix lifecycle matrix
  -- A slice is the vocabulary of its command's body: the rejections it lists, the events after the command.
  let mut own : Array OwnSlice := #[]
  for s in slices do
    let some at_ := s.steps.findIdx? (·.kind == .command) | continue
    let c := s.steps[at_]!
    let declared (e : ElemDecl) : ElemDecl := (decls.find? (sameElement e.kind e.lane e.name)).getD e
    -- An `x:` step that names a lifecycle rejection adds nothing (the language's rule 7): the generated guard
    -- answers it, so it is no rejection the body of this slice can return.
    let rejections := s.steps.filter fun x => x.kind == .exception && !lifecycle.named.contains x.name
    let events := ((s.steps.extract (at_ + 1) s.steps.size).filter (·.kind == .event)).map declared
    if events.isEmpty then
      throwErrorAt c.ref "em_model: no event follows command '{c.name}' in its slice"
    own := own.push { command := declared c, rejections, events }
  -- Where the declaration goes back: a command taken in a position, and an event of its slice that may enter an
  -- earlier one. `em_laws` reports each by name.
  let positions := #[absentPosition] ++ lifecycle.phases
  let rank (p : String) : Nat := (positions.findIdx? (· == p)).getD 0
  let mut backward : Array (ElemDecl × String × ElemDecl × String) := #[]
  for o in own do
    let some (_, row) := lifecycle.rows.find? (·.1 == o.command.name) | continue
    for (p, answer) in positions.zip row do
      if answer.isSome then continue
      for e in o.events do
        for q in lifecycle.entered e.name do
          if rank q < rank p then backward := backward.push (o.command, p, e, q)
  -- A rejection named in absent: or otherwise: is declared by that (once: it may be an `x:` step as well).
  for name in lifecycle.named do
    unless decls.any (fun d => d.kind == .exception && d.name == name) do
      decls := decls.push { kind := .exception, lane := "", name, ref := nsId, props := #[] }
  let tokens := Parser.getTokenTable (← getEnv)
  let g₀ : Gen :=
    { scalars, enums, records := #[], decls, lifecycle, own, fixtures := ← IO.mkRef #[], phaseless
      token := fun word => (tokens.find? word).isSome }
  -- The defaults the document declares: on the fields of a record, and on the props of the state.
  let records ← (types.filter (!·.isEnum)).mapM fun t => return (t.name, ← g₀.withDefaults t.fields)
  decls ← decls.mapM fun d => do
    if d.kind == .state then return { d with props := ← g₀.withDefaults d.props } else return d
  let g : Gen := { g₀ with records, decls }
  -- The first place the lifecycle goes back, as a theorem: its witnesses are that command and that event.
  let goesBack :=
    match backward[0]? with
    | none => ""
    | some (c, p, e, q) =>
      let defaults (d : ElemDecl) : String := String.join (d.props.map fun _ => " default").toList
      let phase (x : String) : String := lifecycle.phaseEnum ++ "." ++ g.word x
      let (member, proof) :=
        if lifecycle.picks.isEmpty then ("Lifecycle.enters e = some q", "rfl")
        else ("q ∈ Lifecycle.enters e", "by simp [Lifecycle.enters]")
      "/-- The declared lifecycle goes back: `" ++ c.name ++ "` is taken in `" ++ p ++ "` and emits `" ++ e.name ++
        "`, which enters `" ++ q ++ "`. -/\n" ++
      "theorem Lifecycle.goes_back : ∃ (c : Command) (p : Option " ++ lifecycle.phaseEnum ++ ") (e : Event) (q : " ++
        lifecycle.phaseEnum ++ "),\n    Lifecycle.refusal c p = none ∧ Lifecycle.emits c e = true ∧ " ++ member ++
        " ∧ Lifecycle.rank (some q) < Lifecycle.rank p :=\n  ⟨Command." ++ c.name ++ defaults c ++ ", some " ++
        phase p ++ ", Event." ++ e.name ++ defaults e ++ ", " ++ phase q ++ ", rfl, rfl, " ++ proof ++ ", by decide⟩"
  for kind in [Kind.command, Kind.event, Kind.exception] do
    if (g.of kind).isEmpty then
      throwErrorAt nsId "em_model: the document declares no {kindWord kind}"
  let mut testedViews : Array ElemDecl := #[]
  for s in slices do
    for t in s.tests do
      if t.when?.isNone && t.then_.size == 1 && t.then_[0]!.kind == .view then
        let target := t.then_[0]!
        if let some d := decls.find? (sameElement .view target.lane target.name) then
          unless testedViews.any (sameElement .view d.lane d.name) do testedViews := testedViews.push d
  -- The tests, read before anything is declared: the names they use are the fields of `FixtureSet`.
  let mut bodies : Array (SliceDecl × TestDecl × Name × TestBody) := #[]
  for s in slices do
    for t in s.tests do
      let defName := `SpecTest ++ Name.mkSimple (methodName t.name)
      if bodies.any (·.2.2.1 == defName) then
        throwErrorAt t.ref "em_model: two tests are named '{t.name}' (as {defName})"
      bodies := bodies.push (s, t, defName, ← withRef t.ref <| g.testBody t)
  let fixtures ← g.fixtures.get
  elabCommand (← `(namespace $(mkIdent ns)))
  try
    let declarations := g.declarations testedViews fixtures
    for (what, text) in declarations do
      elabText nsId what text
    let mut infos : Array TestInfo := #[]
    let (b, f, context) := (mkIdent `em_b, mkIdent `em_f, mkIdent `Context)
    for (s, t, defName, body) in bodies do
      let before ← errorCount
      withRef t.ref <| elabCommand
        (← `(def $(mkIdent defName) {$context : Type} ($b : $(mkIdent `Bodies) $context)
              ($f : $(mkIdent `FixtureSet) $context) : Bool := $body.check))
      if (← errorCount) == before then
        withRef t.ref <| elabCommand
          (← `(def $(mkIdent (defName ++ `actual)) {$context : Type} ($b : $(mkIdent `Bodies) $context)
                ($f : $(mkIdent `FixtureSet) $context) : String := toString (repr $body.actual)))
      infos := infos.push
        { slice := s.name, name := t.name, shape := body.shape, defName := ns ++ defName
          module := (← getMainModule), line := ((← getFileMap).toPosition (t.ref.getPos?.getD 0)).line }
    -- The source that was generated.
    addConstant (ns ++ `generatedSource) (mkConst ``String)
      (mkStrLit ("\n\n".intercalate (declarations.map (·.2)).toList ++ "\n"))
    modifyEnv fun env => modelExt.addEntry env
      { ns, tests := infos, phaseEnum := lifecycle.phaseEnum, fixtures, goesBack
        picks := lifecycle.picks.map (·.1)
        backward := backward.map fun (c, p, e, q) => s!"{c.name}, taken in {p}, emits {e.name}, which enters {q}" }
  finally
    elabCommand (← `(end $(mkIdent ns)))

/-! ## `em_fixtures` -/

@[command_elab emFixturesCmd] def elabEmFixtures : CommandElab := fun stx => do
  let ns := stx[1].getId
  let source := stx[3].getId
  let some info := (modelExt.getState (← getEnv)).find? (·.ns == ns)
    | throwErrorAt stx[1] "em_fixtures: no em_model named '{ns}' is in scope"
  let wanted := #[("context", "Context")] ++ info.fixtures
  let env ← getEnv
  let missing := wanted.filter fun (name, _) => !env.contains (source ++ Name.mkSimple name)
  unless missing.isEmpty do
    throwErrorAt stx[3] "em_fixtures: the scenarios of {ns} name {missing.size} value(s) that {source} does not \
      define: {", ".intercalate (missing.map fun (name, ty) => s!"{name} : {ty}").toList}"
  let fields := wanted.map fun (name, _) => mkIdent (Name.mkSimple name)
  let values := wanted.map fun (name, _) => mkIdent (source ++ Name.mkSimple name)
  elabCommand (← `(def $(mkIdent (ns ++ `fixtures)) :=
    ({ $[$fields:ident := $values:term],* } : $(mkIdent (ns ++ `FixtureSet)) _)))
  logInfo m!"em_fixtures {ns}: {info.fixtures.size} fixtures and the context, from {source}."

/-! ## `em_check` -/

unsafe def evalStringUnsafe (stx : Term) : TermElabM String :=
  Term.evalTerm String (mkConst ``String) stx

@[implemented_by evalStringUnsafe]
opaque evalString (stx : Term) : TermElabM String

@[command_elab emCheckCmd] def elabEmCheck : CommandElab := fun stx => do
  let ns := stx[1].getId
  let bodies : Term := ⟨stx[3]⟩
  let fixtures : Term := ⟨stx[5]⟩
  let some info := (modelExt.getState (← getEnv)).find? (·.ns == ns)
    | throwErrorAt stx[1] "em_check: no em_model named '{ns}' is in scope"
  let mut failed := 0
  for t in info.tests do
    let theoremName := ns ++ `Holds ++ Name.mkSimple (methodName t.name)
    let saved := (← get).messages
    modify fun s => { s with messages := {} }
    let statement ← `(theorem $(mkIdent theoremName) : $(mkIdent t.defName) $bodies $fixtures = true := by decide)
    -- A theorem's proof is otherwise elaborated in a task, and its error would arrive after the count below.
    withScope (fun scope => { scope with opts := scope.opts.setBool `Elab.async false }) <| elabCommand statement
    let produced := (← get).messages
    modify fun s => { s with messages := saved }
    if produced.hasErrors then
      failed := failed + 1
      let actual ←
        try liftTermElabM <| evalString (← `($(mkIdent (t.defName ++ `actual)) $bodies $fixtures))
        catch _ => pure "(could not be evaluated)"
      logErrorAt stx[3] m!"em_check: spec test '{t.name}' does not hold for these bodies.\n  \
        declared: slice '{t.slice}', line {t.line} of {t.module} (a {t.shape} test)\n  \
        the bodies give: {actual}\n  `decide` evaluated {t.defName} to false."
  let shapes := ["decision", "fold", "projection"].map fun shape =>
    s!"{(info.tests.filter (·.shape == shape)).size} {shape}"
  logInfo m!"em_check {ns}: {info.tests.size - failed} of {info.tests.size} spec tests hold \
    ({", ".intercalate shapes}), each a theorem proved by `decide`."

/-! ## `em_laws`

What follows from the declaration, for ANY bodies: each theorem is about `decideWith b` and `evolveWith b` for an
arbitrary `b : Bodies Context` and an arbitrary `Context`, and its proof unfolds what `em_model` generated
(`Lifecycle.refusal`, `bodyWith`, the embeddings of a slice, `Lifecycle.enters`) and nothing else. No body exists
where they are proved.

The first six hold for every document, by construction. The last three say that the phase never goes backward;
they hold when no event of a slice enters a phase that comes before a position its command is taken in, which
`Lifecycle.monotone_declared` checks case by case, and they fail to elaborate for a document where that is false. -/

/-- The statements and their proofs, as Lean source. `PHASE` stands for the phase enum of the document. -/
def lawTexts (phaseEnum : String) : Array (String × String) :=
  #[("Lifecycle.accepted_only_during",
"/-- A command is accepted only in a position of its `during:`. -/
theorem Lifecycle.accepted_only_during {Context : Type} (b : Bodies Context) (s : State) (c : Command)
    (ctx : Context) (es : List Event) (h : decideWith b s c ctx = .ok es) : Lifecycle.refusal c s.phase = none := by
  unfold decideWith at h
  split at h
  · cases h
  · assumption"),
    ("Lifecycle.refused",
"/-- In every other position a command answers the declared rejection, and no body is asked. -/
theorem Lifecycle.refused {Context : Type} (b : Bodies Context) (s : State) (c : Command) (ctx : Context)
    (r : Rejection) (h : Lifecycle.refusal c s.phase = some r) : decideWith b s c ctx = .error r := by
  unfold decideWith
  rw [h]"),
    ("Lifecycle.named_by_the_guard",
"/-- A rejection the lifecycle names is answered by the guard and by nothing else: no body can return it. -/
theorem Lifecycle.named_by_the_guard {Context : Type} (b : Bodies Context) (s : State) (c : Command)
    (ctx : Context) (r : Rejection) (h : decideWith b s c ctx = .error r) (hr : Lifecycle.names r = true) :
    Lifecycle.refusal c s.phase = some r := by
  unfold decideWith at h
  split at h
  · next r' hr' =>
    cases h
    exact hr'
  · exfalso
    cases c <;> simp only [bodyWith] at h <;> obtain ⟨own, -, rfl⟩ := Em.lift_error h <;> cases own <;>
      exact absurd hr (by decide)"),
    ("Lifecycle.emits_own",
"/-- An accepted command emits events of its own slice only. -/
theorem Lifecycle.emits_own {Context : Type} (b : Bodies Context) (s : State) (c : Command) (ctx : Context)
    (es : List Event) (h : decideWith b s c ctx = .ok es) : ∀ e ∈ es, Lifecycle.emits c e = true := by
  unfold decideWith at h
  split at h
  · cases h
  · cases c <;> simp only [bodyWith] at h <;> obtain ⟨own, -, rfl⟩ := Em.lift_ok h <;> intro e he <;>
      obtain ⟨x, -, rfl⟩ := List.mem_map.mp he <;> cases x <;> rfl"),
    ("Lifecycle.phase_after",
"/-- The phase after an event is the one it enters; after an event that enters none, the phase before it. -/
theorem Lifecycle.phase_after {Context : Type} (b : Bodies Context) (s : State) (e : Event) :
    (evolveWith b s e).phase = Lifecycle.after s.phase e := by
  cases e <;> rfl"),
    ("Lifecycle.phase_after_all",
"/-- The phase after a list of events is read off the declaration: no fold is asked. -/
theorem Lifecycle.phase_after_all {Context : Type} (b : Bodies Context) (es : List Event) (s : State) :
    (es.foldl (evolveWith b) s).phase = es.foldl Lifecycle.after s.phase := by
  induction es generalizing s with
  | nil => rfl
  | cons e es ih =>
    simp only [List.foldl_cons]
    rw [ih, Lifecycle.phase_after]"),
    ("Lifecycle.monotone_declared (the declared lifecycle is not monotone if this fails)",
"/-- The declaration is monotone: no event of a slice enters a phase before a position its command is taken in. -/
theorem Lifecycle.monotone_declared (c : Command) (p : Option PHASE) (e : Event) (q : PHASE)
    (hp : Lifecycle.refusal c p = none) (he : Lifecycle.emits c e = true) (hq : Lifecycle.enters e = some q) :
    Lifecycle.rank p ≤ Lifecycle.rank (some q) := by
  cases c <;> cases e <;> simp [Lifecycle.emits] at he <;> simp [Lifecycle.enters] at hq <;> (try subst hq) <;>
    (rcases p with _ | p) <;> (try cases p) <;> (try cases q) <;> simp [Lifecycle.refusal] at hp <;>
    simp [Lifecycle.rank]"),
    ("Lifecycle.never_backward_from",
"theorem Lifecycle.never_backward_from (c : Command) (p : Option PHASE) (hp : Lifecycle.refusal c p = none)
    (es : List Event) : ∀ (p' : Option PHASE), Lifecycle.rank p ≤ Lifecycle.rank p' →
      (∀ e ∈ es, Lifecycle.emits c e = true) →
      Lifecycle.rank p ≤ Lifecycle.rank (es.foldl Lifecycle.after p') := by
  induction es with
  | nil =>
    intro p' h _
    exact h
  | cons e es ih =>
    intro p' h he
    simp only [List.foldl_cons]
    apply ih
    · unfold Lifecycle.after
      split
      · next q hq => exact Lifecycle.monotone_declared c p e q hp (he e List.mem_cons_self) hq
      · exact h
    · exact fun e' h' => he e' (List.mem_cons_of_mem _ h')"),
    ("Lifecycle.phase_never_backward",
"/-- The phase never goes backward: after an accepted decision the position is the one before, or a later one. -/
theorem Lifecycle.phase_never_backward {Context : Type} (b : Bodies Context) (s : State) (c : Command)
    (ctx : Context) (es : List Event) (h : decideWith b s c ctx = .ok es) :
    Lifecycle.rank s.phase ≤ Lifecycle.rank (es.foldl (evolveWith b) s).phase := by
  rw [Lifecycle.phase_after_all]
  exact Lifecycle.never_backward_from c s.phase (Lifecycle.accepted_only_during b s c ctx es h) es s.phase
    (Nat.le_refl _) (Lifecycle.emits_own b s c ctx es h)")].map
    fun (name, source) => (name, source.replace "PHASE" phaseEnum)

/-- The two laws about the phase after an event, for a document where an event picks its phase. `Lifecycle.enters`
is then a list and the phase after an event is no function of the declaration, so the two are stated of the
relations `Lifecycle.After` and `Lifecycle.Trail`. There is one alternative per event that picks. -/
def pickLawTexts (picks : Array String) : Array (String × String) :=
  #[("Lifecycle.phase_after",
"/-- The phase after an event is one it may enter; after an event that enters none, the phase before it. -/
theorem Lifecycle.phase_after {Context : Type} (b : Bodies Context) (s : State) (e : Event) :
    Lifecycle.After s.phase e (evolveWith b s e).phase := by
  cases e <;> first
    | exact Or.inl ⟨rfl, rfl⟩" ++
    String.join (picks.map fun e => "\n    | exact Or.inr ⟨_, " ++ e ++ "Pick.toPhase_mem _, rfl⟩").toList ++ "
    | exact Or.inr ⟨_, by simp [Lifecycle.enters], rfl⟩"),
    ("Lifecycle.phase_after_all",
"/-- The phase after a list of events is one the declaration allows: no fold is asked. -/
theorem Lifecycle.phase_after_all {Context : Type} (b : Bodies Context) (es : List Event) (s : State) :
    Lifecycle.Trail s.phase es (es.foldl (evolveWith b) s).phase := by
  induction es generalizing s with
  | nil => simp [Lifecycle.Trail]
  | cons e es ih =>
    simp only [Lifecycle.Trail, List.foldl_cons]
    exact ⟨_, Lifecycle.phase_after b s e, ih _⟩")]

@[command_elab emLawsCmd] def elabEmLaws : CommandElab := fun stx => do
  let ns := stx[1].getId
  let unchecked := stx[2].getNumArgs != 0
  let some info := (modelExt.getState (← getEnv)).find? (·.ns == ns)
    | throwErrorAt stx[1] "em_laws: no em_model named '{ns}' is in scope"
  -- Six laws hold by construction, three are about order. The declaration is looked at before they are stated:
  -- where it goes back, the three are not laws of the document, and saying so is the result.
  let all := lawTexts info.phaseEnum
  let ordered := info.backward.isEmpty && info.picks.isEmpty
  let laws := (if info.picks.isEmpty then all.extract 0 6 else all.extract 0 4 ++ pickLawTexts info.picks) ++
    (if unchecked || ordered then all.extract 6 9 else #[])
  elabCommand (← `(namespace $(mkIdent ns)))
  try
    for (name, source) in laws do
      -- As in `em_check`: a proof elaborated in a task would report its error after this command has returned.
      withScope (fun scope => { scope with opts := scope.opts.setBool `Elab.async false }) <|
        elabText stx[1] ("theorem " ++ name) source
    if unchecked || ordered then
      logInfo m!"em_laws {ns}: {laws.size} theorems about the declared lifecycle, each for any bodies."
    else if info.backward.isEmpty then
      logInfo m!"em_laws {ns}: {laws.size} theorems about the declared lifecycle, each for any bodies. The three \
        about order are not stated for a document where an event picks its phase \
        ({", ".intercalate info.picks.toList})."
    else
      withScope (fun scope => { scope with opts := scope.opts.setBool `Elab.async false }) <|
        elabText stx[1] "theorem Lifecycle.goes_back" info.goesBack
      logInfo m!"em_laws {ns}: {laws.size} theorems about the declared lifecycle, each for any bodies. The declared \
        lifecycle goes back in {info.backward.size} place(s), so \"the phase never goes backward\" is not a law of \
        this document and its three theorems are not stated:\n  {"\n  ".intercalate info.backward.toList}\n\
        The first of these is the theorem Lifecycle.goes_back."
  finally
    elabCommand (← `(end $(mkIdent ns)))

end Em
