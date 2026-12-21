import S8.BlindBudet.Kept

/-!
# BlindBudet: who wins an ended auction (P34, row 16 of the corpus)

"The winners are exactly the players at the best total, and there is one." S7's relation of an accepted
decision, `Accepted`, leaves the scoreboard and the winners of `AuctionEnded` open (it was written for the gates),
so this is the second place where the body has to be opened again: `end_auction_events` reads what `EndAuction`
emits off `decideEndAuction`. The rest is a fold of `max` and membership in a filter.
-/

namespace BlindBudet

/-- The scoreboard `EndAuction` builds: every player with their total, in the order of the players. -/
def scoreboardOf (state : State) : List ScoreboardEntry :=
  state.players.map fun p => ScoreboardEntry.mk p.playerId p.name (totalScore state p.playerId)

/-- The highest total of a scoreboard, as `EndAuction` computes it: a fold of `max`. It is at least the first
total and every other, and it is one of them. -/
theorem foldl_max_spec : ∀ (rest : List ScoreboardEntry) (init : Int),
    init ≤ rest.foldl (fun m e => max m e.totalScore) init ∧
    (∀ e ∈ rest, e.totalScore ≤ rest.foldl (fun m e => max m e.totalScore) init) ∧
    (rest.foldl (fun m e => max m e.totalScore) init = init ∨
      ∃ e ∈ rest, rest.foldl (fun m e => max m e.totalScore) init = e.totalScore)
  | [], init => ⟨Int.le_refl _, fun e he => (by cases he), Or.inl rfl⟩
  | x :: xs, init => by
    obtain ⟨h1, h2, h3⟩ := foldl_max_spec xs (max init x.totalScore)
    simp only [List.foldl_cons]
    refine ⟨Int.le_trans (Int.le_max_left _ _) h1, fun e he => ?_, ?_⟩
    · rcases List.mem_cons.mp he with heq | he
      · rw [heq]
        exact Int.le_trans (Int.le_max_right _ _) h1
      · exact h2 e he
    · rcases h3 with h3 | ⟨e, he, h3⟩
      · rcases Int.le_total init x.totalScore with hle | hle
        · exact Or.inr ⟨x, List.mem_cons_self, by rw [h3, Int.max_eq_right hle]⟩
        · exact Or.inl (by rw [h3, Int.max_eq_left hle])
      · exact Or.inr ⟨e, List.mem_cons_of_mem _ he, h3⟩

/-- What `EndAuction` emits, read off its body: the scoreboard is the players with their totals, and the winners
are the entries at its highest total. -/
theorem end_auction_events {state : State} {gameId : Guid} {context : Context} {events : List Event}
    (h : outcome state (.EndAuction gameId) context = .ok events) :
    ∃ first rest, scoreboardOf state = first :: rest ∧
      events = [.AuctionEnded state.gameId (scoreboardOf state)
        (((scoreboardOf state).filter fun e =>
          e.totalScore == rest.foldl (fun m e => max m e.totalScore) first.totalScore).map (·.playerId))
        context.now] := by
  obtain ⟨_, hbody⟩ := outcome_ok h
  simp only [bodyOutcome] at hbody
  obtain ⟨own, hown, rfl⟩ := Outcome.lift_ok hbody
  unfold decideEndAuction at hown
  split at hown
  · cases hown
  · dsimp only at hown
    split at hown
    · cases hown
    · next first rest hboard =>
      cases hown
      exact ⟨first, rest, hboard, rfl⟩

/-- The winners of an ended auction are exactly the players at the best total, and there is one. -/
structure State.Won (s : State) : Prop where
  nonempty : 0 < s.winnerIds.length
  players : ∀ w ∈ s.winnerIds, ∃ p ∈ s.players, p.playerId = w
  best : ∀ p ∈ s.players, p.playerId ∈ s.winnerIds →
    ∀ q ∈ s.players, totalScore s q.playerId ≤ totalScore s p.playerId
  all : ∀ p ∈ s.players, (∀ q ∈ s.players, totalScore s q.playerId ≤ totalScore s p.playerId) →
    p.playerId ∈ s.winnerIds

