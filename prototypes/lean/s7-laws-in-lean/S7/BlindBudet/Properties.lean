import S7.BlindBudet.Decider

/-!
# BlindBudet: what holds for every input

The spec's tests pin thirty-odd examples. The theorems here are about every state, every bid, every true worth and
every context the types allow, or about every state a game can reach (`Reachable`).

Reading guide: `resolve players round` is the 0-100 rule (who wins a lot, on which bid), `winnerProfit` the score of
a winner, `outcome` is `decide` with the C# throw sites still visible, and `accepted_of_outcome` says what an
accepted decision is, command by command (the one place where the bodies are opened). The numbered theorems are the
ones RESULTS.md reports; the section "What the gates give" is new in S7.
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

theorem lotAt?_range {lots : List LotRound} {index : Int} {round : LotRound} (h : lotAt? lots index = some round) :
    0 ≤ index ∧ index < lots.length := by
  unfold lotAt? at h
  split at h
  · cases h
  · obtain ⟨hlt, _⟩ := List.getElem?_eq_some_iff.mp h
    omega

theorem lotAt?_of_mem {lots : List LotRound} {round : LotRound} (h : round ∈ lots) :
    ∃ index : Int, lotAt? lots index = some round := by
  obtain ⟨n, hn⟩ := List.getElem?_of_mem h
  refine ⟨(n : Int), ?_⟩
  have h0 : ¬((n : Int) < 0) := by omega
  simpa [lotAt?, h0] using hn

theorem length_mapLotFrom (f : LotRound → LotRound) (index : Int) :
    ∀ (lots : List LotRound) (k : Int), (mapLotFrom f index k lots).length = lots.length
  | [], _ => rfl
  | _ :: ls, k => by simp [mapLotFrom, length_mapLotFrom f index ls (k + 1)]

theorem getElem?_mapLotFrom (f : LotRound → LotRound) (index : Int) :
    ∀ (lots : List LotRound) (k : Int) (n : Nat),
      (mapLotFrom f index k lots)[n]? = (lots[n]?).map fun l => if k + n = index then f l else l
  | [], _, _ => by simp [mapLotFrom]
  | _ :: _, _, 0 => by simp [mapLotFrom]
  | _ :: ls, k, n + 1 => by
    have h : k + 1 + (n : Int) = k + ((n + 1 : Nat) : Int) := by omega
    simp only [mapLotFrom, List.getElem?_cons_succ]
    rw [getElem?_mapLotFrom f index ls (k + 1) n, h]

/-- C# `MapLot` by index: the lot at `index` is rewritten, every other lot is as it was. -/
theorem lotAt?_mapLot (lots : List LotRound) (index : Int) (f : LotRound → LotRound) (j : Int) :
    lotAt? (mapLot lots index f) j = (lotAt? lots j).map fun l => if j = index then f l else l := by
  by_cases h : j < 0
  · simp [lotAt?, h]
  · have hj : (0 : Int) + (j.toNat : Int) = j := by omega
    simp only [lotAt?, mapLot, h, ↓reduceIte, getElem?_mapLotFrom, hj]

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

/-! ## The gates (`State.cs`) -/

theorem isPlayer_iff {state : State} {playerId : Guid} :
    isPlayer state playerId = true ↔ ∃ p ∈ state.players, p.playerId = playerId := by
  simp [isPlayer]

theorem isCurrent_iff {state : State} {i : Int} :
    isCurrent state i = true ↔ i = state.currentLotIndex ∧ inDeck state i = true := by
  simp [isCurrent]

/-- An index inside the deck names a lot: the C# may index the deck with it. -/
theorem lotAt?_of_inDeck {state : State} {i : Int} (h : inDeck state i = true) :
    ∃ round, lotAt? state.lots i = some round := by
  simp only [inDeck, Bool.and_eq_true, decide_eq_true_eq] at h
  have hlt : i.toNat < state.lots.length := by omega
  refine ⟨state.lots[i.toNat], ?_⟩
  have h0 : ¬(i < 0) := by omega
  simp only [lotAt?, h0, ↓reduceIte]
  exact List.getElem?_eq_getElem hlt

