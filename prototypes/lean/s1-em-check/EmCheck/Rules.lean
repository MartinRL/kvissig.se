import EmCheck.Model

/-!
# Three rules of the dialect, written again

`em-then-outside-query`, `em-state-without-fold` and `em-fold-shape`, each as a function from a
document to its findings, written from the dialect text (`emlang-dialect.md`, "Decision models",
2, 4 and 5) and not from the reference linter.

The reference linter skips the first two for a decision test that already broke
`em-given-not-one-state`. The text states them without that condition. `gated := true` adds
the condition, so that the two readings can be told apart.
-/

namespace EmCheck

structure Finding where
  rule : String
  pos : Pos
  slice : String
  test : String
  msg : String

/-- A fold test, with where it is. -/
structure FoldTest where
  slice : String
  test : String
  state : Item
  events : List Item

def Document.foldTests (d : Document) : List FoldTest :=
  d.slices.flatMap fun s => s.tests.filterMap fun t =>
    t.fold?.map fun (state, events) => { slice := s.name, test := t.name, state, events }

/-- A state's query: every event name some fold test of that state folds. -/
def Document.query (d : Document) (state : String) : List String :=
  (d.foldTests.filter (·.state.name == state)).flatMap (·.events.map (·.name))

def Document.hasFold (d : Document) (state : String) : Bool :=
  d.foldTests.any (·.state.name == state)

/-- The decision tests of a document, each with its slice's name. -/
def Document.decisions (d : Document) : List (String × Test) :=
  d.slices.flatMap fun s => (s.tests.filter Test.isDecision).map fun t => (s.name, t)

/-- What `em-given-not-one-state` asks of a decision test: one state, and no event beside it. -/
def Test.givesOneState (t : Test) : Bool := t.givenStates.length == 1 && t.givenEvents.isEmpty

/-- A decision emits an event type that no fold of its given state reads. -/
def thenOutsideQuery (gated : Bool) (d : Document) : List Finding :=
  d.decisions.flatMap fun (slice, t) =>
    match t.givenStates with
    | [state] =>
      if gated && !t.givesOneState then [] else
      t.emitted.filterMap fun e =>
        if (d.query state.name).contains e.name then none else
        some { rule := "em-then-outside-query", pos := e.pos, slice, test := t.name,
               msg := s!"event '{e.name}' is emitted by a decision on '{state.name}' but folded by no fold test of '{state.name}'; the append condition cannot cover it" }
    | _ => []

/-- A given state with props that is the `then` of no fold test. -/
def stateWithoutFold (gated : Bool) (d : Document) : List Finding :=
  d.decisions.flatMap fun (slice, t) =>
    if gated && !t.givesOneState then [] else
    t.givenStates.filterMap fun state =>
      if state.props.isEmpty || d.hasFold state.name then none else
      some { rule := "em-state-without-fold", pos := state.pos, slice, test := t.name,
             msg := s!"state '{state.name}' is given with props but is the then: of no fold test" }

/--
A test with no command that expects a state, and is no fold: nothing given, a given that is no
event, or more than one thing expected.
-/
def foldShape (d : Document) : List Finding :=
  d.slices.flatMap fun s => (s.tests.filter (!·.isDecision)).flatMap fun t =>
    match t.outcome.filterMap Then.state? with
    | [] => []
    | pinned :: _ =>
      let said (msg : String) : Finding :=
        { rule := "em-fold-shape", pos := pinned.pos, slice := s.name, test := t.name, msg }
      (if t.given.isEmpty then [said s!"fold test \"{t.name}\" has an empty given; a fold folds at least one event"]
       else if t.givenEvents.length != t.given.length then [said s!"fold test \"{t.name}\" gives a non-event; a fold gives events only"]
       else [])
      ++ (if t.outcome.length > 1 then [said s!"fold test \"{t.name}\" pins {t.outcome.length} elements; a fold pins exactly one state"] else [])

def threeRules (gated : Bool) (d : Document) : List Finding :=
  thenOutsideQuery gated d ++ stateWithoutFold gated d ++ foldShape d

end EmCheck
