import Lean
import S7.Em.Model

/-!
# em, written in Lean: the notation and its elaborator

`em_model Name types ... where slice ...` is an em document (decider dialect) written in Lean. Elaborating it does
what `src/Emlang.Generators` does for the C# (ADR 016, 017, 018), with Lean as the target:

- stratum 1: `inductive Command`, `Event`, `Rejection`, an enum per `(a|b|c)` note, `structure State` from the
  `s:` element, a `structure <Name>View` per view with props;
- the obligations: `structure Bodies` with one field per command (`decide<C>`), per event (`evolve<E>`) and per
  tested view (`project<V>`), and the empty state `initial`. The dispatch `decideWith`, `evolveWith`, `foldWith` is
  generated; a body that is missing is a missing field of `Bodies` (the analogue of CS8795);
- each test becomes `def SpecTest.<name> (b : Bodies) : Bool`; `em_check Name with bodies` then states and proves
  `SpecTest.<name> bodies = true` by `decide`, once per test;
- the document itself as a value, `Name.model : Em.Model`, from which `Model.toYaml` writes the YAML back;
- the declared lifecycle (`during:` and `otherwise:` on a command, `enters:` on an event, `absent:` on the state),
  as `src/Emlang.Generators/CodeGen/Lifecycle.cs` and `DeciderEmitter.cs` do for the C# (ADR 022): `Lifecycle.refusal`
  is the command-by-position matrix, which `decideWith` consults before any body runs (absent, then the phase, then
  the body); `evolveWith` gives the state the phase an event enters after the hand-written fold, and the phase it had
  before for an event that enters none; a rejection named in `absent:` or `otherwise:` is a case of `Rejection` by
  that. A command without `during:` stops the build;
- the slice as the TYPE of a body, which the C# generator does not do: `decide<C>` answers in `<C>Rejection` (the
  `x:` steps of its slice) and `<C>Event` (the events that follow the command in its slice). A body cannot return a
  lifecycle rejection or emit the event of another slice: it would not type-check;
- `em_laws Name` states and proves what follows from the declaration for ANY bodies (the `Lifecycle.*` theorems).

How it is built. Declarations whose shape is fixed (the inductives, the structures, the dispatch) are produced as
Lean source text and parsed, the way the Roslyn emitter produces C# text; `Name.generatedSource` keeps that text.
Tests are built from the user's own syntax nodes, so a wrong fixture or a value of the wrong type is reported at
the token that is wrong. References (an event a test names, a prop it pins) are checked here, by name, before
anything is generated.
-/

open Lean Elab Command

namespace Em

deriving instance ToExpr for Kind
deriving instance ToExpr for Element
deriving instance ToExpr for Test
deriving instance ToExpr for Slice
deriving instance ToExpr for Model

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

declare_syntax_cat emType
/-- A type by name: `Guid`, `string`, `Lot`. -/
syntax (name := emTyName) ident : emType
/-- A list: `Lot[]`. -/
syntax (name := emTyList) ident "[" "]" : emType
/-- An enum with its cases, as em notes it: `AuctionPhase (lobby|started|ended)`. -/
syntax (name := emTyEnum) ident "(" sepBy1(ident, "|") ")" : emType

declare_syntax_cat emVal
/-- A bare word: a fixture, an enum case, `minted`, or (where a string is expected) the string itself. -/
syntax (name := emValName) ident : emVal
syntax (name := emValStr) str : emVal
syntax (name := emValNum) num : emVal
syntax (name := emValNeg) "-" num : emVal
syntax (name := emValList) "[" emVal,* "]" : emVal

syntax emPropDecl := ident ":" emType
syntax emPropDecls := "{" emPropDecl,*,? "}"
syntax emPropVal := ident ":" emVal
syntax emPropVals := "{" emPropVal,*,? "}"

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
/-- `enters: started` on an event: the phase the model is in after it. `absent: Name` on the state: what a command
answers on the empty state when it is not taken there. -/
syntax emEnters := &"enters" ":" ident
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
syntax emTypeMap := ident ":=" ident
syntax emTypes := &"types" emTypeMap,+

/-- An em document. `types` says which Lean type each primitive annotation of the document is read as. -/
syntax (name := emModelCmd) "em_model " ident (emTypes)? "where" emSlice* : command

/-- Prove every test of an `em_model` for the given bodies, each as a theorem by `decide`. -/
syntax (name := emCheckCmd) "em_check " ident &"with" ident : command

