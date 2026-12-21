import S8.BlindBudet.Properties

/-!
# BlindBudet: what the declared invariants need that S7 had not proved (P34)

S7's `State.WF` is about one lot at a time and its `State.Played` is about who has bid and what is resolved. The
invariants the corpus fixture declares ask for more: what a REVEALED lot holds (its winners are the ones `resolve`
names, the price paid is the winning bid, a profit is the winner's or nothing), that nothing is held for a lot the
auction has not come to, that the roster has one host and no name twice. `State.Kept` is those facts, proved of
every reachable state by one more induction over `Accepted` (S7's relation of an accepted decision). The one fact
`Accepted` does not carry, that a join brings a new name, is read off the body of `JoinAuction` here.
-/

namespace BlindBudet

/-! ## Lots by index, once more -/

theorem mem_mapLot {lots : List LotRound} {i : Int} {f : LotRound → LotRound} {l' : LotRound}
    (h : l' ∈ mapLot lots i f) : ∃ j l, lotAt? lots j = some l ∧ l' = if j = i then f l else l := by
  obtain ⟨j, hj⟩ := lotAt?_of_mem h
  rw [lotAt?_mapLot] at hj
  cases hl : lotAt? lots j with
  | none => simp [hl] at hj
  | some l => exact ⟨j, l, hl, by simpa [hl] using hj.symm⟩

theorem getElem?_mapLot (lots : List LotRound) (i : Int) (f : LotRound → LotRound) (n : Nat) :
    (mapLot lots i f)[n]? = (lots[n]?).map fun l => if (n : Int) = i then f l else l := by
  simp [mapLot, getElem?_mapLotFrom]

theorem lotAt?_natCast (lots : List LotRound) (n : Nat) : lotAt? lots (n : Int) = lots[n]? := by
  have h0 : ¬((n : Int) < 0) := by omega
  simp [lotAt?, h0]

theorem not_resolved {l : LotRound} (h1 : l.resolved = true) (h2 : l.resolved = false) : False := by
  rw [h2] at h1
  cases h1

/-! ## What a lot holds beside its bids -/

/-- Nothing until the lot is revealed; then what the reveal computed from the bids and the players: the worth of
the card, the winners and the winning bid `resolve` names, a bid from every player, and for every profit entry the
winner's profit or nothing. -/
structure LotRound.Held (players : List Player) (l : LotRound) : Prop where
  fresh : l.resolved = false → l.trueWorth = none ∧ l.winnerIds = [] ∧ l.pricePaid = none ∧ l.profits = []
  revealed : l.resolved = true →
    l.trueWorth = some l.lot.trueWorth ∧ l.winnerIds = (resolve players l).winnerIds ∧
    l.pricePaid = some (resolve players l).winningBid ∧
    (∀ p ∈ players, (l.bids.lookup p.playerId).isSome = true) ∧
    ∃ pw, winnerProfit l.lot.trueWorth (resolve players l).winningBid (resolve players l).winnerIds = some pw ∧
      ∀ kv ∈ l.profits, kv.2 = if (resolve players l).winnerIds.contains kv.1 then pw else 0

/-- A state the reveal, the progression and the lobby keep. -/
structure State.Kept (s : State) : Prop where
  /-- Before the start there is no current lot. -/
  waiting : s.phase = none ∨ s.phase = some .lobby → s.currentLotIndex = -1
  /-- Nothing is bid on, and nothing is revealed of, a lot after the current one. -/
  later : ∀ (n : Nat) (l : LotRound), s.lots[n]? = some l → s.currentLotIndex < n → l.bids = [] ∧ l.resolved = false
  /-- Every lot holds nothing, or what its reveal computed. -/
  held : ∀ l ∈ s.lots, l.Held s.players
  /-- No name is in the roster twice. -/
  names : (s.players.map (·.name)).Nodup
  /-- The host is the first player, and the only host. -/
  host : s.phase ≠ none →
    ∃ h rest, s.players = h :: rest ∧ h.isHost = true ∧ h.playerId = s.hostPlayerId ∧ ∀ q ∈ rest, q.isHost = false

theorem initial_kept : initial.Kept where
  waiting := fun _ => rfl
  later := fun n l hl _ => by simp [initial] at hl
  held := fun l hl => by simp [initial] at hl
  names := by simp [initial]
  host := fun h => absurd rfl h

/-! ## Event by event -/

/-- `AuctionOpened` on a state with no current lot. -/
theorem kept_opened (state : State) (hcur : state.currentLotIndex = -1) (gameId hostPlayerId : Guid)
    (hostName : String) (joinCode : Guid) (packId : String) (lots : List Lot) :
    ({ state with
        gameId := gameId, joinCode := joinCode, packId := packId, hostPlayerId := hostPlayerId
        players := [{ playerId := hostPlayerId, name := hostName, isHost := true }]
        lots := lots.map fun l => { lot := l }
        phase := some .lobby } : State).Kept where
  waiting := fun _ => hcur
  later := fun n l hl _ => by
    obtain ⟨lot, _, rfl⟩ := List.mem_map.mp (List.mem_of_getElem? hl)
    exact ⟨rfl, rfl⟩
  held := fun l hl => by
    obtain ⟨lot, _, rfl⟩ := List.mem_map.mp hl
    exact ⟨fun _ => ⟨rfl, rfl, rfl, rfl⟩, fun h => by simp at h⟩
  names := by simp
  host := fun _ => ⟨_, [], rfl, rfl, rfl, fun q hq => by cases hq⟩

theorem nodup_names_append : ∀ (players : List Player) (player : Player), (players.map (·.name)).Nodup →
    (∀ p ∈ players, p.name ≠ player.name) → ((players ++ [player]).map (·.name)).Nodup
  | [], _, _, _ => by simp
  | x :: xs, player, hn, hnew => by
    simp only [List.map_cons, List.nodup_cons, List.cons_append] at hn ⊢
    refine ⟨?_, nodup_names_append xs player hn.2 (fun p hp => hnew p (List.mem_cons_of_mem _ hp))⟩
    intro hmem
    rcases List.mem_map.mp hmem with ⟨q, hq, hqn⟩
    rcases List.mem_append.mp hq with hq | hq
    · exact hn.1 (List.mem_map.mpr ⟨q, hq, hqn⟩)
    · rw [List.mem_singleton.mp hq] at hqn
      exact hnew x List.mem_cons_self hqn.symm

/-- `PlayerJoined` in the lobby, with a name nobody has: no lot is revealed yet, so nothing depends on the roster. -/
theorem kept_joined {state : State} (h : state.Kept) (hph : state.phase = some .lobby) (player : Player)
    (hhost : player.isHost = false) (hnew : ∀ p ∈ state.players, p.name ≠ player.name) :
    ({ state with players := state.players ++ [player] } : State).Kept where
  waiting := h.waiting
  later := h.later
  held := fun l hl => by
    have hl' : l ∈ state.lots := hl
    obtain ⟨n, hn⟩ := List.getElem?_of_mem hl'
    have hcur := h.waiting (Or.inr hph)
    have hfresh := (h.later n l hn (by omega)).2
    exact ⟨(h.held l hl').fresh, fun hres => (not_resolved hres hfresh).elim⟩
  names := nodup_names_append state.players player h.names hnew
  host := fun hne => by
    obtain ⟨hd, rest, hp, h1, h2, h3⟩ := h.host hne
    refine ⟨hd, rest ++ [player], ?_, h1, h2, ?_⟩
    · show state.players ++ [player] = hd :: (rest ++ [player])
      rw [hp]
      rfl
    · intro q hq
      rcases List.mem_append.mp hq with hq | hq
      · exact h3 q hq
      · rw [List.mem_singleton.mp hq]
        exact hhost

theorem kept_started {state : State} (h : state.Kept) (hph : state.phase = some .lobby) :
    ({ state with currentLotIndex := 0, phase := some .started } : State).Kept where
  waiting := fun hw => by rcases hw with hw | hw <;> simp at hw
  later := fun n l hl hlt => by
    have hlt' : (0 : Int) < (n : Int) := hlt
    have hcur := h.waiting (Or.inr hph)
    exact h.later n l hl (by omega)
  held := h.held
  names := h.names
  host := fun _ => h.host (by rw [hph]; simp)

/-- `BidPlaced`, `LotRevealed` and `RoundScored` rewrite the lot being played. Such a fold keeps a state kept as
long as what it leaves on that lot is held; every other lot is as it was. -/
theorem kept_mapLot {state : State} (h : state.Kept) (i : Int) (hi : i = state.currentLotIndex)
    (f : LotRound → LotRound) {round : LotRound} (hround : lotAt? state.lots i = some round)
    (hf : (f round).Held state.players) :
    ({ state with lots := mapLot state.lots i f } : State).Kept := by
  subst hi
  exact
    { waiting := h.waiting
      later := fun n l' hl' hlt => by
        have hl'' : (mapLot state.lots state.currentLotIndex f)[n]? = some l' := hl'
        have hlt' : state.currentLotIndex < (n : Int) := hlt
        have hne : ¬((n : Int) = state.currentLotIndex) := by omega
        rw [getElem?_mapLot] at hl''
        cases hl0 : state.lots[n]? with
        | none => simp [hl0] at hl''
        | some l =>
          simp [hl0, hne] at hl''
          subst hl''
          exact h.later n l hl0 hlt'
      held := fun l' hl' => by
        obtain ⟨j, l, hl, rfl⟩ := mem_mapLot hl'
        split
        · next hj =>
          subst hj
          rw [hround] at hl
          cases hl
          exact hf
        · exact h.held l (mem_of_lotAt? hl)
      names := h.names
      host := h.host }

theorem kept_next {state : State} (h : state.Kept) (hph : state.phase = some .started) :
    ({ state with currentLotIndex := state.currentLotIndex + 1 } : State).Kept where
  waiting := fun hw => by
    have hw' : state.phase = none ∨ state.phase = some .lobby := hw
    rw [hph] at hw'
    simp at hw'
  later := fun n l hl hlt => by
    have hlt' : state.currentLotIndex + 1 < (n : Int) := hlt
    exact h.later n l hl (by omega)
  held := h.held
  names := h.names
  host := h.host

theorem kept_ended {state : State} (h : state.Kept) (hph : state.phase = some .started)
    (finalScoreboard : List ScoreboardEntry) (winnerIds : List Guid) :
    ({ state with finalScoreboard := finalScoreboard, winnerIds := winnerIds, phase := some .ended } : State).Kept
    where
  waiting := fun hw => by rcases hw with hw | hw <;> simp at hw
  later := h.later
  held := h.held
  names := h.names
  host := fun _ => h.host (by rw [hph]; simp)

/-! ## The reveal: `LotRevealed`, then one `RoundScored` per player -/

/-- The lot being played has been revealed and is being scored: `winners` are its winners and `profit` is what a
winner scores. -/
def Scoring (s : State) (i : Int) (winners : List Guid) (profit : Int) : Prop :=
  ∃ l, lotAt? s.lots i = some l ∧ i = s.currentLotIndex ∧ l.resolved = true ∧
    (resolve s.players l).winnerIds = winners ∧
    winnerProfit l.lot.trueWorth (resolve s.players l).winningBid (resolve s.players l).winnerIds = some profit

/-- One more profit on a revealed lot, the winner's or nothing, leaves it held. -/
theorem held_scored {players : List Player} {l : LotRound} {winners : List Guid} {profit : Int}
    (h : l.Held players) (hres : l.resolved = true) (hw : (resolve players l).winnerIds = winners)
    (hprofit : winnerProfit l.lot.trueWorth (resolve players l).winningBid (resolve players l).winnerIds =
      some profit) (p : Guid) :
    ({ l with profits := upsert p (if winners.contains p then profit else 0) l.profits } : LotRound).Held players
    where
  fresh := fun hr => (not_resolved hres hr).elim
  revealed := fun _ => by
    obtain ⟨h1, h2, h3, h4, pw, hpw, h5⟩ := h.revealed hres
    have heq : pw = profit := Option.some.inj (hpw.symm.trans hprofit)
    refine ⟨h1, h2, h3, h4, profit, hprofit, fun kv hkv => ?_⟩
    rcases mem_upsert hkv with rfl | hkv
    · show (if winners.contains p then profit else 0) =
        if (resolve players l).winnerIds.contains p then profit else 0
      rw [hw]
    · rw [← heq]
      exact h5 kv hkv

theorem scoring_scored {s : State} {i : Int} {winners : List Guid} {profit : Int} (h : Scoring s i winners profit)
    (p : Guid) (v : Int) :
    Scoring ({ s with lots := mapLot s.lots i fun l => { l with profits := upsert p v l.profits } } : State) i
      winners profit := by
  obtain ⟨l, hl, hi, hres, hw, hprofit⟩ := h
  refine ⟨{ l with profits := upsert p v l.profits }, ?_, hi, hres, hw, hprofit⟩
  show lotAt? (mapLot s.lots i _) i = some _
  rw [lotAt?_mapLot, hl]
  simp

/-- The `RoundScored` events of a reveal, folded one by one. -/
theorem kept_foldl_scored (i : Int) (winners : List Guid) (profit : Int) :
    ∀ (events : List RevealLotEvent) (s : State), s.Kept → Scoring s i winners profit →
      (∀ e ∈ events, ∃ g p total, e = .RoundScored g i p (if winners.contains p then profit else 0) total) →
      ((events.map RevealLotEvent.toEvent).foldl evolve s).Kept
  | [], _, h, _, _ => h
  | e :: es, s, h, hsc, hall => by
    obtain ⟨g, p, total, rfl⟩ := hall e List.mem_cons_self
    obtain ⟨l, hl, hi, hres, hw, hprofit⟩ := hsc
    show ((es.map RevealLotEvent.toEvent).foldl evolve
      ({ s with lots := mapLot s.lots i fun l =>
          { l with profits := upsert p (if winners.contains p then profit else 0) l.profits } } : State)).Kept
    exact kept_foldl_scored i winners profit es _
      (kept_mapLot h i hi _ hl (held_scored (h.held l (mem_of_lotAt? hl)) hres hw hprofit p))
      (scoring_scored ⟨l, hl, hi, hres, hw, hprofit⟩ p _)
      (fun e' he' => hall e' (List.mem_cons_of_mem _ he'))

/-- The lot `LotRevealed` has just written is being scored. -/
theorem scoring_revealed {state : State} {i : Int} {round : LotRound} {profit : Int}
    (hi : i = state.currentLotIndex) (hround : lotAt? state.lots i = some round)
    (hprofit : winnerProfit round.lot.trueWorth (resolve state.players round).winningBid
      (resolve state.players round).winnerIds = some profit) :
    Scoring
      ({ state with lots := mapLot state.lots i fun l =>
          { l with
            trueWorth := some round.lot.trueWorth, winnerIds := (resolve state.players round).winnerIds
            pricePaid := some (resolve state.players round).winningBid, resolved := true } } : State)
      i (resolve state.players round).winnerIds profit := by
  refine ⟨{ round with
      trueWorth := some round.lot.trueWorth, winnerIds := (resolve state.players round).winnerIds
      pricePaid := some (resolve state.players round).winningBid, resolved := true }, ?_, hi, rfl, rfl, hprofit⟩
  show lotAt? (mapLot state.lots i _) i = some _
  rw [lotAt?_mapLot, hround]
  simp

/-! ## Every reachable state -/

/-- What `Accepted` does not say of a join: the name is new. Read off the body of `JoinAuction`. -/
theorem join_name_is_new {state : State} {joinCode : Guid} {playerName : String} {context : Context}
    {events : List Event} (h : outcome state (.JoinAuction joinCode playerName) context = .ok events) :
    ∀ p ∈ state.players, p.name ≠ playerName := by
  obtain ⟨_, hbody⟩ := outcome_ok h
  simp only [bodyOutcome] at hbody
  obtain ⟨own, hown, _⟩ := Outcome.lift_ok hbody
  unfold decideJoinAuction at hown
  split at hown
  · cases hown
  · next hno =>
    intro p hp hname
    exact hno (List.any_eq_true.mpr ⟨p, hp, by simpa using hname⟩)

/-- Folding the events of an accepted decision keeps a state kept. -/
theorem outcome_kept {state : State} {command : Command} {context : Context} {events : List Event}
    (hk : state.Kept) (ho : outcome state command context = .ok events) : (events.foldl evolve state).Kept := by
  have hacc := accepted_of_outcome ho
  cases hacc with
  | openAuction hph =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact kept_opened state (hk.waiting (Or.inl hph)) _ _ _ _ _ _
  | joinAuction hph =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact kept_joined (state := state) hk hph _ rfl (join_name_is_new ho)
  | startAuction hph _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact kept_started (state := state) hk hph
  | @placeBid gameId playerId lotIndex amount round _ _ _ hcur hround hres _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact kept_mapLot (state := state) hk lotIndex hcur _ hround
      ⟨fun _ => (hk.held round (mem_of_lotAt? hround)).fresh hres, fun hr => (not_resolved hr hres).elim⟩
  | @revealLot gameId lotIndex round profit _ hcur hround hres hpending hprofit =>
    rw [List.foldl_cons]
    have hall : ∀ p ∈ state.players, (round.bids.lookup p.playerId).isSome = true := by
      simpa [pendingIn] using hpending
    have hnone : round.profits = [] := ((hk.held round (mem_of_lotAt? hround)).fresh hres).2.2.2
    refine kept_foldl_scored lotIndex (resolve state.players round).winnerIds profit _ _
      (kept_mapLot (state := state) hk lotIndex hcur _ hround
        ⟨fun hr => by simp at hr,
         fun _ => ⟨rfl, rfl, rfl, hall, profit, hprofit, fun kv hkv => by
           have hkv' : kv ∈ round.profits := hkv
           rw [hnone] at hkv'
           cases hkv'⟩⟩)
      (scoring_revealed hcur hround hprofit) ?_
    intro e he
    simp only [scoreEvents, List.mem_map] at he
    obtain ⟨p, _, rfl⟩ := he
    exact ⟨_, _, _, rfl⟩
  | askNextLot hph _ _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact kept_next (state := state) hk hph
  | endAuction hph _ _ _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact kept_ended (state := state) hk hph _ _

/-- Every reachable state is kept. -/
theorem reachable_kept {state : State} (h : Reachable state) : state.Kept := by
  induction h with
  | initial => exact initial_kept
  | step _ hd ih =>
    rcases decide_ok hd with ho | rfl
    · exact outcome_kept ih ho
    · exact ih

end BlindBudet