/-- `AuctionEnded` with the scoreboard and the winners `EndAuction` computes. -/
theorem won_ended (state : State) {first : ScoreboardEntry} {rest : List ScoreboardEntry}
    (hboard : scoreboardOf state = first :: rest) :
    ({ state with
        finalScoreboard := scoreboardOf state
        winnerIds := ((scoreboardOf state).filter fun e =>
          e.totalScore == rest.foldl (fun m e => max m e.totalScore) first.totalScore).map (·.playerId)
        phase := some .ended } : State).Won := by
  obtain ⟨h1, h2, h3⟩ := foldl_max_spec rest first.totalScore
  -- Every entry is at most the highest total, and some entry is at it.
  have hle : ∀ e ∈ scoreboardOf state,
      e.totalScore ≤ rest.foldl (fun m e => max m e.totalScore) first.totalScore := by
    intro e he
    rw [hboard] at he
    rcases List.mem_cons.mp he with heq | he
    · rw [heq]
      exact h1
    · exact h2 e he
  have htop : ∃ e ∈ scoreboardOf state,
      e.totalScore = rest.foldl (fun m e => max m e.totalScore) first.totalScore := by
    rcases h3 with h3 | ⟨e, he, h3⟩
    · exact ⟨first, by rw [hboard]; exact List.mem_cons_self, h3.symm⟩
    · exact ⟨e, by rw [hboard]; exact List.mem_cons_of_mem _ he, h3.symm⟩
  -- An entry of the scoreboard is a player with their total, and every player has one.
  have hentry : ∀ e ∈ scoreboardOf state,
      ∃ p ∈ state.players, e.playerId = p.playerId ∧ e.totalScore = totalScore state p.playerId := by
    intro e he
    obtain ⟨p, hp, rfl⟩ := List.mem_map.mp he
    exact ⟨p, hp, rfl, rfl⟩
  have hmem : ∀ p ∈ state.players,
      ScoreboardEntry.mk p.playerId p.name (totalScore state p.playerId) ∈ scoreboardOf state :=
    fun p hp => List.mem_map.mpr ⟨p, hp, rfl⟩
  -- Who is among the winners.
  have hwin : ∀ w, w ∈ ((scoreboardOf state).filter fun e =>
        e.totalScore == rest.foldl (fun m e => max m e.totalScore) first.totalScore).map (·.playerId) ↔
      ∃ e ∈ scoreboardOf state,
        e.totalScore = rest.foldl (fun m e => max m e.totalScore) first.totalScore ∧ e.playerId = w := by
    intro w
    simp only [List.mem_map, List.mem_filter, beq_iff_eq]
    constructor
    · rintro ⟨e, ⟨he, htot⟩, rfl⟩
      exact ⟨e, he, htot, rfl⟩
    · rintro ⟨e, he, htot, rfl⟩
      exact ⟨e, ⟨he, htot⟩, rfl⟩
  exact
    { nonempty := by
        obtain ⟨e, he, htot⟩ := htop
        exact List.length_pos_of_mem ((hwin e.playerId).mpr ⟨e, he, htot, rfl⟩)
      players := fun w hw => by
        obtain ⟨e, he, _, rfl⟩ := (hwin w).mp hw
        obtain ⟨p, hp, hid, _⟩ := hentry e he
        exact ⟨p, hp, hid.symm⟩
      best := fun p _ hw q hq => by
        obtain ⟨e, he, htot, hid⟩ := (hwin p.playerId).mp hw
        obtain ⟨p', _, hid', htot'⟩ := hentry e he
        have hp : totalScore state p.playerId =
            rest.foldl (fun m e => max m e.totalScore) first.totalScore := by
          rw [← hid, hid', ← htot', htot]
        have hq' : totalScore state q.playerId ≤
            rest.foldl (fun m e => max m e.totalScore) first.totalScore := hle _ (hmem q hq)
        show totalScore state q.playerId ≤ totalScore state p.playerId
        rw [hp]
        exact hq'
      all := fun p hp hbest => by
        refine (hwin p.playerId).mpr ⟨_, hmem p hp, ?_, rfl⟩
        obtain ⟨e, he, htot⟩ := htop
        obtain ⟨q, hq, _, htot'⟩ := hentry e he
        have hqp : totalScore state q.playerId ≤ totalScore state p.playerId := hbest q hq
        have hpm : totalScore state p.playerId ≤
            rest.foldl (fun m e => max m e.totalScore) first.totalScore := hle _ (hmem p hp)
        show totalScore state p.playerId = rest.foldl (fun m e => max m e.totalScore) first.totalScore
        omega }