/-- State and prove what follows from the declared lifecycle of an `em_model`, for any bodies. -/
syntax (name := emLawsCmd) "em_laws " ident : command

/-! ## The document, as parsed -/

structure PropDecl where
  ref : Syntax
  name : String
  ty : Syntax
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
  /-- `enters:` of an event; `absent:` of the state. -/
  enters : Option Syntax := none
  absent : Option Syntax := none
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

def parsePropDecls (stx : Syntax) : Array PropDecl :=
  match optNode stx with
  | none => #[]
  | some decls => decls[1].getSepArgs.map fun p => { ref := p[0], name := p[0].getId.toString, ty := p[2] }

def parsePropVals (stx : Syntax) : Array PropVal :=
  match optNode stx with
  | none => #[]
  | some vals => vals[1].getSepArgs.map fun p => { ref := p[0], name := p[0].getId.toString, val := p[2] }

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
             props := parsePropDecls s[5], enters := (optNode s[6]).map (·[2]) }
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

/-- A type as em annotates it. -/
def tyAnn (ty : Syntax) : String :=
  let name := ty[0].getId.toString
  if ty.getKind == ``emTyList then name ++ "[]"
  else if ty.getKind == ``emTyEnum then
    name ++ " (" ++ "|".intercalate (ty[2].getSepArgs.map (·.getId.toString)).toList ++ ")"
  else name

/-- A test value as em writes it. -/
partial def valText (v : Syntax) : String :=
  let k := v.getKind
  if k == ``emValList then "[" ++ ", ".intercalate (v[1].getSepArgs.map valText).toList ++ "]"
  else if k == ``emValNeg then "-" ++ toString (v[1].isNatLit?.getD 0)
  else if k == ``emValNum then toString (v[0].isNatLit?.getD 0)
  else if k == ``emValStr then scalar (str! v[0])
  else v[0].getId.toString

/-- The declared lifecycle, resolved as `Lifecycle.cs` resolves it: the phase enum and its values, a row per command
of the command-by-position matrix (`absent` first, then the phases; `none` where the command is taken), the phase
each event enters (`none`: it cannot move the phase), and the rejections declared by being named. -/
structure Lifecycle where
  phaseEnum : String
  phases : Array String
  rows : Array (String × Array (Option String))
  enters : Array (String × Option String)
  named : Array String
  deriving Inhabited

/-- A command with its own slice: the rejections the slice lists and the events that follow the command in it. -/
structure OwnSlice where
  command : ElemDecl
  rejections : Array ElemDecl
  events : Array ElemDecl
  deriving Inhabited

/-- What the elaborator knows of a document while generating. -/
structure Gen where
  types : List (String × String)
  enums : Array (String × Array String)
  decls : Array ElemDecl
  lifecycle : Lifecycle
  own : Array OwnSlice

def Gen.leanName (g : Gen) (annotation : String) : String :=
  (g.types.lookup annotation).getD annotation

/-- The Lean type of a prop, as source text. The `phase` of a state is optional: the empty state has none. -/
def Gen.leanTy (g : Gen) (inState : Bool) (p : PropDecl) : String :=
  let base := g.leanName p.ty[0].getId.toString
  if p.ty.getKind == ``emTyList then "(List " ++ base ++ ")"
  else if p.ty.getKind == ``emTyEnum && inState && p.name == "phase" then "(Option " ++ base ++ ")"
  else base

def sameElement (kind : Kind) (lane name : String) (d : ElemDecl) : Bool :=
  d.kind == kind && d.name == name && (kind != .view || d.lane == lane)

/-! ## The lifecycle

`during:`, `otherwise:`, `enters:` and `absent:` are read as `src/Emlang.Generators/CodeGen/Lifecycle.cs` reads them
(DESIGN.md, step 1 and its amendments). Closed world: a command is taken in exactly the positions its `during:`
lists. Keys that do not add up stop the build at the key that is wrong. (`enters:` with a list of phases, where the
body picks, is not supported: no document of the application uses it.) -/

/-- The position of a model whose stream holds no event. -/
def absentPosition : String := "absent"

/-- Two occurrences of one element: the one with most props defines it (the Roslyn rule); a lifecycle key is kept
from whichever occurrence carries it. -/
def mergeOccurrences (a b : ElemDecl) : ElemDecl :=
  let (main, other) := if b.props.size > a.props.size then (b, a) else (a, b)
  { main with
    during := if main.during.isEmpty then other.during else main.during
    otherwise := if main.otherwise.isEmpty then other.otherwise else main.otherwise
    enters := main.enters <|> other.enters
    absent := main.absent <|> other.absent }