/-- What the lot gate lets through: the lot being played, not yet resolved. -/
theorem lotGate_none {ρ : Type} {resolved notCurrent : ρ} {state : State} {lotIndex : Int}
    (h : lotGate resolved notCurrent state lotIndex = none) :
    lotResolved state lotIndex = false ∧ isCurrent state lotIndex = true := by
  unfold lotGate at h
  split at h
  · cases h
  · next hres =>
    split at h
    · next hcur => exact ⟨by simpa using hres, hcur⟩
    · cases h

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

theorem Outcome.lift_ok {ρ ε : Type} {f : ρ → Rejection} {g : ε → Event} {o : Outcome ρ ε} {events : List Event}
    (h : o.lift f g = .ok events) : ∃ own, o = .ok own ∧ events = own.map g := by
  cases o with
  | ok own => exact ⟨own, rfl, by simpa [Outcome.lift] using h.symm⟩
  | rejected rejection => simp [Outcome.lift] at h
  | throws site => simp [Outcome.lift] at h

/-- An accepted decision passed the lifecycle, and its body answered `Ok`. -/
theorem outcome_ok {state : State} {command : Command} {context : Context} {events : List Event}
    (h : outcome state command context = .ok events) :
    Lifecycle.refusal command state.phase = none ∧ bodyOutcome state command context = .ok events := by
  unfold outcome at h
  split at h
  · cases h
  · next hno => exact ⟨hno, h⟩

/-- The one position each command is taken in, read off the generated matrix. -/
theorem taken_position (command : Command) (position : Option AuctionPhase)
    (h : Lifecycle.refusal command position = none) :
    position =
      (match command with
       | .OpenAuction .. => none
       | .JoinAuction .. | .StartAuction .. => some .lobby
       | .PlaceBid .. | .RevealLot .. | .AskNextLot .. | .EndAuction .. => some .started) := by
  cases command <;> (rcases position with _ | phase) <;> (try cases phase) <;> simp [Lifecycle.refusal] at h ⊢

/-- The `RoundScored` events of a reveal, as events of the model: one per player, in the order of the players. -/
theorem mem_scoreEvents {state : State} {lotIndex : Int} {winnerIds : List Guid} {profitOfWinner : Int} {e : Event}
    (h : e ∈ (scoreEvents state lotIndex winnerIds profitOfWinner).map RevealLotEvent.toEvent) :
    ∃ p ∈ state.players, e = .RoundScored state.gameId lotIndex p.playerId
      (if winnerIds.contains p.playerId then profitOfWinner else 0)
      (totalScore state p.playerId + if winnerIds.contains p.playerId then profitOfWinner else 0) := by
  simp only [scoreEvents, List.map_map, List.mem_map] at h
  obtain ⟨p, hp, rfl⟩ := h
  exact ⟨p, hp, rfl⟩

