/-!
# An em document

One YAML document of an emlang file (decider dialect 1.1.0), as far as the rules here read it:
slices, their steps, and their tests.

The sections of a test are typed. A `given` holds events, views and states and nothing else, a
`when` holds commands, a `then` holds events, views, exceptions and states. A command in a
`given` is not a value of this model, so no rule has to ask whether there is one.
-/

namespace EmCheck

/-- The eight element kinds of the dialect. -/
inductive Kind where
  | actor
  | automation
  | trigger
  | command
  | event
  | exception
  | view
  | state
  deriving DecidableEq, Repr

def Kind.say : Kind → String
  | .actor => "actor"
  | .automation => "automation"
  | .trigger => "trigger"
  | .command => "command"
  | .event => "event"
  | .exception => "exception"
  | .view => "view"
  | .state => "state"

/-- A prop's value: nothing, a text, a list, or a map in the order it was written. -/
inductive Value where
  | null
  | scalar (s : String)
  | seq (xs : List Value)
  | map (fs : List (String × Value))

/-- Where an element stands in its file, counted from one. -/
structure Pos where
  line : Nat
  col : Nat
  deriving DecidableEq, Repr

/-- What every element says: its swimlane (the text before the first `/`), its name, its props. -/
structure Item where
  lane : String
  name : String
  props : List (String × Value)
  pos : Pos

/-- The text of a prop, where the first prop of that name holds a text. -/
def Item.scalar? (i : Item) (key : String) : Option String :=
  match i.props.find? (·.1 == key) with
  | some (_, .scalar s) => some s
  | _ => none

/-- An element of a slice's `steps`. -/
structure Element where
  kind : Kind
  item : Item

/-- An element of a test's `given`. -/
inductive Given where
  | event (i : Item)
  | view (i : Item)
  | state (i : Item)

/-- An element of a test's `then`. -/
inductive Then where
  | event (i : Item)
  | view (i : Item)
  | exception (i : Item)
  | state (i : Item)

def Given.event? : Given → Option Item
  | .event i => some i
  | _ => none

def Given.state? : Given → Option Item
  | .state i => some i
  | _ => none

def Then.event? : Then → Option Item
  | .event i => some i
  | _ => none

def Then.state? : Then → Option Item
  | .state i => some i
  | _ => none

def Then.isException : Then → Bool
  | .exception _ => true
  | _ => false

/-- A test: what is given, the commands of its `when`, and what is expected. -/
structure Test where
  name : String
  given : List Given
  commands : List Item
  outcome : List Then

structure Slice where
  name : String
  steps : List Element
  tests : List Test

structure Document where
  slices : List Slice

/-- A decision test: one with a command. -/
def Test.isDecision (t : Test) : Bool := !t.commands.isEmpty

def Test.givenStates (t : Test) : List Item := t.given.filterMap Given.state?

def Test.givenEvents (t : Test) : List Item := t.given.filterMap Given.event?

def Test.emitted (t : Test) : List Item := t.outcome.filterMap Then.event?

/--
A fold test: no command, at least one given and all of them events, and exactly one state
expected. What comes back is that state and those events.
-/
def Test.fold? (t : Test) : Option (Item × List Item) :=
  match t.commands, t.outcome with
  | [], [.state s] =>
    if !t.given.isEmpty && t.givenEvents.length == t.given.length then some (s, t.givenEvents) else none
  | _, _ => none

end EmCheck