def resolveLifecycle (decls : Array ElemDecl) : CommandElabM Lifecycle := do
  let state := (decls.find? (·.kind == .state)).get!
  let some phase := state.props.find? (fun p => p.name == "phase" && p.ty.getKind == ``emTyEnum)
    | throwErrorAt state.ref "em_model: s: {state.name} needs a phase prop that lists its values, as in \
        `phase: AuctionPhase (lobby|started|ended)`: the lifecycle is declared against it"
  let phases := phase.ty[2].getSepArgs.map (·.getId.toString)
  let positions := #[absentPosition] ++ phases
  let mut rows : Array (String × Array (Option String)) := #[]
  let mut named : Array String := #[]
  for c in decls.filter (·.kind == .command) do
    if c.during.isEmpty then
      throwErrorAt c.ref "em_model: command '{c.name}' has no during: (required on every command: the positions it \
        is taken in, of {", ".intercalate positions.toList})"
    for p in c.during do
      unless positions.contains p.getId.toString do
        throwErrorAt p "em_model: during: of command '{c.name}' names '{p.getId}', which is not a position of \
          s: {state.name} ({", ".intercalate positions.toList})"
    let taken := c.during.map (·.getId.toString)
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
  let mut enters : Array (String × Option String) := #[]
  for e in decls.filter (·.kind == .event) do
    if let some p := e.enters then
      unless phases.contains p.getId.toString do
        throwErrorAt p "em_model: enters: of event '{e.name}' names '{p.getId}', which is not a phase \
          ({", ".intercalate phases.toList})"
    enters := enters.push (e.name, e.enters.map (·.getId.toString))
  return { phaseEnum := phase.ty[0].getId.toString, phases, rows, enters, named }

/-! ## Stratum 1 and the obligations, as Lean source -/

def Gen.of (kind : Kind) (g : Gen) : Array ElemDecl :=
  g.decls.filter (·.kind == kind)

def Gen.inductiveOf (g : Gen) (name : String) (cases : Array ElemDecl) : String :=
  let ctor (d : ElemDecl) : String :=
    "  | " ++ d.name ++ String.join (d.props.map fun p => " (" ++ p.name ++ " : " ++ g.leanTy false p ++ ")").toList
  "inductive " ++ name ++ " where\n" ++ "\n".intercalate (cases.map ctor).toList ++
    (if cases.isEmpty then "" else "\n  deriving DecidableEq, Repr")

def Gen.inductiveText (g : Gen) (name : String) (kind : Kind) : String :=
  g.inductiveOf name (g.of kind)

def Gen.structText (g : Gen) (name : String) (inState : Bool) (props : Array PropDecl) : String :=
  "structure " ++ name ++ " where\n" ++
    "\n".intercalate (props.map fun p => "  " ++ p.name ++ " : " ++ g.leanTy inState p).toList ++
    "\n  deriving DecidableEq, Repr"

def Gen.arrows (g : Gen) (props : Array PropDecl) : String :=
  String.join (props.map fun p => "(" ++ p.name ++ " : " ++ g.leanTy false p ++ ") → ").toList

def argNames (d : ElemDecl) : String :=
  String.join (d.props.map fun p => " " ++ p.name).toList

/-- A slice's own rejections or events are cases of the model's: the map from the one into the other. -/
def embedding (name map whole : String) (cases : Array ElemDecl) : String :=
  if cases.isEmpty then
    "def " ++ name ++ "." ++ map ++ " (em_x : " ++ name ++ ") : " ++ whole ++ " :=\n  nomatch em_x"
  else
    "def " ++ name ++ "." ++ map ++ " : " ++ name ++ " → " ++ whole ++ "\n" ++
      "\n".intercalate (cases.map fun d => "  | ." ++ d.name ++ argNames d ++ " => ." ++ d.name ++ argNames d).toList

