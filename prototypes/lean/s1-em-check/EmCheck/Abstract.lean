import EmCheck.Producible

/-!
# What a document says about its histories

Of an em document only this is kept (`DEFINITION.md`, part B): a `Step` for every successful
decision test and a `Fold` for every fold test. `E` is the type of event names.

A fold test of model `m` lists the events of `m`'s query and not the whole history of the
system, so it is judged relative to `m`: the steps are cut down to the events `m` reads, a
step on another model is always allowed, and a step on `m` is allowed by what its given state
says of the history so far.

- weak: a step given the empty state is allowed after nothing, and a step given a state with
  props after something.
- strong: a step given a state with props is allowed after exactly the events of a fold test
  of that state, with the same phase where both pin one.

`unproducible_nil` is the theorem the check is run for: a document for which it lists no fold
has every fold producible. `mem_unproducible` says the list is exact.
-/

namespace EmCheck

/--
A successful decision test: the model its given state names, whether that state is the empty
state, the phase it pins, and the event names it writes.
-/
structure Step (E : Type) where
  model : String
  empty : Bool
  phase : Option String
  emits : List E
  deriving DecidableEq

/-- A fold test: the model it folds into, the phase it pins, and the event names it folds. -/
structure Fold (E : Type) where
  model : String
  phase : Option String
  events : List E
  deriving DecidableEq

structure Abstract (E : Type) where
  steps : List (Step E)
  folds : List (Fold E)

/-- How a step's given state is held against the history. -/
inductive Strength where
  | weak
  | strong
  | firstOnly
  deriving DecidableEq

/-- How a chunk is held against what a step writes. -/
inductive Fit where
  | runs
  | exact
  deriving DecidableEq

variable {E : Type} [DecidableEq E]

/-- A model's query: every event name a fold test of that model folds. -/
def Abstract.query (a : Abstract E) (m : String) : List E :=
  (a.folds.filter (·.model == m)).flatMap (·.events)

/--
The steps as model `m` sees them: each with the events `m` reads, and none that writes nothing
`m` reads.
-/
def Abstract.stepsFor (a : Abstract E) (m : String) : List (Step E) :=
  (a.steps.map fun d => { d with emits := d.emits.filter (a.query m).contains }).filter (!·.emits.isEmpty)

/-- A list with every run of the same name shortened to one. -/
def squash : List E → List E
  | a :: b :: rest => if a = b then squash (b :: rest) else a :: squash (b :: rest)
  | l => l

/--
Is the chunk what the step writes? `runs`: up to how long each run of one name is. `exact`:
name for name.
-/
def fits (f : Fit) (d : Step E) (C : List E) : Bool :=
  match f with
  | .runs => !C.isEmpty && squash C == squash d.emits
  | .exact => !C.isEmpty && C == d.emits

def phasesAgree : Option String → Option String → Bool
  | some p, some q => p == q
  | _, _ => true

/-- May step `d` be taken after history `L` of model `m`? -/
def Abstract.ok (a : Abstract E) (s : Strength) (m : String) (L : List E) (d : Step E) : Bool :=
  d.model != m ||
    match s with
    | .weak => d.empty == L.isEmpty
    | .firstOnly => !L.isEmpty || d.empty
    | .strong =>
      if d.empty then L.isEmpty
      else a.folds.any fun f => f.model == m && f.events == L && phasesAgree f.phase d.phase

/-- The property of one fold test: its events are producible. -/
def Abstract.ProducibleFold (a : Abstract E) (s : Strength) (ft : Fit) (f : Fold E) : Prop :=
  Producible (a.stepsFor f.model) (a.ok s f.model) (fits ft) f.events

/-- The check for one fold test. -/
def Abstract.accepts (a : Abstract E) (s : Strength) (ft : Fit) (f : Fold E) : Bool :=
  check (a.stepsFor f.model) (a.ok s f.model) (fits ft) f.events

/-- The fold tests whose events the check does not accept. -/
def Abstract.unproducible (a : Abstract E) (s : Strength) (ft : Fit) : List (Fold E) :=
  a.folds.filter fun f => !a.accepts s ft f

/-- A document the check says nothing of: every one of its fold tests lists a producible history. -/
theorem unproducible_nil {a : Abstract E} {s : Strength} {ft : Fit} (h : a.unproducible s ft = []) :
    ∀ f ∈ a.folds, a.ProducibleFold s ft f := by
  intro f hf
  simp only [Abstract.unproducible, List.filter_eq_nil_iff] at h
  have := h f hf
  simp only [Bool.not_eq_true', Bool.not_eq_false] at this
  exact check_sound this

/-- The check lists exactly the fold tests whose events are not producible. -/
theorem mem_unproducible {a : Abstract E} {s : Strength} {ft : Fit} {f : Fold E} :
    f ∈ a.unproducible s ft ↔ f ∈ a.folds ∧ ¬ a.ProducibleFold s ft f := by
  simp only [Abstract.unproducible, List.mem_filter, Bool.not_eq_true', Abstract.ProducibleFold]
  constructor
  · rintro ⟨hf, h⟩
    exact ⟨hf, check_false h⟩
  · rintro ⟨hf, h⟩
    refine ⟨hf, ?_⟩
    cases hc : a.accepts s ft f with
    | false => rfl
    | true => exact absurd (check_sound hc) h

/--
Strong asks more than weak: where every fold test folds at least one event, a strongly
producible fold is weakly producible.
-/
theorem strong_weak {a : Abstract E} {ft : Fit} {f : Fold E} (hne : ∀ g ∈ a.folds, g.events ≠ [])
    (h : a.ProducibleFold .strong ft f) : a.ProducibleFold .weak ft f := by
  refine Producible.mono (fun L d _ hok => ?_) h
  simp only [Abstract.ok, Bool.or_eq_true] at hok ⊢
  rcases hok with hok | hok
  · exact .inl hok
  · refine .inr ?_
    cases hd : d.empty with
    | true => simpa [hd] using hok
    | false =>
      simp only [hd, Bool.false_eq_true, ↓reduceIte, List.any_eq_true, Bool.and_eq_true, beq_iff_eq] at hok
      obtain ⟨g, hg, ⟨_, hev⟩, _⟩ := hok
      have := hne g hg
      rw [hev] at this
      cases L with
      | nil => exact absurd rfl this
      | cons _ _ => rfl

end EmCheck