/-- What an accepted decision is, command by command: the position the lifecycle takes it in, what its gates let
through, and what it emits. This is the accept track of `Decider.Impl.cs` as a relation; `accepted_of_outcome` is
the one theorem that opens the bodies, and every invariant below is proved from it. -/
inductive Accepted (state : State) (context : Context) : Command → List Event → Prop where
  | openAuction {hostName packId : String} {lots : List Lot} :
      state.phase = none →
      Accepted state context (.OpenAuction hostName packId)
        [.AuctionOpened (context.newGuid 0) (context.newGuid 1) hostName (context.newGuid 2) packId lots context.now]
  | joinAuction {joinCode : Guid} {playerName : String} :
      state.phase = some .lobby →
      Accepted state context (.JoinAuction joinCode playerName)
        [.PlayerJoined state.gameId (context.newGuid 0) playerName context.now]
  | startAuction {gameId : Guid} :
      state.phase = some .lobby → 2 ≤ state.players.length →
      Accepted state context (.StartAuction gameId)
        [.AuctionStarted state.gameId state.hostPlayerId 0 context.now]
  | placeBid {gameId playerId : Guid} {lotIndex amount : Int} {round : LotRound} :
      state.phase = some .started → isPlayer state playerId = true → 0 ≤ amount →
      lotIndex = state.currentLotIndex → lotAt? state.lots lotIndex = some round → round.resolved = false →
      (round.bids.lookup playerId).isSome = false →
      Accepted state context (.PlaceBid gameId playerId lotIndex amount)
        [.BidPlaced state.gameId playerId lotIndex amount context.now]
  | revealLot {gameId : Guid} {lotIndex : Int} {round : LotRound} {profitOfWinner : Int} :
      state.phase = some .started → lotIndex = state.currentLotIndex → lotAt? state.lots lotIndex = some round →
      round.resolved = false → pendingIn state.players round = [] →
      winnerProfit round.lot.trueWorth (resolve state.players round).winningBid
        (resolve state.players round).winnerIds = some profitOfWinner →
      Accepted state context (.RevealLot gameId lotIndex)
        (.LotRevealed state.gameId lotIndex round.lot.trueWorth (resolve state.players round).winnerIds
            (resolve state.players round).winningBid ::
          (scoreEvents state lotIndex (resolve state.players round).winnerIds profitOfWinner).map
            RevealLotEvent.toEvent)
  | askNextLot {gameId : Guid} :
      state.phase = some .started → currentLotResolved state = true → hasNextLot state = true →
      Accepted state context (.AskNextLot gameId) [.NextLotStarted state.gameId (state.currentLotIndex + 1)]
  | endAuction {gameId : Guid} {scoreboard : List ScoreboardEntry} {winnerIds : List Guid} :
      state.phase = some .started → currentLotResolved state = true → hasNextLot state = false →
      state.players ≠ [] →
      Accepted state context (.EndAuction gameId) [.AuctionEnded state.gameId scoreboard winnerIds context.now]

