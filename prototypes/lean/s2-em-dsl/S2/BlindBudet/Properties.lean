import S2.BlindBudet.Decider

/-!
# BlindBudet: what holds for every input

The spec's tests pin thirty-odd examples. The theorems here are about every state, every bid, every true worth and
every context the types allow, or about every state a game can reach (`Reachable`).

Reading guide: `resolve players round` is the 0-100 rule (who wins a lot, on which bid), `winnerProfit` the score of
a winner, `outcome` is `decide` with the C# throw sites still visible, and `revealLot_ok` says what an accepted
`RevealLot` emits. The numbered theorems are the ones RESULTS.md reports.
-/

namespace BlindBudet

/-! ## Association lists (the C# dictionaries) -/

theorem mem_of_lookup {α : Type} {k : Guid} {v : α} {l : List (Guid × α)} (h : l.lookup k = some v) :
    (k, v) ∈ l := by
  induction l with
  | nil => simp [List.lookup] at h
  | cons kv rest ih =>
    obtain ⟨k', v'⟩ := kv
    simp only [List.lookup] at h
    cases hk : (k == k') with
    | true =>
      simp only [hk] at h
      have hkk : k = k' := by simpa using hk
      cases h
      subst hkk
      exact List.mem_cons_self
    | false =>
      simp only [hk] at h
      exact List.mem_cons_of_mem _ (ih h)

theorem lookup_of_mem_nodup {α : Type} {k : Guid} {v : α} {l : List (Guid × α)}
    (hn : (l.map Prod.fst).Nodup) (hm : (k, v) ∈ l) : l.lookup k = some v := by
  induction l with
  | nil => cases hm
  | cons kv rest ih =>
    obtain ⟨k', v'⟩ := kv
    simp only [List.map_cons, List.nodup_cons] at hn
    simp only [List.lookup]
    rcases List.mem_cons.mp hm with heq | hrest
    · cases heq
      simp
    · have hne : k ≠ k' := by
        intro hkk
        subst hkk
        exact hn.1 (List.mem_map.mpr ⟨(k, v), hrest, rfl⟩)
      have hfalse : (k == k') = false := by simpa using hne
      simp only [hfalse]
      exact ih hn.2 hrest

theorem mem_upsert {α : Type} {k : Guid} {v : α} {l : List (Guid × α)} {x : Guid × α}
    (h : x ∈ upsert k v l) : x = (k, v) ∨ x ∈ l := by
  induction l with
  | nil =>
    simp only [upsert, List.mem_singleton] at h
    exact Or.inl h
  | cons kv rest ih =>
    obtain ⟨k', v'⟩ := kv
    simp only [upsert] at h
    split at h
    · rcases List.mem_cons.mp h with h | h
      · exact Or.inl h
      · exact Or.inr (List.mem_cons_of_mem _ h)
    · rcases List.mem_cons.mp h with h | h
      · exact Or.inr (by rw [h]; exact List.mem_cons_self)
      · rcases ih h with h | h
        · exact Or.inl h
        · exact Or.inr (List.mem_cons_of_mem _ h)

theorem mem_keys_upsert {α : Type} {k : Guid} {v : α} {l : List (Guid × α)} {x : Guid}
    (h : x ∈ (upsert k v l).map Prod.fst) : x = k ∨ x ∈ l.map Prod.fst := by
  rcases List.mem_map.mp h with ⟨kv, hkv, rfl⟩
  rcases mem_upsert hkv with h | h
  · exact Or.inl (by rw [h])
  · exact Or.inr (List.mem_map.mpr ⟨kv, h, rfl⟩)

/-- A dictionary has one entry per key, and `upsert` keeps it so. -/
theorem nodup_keys_upsert {α : Type} {k : Guid} {v : α} {l : List (Guid × α)}
    (hn : (l.map Prod.fst).Nodup) : ((upsert k v l).map Prod.fst).Nodup := by
  induction l with
  | nil => simp [upsert]
  | cons kv rest ih =>
    obtain ⟨k', v'⟩ := kv
    simp only [List.map_cons, List.nodup_cons] at hn
    simp only [upsert]
    split
    · next hk =>
      subst hk
      simp only [List.map_cons, List.nodup_cons]
      exact hn
    · next hk =>
      simp only [List.map_cons, List.nodup_cons]
      refine ⟨?_, ih hn.2⟩
      intro hmem
      rcases mem_keys_upsert hmem with h | h
      · exact hk h
      · exact hn.1 h

/-! ## Lots by index -/

theorem mem_of_lotAt? {lots : List LotRound} {index : Int} {round : LotRound}
    (h : lotAt? lots index = some round) : round ∈ lots := by
  unfold lotAt? at h
  split at h
  · cases h
  · exact List.mem_of_getElem? h

theorem mapLotFrom_forall {P : LotRound → Prop} {f : LotRound → LotRound} {index : Int}
    (hf : ∀ l, P l → P (f l)) :
    ∀ (k : Int) (lots : List LotRound), (∀ l ∈ lots, P l) → ∀ l ∈ mapLotFrom f index k lots, P l
  | _, [], _, l, hl => by simp [mapLotFrom] at hl
  | k, x :: xs, h, l, hl => by
    simp only [mapLotFrom, List.mem_cons] at hl
    rcases hl with hl | hl
    · rw [hl]
      split
      · exact hf x (h x List.mem_cons_self)
      · exact h x List.mem_cons_self
    · exact mapLotFrom_forall hf (k + 1) xs (fun l' hl' => h l' (List.mem_cons_of_mem _ hl')) l hl

/-! ## Rounding -/

theorem roundHalfAway_of_nonneg {n d : Int} (hn : 0 ≤ n) (hd : 0 < d) :
    roundHalfAway n d = (2 * n + d) / (2 * d) := by
  have h1 : (n.natAbs : Int) = n := Int.natAbs_of_nonneg hn
  have h2 : (d.natAbs : Int) = d := Int.natAbs_of_nonneg (Int.le_of_lt hd)
  simp only [roundHalfAway, h1, h2]
  split
  · omega
  · rfl

/-- A ratio between 0 and 100 rounds to an integer between 0 and 100. -/
theorem roundHalfAway_range {n d : Int} (hn : 0 ≤ n) (hd : 0 < d) (hle : n ≤ 100 * d) :
    0 ≤ roundHalfAway n d ∧ roundHalfAway n d ≤ 100 := by
  rw [roundHalfAway_of_nonneg hn hd]
  constructor
  · exact Int.ediv_nonneg (by omega) (by omega)
  · have hlt : (2 * n + d) / (2 * d) < 101 := Int.ediv_lt_of_lt_mul (by omega) (by omega)
    omega

/-! ## The highest valid bid -/

theorem le_maxValue (m : Int) (xs : List (Guid × Int)) : m ≤ maxValue m xs := by
  induction xs generalizing m with
  | nil => exact Int.le_refl m
  | cons kv rest ih =>
    simp only [maxValue]
    have h := ih (max m kv.2)
    omega

theorem mem_le_maxValue (m : Int) (xs : List (Guid × Int)) : ∀ kv ∈ xs, kv.2 ≤ maxValue m xs := by
  induction xs generalizing m with
  | nil => intro kv h; cases h
  | cons x rest ih =>
    intro kv h
    simp only [maxValue]
    rcases List.mem_cons.mp h with h | h
    · rw [h]
      have hle := le_maxValue (max m x.2) rest
      omega
    · exact ih (max m x.2) kv h

theorem maxValue_mem (m : Int) (xs : List (Guid × Int)) :
    maxValue m xs = m ∨ ∃ kv ∈ xs, kv.2 = maxValue m xs := by
  induction xs generalizing m with
  | nil => exact Or.inl rfl
  | cons x rest ih =>
    simp only [maxValue]
    rcases ih (max m x.2) with h | ⟨kv, hkv, h⟩
    · by_cases hm : x.2 ≤ m
      · left
        rw [h]
        omega
      · right
        exact ⟨x, List.mem_cons_self, by rw [h]; omega⟩
    · right
      exact ⟨kv, List.mem_cons_of_mem _ hkv, h⟩

theorem resolve_nil {players : List Player} {round : LotRound}
    (h : validBids round.lot.trueWorth round.bids = []) :
    resolve players round = { winnerIds := [], winningBid := 0 } := by
  unfold resolve
  rw [h]

theorem resolve_cons {players : List Player} {round : LotRound} {kv : Guid × Int} {rest : List (Guid × Int)}
    (h : validBids round.lot.trueWorth round.bids = kv :: rest) :
    resolve players round =
      { winnerIds :=
          (players.filter fun p => round.bids.lookup p.playerId == some (maxValue kv.2 rest)).map (·.playerId)
        winningBid := maxValue kv.2 rest } := by
  unfold resolve
  rw [h]

/-- What `resolve` gives when at least one bid is valid: `wb` is the winning bid. -/
structure Winning (players : List Player) (round : LotRound) (wb : Int) : Prop where
  resolve_eq : resolve players round =
    { winnerIds := (players.filter fun p => round.bids.lookup p.playerId == some wb).map (·.playerId)
      winningBid := wb }
  placed : ∃ k, (k, wb) ∈ round.bids
  valid : wb ≤ round.lot.trueWorth
  highest : ∀ kv ∈ round.bids, kv.2 ≤ round.lot.trueWorth → kv.2 ≤ wb

/-- Either every bid is an overbid, or some bid is the highest valid one. -/
theorem resolve_cases (players : List Player) (round : LotRound) :
    (validBids round.lot.trueWorth round.bids = [] ∧
      resolve players round = { winnerIds := [], winningBid := 0 }) ∨
    ∃ wb, Winning players round wb := by
  cases hv : validBids round.lot.trueWorth round.bids with
  | nil => exact Or.inl ⟨rfl, resolve_nil hv⟩
  | cons kv rest =>
    right
    have hsub : ∀ x, x ∈ kv :: rest → x ∈ round.bids ∧ x.2 ≤ round.lot.trueWorth := by
      intro x hx
      rw [← hv] at hx
      simpa [validBids] using hx
    refine ⟨maxValue kv.2 rest, resolve_cons hv, ?_, ?_, ?_⟩
    · rcases maxValue_mem kv.2 rest with h | ⟨x, hx, h⟩
      · exact ⟨kv.1, by rw [h]; exact (hsub kv List.mem_cons_self).1⟩
      · exact ⟨x.1, by rw [← h]; exact (hsub x (List.mem_cons_of_mem _ hx)).1⟩
    · rcases maxValue_mem kv.2 rest with h | ⟨x, hx, h⟩
      · rw [h]
        exact (hsub kv List.mem_cons_self).2
      · rw [← h]
        exact (hsub x (List.mem_cons_of_mem _ hx)).2
    · intro b hb hvalid
      have hbv : b ∈ kv :: rest := by
        rw [← hv]
        simp [validBids, hb, hvalid]
      rcases List.mem_cons.mp hbv with h | h
      · rw [h]
        exact le_maxValue kv.2 rest
      · exact mem_le_maxValue kv.2 rest b h

theorem mem_winnerIds {players : List Player} {round : LotRound} {wb : Int} (hw : Winning players round wb)
    {w : Guid} :
    w ∈ (resolve players round).winnerIds ↔ ∃ p ∈ players, p.playerId = w ∧ round.bids.lookup w = some wb := by
  rw [hw.resolve_eq]
  simp only [List.mem_map, List.mem_filter, beq_iff_eq]
  constructor
  · rintro ⟨p, ⟨hp, hl⟩, rfl⟩
    exact ⟨p, hp, rfl, hl⟩
  · rintro ⟨p, hp, rfl, hl⟩
    exact ⟨p, ⟨hp, hl⟩, rfl⟩

/-! ## Property 3: the winners share one bid, and it is the highest valid bid -/

/-- **(3a)** Every winner placed the winning bid; the winning bid is not an overbid; no valid bid is higher. -/
theorem winners_share_highest_valid_bid (players : List Player) (round : LotRound) {w : Guid}
    (hw : w ∈ (resolve players round).winnerIds) :
    round.bids.lookup w = some (resolve players round).winningBid ∧
    (resolve players round).winningBid ≤ round.lot.trueWorth ∧
    ∀ kv ∈ round.bids, kv.2 ≤ round.lot.trueWorth → kv.2 ≤ (resolve players round).winningBid := by
  rcases resolve_cases players round with ⟨_, h⟩ | ⟨wb, hwin⟩
  · simp [h] at hw
  · obtain ⟨p, _, _, hl⟩ := (mem_winnerIds hwin).mp hw
    have hwb : (resolve players round).winningBid = wb := by rw [hwin.resolve_eq]
    rw [hwb]
    exact ⟨hl, hwin.valid, hwin.highest⟩

/-- **(3b)** When every bid is an overbid there is no winner, and the price paid is 0. -/
theorem no_winner_of_all_overbid (players : List Player) (round : LotRound)
    (h : ∀ kv ∈ round.bids, round.lot.trueWorth < kv.2) :
    (resolve players round).winnerIds = [] ∧ (resolve players round).winningBid = 0 := by
  have hv : validBids round.lot.trueWorth round.bids = [] := by
    simp only [validBids, List.filter_eq_nil_iff, decide_eq_true_eq]
    intro kv hkv hle
    have hlt := h kv hkv
    omega
  rw [resolve_nil hv]
  exact ⟨rfl, rfl⟩

/-- **(3c)** The converse needs two hypotheses: the bids are a dictionary (one entry per player, which the C#
type enforces and `evolve` preserves), and every bidder is a player (which NOTHING enforces: see
`Counterexamples.lean`, `stranger_outbids_the_room`). Under both, no winner means every bid is an overbid. -/
theorem all_overbid_of_no_winner (players : List Player) (round : LotRound)
    (hkeys : (round.bids.map Prod.fst).Nodup)
    (hplayers : ∀ kv ∈ round.bids, ∃ p ∈ players, p.playerId = kv.1)
    (h : (resolve players round).winnerIds = []) :
    ∀ kv ∈ round.bids, round.lot.trueWorth < kv.2 := by
  rcases resolve_cases players round with ⟨hv, _⟩ | ⟨wb, hwin⟩
  · intro kv hkv
    simp only [validBids, List.filter_eq_nil_iff, decide_eq_true_eq] at hv
    have hnot := hv kv hkv
    omega
  · exfalso
    obtain ⟨k, hk⟩ := hwin.placed
    obtain ⟨p, hp, hpk⟩ := hplayers (k, wb) hk
    have hl : round.bids.lookup k = some wb := lookup_of_mem_nodup hkeys hk
    have hmem : k ∈ (resolve players round).winnerIds := (mem_winnerIds hwin).mpr ⟨p, hp, hpk, hl⟩
    rw [h] at hmem
    cases hmem

/-! ## Property 2: an overbid never wins -/

/-- **(2a)** A player whose bid is above the true worth is not among the winners. No hypothesis. -/
theorem overbid_never_wins (players : List Player) (round : LotRound) {w : Guid} {bid : Int}
    (hbid : round.bids.lookup w = some bid) (hover : round.lot.trueWorth < bid) :
    w ∉ (resolve players round).winnerIds := by
  intro hw
  have h := winners_share_highest_valid_bid players round hw
  rw [hbid] at h
  have heq : bid = (resolve players round).winningBid := Option.some.inj h.1
  have hle := h.2.1
  omega

/-! ## Properties 1 and 4: the score of a winner -/

/-- **(1a)** A winner's profit is within 0..100 when the winning bid is valid and not negative. -/
theorem winnerProfit_range {trueWorth winningBid : Int} {winnerIds : List Guid} {profit : Int}
    (h : winnerProfit trueWorth winningBid winnerIds = some profit)
    (hnonneg : 0 ≤ winningBid) (hvalid : winningBid ≤ trueWorth) : 0 ≤ profit ∧ profit ≤ 100 := by
  unfold winnerProfit at h
  split at h
  · cases h
    exact ⟨by omega, by omega⟩
  · split at h
    · cases h
      exact ⟨by omega, by omega⟩
    · split at h
      · cases h
      · cases h
        exact roundHalfAway_range (by omega) (by omega) (by omega)

/-- **(1b)** Under the 0-100 rule the profit of a lot is within 0..100 as soon as no bid on it is negative. -/
theorem resolve_profit_range (players : List Player) (round : LotRound)
    (hbids : ∀ kv ∈ round.bids, 0 ≤ kv.2) {profit : Int}
    (h : winnerProfit round.lot.trueWorth (resolve players round).winningBid
      (resolve players round).winnerIds = some profit) :
    0 ≤ profit ∧ profit ≤ 100 := by
  rcases resolve_cases players round with ⟨_, hr⟩ | ⟨wb, hwin⟩
  · rw [hr] at h
    simp [winnerProfit] at h
    constructor <;> omega
  · rw [hwin.resolve_eq] at h
    obtain ⟨k, hk⟩ := hwin.placed
    have hnn : 0 ≤ wb := hbids (k, wb) hk
    exact winnerProfit_range h hnn hwin.valid

/-- The division by zero of the C# (`trueWorth = 0` with a winning bid other than 0) cannot happen as soon as no
bid is negative: Lean's `x / 0 = 0` is never what decides a score. -/
theorem resolve_profit_defined (players : List Player) (round : LotRound)
    (hbids : ∀ kv ∈ round.bids, 0 ≤ kv.2) :
    winnerProfit round.lot.trueWorth (resolve players round).winningBid (resolve players round).winnerIds ≠ none := by
  rcases resolve_cases players round with ⟨_, hr⟩ | ⟨wb, hwin⟩
  · rw [hr]
    simp [winnerProfit]
  · rw [hwin.resolve_eq]
    obtain ⟨k, hk⟩ := hwin.placed
    have hnn : 0 ≤ wb := hbids (k, wb) hk
    have hv := hwin.valid
    simp only [winnerProfit]
    split
    · simp
    · split
      · simp
      · split
        · omega
        · simp

/-- **(4a)** A player whose bid equals the true worth wins, the winning bid is the true worth, and a winner scores
exactly 10. No hypothesis beyond being a player. -/
theorem exact_bid_wins (players : List Player) (round : LotRound) {p : Player} (hp : p ∈ players)
    (hbid : round.bids.lookup p.playerId = some round.lot.trueWorth) :
    p.playerId ∈ (resolve players round).winnerIds ∧
    (resolve players round).winningBid = round.lot.trueWorth ∧
    winnerProfit round.lot.trueWorth (resolve players round).winningBid
      (resolve players round).winnerIds = some 10 := by
  have hmem := mem_of_lookup hbid
  rcases resolve_cases players round with ⟨hv, _⟩ | ⟨wb, hwin⟩
  · exfalso
    simp only [validBids, List.filter_eq_nil_iff, decide_eq_true_eq] at hv
    exact hv _ hmem (Int.le_refl _)
  · have h1 : round.lot.trueWorth ≤ wb := hwin.highest _ hmem (Int.le_refl _)
    have h2 := hwin.valid
    have hwb : wb = round.lot.trueWorth := by omega
    have hres : (resolve players round).winningBid = wb := by rw [hwin.resolve_eq]
    have hw : p.playerId ∈ (resolve players round).winnerIds :=
      (mem_winnerIds hwin).mpr ⟨p, hp, rfl, by rw [hwb]; exact hbid⟩
    refine ⟨hw, by rw [hres, hwb], ?_⟩
    have hne : (resolve players round).winnerIds.isEmpty = false := by
      cases hws : (resolve players round).winnerIds with
      | nil =>
        rw [hws] at hw
        cases hw
      | cons _ _ => rfl
    unfold winnerProfit
    simp [hne, hres, hwb]

/-! ## Property 5: totals -/

theorem sum_profits_bounds (playerId : Guid) :
    ∀ (lots : List LotRound), (∀ l ∈ lots, ∀ kv ∈ l.profits, 0 ≤ kv.2 ∧ kv.2 ≤ 100) →
      0 ≤ ((lots.filter (·.resolved)).map fun l => (l.profits.lookup playerId).getD 0).sum ∧
      ((lots.filter (·.resolved)).map fun l => (l.profits.lookup playerId).getD 0).sum ≤ 100 * (lots.length : Int)
  | [], _ => by simp
  | l :: ls, h => by
    have ih := sum_profits_bounds playerId ls (fun l' hl' => h l' (List.mem_cons_of_mem _ hl'))
    have hl : 0 ≤ (l.profits.lookup playerId).getD 0 ∧ (l.profits.lookup playerId).getD 0 ≤ 100 := by
      cases hlk : l.profits.lookup playerId with
      | none => simp
      | some v => simpa using h l List.mem_cons_self (playerId, v) (mem_of_lookup hlk)
    simp only [List.filter_cons]
    split
    · simp only [List.map_cons, List.sum_cons, List.length_cons]
      omega
    · simp only [List.length_cons]
      omega