/-- Every declaration of fixed shape, in the order it is elaborated: a title and its source. -/
def Gen.declarations (g : Gen) (testedViews : Array ElemDecl) : Array (String × String) := Id.run do
  let mut out : Array (String × String) := #[]
  for (name, cases) in g.enums do
    out := out.push ("enum " ++ name,
      "inductive " ++ name ++ " where\n  | " ++ " | ".intercalate cases.toList ++
        "\n  deriving DecidableEq, Repr, Inhabited")
  out := out.push ("commands", g.inductiveText "Command" .command)
  out := out.push ("events", g.inductiveText "Event" .event)
  out := out.push ("rejections", g.inductiveText "Rejection" .exception)
  for s in g.of .state do
    out := out.push ("state " ++ s.name, g.structText "State" true s.props)
  for v in g.of .view do
    if !v.props.isEmpty then
      out := out.push ("view " ++ v.name, g.structText (pascalWords v.name ++ "View") false v.props)
  for o in g.own do
    let c := o.command.name
    out := out.push ("rejections of " ++ c, g.inductiveOf (c ++ "Rejection") o.rejections)
    out := out.push ("rejections of " ++ c ++ ", as rejections", embedding (c ++ "Rejection") "toRejection" "Rejection" o.rejections)
    out := out.push ("events of " ++ c, g.inductiveOf (c ++ "Event") o.events)
    out := out.push ("events of " ++ c ++ ", as events", embedding (c ++ "Event") "toEvent" "Event" o.events)
  let fields :=
    ["  initial : State"] ++
    (g.own.map fun o =>
      "  decide" ++ o.command.name ++ " : State → " ++ g.arrows o.command.props ++ "Context → Except " ++
        o.command.name ++ "Rejection (List " ++ o.command.name ++ "Event)").toList ++
    ((g.of .event).map fun e => "  evolve" ++ e.name ++ " : State → " ++ g.arrows e.props ++ "State").toList ++
    (testedViews.map fun v =>
      "  project" ++ pascalWords v.name ++ " : State → " ++ pascalWords v.name ++ "View").toList
  out := out.push ("obligations", "structure Bodies where\n" ++ "\n".intercalate fields)
  let lc := g.lifecycle
  let position (p : String) : String := if p == absentPosition then "none" else "some " ++ lc.phaseEnum ++ "." ++ p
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
    "def bodyWith (em_b : Bodies) (em_s : State) (em_c : Command) (em_ctx : Context) :\n" ++
    "    Except Rejection (List Event) :=\n  match em_c with\n" ++
    "\n".intercalate ((g.of .command).map fun c =>
      "  | ." ++ c.name ++ argNames c ++ " =>\n    Em.lift " ++ c.name ++ "Rejection.toRejection " ++ c.name ++
        "Event.toEvent (em_b.decide" ++ c.name ++ " em_s" ++ argNames c ++ " em_ctx)").toList)
  out := out.push ("decide",
    "/-- Absent first, then the phase, then the hand-written body. -/\n" ++
    "def decideWith (em_b : Bodies) (em_s : State) (em_c : Command) (em_ctx : Context) :\n" ++
    "    Except Rejection (List Event) :=\n  match Lifecycle.refusal em_c em_s.phase with\n" ++
    "  | some em_r => .error em_r\n  | none => bodyWith em_b em_s em_c em_ctx")
  out := out.push ("evolve",
    "/-- The hand-written fold, then the phase: the one the event enters, or the one before it. -/\n" ++
    "def evolveWith (em_b : Bodies) (em_s : State) (em_e : Event) : State :=\n  match em_e with\n" ++
    "\n".intercalate ((g.of .event).map fun e =>
      "  | ." ++ e.name ++ argNames e ++ " =>\n    { em_b.evolve" ++ e.name ++ " em_s" ++ argNames e ++ " with phase := " ++
        (match (lc.enters.find? (·.1 == e.name)).bind (·.2) with
         | some p => position p
         | none => "em_s.phase") ++ " }").toList)
  out := out.push ("fold",
    "def foldWith (em_b : Bodies) (em_es : List Event) : State :=\n  em_es.foldl (evolveWith em_b) em_b.initial")
  -- The declaration as data, for the theorems of `em_laws`.
  out := out.push ("enters",
    "/-- The phase an event enters, by declaration (`none`: it cannot move the phase). -/\n" ++
    "def Lifecycle.enters : Event → Option " ++ lc.phaseEnum ++ "\n" ++
    "\n".intercalate (lc.enters.map fun (e, phase) =>
      "  | ." ++ e ++ " .. => " ++ (match phase with | some p => position p | none => "none")).toList)
  out := out.push ("after",
    "/-- The phase after an event, given the phase before it. -/\n" ++
    "def Lifecycle.after (em_p : Option " ++ lc.phaseEnum ++ ") (em_e : Event) : Option " ++ lc.phaseEnum ++ " :=\n" ++
    "  match Lifecycle.enters em_e with\n  | some em_q => some em_q\n  | none => em_p")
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