theorem accepted_of_outcome {state : State} {command : Command} {context : Context} {events : List Event}
    (h : outcome state command context = .ok events) : Accepted state context command events := by
  obtain ⟨hno, hbody⟩ := outcome_ok h
  have hph := taken_position command state.phase hno
  cases command with
  | OpenAuction hostName packId =>
    simp only [bodyOutcome] at hbody
    obtain ⟨own, hown, rfl⟩ := Outcome.lift_ok hbody
    unfold decideOpenAuction at hown
    split at hown
    · cases hown
    · cases hown
      exact .openAuction hph
  | JoinAuction joinCode playerName =>
    simp only [bodyOutcome] at hbody
    obtain ⟨own, hown, rfl⟩ := Outcome.lift_ok hbody
    unfold decideJoinAuction at hown
    split at hown
    · cases hown
    · cases hown
      exact .joinAuction hph
  | StartAuction gameId =>
    simp only [bodyOutcome] at hbody
    obtain ⟨own, hown, rfl⟩ := Outcome.lift_ok hbody
    unfold decideStartAuction at hown
    split at hown
    · cases hown
    · next hlen =>
      cases hown
      exact .startAuction hph (by omega)
  | PlaceBid gameId playerId lotIndex amount =>
    simp only [bodyOutcome] at hbody
    obtain ⟨own, hown, rfl⟩ := Outcome.lift_ok hbody
    unfold decidePlaceBid at hown
    split at hown
    · cases hown
    · next hplayer =>
      split at hown
      · cases hown
      · next hamount =>
        split at hown
        · cases hown
        · next hgate =>
          split at hown
          · cases hown
          · next round hround =>
            split at hown
            · cases hown
            · next hbid =>
              cases hown
              obtain ⟨hres, hcur⟩ := lotGate_none hgate
              exact .placeBid hph (by simpa using hplayer) (by omega) (isCurrent_iff.mp hcur).1 hround
                (by simpa [lotResolved, hround] using hres) (Bool.eq_false_iff.mpr hbid)
  | RevealLot gameId lotIndex =>
    simp only [bodyOutcome] at hbody
    obtain ⟨own, hown, rfl⟩ := Outcome.lift_ok hbody
    unfold decideRevealLot at hown
    split at hown
    · cases hown
    · next hgate =>
      split at hown
      · cases hown
      · next round hround =>
        split at hown
        · cases hown
        · next hpending =>
          dsimp only at hown
          split at hown
          · cases hown
          · next profitOfWinner hprofit =>
            cases hown
            obtain ⟨hres, hcur⟩ := lotGate_none hgate
            exact .revealLot hph (isCurrent_iff.mp hcur).1 hround (by simpa [lotResolved, hround] using hres)
              (by simpa using hpending) hprofit
  | AskNextLot gameId =>
    simp only [bodyOutcome] at hbody
    obtain ⟨own, hown, rfl⟩ := Outcome.lift_ok hbody
    unfold decideAskNextLot at hown
    split at hown
    · cases hown
    · next hres =>
      split at hown
      · cases hown
      · next hnext =>
        cases hown
        exact .askNextLot hph (by simpa using hres) (by simpa using hnext)
  | EndAuction gameId =>
    simp only [bodyOutcome] at hbody
    obtain ⟨own, hown, rfl⟩ := Outcome.lift_ok hbody
    unfold decideEndAuction at hown
    split at hown
    · cases hown
    · next hgate =>
      have hgate' : currentLotResolved state = true ∧ hasNextLot state = false := by simpa using hgate
      dsimp only at hown
      split at hown
      · cases hown
      · next first rest hboard =>
        cases hown
        refine .endAuction hph hgate'.1 hgate'.2 ?_
        intro hnil
        simp [hnil] at hboard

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
        (scoreEvents state lotIndex (resolve state.players round).winnerIds profitOfWinner).map
          RevealLotEvent.toEvent := by
  cases accepted_of_outcome h with
  | revealLot _ _ hround hres hpending hprofit => exact ⟨_, _, hround, hpending, hres, hprofit, rfl⟩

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
  · obtain ⟨p, _, hp⟩ := mem_scoreEvents he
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
  · obtain ⟨p, _, hp⟩ := mem_scoreEvents he
    injection hp with _ _ h3 h4 h5
    subst h3 h4 h5
    exact ⟨pw, hpw, by simp, rfl⟩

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
  simp only [scoreEvents, List.map_map, List.mem_map]
  exact ⟨p, hp, by simp [RevealLotEvent.toEvent, hw]⟩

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
  cases accepted_of_outcome h with
  | placeBid _ _ hamount _ _ _ _ =>
    intro e he
    rw [List.mem_singleton] at he
    rw [he]
    exact hamount
  | revealLot _ _ hround _ _ hprofit =>
    have hrange := resolve_profit_range state.players _ (hs _ (mem_of_lotAt? hround)).bids_nonneg hprofit
    intro e he
    rcases List.mem_cons.mp he with he | he
    · rw [he]
      exact trivial
    · obtain ⟨p, _, rfl⟩ := mem_scoreEvents he
      have htotal := (totalScore_bounds (fun l hl => (hs l hl).profits_range) p.playerId).1
      simp only [Event.OK]
      split <;> omega
  | _ =>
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

/-! ## What the gates give (ADR 023)

`State.WF` above is about one lot at a time. `State.Played` is about the auction: who has bid, which lot is being
played, and what has been resolved. Each field is a property S2 refuted on a reachable state or could not state,
because the guard that makes it true did not exist on 19 December. -/