/-! ## Every reachable state that is ended -/

theorem after_scored (p : Option AuctionPhase) :
    ∀ (scores : List RevealLotEvent), (scores.map RevealLotEvent.toEvent).foldl Lifecycle.after p = p
  | [] => rfl
  | e :: es => by
    cases e <;> exact after_scored p es

/-- The events of a reveal leave the phase where it was: none of them enters one. Read off the generated law
`Lifecycle.phase_after_all`, with no fold of a body. -/
theorem phase_after_reveal (state : State) (gameId : Guid) (lotIndex : Int) (trueWorth : Int)
    (winnerIds : List Guid) (pricePaid : Int) (scores : List RevealLotEvent) :
    ((Event.LotRevealed gameId lotIndex trueWorth winnerIds pricePaid ::
      scores.map RevealLotEvent.toEvent).foldl evolve state).phase = state.phase := by
  have h : ((Event.LotRevealed gameId lotIndex trueWorth winnerIds pricePaid ::
        scores.map RevealLotEvent.toEvent).foldl evolve state).phase =
      (Event.LotRevealed gameId lotIndex trueWorth winnerIds pricePaid ::
        scores.map RevealLotEvent.toEvent).foldl Lifecycle.after state.phase :=
    Lifecycle.phase_after_all bodies _ state
  rw [h]
  exact after_scored state.phase scores

/-- An accepted decision that ends the auction leaves its winners right; no other leaves it ended. -/
theorem outcome_won {state : State} {command : Command} {context : Context} {events : List Event}
    (ho : outcome state command context = .ok events) :
    (events.foldl evolve state).phase = some .ended → (events.foldl evolve state).Won := by
  have hacc := accepted_of_outcome ho
  cases hacc with
  | openAuction _ =>
    intro h
    have h' : (some AuctionPhase.lobby : Option AuctionPhase) = some .ended := h
    cases h'
  | joinAuction hph =>
    intro h
    have h' : state.phase = some .ended := h
    rw [hph] at h'
    cases h'
  | startAuction _ _ =>
    intro h
    have h' : (some AuctionPhase.started : Option AuctionPhase) = some .ended := h
    cases h'
  | placeBid hph _ _ _ _ _ _ =>
    intro h
    have h' : state.phase = some .ended := h
    rw [hph] at h'
    cases h'
  | revealLot hph _ _ _ _ _ =>
    intro h
    have h' : state.phase = some .ended := (phase_after_reveal state _ _ _ _ _ _).symm.trans h
    rw [hph] at h'
    cases h'
  | askNextLot hph _ _ =>
    intro h
    have h' : state.phase = some .ended := h
    rw [hph] at h'
    cases h'
  | endAuction _ _ _ _ =>
    intro _
    obtain ⟨first, rest, hboard, hevents⟩ := end_auction_events ho
    cases hevents
    simp only [List.foldl_cons, List.foldl_nil]
    exact won_ended state hboard

/-- In every reachable state that is ended, the winners are the players at the best total. An ended auction
takes no further decision, so what `EndAuction` left is what stands. -/
theorem reachable_won {state : State} (h : Reachable state) : state.phase = some .ended → state.Won := by
  induction h with
  | initial =>
    intro h
    simp [initial] at h
  | step _ hd _ =>
    rcases decide_ok hd with ho | rfl
    · exact outcome_won ho
    · assumption

end BlindBudet
