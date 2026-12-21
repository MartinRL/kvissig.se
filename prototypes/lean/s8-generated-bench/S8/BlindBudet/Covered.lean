import S8.BlindBudet.Kept

/-!
# BlindBudet: every player has a profit on every revealed lot (P34, row 14 of the corpus)

`State.Kept` is kept event by event, and between two `RoundScored` events of one reveal a resolved lot has no
profit yet for the players still to be scored. So "a profit for every player" is not a fact about every state a
fold passes through; it is a fact about the state after the whole decision. `Covering` is the statement that
holds in between (the players in `todo` have no entry yet on the lot being scored), and the fold over the score
events empties `todo`.

The statement is by the index of a lot and not by membership: two lots of a deck may hold the same.
-/

namespace BlindBudet

theorem mem_keys_upsert_self {α : Type} (k : Guid) (v : α) :
    ∀ (l : List (Guid × α)), k ∈ (upsert k v l).map Prod.fst
  | [] => by simp [upsert]
  | (k', v') :: rest => by
    simp only [upsert]
    split
    · simp
    · simp only [List.map_cons, List.mem_cons]
      exact Or.inr (mem_keys_upsert_self k v rest)

theorem mem_keys_upsert_of_mem {α : Type} (k : Guid) (v : α) {x : Guid} :
    ∀ (l : List (Guid × α)), x ∈ l.map Prod.fst → x ∈ (upsert k v l).map Prod.fst
  | [], h => by simp at h
  | (k', v') :: rest, h => by
    simp only [List.map_cons, List.mem_cons] at h
    simp only [upsert]
    split
    · next hk =>
      simp only [List.map_cons, List.mem_cons]
      rcases h with h | h
      · exact Or.inl (h.trans hk)
      · exact Or.inr h
    · simp only [List.map_cons, List.mem_cons]
      rcases h with h | h
      · exact Or.inl h
      · exact Or.inr (mem_keys_upsert_of_mem k v rest h)

/-- Every player has a profit entry on every revealed lot. -/
def State.Covered (s : State) : Prop :=
  ∀ (j : Int) (l : LotRound), lotAt? s.lots j = some l → l.resolved = true →
    ∀ q ∈ s.players, q.playerId ∈ l.profits.map Prod.fst

/-- The same while lot `i` is being scored: the players in `todo` have no entry on it yet. -/
def Covering (s : State) (i : Int) (todo : List Guid) : Prop :=
  ∀ (j : Int) (l : LotRound), lotAt? s.lots j = some l → l.resolved = true →
    ∀ q ∈ s.players, q.playerId ∈ l.profits.map Prod.fst ∨ (j = i ∧ q.playerId ∈ todo)

theorem covered_of_covering {s : State} {i : Int} (h : Covering s i []) : s.Covered :=
  fun j l hl hres q hq => (h j l hl hres q hq).elim id (fun h' => by cases h'.2)

/-- One `RoundScored` on the lot being scored: its player is done. -/
theorem covering_scored {s : State} {i : Int} {p : Guid} {todo : List Guid} (v : Int)
    (h : Covering s i (p :: todo)) :
    Covering ({ s with lots := mapLot s.lots i fun l => { l with profits := upsert p v l.profits } } : State) i
      todo := by
  intro j l' hl' hres q hq
  have hl'' : lotAt? (mapLot s.lots i fun l => { l with profits := upsert p v l.profits }) j = some l' := hl'
  rw [lotAt?_mapLot] at hl''
  cases hl0 : lotAt? s.lots j with
  | none => simp [hl0] at hl''
  | some l =>
    simp only [hl0, Option.map_some, Option.some.injEq] at hl''
    by_cases hj : j = i
    · rw [ite_eq_left hj] at hl''
      subst hl''
      rcases h j l hl0 hres q hq with hin | ⟨_, htodo⟩
      · exact Or.inl (mem_keys_upsert_of_mem p v l.profits hin)
      · rcases List.mem_cons.mp htodo with heq | htodo
        · exact Or.inl (by rw [heq]; exact mem_keys_upsert_self p v l.profits)
        · exact Or.inr ⟨hj, htodo⟩
    · rw [ite_eq_right hj] at hl''
      subst hl''
      rcases h j l hl0 hres q hq with hin | ⟨hji, _⟩
      · exact Or.inl hin
      · exact absurd hji hj

/-- The player a score event is for. -/
def scored : RevealLotEvent → Guid
  | .RoundScored _ _ playerId _ _ => playerId
  | .LotRevealed .. => default