/-- A state the lifecycle and the gates keep. -/
structure State.Played (state : State) : Prop where
  /-- Every bidder is a player. -/
  bidders : ∀ l ∈ state.lots, ∀ kv ∈ l.bids, ∃ p ∈ state.players, p.playerId = kv.1
  /-- An auction that exists has a player (its host). -/
  players : state.phase ≠ none → state.players ≠ []
  /-- An auction that does not exist has no deck. -/
  fresh : state.phase = none → state.lots = []
  /-- While the auction is played or over, the current lot index is not negative, and inside a deck that has a
  lot. -/
  current : state.phase = some .started ∨ state.phase = some .ended →
    0 ≤ state.currentLotIndex ∧ (state.lots ≠ [] → state.currentLotIndex < state.lots.length)
  /-- Every lot before the current one is resolved. -/
  earlier : state.phase = some .started ∨ state.phase = some .ended →
    ∀ j, 0 ≤ j → j < state.currentLotIndex → lotResolved state j = true
  /-- An ended auction has every lot resolved. -/
  ended : state.phase = some .ended → ∀ l ∈ state.lots, l.resolved = true

theorem initial_played : initial.Played where
  bidders := fun l hl => by simp [initial] at hl
  players := fun h => absurd rfl h
  fresh := fun _ => rfl
  current := fun h => by rcases h with h | h <;> simp [initial] at h
  earlier := fun h => by rcases h with h | h <;> simp [initial] at h
  ended := fun h => by simp [initial] at h

theorem lotResolved_mapLot {state : State} {i j : Int} {f : LotRound → LotRound}
    (hres : ∀ l, l.resolved = true → (f l).resolved = true) (h : lotResolved state j = true) :
    lotResolved ({ state with lots := mapLot state.lots i f } : State) j = true := by
  cases hl : lotAt? state.lots j with
  | none => simp [lotResolved, hl] at h
  | some l =>
    have hl' : l.resolved = true := by simpa [lotResolved, hl] using h
    simp only [lotResolved, lotAt?_mapLot, hl, Option.map_some]
    split
    · exact hres l hl'
    · exact hl'

/-- `BidPlaced`, `LotRevealed` and `RoundScored` rewrite one lot. Such a fold keeps a state played as long as it
keeps the bidders of the lot among the players and does not un-resolve it. -/
theorem played_mapLot {state : State} (h : state.Played) (i : Int) (f : LotRound → LotRound)
    (hbids : ∀ l, (∀ kv ∈ l.bids, ∃ p ∈ state.players, p.playerId = kv.1) →
      ∀ kv ∈ (f l).bids, ∃ p ∈ state.players, p.playerId = kv.1)
    (hres : ∀ l, l.resolved = true → (f l).resolved = true) :
    ({ state with lots := mapLot state.lots i f } : State).Played where
  bidders :=
    mapLotFrom_forall (P := fun l => ∀ kv ∈ l.bids, ∃ p ∈ state.players, p.playerId = kv.1) hbids 0 state.lots
      h.bidders
  players := h.players
  fresh := fun hph => by
    show mapLot state.lots i f = []
    rw [h.fresh hph]
    rfl
  current := fun hph => by
    obtain ⟨h0, hlt⟩ := h.current hph
    refine ⟨h0, fun hne => ?_⟩
    show state.currentLotIndex < (mapLot state.lots i f).length
    rw [mapLot, length_mapLotFrom]
    exact hlt (fun hnil => hne (by show mapLot state.lots i f = []; rw [hnil]; rfl))
  earlier := fun hph j h0 hlt => lotResolved_mapLot hres (h.earlier hph j h0 hlt)
  ended := fun hph => mapLotFrom_forall (P := fun l => l.resolved = true) hres 0 state.lots (h.ended hph)