/-! ## Tests, from the user's own syntax -/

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

/-- One value of a named type: a literal, an enum case, a string written bare, or a fixture. -/
def Gen.scalarTerm (g : Gen) (annotation : String) (cases? : Option (Array String)) (v : Syntax) :
    CommandElabM Term := withRef v do
  let leanName := g.leanName annotation
  let ty : Term := mkIdent leanName.toName
  let cases? := cases? <|> (g.enums.find? (·.1 == annotation)).map (·.2)
  let k := v.getKind
  if k == ``emValStr || k == ``emValNum then
    `(($(⟨v[0]⟩) : $ty))
  else if k == ``emValNeg then
    `((-$(⟨v[1]⟩) : $ty))
  else if k == ``emValName then
    let id := v[0].getId
    if id == `minted then
      throwErrorAt v "em_model: 'minted' is only valid as a pin in then:"
    match cases? with
    | some cases =>
      unless cases.contains id.toString do
        throwErrorAt v "em_model: '{id}' is not a case of {annotation} ({"|".intercalate cases.toList})"
      return mkIdentFrom v (leanName.toName ++ id)
    | none =>
      if leanName == "String" then
        return Syntax.mkStrLit id.toString (SourceInfo.fromRef v)
      if (← resolveGlobalName id).isEmpty then
        throwErrorAt v "em_model: unknown fixture '{id}' (a value of type {annotation} is expected here)"
      `(($(⟨v[0]⟩) : $ty))
  else
    throwErrorAt v "em_model: a list is written here, where one {annotation} is expected"

def Gen.propTerm (g : Gen) (inState : Bool) (d : PropDecl) (v : Syntax) : CommandElabM Term := withRef v do
  let annotation := d.ty[0].getId.toString
  if d.ty.getKind == ``emTyList then
    unless v.getKind == ``emValList do
      throwErrorAt v "em_model: prop '{d.name}' is a list ({tyAnn d.ty}); write it as [a, b]"
    let items ← v[1].getSepArgs.mapM (g.scalarTerm annotation none)
    let ty : Term := mkIdent (g.leanName annotation).toName
    `(([$items,*] : List $ty))
  else if d.ty.getKind == ``emTyEnum then
    let cases := d.ty[2].getSepArgs.map (·.getId.toString)
    let t ← g.scalarTerm annotation (some cases) v
    if inState && d.name == "phase" then `(some $t) else pure t
  else
    g.scalarTerm annotation none v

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
    let initial ← `($(mkIdent `Bodies.initial) $b)
    let given ←
      if st.props.isEmpty then pure initial
      else
        let fields := st.props.map fun pv => mkIdentFrom pv.ref (Name.mkSimple pv.name)
        let vals ← st.props.mapM fun pv => g.propTerm true (sd.props.find? (·.name == pv.name)).get! pv.val
        `(({ $initial with $[$fields:ident := $vals:term],* } : $(mkIdent `State)))
    let cd ← g.find t.name "when" w
    let command ← g.construct cd (`Command ++ Name.mkSimple w.name) w
    let actual ← `($(mkIdent `decideWith) $b $given $command $(mkIdent `context))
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
      let projected ← `($(mkIdent (`Bodies ++ Name.mkSimple ("project" ++ view))) $b $folded)
      let pins ← target.props.mapM fun pv => do
        let field ← `($(mkIdent (Name.mkSimple (view ++ "View") ++ Name.mkSimple pv.name)) $v)
        g.pinTerm false (td.props.find? (·.name == pv.name)).get! field pv.val
      let check ← if pins.isEmpty then `(true) else `(let $(mkIdent `em_v) := $projected; $(← mkAnd pins))
      return { shape := "projection", actual := projected, check }
    else
      throwErrorAt target.ref "em_model: then: of test '{t.name}' must be a state or a view (it has no when:)"

/-! ## What `em_check` needs to know of a model -/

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
  deriving Inhabited

