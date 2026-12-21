/-!
# Producible: a history the decisions could have written

A fold test says "these events give this state". Each rule of the dialect checks one hop of
that: the event is folded somewhere, the state has a fold, the phase is pinned by one. No rule
asks whether the list of events could ever have been written, one decision after another,
starting from nothing.

This file says what that property is, gives a check for it, and proves the check right:

- `Producible`: the empty history is producible, and a producible history with the events of
  one more decision after it is producible. It is an inductive proposition, so a history
  that needs itself before it can begin is not producible: no finite derivation reaches it.
- `check`: a search for the decisions that wrote a list, as a function.
- `check_sound`: a list the check accepts is producible.
- `check_complete`: a producible list is accepted, so a list the check rejects is not
  producible.

Nothing here knows what a decision or an event is. `steps` are the decisions, `ok L d` says
whether decision `d` may be taken after history `L`, and `fits d C` says whether the chunk `C`
is what `d` writes. `Abstract.lean` fills the three in for an em document.
-/

namespace EmCheck

variable {E D : Type}

/--
A history is producible: it is empty, or it is a producible history and then one chunk that a
decision allowed there writes.
-/
inductive Producible (steps : List D) (ok : List E → D → Bool) (fits : D → List E → Bool) : List E → Prop where
  | nil : Producible steps ok fits []
  | step {L C : List E} {d : D} (h : Producible steps ok fits L) (hd : d ∈ steps)
      (hok : ok L d = true) (hfits : fits d C = true) : Producible steps ok fits (L ++ C)

/--
With `P` written and `R` still to write: is `R` a chain of chunks, each one fitting a decision
that is allowed where it starts? At most `n` chunks are tried; a list of `n` events needs no more.
-/
def search (steps : List D) (ok : List E → D → Bool) (fits : D → List E → Bool) : Nat → List E → List E → Bool
  | 0, _, R => R.isEmpty
  | n + 1, P, R =>
    R.isEmpty || steps.any fun d => (List.range R.length).any fun k =>
      fits d (R.take (k + 1)) && ok P d && search steps ok fits n (P ++ R.take (k + 1)) (R.drop (k + 1))

/-- The check: can the whole list be written from nothing? -/
def check (steps : List D) (ok : List E → D → Bool) (fits : D → List E → Bool) (L : List E) : Bool :=
  search steps ok fits L.length [] L

/-! ## The check is sound -/

/-- What the search accepts after a producible history is producible together with it. -/
theorem search_sound (steps : List D) (ok : List E → D → Bool) (fits : D → List E → Bool) :
    ∀ (n : Nat) (P R : List E), Producible steps ok fits P → search steps ok fits n P R = true →
      Producible steps ok fits (P ++ R) := by
  intro n
  induction n with
  | zero =>
    intro P R hP h
    simp only [search, List.isEmpty_iff] at h
    subst h
    simpa using hP
  | succ n ih =>
    intro P R hP h
    simp only [search, Bool.or_eq_true, List.isEmpty_iff, List.any_eq_true, Bool.and_eq_true] at h
    rcases h with h | ⟨d, hd, k, _, ⟨hfits, hok⟩, hrest⟩
    · subst h
      simpa using hP
    · have h := ih _ _ (.step hP hd hok hfits) hrest
      rwa [List.append_assoc, List.take_append_drop] at h

/-- A list the check accepts is producible. -/
theorem check_sound {steps : List D} {ok : List E → D → Bool} {fits : D → List E → Bool} {L : List E}
    (h : check steps ok fits L = true) : Producible steps ok fits L := by
  simpa using search_sound steps ok fits L.length [] L .nil h

/-! ## The check is complete -/

/--
The same histories, told from the front: after `P`, the list `R` is a chain of allowed chunks,
none of them empty.
-/
inductive Chain (steps : List D) (ok : List E → D → Bool) (fits : D → List E → Bool) : List E → List E → Prop where
  | nil {P : List E} : Chain steps ok fits P []
  | cons {P C R : List E} {d : D} (hd : d ∈ steps) (hne : C ≠ []) (hok : ok P d = true)
      (hfits : fits d C = true) (h : Chain steps ok fits (P ++ C) R) : Chain steps ok fits P (C ++ R)