/-- `AuctionOpened` on any state: one player, a deck nobody has bid on, the lobby. -/
theorem played_opened (state : State) (gameId hostPlayerId : Guid) (hostName : String) (joinCode : Guid)
    (packId : String) (lots : List Lot) :
    ({ state with
        gameId := gameId, joinCode := joinCode, packId := packId, hostPlayerId := hostPlayerId
        players := [{ playerId := hostPlayerId, name := hostName, isHost := true }]
        lots := lots.map fun l => { lot := l }
        phase := some .lobby } : State).Played where
  bidders := fun l hl kv hkv => by
    obtain ⟨lot, _, rfl⟩ := List.mem_map.mp hl
    simp at hkv
  players := fun _ => List.cons_ne_nil _ _
  fresh := fun h => by simp at h
  current := fun h => by simp at h
  earlier := fun h => by simp at h
  ended := fun h => by simp at h

theorem played_joined {state : State} (h : state.Played) (player : Player) :
    ({ state with players := state.players ++ [player] } : State).Played where
  bidders := fun l hl kv hkv => by
    obtain ⟨p, hp, hpk⟩ := h.bidders l hl kv hkv
    exact ⟨p, List.mem_append_left _ hp, hpk⟩
  players := fun _ => by simp
  fresh := h.fresh
  current := h.current
  earlier := h.earlier
  ended := h.ended

theorem played_started {state : State} (h : state.Played) (hph : state.phase = some .lobby) :
    ({ state with currentLotIndex := 0, phase := some .started } : State).Played where
  bidders := h.bidders
  players := fun _ => h.players (by rw [hph]; simp)
  fresh := fun h' => by simp at h'
  current := fun _ =>
    ⟨Int.le_refl 0, fun hne => by
      show (0 : Int) < (state.lots.length : Int)
      have hne2 : state.lots ≠ [] := hne
      have := List.length_pos_iff.mpr hne2
      omega⟩
  earlier := fun _ j h0 hlt => by
    have hlt' : j < (0 : Int) := hlt
    omega
  ended := fun h' => by simp at h'

theorem played_next {state : State} (h : state.Played) (hph : state.phase = some .started)
    (hres : currentLotResolved state = true) (hnext : hasNextLot state = true) :
    ({ state with currentLotIndex := state.currentLotIndex + 1 } : State).Played where
  bidders := h.bidders
  players := h.players
  fresh := h.fresh
  current := fun _ => by
    have h0 := (h.current (Or.inl hph)).1
    have hlt : state.currentLotIndex + 1 < state.lots.length := by simpa [hasNextLot] using hnext
    exact ⟨by show 0 ≤ state.currentLotIndex + 1; omega, fun _ => hlt⟩
  earlier := fun _ j h0 hlt => by
    have hlt' : j < state.currentLotIndex + 1 := hlt
    by_cases hj : j = state.currentLotIndex
    · rw [hj]
      exact hres
    · exact h.earlier (Or.inl hph) j h0 (by omega)
  ended := fun h' => by
    have h2 : state.phase = some .ended := h'
    rw [hph] at h2
    cases h2

theorem played_ended {state : State} (h : state.Played) (hph : state.phase = some .started)
    (hres : currentLotResolved state = true) (hnext : hasNextLot state = false)
    (finalScoreboard : List ScoreboardEntry) (winnerIds : List Guid) :
    ({ state with finalScoreboard := finalScoreboard, winnerIds := winnerIds, phase := some .ended } : State).Played
    where
  bidders := h.bidders
  players := fun _ => h.players (by rw [hph]; simp)
  fresh := fun h' => by simp at h'
  current := fun _ => h.current (Or.inl hph)
  earlier := fun _ => h.earlier (Or.inl hph)
  ended := fun _ l hl => by
    have hl2 : l ∈ state.lots := hl
    obtain ⟨j, hj⟩ := lotAt?_of_mem hl2
    have hrange := lotAt?_range hj
    have hlast : ¬(state.currentLotIndex + 1 < state.lots.length) := by simpa [hasNextLot] using hnext
    have hrj : lotResolved state j = true := by
      by_cases hjc : j = state.currentLotIndex
      · rw [hjc]
        exact hres
      · exact h.earlier (Or.inl hph) j hrange.1 (by omega)
    simpa [lotResolved, hj] using hrj