/-- The `RoundScored` events of a reveal, folded one by one: nobody is left to do. -/
theorem covering_foldl_scored (i : Int) :
    ∀ (events : List RevealLotEvent) (s : State),
      (∀ e ∈ events, ∃ g p v total, e = .RoundScored g i p v total) →
      Covering s i (events.map scored) →
      Covering ((events.map RevealLotEvent.toEvent).foldl evolve s) i []
  | [], _, _, h => h
  | e :: es, s, hall, h => by
    obtain ⟨g, p, v, total, rfl⟩ := hall e List.mem_cons_self
    show Covering ((es.map RevealLotEvent.toEvent).foldl evolve
      ({ s with lots := mapLot s.lots i fun l => { l with profits := upsert p v l.profits } } : State)) i []
    exact covering_foldl_scored i es _ (fun e' he' => hall e' (List.mem_cons_of_mem _ he')) (covering_scored v h)

/-- Folding the events of an accepted decision keeps every revealed lot covered. -/
theorem outcome_covered {state : State} {command : Command} {context : Context} {events : List Event}
    (hk : state.Kept) (hc : state.Covered) (ho : outcome state command context = .ok events) :
    (events.foldl evolve state).Covered := by
  have hacc := accepted_of_outcome ho
  cases hacc with
  | openAuction _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    intro j l hl hres
    have hl' : lotAt? (List.map (fun lot => ({ lot := lot } : LotRound)) _) j = some l := hl
    obtain ⟨lot, _, rfl⟩ := List.mem_map.mp (mem_of_lotAt? hl')
    simp at hres
  | joinAuction hph =>
    simp only [List.foldl_cons, List.foldl_nil]
    intro j l hl hres
    have hl' : lotAt? state.lots j = some l := hl
    obtain ⟨n, hn⟩ := List.getElem?_of_mem (mem_of_lotAt? hl')
    have hcur := hk.waiting (Or.inr hph)
    exact (not_resolved hres (hk.later n l hn (by omega)).2).elim
  | startAuction _ _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact hc
  | @placeBid gameId playerId lotIndex amount round _ _ _ _ _ _ _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    intro j l' hl' hres q hq
    have hl'' : lotAt? (mapLot state.lots lotIndex fun l => { l with bids := upsert playerId amount l.bids }) j =
        some l' := hl'
    rw [lotAt?_mapLot] at hl''
    cases hl0 : lotAt? state.lots j with
    | none => simp [hl0] at hl''
    | some l =>
      simp only [hl0, Option.map_some, Option.some.injEq] at hl''
      by_cases hj : j = lotIndex
      · rw [ite_eq_left hj] at hl''
        subst hl''
        exact hc j l hl0 hres q hq
      · rw [ite_eq_right hj] at hl''
        subst hl''
        exact hc j l hl0 hres q hq
  | @revealLot gameId lotIndex round profit _ _ hround _ _ _ =>
    rw [List.foldl_cons]
    refine covered_of_covering (covering_foldl_scored lotIndex _ _ ?_ ?_)
    · intro e he
      simp only [scoreEvents, List.mem_map] at he
      obtain ⟨p, _, rfl⟩ := he
      exact ⟨_, _, _, _, rfl⟩
    · intro j l' hl' hres q hq
      by_cases hj : j = lotIndex
      · refine Or.inr ⟨hj, ?_⟩
        unfold scoreEvents
        exact List.mem_map.mpr ⟨_, List.mem_map.mpr ⟨q, hq, rfl⟩, rfl⟩
      · have hl'' : lotAt? (mapLot state.lots lotIndex _) j = some l' := hl'
        rw [lotAt?_mapLot] at hl''
        cases hl0 : lotAt? state.lots j with
        | none => simp [hl0] at hl''
        | some l =>
          simp only [hl0, Option.map_some, Option.some.injEq] at hl''
          rw [ite_eq_right hj] at hl''
          subst hl''
          exact Or.inl (hc j l hl0 hres q hq)
  | askNextLot _ _ _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact hc
  | endAuction _ _ _ _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact hc

/-- In every reachable state every revealed lot holds a profit for every player. -/
theorem reachable_covered {state : State} (h : Reachable state) : state.Covered := by
  induction h with
  | initial =>
    intro j l hl
    simp [initial, lotAt?] at hl
  | step hr hd ih =>
    rcases decide_ok hd with ho | rfl
    · exact outcome_covered (reachable_kept hr) ih ho
    · exact ih

end BlindBudet