/-- **(5a)** A total is never negative, and never above 100 per lot, when every stored profit is within 0..100.
The upper bound is what keeps the C# `int` sum away from its overflow. -/
theorem totalScore_bounds {state : State}
    (hprofits : ∀ l ∈ state.lots, ∀ kv ∈ l.profits, 0 ≤ kv.2 ∧ kv.2 ≤ 100) (playerId : Guid) :
    0 ≤ totalScore state playerId ∧ totalScore state playerId ≤ 100 * (state.lots.length : Int) :=
  sum_profits_bounds playerId state.lots hprofits

/-! ## What an accepted decision is -/

/-- `decide` answers `ok events` in two cases only: the C# returned `Ok(events)`, or the C# threw and the events
are none. -/
theorem decide_ok {state : State} {command : Command} {context : Context} {events : List Event}
    (h : decide state command context = .ok events) :
    outcome state command context = .ok events ∨ events = [] := by
  rw [decide_eq_outcome] at h
  cases ho : outcome state command context with
  | ok es =>
    rw [ho] at h
    simp only [Outcome.toExcept] at h
    cases h
    exact Or.inl rfl
  | rejected r =>
    rw [ho] at h
    simp only [Outcome.toExcept] at h
    cases h
  | throws site =>
    rw [ho] at h
    simp only [Outcome.toExcept] at h
    cases h
    exact Or.inr rfl