/-- The `RoundScored` events of a reveal, folded one by one. -/
theorem played_foldl_scored :
    ∀ (events : List RevealLotEvent) (state : State), state.Played →
      (∀ e ∈ events, ∃ g i p profit total, e = .RoundScored g i p profit total) →
      ((events.map RevealLotEvent.toEvent).foldl evolve state).Played
  | [], _, h, _ => h
  | e :: es, state, h, hall => by
    obtain ⟨g, i, p, profit, total, rfl⟩ := hall e List.mem_cons_self
    show ((es.map RevealLotEvent.toEvent).foldl evolve
      ({ state with lots := mapLot state.lots i fun l => { l with profits := upsert p profit l.profits } } :
        State)).Played
    exact played_foldl_scored es _ (played_mapLot h i _ (fun _ hl => hl) (fun _ hl => hl))
      (fun e' he' => hall e' (List.mem_cons_of_mem _ he'))

/-- Folding the events of an accepted decision keeps a state played. -/
theorem accepted_played {state : State} {context : Context} {command : Command} {events : List Event}
    (hs : state.Played) (h : Accepted state context command events) : (events.foldl evolve state).Played := by
  cases h with
  | openAuction _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact played_opened state _ _ _ _ _ _
  | joinAuction _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact played_joined (state := state) hs _
  | startAuction hph _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact played_started (state := state) hs hph
  | placeBid _ hplayer _ _ _ _ _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact played_mapLot (state := state) hs _ _
      (fun l hl kv hkv => by
        rcases mem_upsert hkv with rfl | hkv
        · exact isPlayer_iff.mp hplayer
        · exact hl kv hkv)
      (fun _ hl => hl)
  | revealLot _ _ _ _ _ _ =>
    rw [List.foldl_cons]
    exact played_foldl_scored _ _ (played_mapLot (state := state) hs _ _ (fun _ hl => hl) (fun _ _ => rfl))
      (fun e he => by
        simp only [scoreEvents, List.mem_map] at he
        obtain ⟨p, _, rfl⟩ := he
        exact ⟨_, _, _, _, _, rfl⟩)
  | askNextLot hph hres hnext =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact played_next (state := state) hs hph hres hnext
  | endAuction hph hres hnext _ =>
    simp only [List.foldl_cons, List.foldl_nil]
    exact played_ended (state := state) hs hph hres hnext _ _

/-- Every reachable state is played by the rules. -/
theorem reachable_played {state : State} (h : Reachable state) : state.Played := by
  induction h with
  | initial => exact initial_played
  | step _ hd ih =>
    rcases decide_ok hd with ho | rfl
    · exact accepted_played ih (accepted_of_outcome ho)
    · exact ih

/-- **(P21, 1)** Every bidder is a player, in every lot of every reachable state. S2 refuted this
(`stranger_outbids_the_room`): `PlaceBid` had no membership guard. -/
theorem every_bidder_is_a_player {state : State} (hr : Reachable state) {round : LotRound}
    (hround : round ∈ state.lots) {playerId : Guid} {amount : Int} (hbid : (playerId, amount) ∈ round.bids) :
    ∃ p ∈ state.players, p.playerId = playerId :=
  (reachable_played hr).bidders round hround (playerId, amount) hbid

/-- **(P21, 2)** While an auction is played or over, the current lot index is inside the deck, PROVIDED the deck
has a lot. S2 refuted the property (`lot_index_leaves_the_deck`): `AskNextLot` had no guard. The hypothesis cannot
be dropped: a catalog may hold a pack with no lots (`Counterexamples.an_empty_deck_has_no_current_lot`). -/
theorem current_lot_in_deck {state : State} (hr : Reachable state)
    (hphase : state.phase = some .started ∨ state.phase = some .ended) (hdeck : state.lots ≠ []) :
    inDeck state state.currentLotIndex = true := by
  obtain ⟨h0, hlt⟩ := (reachable_played hr).current hphase
  simp [inDeck, h0, hlt hdeck]