initialize modelExt : SimplePersistentEnvExtension ModelInfo (Array ModelInfo) ←
  registerSimplePersistentEnvExtension
    { addEntryFn := Array.push, addImportedFn := fun imported => imported.foldl (· ++ ·) #[] }

/-! ## `em_model` -/

/-- The lifecycle keys of a step, as em writes them. -/
def lifecycleKeys (d : ElemDecl) : List (String × String) :=
  let word (stx : Syntax) : String := stx.getId.toString
  let during :=
    if d.during.size == 1 then word d.during[0]! else "[" ++ ", ".intercalate (d.during.map word).toList ++ "]"
  let otherwise :=
    if d.otherwise.size == 1 && d.otherwise[0]!.1.isNone then word d.otherwise[0]!.2
    else "{ " ++ ", ".intercalate (d.otherwise.map fun (key?, r) => (key?.map word).getD "" ++ ": " ++ word r).toList ++ " }"
  (if d.during.isEmpty then [] else [("during", during)]) ++
  (if d.otherwise.isEmpty then [] else [("otherwise", otherwise)]) ++
  (d.enters.map fun p => ("enters", word p)).toList ++ (d.absent.map fun r => ("absent", word r)).toList

def toElement (d : ElemDecl) : Element :=
  { kind := d.kind, lane := d.lane, name := d.name, props := (d.props.map fun p => (p.name, tyAnn p.ty)).toList
    keys := lifecycleKeys d }

def toTestElement (e : TestElem) : Element :=
  { kind := e.kind, lane := e.lane, name := e.name, props := (e.props.map fun p => (p.name, valText p.val)).toList }

def toModel (name : String) (types : List (String × String)) (slices : Array SliceDecl) : Model :=
  { name, types
    slices := (slices.map fun s =>
      { name := s.name
        steps := (s.steps.map toElement).toList
        tests := (s.tests.map fun t =>
          { name := t.name
            given := (t.given.map toTestElement).toList
            when_ := (t.when?.map toTestElement).toList
            then_ := (t.then_.map toTestElement).toList }).toList }).toList }

def addConstant (name : Name) (type value : Expr) : CommandElabM Unit :=
  liftCoreM <| addAndCompile <| .defnDecl
    { name, levelParams := [], type, value, hints := .abbrev, safety := .safe }

@[command_elab emModelCmd] def elabEmModel : CommandElab := fun stx => do
  let nsId := stx[1]
  let ns := nsId.getId
  let types : List (String × String) :=
    match optNode stx[2] with
    | none => []
    | some t => (t[1].getSepArgs.map fun m => (m[0].getId.toString, m[2].getId.toString)).toList
  let slices ← stx[4].getArgs.mapM parseSlice
  -- The surface: of the occurrences of an element, the one with most props defines it (the Roslyn rule).
  let mut decls : Array ElemDecl := #[]
  let mut enums : Array (String × Array String) := #[]
  for s in slices do
    for e in s.steps do
      if e.kind == .actor || e.kind == .automation then continue
      for p in e.props do
        if p.ty.getKind == ``emTyEnum then
          let name := p.ty[0].getId.toString
          let cases := p.ty[2].getSepArgs.map (·.getId.toString)
          match enums.find? (·.1 == name) with
          | some (_, known) =>
            unless known == cases do
              throwErrorAt p.ty "em_model: enum {name} is noted with other cases elsewhere: {known}"
          | none => enums := enums.push (name, cases)
      match decls.findIdx? (sameElement e.kind e.lane e.name) with
      | some i => decls := decls.set! i (mergeOccurrences decls[i]! e)
      | none => decls := decls.push e
  unless (decls.filter (·.kind == .state)).size == 1 do
    throwErrorAt nsId "em_model: exactly one decision model (one s: name) is supported, found \
      {", ".intercalate ((decls.filter (·.kind == .state)).map (·.name)).toList}"
  let lifecycle ← resolveLifecycle decls
  -- A slice is the vocabulary of its command's body: the rejections it lists, the events after the command.
  let mut own : Array OwnSlice := #[]
  for s in slices do
    let some at_ := s.steps.findIdx? (·.kind == .command) | continue
    let c := s.steps[at_]!
    let declared (e : ElemDecl) : ElemDecl := (decls.find? (sameElement e.kind e.lane e.name)).getD e
    let rejections := s.steps.filter (·.kind == .exception)
    for x in rejections do
      if lifecycle.named.contains x.name then
        throwErrorAt x.ref "em_model: '{x.name}' is a lifecycle rejection (it is named in absent: or otherwise:). \
          The generated guard answers it and no body does, so it cannot be an x: step of a slice"
    let events := ((s.steps.extract (at_ + 1) s.steps.size).filter (·.kind == .event)).map declared
    if events.isEmpty then
      throwErrorAt c.ref "em_model: no event follows command '{c.name}' in its slice"
    own := own.push { command := declared c, rejections, events }
  -- A rejection named in absent: or otherwise: is declared by that.
  for name in lifecycle.named do
    decls := decls.push { kind := .exception, lane := "", name, ref := nsId, props := #[] }
  let g : Gen := { types, enums, decls, lifecycle, own }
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
  elabCommand (← `(namespace $(mkIdent ns)))
  try
    -- A prop type must be a type the vocabulary defines, a primitive of the header, or an enum of the document.
    if (← resolveGlobalName `Context).isEmpty then
      throwErrorAt nsId "em_model: the vocabulary must define a type `Context` (what the decider is handed)"
    for d in decls do
      for p in d.props do
        let annotation := p.ty[0].getId.toString
        unless enums.any (·.1 == annotation) do
          if (← resolveGlobalName (g.leanName annotation).toName).isEmpty then
            throwErrorAt p.ty "em_model: unknown type '{annotation}' for prop '{p.name}' of {kindWord d.kind} \
              '{d.name}'. Define it in the vocabulary, or map it in the header (types {annotation} := ...)"
    let declarations := g.declarations testedViews
    for (what, text) in declarations do
      elabText nsId what text
    -- The tests.
    let mut infos : Array TestInfo := #[]
    for s in slices do
      for t in s.tests do
        let defName := `SpecTest ++ Name.mkSimple (methodName t.name)
        if infos.any (·.defName == ns ++ defName) then
          throwErrorAt t.ref "em_model: two tests are named '{t.name}' (as {defName})"
        let body ← withRef t.ref <| g.testBody t
        let b := mkIdent `em_b
        let before ← errorCount
        withRef t.ref <| elabCommand (← `(def $(mkIdent defName) ($b : $(mkIdent `Bodies)) : Bool := $body.check))
        if (← errorCount) == before then
          withRef t.ref <| elabCommand
            (← `(def $(mkIdent (defName ++ `actual)) ($b : $(mkIdent `Bodies)) : String :=
                toString (repr $body.actual)))
        infos := infos.push
          { slice := s.name, name := t.name, shape := body.shape, defName := ns ++ defName
            module := (← getMainModule), line := ((← getFileMap).toPosition (t.ref.getPos?.getD 0)).line }
    -- The document as a value, and the source that was generated.
    addConstant (ns ++ `model) (mkConst ``Em.Model) (toExpr (toModel ns.toString types slices))
    addConstant (ns ++ `generatedSource) (mkConst ``String)
      (mkStrLit ("\n\n".intercalate (declarations.map (·.2)).toList ++ "\n"))
    modifyEnv fun env => modelExt.addEntry env { ns, tests := infos, phaseEnum := lifecycle.phaseEnum }
  finally
    elabCommand (← `(end $(mkIdent ns)))

/-! ## `em_check` -/

unsafe def evalStringUnsafe (stx : Term) : TermElabM String :=
  Term.evalTerm String (mkConst ``String) stx

@[implemented_by evalStringUnsafe]
opaque evalString (stx : Term) : TermElabM String

@[command_elab emCheckCmd] def elabEmCheck : CommandElab := fun stx => do
  let ns := stx[1].getId
  let bodies : Term := ⟨stx[3]⟩
  let some info := (modelExt.getState (← getEnv)).find? (·.ns == ns)
    | throwErrorAt stx[1] "em_check: no em_model named '{ns}' is in scope"
  let mut failed := 0
  for t in info.tests do
    let theoremName := ns ++ `Holds ++ Name.mkSimple (methodName t.name)
    let saved := (← get).messages
    modify fun s => { s with messages := {} }
    let statement ← `(theorem $(mkIdent theoremName) : $(mkIdent t.defName) $bodies = true := by decide)
    -- A theorem's proof is otherwise elaborated in a task, and its error would arrive after the count below.
    withScope (fun scope => { scope with opts := scope.opts.setBool `Elab.async false }) <| elabCommand statement
    let produced := (← get).messages
    modify fun s => { s with messages := saved }
    if produced.hasErrors then
      failed := failed + 1
      let actual ←
        try liftTermElabM <| evalString (← `($(mkIdent (t.defName ++ `actual)) $bodies))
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
arbitrary `b : Bodies`, and its proof unfolds what `em_model` generated (`Lifecycle.refusal`, `bodyWith`, the
embeddings of a slice, `Lifecycle.enters`) and nothing else. No body exists where they are proved.

The first six hold for every document, by construction. The last three say that the phase never goes backward;
they hold when no event of a slice enters a phase that comes before a position its command is taken in, which
`Lifecycle.monotone_declared` checks case by case, and they fail to elaborate for a document where that is false. -/

/-- The statements and their proofs, as Lean source. `PHASE` stands for the phase enum of the document. -/
def lawTexts (phaseEnum : String) : Array (String × String) :=
  #[("Lifecycle.accepted_only_during",
"/-- A command is accepted only in a position of its `during:`. -/
theorem Lifecycle.accepted_only_during (b : Bodies) (s : State) (c : Command) (ctx : Context) (es : List Event)
    (h : decideWith b s c ctx = .ok es) : Lifecycle.refusal c s.phase = none := by
  unfold decideWith at h
  split at h
  · cases h
  · assumption"),
    ("Lifecycle.refused",
"/-- In every other position a command answers the declared rejection, and no body is asked. -/
theorem Lifecycle.refused (b : Bodies) (s : State) (c : Command) (ctx : Context) (r : Rejection)
    (h : Lifecycle.refusal c s.phase = some r) : decideWith b s c ctx = .error r := by
  unfold decideWith
  rw [h]"),
    ("Lifecycle.named_by_the_guard",
"/-- A rejection the lifecycle names is answered by the guard and by nothing else: no body can return it. -/
theorem Lifecycle.named_by_the_guard (b : Bodies) (s : State) (c : Command) (ctx : Context) (r : Rejection)
    (h : decideWith b s c ctx = .error r) (hr : Lifecycle.names r = true) :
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
theorem Lifecycle.emits_own (b : Bodies) (s : State) (c : Command) (ctx : Context) (es : List Event)
    (h : decideWith b s c ctx = .ok es) : ∀ e ∈ es, Lifecycle.emits c e = true := by
  unfold decideWith at h
  split at h
  · cases h
  · cases c <;> simp only [bodyWith] at h <;> obtain ⟨own, -, rfl⟩ := Em.lift_ok h <;> intro e he <;>
      obtain ⟨x, -, rfl⟩ := List.mem_map.mp he <;> cases x <;> rfl"),
    ("Lifecycle.phase_after",
"/-- The phase after an event is the one it enters; after an event that enters none, the phase before it. -/
theorem Lifecycle.phase_after (b : Bodies) (s : State) (e : Event) :
    (evolveWith b s e).phase = Lifecycle.after s.phase e := by
  cases e <;> rfl"),
    ("Lifecycle.phase_after_all",
"/-- The phase after a list of events is read off the declaration: no fold is asked. -/
theorem Lifecycle.phase_after_all (b : Bodies) (es : List Event) (s : State) :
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
  cases c <;> cases e <;> simp [Lifecycle.emits] at he <;> simp [Lifecycle.enters] at hq <;> subst hq <;>
    (rcases p with _ | p) <;> (try cases p) <;> simp [Lifecycle.refusal] at hp <;> simp [Lifecycle.rank]"),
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
theorem Lifecycle.phase_never_backward (b : Bodies) (s : State) (c : Command) (ctx : Context) (es : List Event)
    (h : decideWith b s c ctx = .ok es) :
    Lifecycle.rank s.phase ≤ Lifecycle.rank (es.foldl (evolveWith b) s).phase := by
  rw [Lifecycle.phase_after_all]
  exact Lifecycle.never_backward_from c s.phase (Lifecycle.accepted_only_during b s c ctx es h) es s.phase
    (Nat.le_refl _) (Lifecycle.emits_own b s c ctx es h)")].map
    fun (name, source) => (name, source.replace "PHASE" phaseEnum)

@[command_elab emLawsCmd] def elabEmLaws : CommandElab := fun stx => do
  let ns := stx[1].getId
  let some info := (modelExt.getState (← getEnv)).find? (·.ns == ns)
    | throwErrorAt stx[1] "em_laws: no em_model named '{ns}' is in scope"
  let laws := lawTexts info.phaseEnum
  elabCommand (← `(namespace $(mkIdent ns)))
  try
    for (name, source) in laws do
      -- As in `em_check`: a proof elaborated in a task would report its error after this command has returned.
      withScope (fun scope => { scope with opts := scope.opts.setBool `Elab.async false }) <|
        elabText stx[1] ("theorem " ++ name) source
    logInfo m!"em_laws {ns}: {laws.size} theorems about the declared lifecycle, each for any bodies."
  finally
    elabCommand (← `(end $(mkIdent ns)))

end Em