/-- What an accepted `RevealLot` emits: one `LotRevealed` carrying the resolution, then one `RoundScored` per
player. -/
theorem revealLot_ok {state : State} {gameId : Guid} {lotIndex : Int} {context : Context} {events : List Event}
    (h : outcome state (.RevealLot gameId lotIndex) context = .ok events) :
    ∃ round profitOfWinner,
      lotAt? state.lots lotIndex = some round ∧
      pendingIn state.players round = [] ∧
      round.resolved = false ∧
      winnerProfit round.lot.trueWorth (resolve state.players round).winningBid
        (resolve state.players round).winnerIds = some profitOfWinner ∧
      events =
        .LotRevealed state.gameId lotIndex round.lot.trueWorth (resolve state.players round).winnerIds
          (resolve state.players round).winningBid ::
        scoreEvents state lotIndex (resolve state.players round).winnerIds profitOfWinner := by
  cases hlot : lotAt? state.lots lotIndex with
  | none => simp [outcome, decideRevealLot, hlot] at h
  | some round =>
    by_cases hpend : (pendingIn state.players round).isEmpty = true
    · by_cases hres : round.resolved = true
      · simp [outcome, decideRevealLot, hlot, hpend, hres] at h
      · cases hprofit : winnerProfit round.lot.trueWorth (resolve state.players round).winningBid
            (resolve state.players round).winnerIds with
        | none => simp [outcome, decideRevealLot, hlot, hpend, hres, hprofit] at h
        | some profitOfWinner =>
          have hev : outcome state (.RevealLot gameId lotIndex) context =
              .ok (.LotRevealed state.gameId lotIndex round.lot.trueWorth (resolve state.players round).winnerIds
                  (resolve state.players round).winningBid ::
                scoreEvents state lotIndex (resolve state.players round).winnerIds profitOfWinner) := by
            simp [outcome, decideRevealLot, hlot, hpend, hres, hprofit]
          rw [hev] at h
          cases h
          exact ⟨round, profitOfWinner, rfl, List.isEmpty_iff.mp hpend, by simpa using hres, hprofit, rfl⟩
    · simp [outcome, decideRevealLot, hlot, hpend] at h