/-- **(P21, 3)** No winner means every bid is an overbid, for every lot of every reachable state. S2 proved this
under two hypotheses (`all_overbid_of_no_winner`) and refuted it without the second one, which is now (P21, 1). -/
theorem no_winner_means_all_overbid {state : State} (hr : Reachable state) {round : LotRound}
    (hround : round ∈ state.lots) (h : (resolve state.players round).winnerIds = []) :
    ∀ kv ∈ round.bids, round.lot.trueWorth < kv.2 :=
  all_overbid_of_no_winner state.players round (reachable_wf hr round hround).bids_nodup
    ((reachable_played hr).bidders round hround) h

/-- A resolved lot is never bid on again: an accepted bid names the lot being played, and that lot is not
resolved. For every state, reachable or not: it is the gate. -/
theorem a_resolved_lot_is_never_bid_on {state : State} {gameId playerId : Guid} {lotIndex amount : Int}
    {context : Context} {events : List Event}
    (h : outcome state (.PlaceBid gameId playerId lotIndex amount) context = .ok events) :
    lotIndex = state.currentLotIndex ∧ lotResolved state lotIndex = false := by
  cases accepted_of_outcome h with
  | placeBid _ _ _ hcur hround hres _ => exact ⟨hcur, by simp [lotResolved, hround, hres]⟩

/-- "Next" never skips an unresolved lot: in a reachable state every lot before the current one is resolved. -/
theorem next_never_skips_a_lot {state : State} (hr : Reachable state)
    (hphase : state.phase = some .started ∨ state.phase = some .ended) {j : Int} (h0 : 0 ≤ j)
    (hlt : j < state.currentLotIndex) : lotResolved state j = true :=
  (reachable_played hr).earlier hphase j h0 hlt

/-- An ended auction has every lot resolved: the scoreboard never misses a lot. -/
theorem an_ended_auction_has_every_lot_resolved {state : State} (hr : Reachable state)
    (hphase : state.phase = some .ended) : ∀ round ∈ state.lots, round.resolved = true :=
  (reachable_played hr).ended hphase

/-- An accepted decision emits at least one event (DESIGN.md, ruling 7). -/
theorem an_accepted_decision_emits_an_event {state : State} {command : Command} {context : Context}
    {events : List Event} (h : outcome state command context = .ok events) : events ≠ [] := by
  cases accepted_of_outcome h <;> simp

/-! ## The lifecycle, for these bodies (P22)

Each of these is a theorem `em_laws` proved for any bodies, applied to `bodies`. Nothing else is done here. -/

/-- **(P22)** The phase never goes backward. -/
theorem phase_never_goes_backward (state : State) (command : Command) (context : Context) (events : List Event)
    (h : decide state command context = .ok events) :
    Lifecycle.rank state.phase ≤ Lifecycle.rank (events.foldl evolve state).phase :=
  Lifecycle.phase_never_backward bodies state command context events h

/-- A command is accepted only in a position of its `during:`. -/
theorem accepted_only_in_during (state : State) (command : Command) (context : Context) (events : List Event)
    (h : decide state command context = .ok events) : Lifecycle.refusal command state.phase = none :=
  Lifecycle.accepted_only_during bodies state command context events h

/-- The phase after an event is the one it enters, or the phase before it. -/
theorem phase_after_event (state : State) (event : Event) :
    (evolve state event).phase = Lifecycle.after state.phase event :=
  Lifecycle.phase_after bodies state event

/-- A lifecycle rejection means the lifecycle refused (DESIGN.md, rule 6). -/
theorem a_lifecycle_rejection_means_the_lifecycle_refused (state : State) (command : Command) (context : Context)
    (rejection : Rejection) (h : decide state command context = .error rejection)
    (hnamed : Lifecycle.names rejection = true) : Lifecycle.refusal command state.phase = some rejection :=
  Lifecycle.named_by_the_guard bodies state command context rejection h hnamed

end BlindBudet
