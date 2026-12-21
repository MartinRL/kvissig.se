import EmCheck.Abstract

/-!
# The ring: a document the linter accepts and no history can begin

`ring/ring.em.yaml` has one command, one event and one state. The only decision test gives the
state with a prop, so it needs something to have happened; the only thing that ever happens is
the event that decision writes. `em lint` (0.5.0, no rule ignored) answers "OK (no issues
found)": the event is folded, the state has a fold, the fold is tagged, the actor is named.

`ring/backwards.em.yaml` is the same idea without the circle: a game is opened, then a guess is
submitted, and one fold test lists the guess before the opening. It lints clean as well.
-/

namespace EmCheck

/-- The one decision test of `ring.em.yaml`: a guess, given a game that is there. -/
def ringStep : Step String := { model := "Game", empty := false, phase := none, emits := ["GuessSubmitted"] }

/-- The one fold test of `ring.em.yaml`: a guess gives a game. -/
def ringFold : Fold String := { model := "Game", phase := none, events := ["GuessSubmitted"] }

/-- `ring.em.yaml`, as far as histories go. -/
def ring : Abstract String where
  steps := [ringStep]
  folds := [ringFold]

/-- The check finds the ring's one fold test. -/
theorem ring_unproducible : ring.unproducible .weak .runs = [ringFold] := by decide

/-- In the ring nothing can ever be written: the only producible history is the empty one. -/
theorem ring_only_nil : ∀ (L : List String),
    Producible (ring.stepsFor "Game") (ring.ok .weak "Game") (fits .runs) L → L = [] := by
  intro L h
  induction h with
  | nil => rfl
  | @step L C d _ hd hok _ ih =>
    subst ih
    have hs : ring.stepsFor "Game" = [ringStep] := by decide
    rw [hs, List.mem_singleton] at hd
    subst hd
    exact absurd hok (by decide)

/-- The history the ring's fold test folds cannot be produced: by the definition itself, without the check. -/
theorem ring_fold_never_producible : ¬ ring.ProducibleFold .weak .runs ringFold := by
  intro h
  have := ring_only_nil _ h
  cases this

/-- The fold test of `backwards.em.yaml` that lists the guess before the opening. -/
def backwardsFold : Fold String := { model := "Game", phase := none, events := ["GuessSubmitted", "GameOpened"] }

/--
`backwards.em.yaml`: opening a game from nothing, a guess in a game that is there, and a fold
test that lists them the wrong way round.
-/
def backwards : Abstract String where
  steps := [{ model := "Game", empty := true, phase := none, emits := ["GameOpened"] },
            { model := "Game", empty := false, phase := none, emits := ["GuessSubmitted"] }]
  folds := [{ model := "Game", phase := none, events := ["GameOpened"] }, backwardsFold]

/-- The check finds the fold test that lists the guess first, and not the other. -/
theorem backwards_unproducible : backwards.unproducible .weak .runs = [backwardsFold] := by decide

/-- A guess before the game is opened is not a history: here by the check, which is complete. -/
theorem backwards_never_producible : ¬ backwards.ProducibleFold .weak .runs backwardsFold :=
  (mem_unproducible.mp (by rw [backwards_unproducible]; exact List.mem_singleton.mpr rfl)).2

/-- The right way round is a history. -/
theorem forwards_producible :
    Producible (backwards.stepsFor "Game") (backwards.ok .weak "Game") (fits .runs) ["GameOpened", "GuessSubmitted"] :=
  check_sound (by decide)

end EmCheck