/-- The `LotRevealed` of an accepted reveal carries the lot's true worth, the winners and the winning bid. -/
theorem reveal_event_resolution {state : State} {gameId : Guid} {lotIndex : Int} {context : Context}
    {events : List Event} {round : LotRound}
    (h : outcome state (.RevealLot gameId lotIndex) context = .ok events)
    (hlot : lotAt? state.lots lotIndex = some round)
    {g : Guid} {i trueWorth : Int} {winnerIds : List Guid} {pricePaid : Int}
    (he : Event.LotRevealed g i trueWorth winnerIds pricePaid ∈ events) :
    trueWorth = round.lot.trueWorth ∧ winnerIds = (resolve state.players round).winnerIds ∧
    pricePaid = (resolve state.players round).winningBid := by
  obtain ⟨round', pw, hlot', _, _, _, rfl⟩ := revealLot_ok h
  rw [hlot] at hlot'
  cases hlot'
  rcases List.mem_cons.mp he with he | he
  · injection he with _ _ h3 h4 h5
    exact ⟨h3, h4, h5⟩
  · simp only [scoreEvents, List.mem_map] at he
    obtain ⟨p, _, hp⟩ := he
    cases hp

/-- Each `RoundScored` of an accepted reveal: the winners get the winner's profit, everyone else 0, and the total
is the total so far plus that. -/
theorem reveal_event_score {state : State} {gameId : Guid} {lotIndex : Int} {context : Context}
    {events : List Event} {round : LotRound}
    (h : outcome state (.RevealLot gameId lotIndex) context = .ok events)
    (hlot : lotAt? state.lots lotIndex = some round)
    {g : Guid} {i : Int} {playerId : Guid} {profit total : Int}
    (he : Event.RoundScored g i playerId profit total ∈ events) :
    ∃ profitOfWinner,
      winnerProfit round.lot.trueWorth (resolve state.players round).winningBid
        (resolve state.players round).winnerIds = some profitOfWinner ∧
      profit = (if playerId ∈ (resolve state.players round).winnerIds then profitOfWinner else 0) ∧
      total = totalScore state playerId + profit := by
  obtain ⟨round', pw, hlot', _, _, hpw, rfl⟩ := revealLot_ok h
  rw [hlot] at hlot'
  cases hlot'
  rcases List.mem_cons.mp he with he | he
  · cases he
  · simp only [scoreEvents, List.mem_map] at he
    obtain ⟨p, _, hp⟩ := he
    injection hp with _ _ h3 h4 h5
    refine ⟨pw, hpw, ?_, ?_⟩
    · rw [← h4, ← h3]
      simp
    · rw [← h5, ← h4, ← h3]