/-- A chain with one more allowed chunk after it is a chain. -/
theorem Chain.snoc {steps : List D} {ok : List E → D → Bool} {fits : D → List E → Bool} {C : List E} {d : D}
    (hd : d ∈ steps) (hne : C ≠ []) (hfits : fits d C = true) {P R : List E} (h : Chain steps ok fits P R) :
    ok (P ++ R) d = true → Chain steps ok fits P (R ++ C) := by
  induction h with
  | @nil P =>
    intro hok
    rw [List.append_nil] at hok
    have h := Chain.cons hd hne hok hfits (Chain.nil (P := P ++ C))
    simpa using h
  | @cons P C' R' d' hd' hne' hok' hfits' _ ih =>
    intro hok
    rw [← List.append_assoc] at hok
    have h := Chain.cons hd' hne' hok' hfits' (ih hok)
    rwa [← List.append_assoc] at h

/-- A producible history is a chain from nothing. A step that writes no event changes nothing. -/
theorem Producible.chain {steps : List D} {ok : List E → D → Bool} {fits : D → List E → Bool} {L : List E}
    (h : Producible steps ok fits L) : Chain steps ok fits [] L := by
  induction h with
  | nil => exact .nil
  | @step L C d _ hd hok hfits ih =>
    by_cases hC : C = []
    · subst hC
      simpa using ih
    · exact Chain.snoc hd hC hfits ih (by simpa using hok)

/-- The search accepts a chain, given as many tries as the chain has events. -/
theorem Chain.accepted {steps : List D} {ok : List E → D → Bool} {fits : D → List E → Bool} {P R : List E}
    (h : Chain steps ok fits P R) : ∀ (n : Nat), R.length ≤ n → search steps ok fits n P R = true := by
  induction h with
  | nil =>
    intro n _
    cases n <;> simp [search]
  | @cons P C R d hd hne hok hfits _ ih =>
    intro n hn
    cases C with
    | nil => exact absurd rfl hne
    | cons c cs =>
      have htake : List.take (cs.length + 1) (c :: cs ++ R) = c :: cs := List.take_left' (by simp)
      have hdrop : List.drop (cs.length + 1) (c :: cs ++ R) = R := List.drop_left' (by simp)
      simp only [List.length_append, List.length_cons] at hn
      cases n with
      | zero => omega
      | succ n =>
        simp only [search, Bool.or_eq_true, List.any_eq_true, Bool.and_eq_true, List.mem_range]
        refine .inr ⟨d, hd, cs.length, ?_, ⟨?_, hok⟩, ?_⟩
        · simp only [List.length_append, List.length_cons]
          omega
        · rw [htake]
          exact hfits
        · rw [htake, hdrop]
          exact ih n (by omega)

/-- A producible list is accepted by the check. -/
theorem check_complete {steps : List D} {ok : List E → D → Bool} {fits : D → List E → Bool} {L : List E}
    (h : Producible steps ok fits L) : check steps ok fits L = true :=
  h.chain.accepted L.length (Nat.le_refl _)

/-- The check decides the property. -/
theorem check_iff {steps : List D} {ok : List E → D → Bool} {fits : D → List E → Bool} {L : List E} :
    check steps ok fits L = true ↔ Producible steps ok fits L :=
  ⟨check_sound, check_complete⟩

/-- A list the check rejects is not producible. -/
theorem check_false {steps : List D} {ok : List E → D → Bool} {fits : D → List E → Bool} {L : List E}
    (h : check steps ok fits L = false) : ¬ Producible steps ok fits L := by
  intro hp
  rw [check_complete hp] at h
  cases h

/-- Where more is allowed, more is producible. -/
theorem Producible.mono {steps : List D} {ok ok' : List E → D → Bool} {fits : D → List E → Bool}
    (hle : ∀ (L : List E) (d : D), d ∈ steps → ok L d = true → ok' L d = true) {L : List E}
    (h : Producible steps ok fits L) : Producible steps ok' fits L := by
  induction h with
  | nil => exact .nil
  | step _ hd hok hfits ih => exact .step ih hd (hle _ _ hd hok) hfits

end EmCheck