/-- **(2b)** In an accepted reveal a player who overbid scores 0. No hypothesis on the state. -/
theorem reveal_overbid_scores_zero {state : State} {gameId : Guid} {lotIndex : Int} {context : Context}
    {events : List Event} {round : LotRound}
    (h : outcome state (.RevealLot gameId lotIndex) context = .ok events)
    (hlot : lotAt? state.lots lotIndex = some round)
    {playerId : Guid} {bid : Int} (hbid : round.bids.lookup playerId = some bid)
    (hover : round.lot.trueWorth < bid)
    {g : Guid} {i profit total : Int} (he : Event.RoundScored g i playerId profit total ∈ events) :
    profit = 0 := by
  obtain ⟨pw, _, hprofit, _⟩ := reveal_event_score h hlot he
  rw [hprofit]
  simp [overbid_never_wins state.players round hbid hover]

/-- **(4b)** In an accepted reveal a player whose bid equals the true worth is scored exactly 10. -/
theorem reveal_exact_bid_scores_ten {state : State} {gameId : Guid} {lotIndex : Int} {context : Context}
    {events : List Event} {round : LotRound}
    (h : outcome state (.RevealLot gameId lotIndex) context = .ok events)
    (hlot : lotAt? state.lots lotIndex = some round)
    {p : Player} (hp : p ∈ state.players) (hbid : round.bids.lookup p.playerId = some round.lot.trueWorth) :
    Event.RoundScored state.gameId lotIndex p.playerId 10 (totalScore state p.playerId + 10) ∈ events := by
  obtain ⟨round', pw, hlot', _, _, hpw, rfl⟩ := revealLot_ok h
  rw [hlot] at hlot'
  cases hlot'
  obtain ⟨hw, _, h10⟩ := exact_bid_wins state.players round hp hbid
  rw [h10] at hpw
  cases hpw
  apply List.mem_cons_of_mem
  unfold scoreEvents
  exact List.mem_map.mpr ⟨p, hp, by simp [hw]⟩

/-! ## Property 6: an invariant of every reachable state -/

/-- A lot is well formed: no bid on it is negative, it holds one bid per player (it is a dictionary), and every
profit stored on it is within 0..100. -/
structure LotRound.WF (l : LotRound) : Prop where
  bids_nonneg : ∀ kv ∈ l.bids, 0 ≤ kv.2
  bids_nodup : (l.bids.map Prod.fst).Nodup
  profits_range : ∀ kv ∈ l.profits, 0 ≤ kv.2 ∧ kv.2 ≤ 100

def State.WF (state : State) : Prop :=
  ∀ l ∈ state.lots, l.WF

/-- What `evolve` needs of an event to keep a state well formed. -/
def Event.OK : Event → Prop
  | .BidPlaced _ _ _ amount _ => 0 ≤ amount
  | .RoundScored _ _ _ profit totalScore => 0 ≤ profit ∧ profit ≤ 100 ∧ 0 ≤ totalScore
  | _ => True

theorem initial_wf : initial.WF := by
  intro l hl
  simp [initial] at hl

theorem evolve_wf {state : State} {event : Event} (hs : state.WF) (he : event.OK) : (evolve state event).WF := by
  cases event with
  | AuctionOpened =>
    intro l hl
    simp only [evolve, evolveWith, bodies, evolveAuctionOpened, List.mem_map] at hl
    obtain ⟨lot, _, rfl⟩ := hl
    exact ⟨fun kv h => (by simp at h), (by simp), fun kv h => (by simp at h)⟩
  | PlayerJoined => exact hs
  | AuctionStarted => exact hs
  | NextLotStarted => exact hs
  | AuctionEnded => exact hs
  | BidPlaced =>
    refine mapLotFrom_forall (P := LotRound.WF) ?_ 0 state.lots hs
    intro l hl
    exact
      ⟨fun kv h => by
          rcases mem_upsert h with h | h
          · rw [h]
            exact he
          · exact hl.bids_nonneg kv h,
        nodup_keys_upsert hl.bids_nodup, hl.profits_range⟩
  | LotRevealed =>
    refine mapLotFrom_forall (P := LotRound.WF) ?_ 0 state.lots hs
    intro l hl
    exact ⟨hl.bids_nonneg, hl.bids_nodup, hl.profits_range⟩
  | RoundScored =>
    refine mapLotFrom_forall (P := LotRound.WF) ?_ 0 state.lots hs
    intro l hl
    exact
      ⟨hl.bids_nonneg, hl.bids_nodup, fun kv h => by
          rcases mem_upsert h with h | h
          · rw [h]
            exact ⟨he.1, he.2.1⟩
          · exact hl.profits_range kv h⟩

/-- Whatever the C# returns as `Ok(events)` from a well-formed state is fit to be folded. -/
theorem outcome_events_ok {state : State} {command : Command} {context : Context} {events : List Event}
    (hs : state.WF) (h : outcome state command context = .ok events) : ∀ e ∈ events, e.OK := by
  cases command with
  | OpenAuction hostName packId =>
    simp only [outcome, decideOpenAuction] at h
    split at h
    · cases h
    · cases h
      intro e he
      rw [List.mem_singleton] at he
      rw [he]
      exact trivial
  | JoinAuction joinCode playerName =>
    simp only [outcome, decideJoinAuction] at h
    split at h
    · cases h
    · split at h
      · cases h
      · cases h
        intro e he
        rw [List.mem_singleton] at he
        rw [he]
        exact trivial
    · cases h
  | StartAuction gameId =>
    simp only [outcome, decideStartAuction] at h
    split at h
    · cases h
    · split at h
      · cases h
      · cases h
        intro e he
        rw [List.mem_singleton] at he
        rw [he]
        exact trivial
  | PlaceBid gameId playerId lotIndex amount =>
    simp only [outcome, decidePlaceBid] at h
    split at h
    · cases h
    · split at h
      · cases h
      · split at h
        · cases h
        · split at h
          · cases h
          · split at h
            · cases h
            · cases h
              intro e he
              rw [List.mem_singleton] at he
              rw [he]
              show 0 ≤ amount
              omega
  | RevealLot gameId lotIndex =>
    obtain ⟨round, pw, hlot, _, _, hpw, rfl⟩ := revealLot_ok h
    have hround := hs round (mem_of_lotAt? hlot)
    have hrange := resolve_profit_range state.players round hround.bids_nonneg hpw
    intro e he
    rcases List.mem_cons.mp he with he | he
    · rw [he]
      exact trivial
    · simp only [scoreEvents, List.mem_map] at he
      obtain ⟨p, _, rfl⟩ := he
      have htotal := (totalScore_bounds (fun l hl => (hs l hl).profits_range) p.playerId).1
      simp only [Event.OK]
      split <;> omega
  | AskNextLot gameId =>
    simp only [outcome, decideAskNextLot] at h
    cases h
    intro e he
    rw [List.mem_singleton] at he
    rw [he]
    exact trivial
  | EndAuction gameId =>
    simp only [outcome, decideEndAuction] at h
    split at h
    · cases h
    · cases h
      intro e he
      rw [List.mem_singleton] at he
      rw [he]
      exact trivial

theorem foldl_evolve_wf :
    ∀ (events : List Event) (state : State), state.WF → (∀ e ∈ events, e.OK) → (events.foldl evolve state).WF
  | [], _, hs, _ => hs
  | e :: es, state, hs, he =>
    foldl_evolve_wf es (evolve state e) (evolve_wf hs (he e List.mem_cons_self))
      (fun e' h => he e' (List.mem_cons_of_mem _ h))

/-- The states a game can be in: the empty state, and whatever folding the events of an accepted decision leads
to. Any command, any context (any Guid source, clock, pack catalog and random source), any number of steps. -/
inductive Reachable : State → Prop where
  | initial : Reachable initial
  | step {state : State} {command : Command} {context : Context} {events : List Event} :
      Reachable state → decide state command context = .ok events → Reachable (events.foldl evolve state)

/-- **(6)** Well-formedness is preserved by `evolve` after any accepted `decide`: every reachable state is well
formed. -/
theorem reachable_wf {state : State} (h : Reachable state) : state.WF := by
  induction h with
  | initial => exact initial_wf
  | step _ hd ih =>
    rcases decide_ok hd with ho | rfl
    · exact foldl_evolve_wf _ _ ih (outcome_events_ok ih ho)
    · exact ih

/-- Every event any accepted decision emits from a reachable state is fit to be folded. -/
theorem reachable_events_ok {state : State} {command : Command} {context : Context} {events : List Event}
    (hr : Reachable state) (hd : decide state command context = .ok events) : ∀ e ∈ events, e.OK := by
  rcases decide_ok hd with ho | rfl
  · exact outcome_events_ok (reachable_wf hr) ho
  · intro e he
    cases he

/-- **(1)** In every reachable state, whatever command is accepted, a profit it scores is within 0..100. -/
theorem profit_within_0_100 {state : State} {command : Command} {context : Context} {events : List Event}
    (hr : Reachable state) (hd : decide state command context = .ok events)
    {g : Guid} {i : Int} {playerId : Guid} {profit total : Int}
    (he : Event.RoundScored g i playerId profit total ∈ events) : 0 ≤ profit ∧ profit ≤ 100 :=
  have h := reachable_events_ok hr hd _ he
  ⟨h.1, h.2.1⟩

/-- **(5)** In every reachable state, whatever command is accepted, a total it reports is not negative. -/
theorem totals_never_negative {state : State} {command : Command} {context : Context} {events : List Event}
    (hr : Reachable state) (hd : decide state command context = .ok events)
    {g : Guid} {i : Int} {playerId : Guid} {profit total : Int}
    (he : Event.RoundScored g i playerId profit total ∈ events) : 0 ≤ total :=
  (reachable_events_ok hr hd _ he).2.2

/-- No bid is ever recorded as negative. -/
theorem bids_never_negative {state : State} {command : Command} {context : Context} {events : List Event}
    (hr : Reachable state) (hd : decide state command context = .ok events)
    {g playerId : Guid} {i amount : Int} {bidAt : DateTimeOffset}
    (he : Event.BidPlaced g playerId i amount bidAt ∈ events) : 0 ≤ amount :=
  reachable_events_ok hr hd _ he

/-- On a reachable state the reveal never meets the division by zero of the C#. -/
theorem reachable_profit_defined {state : State} (hr : Reachable state) {round : LotRound}
    (hround : round ∈ state.lots) :
    winnerProfit round.lot.trueWorth (resolve state.players round).winningBid
      (resolve state.players round).winnerIds ≠ none :=
  resolve_profit_defined state.players round (reachable_wf hr round hround).bids_nonneg

/-- On a reachable state a total stays at or below 100 per lot: the C# `int` sum cannot overflow before the deck
holds 21 474 836 lots. -/
theorem reachable_totalScore_bounds {state : State} (hr : Reachable state) (playerId : Guid) :
    0 ≤ totalScore state playerId ∧ totalScore state playerId ≤ 100 * (state.lots.length : Int) :=
  totalScore_bounds (fun l hl => (reachable_wf hr l hl).profits_range) playerId

end BlindBudet
