import S2.BlindBudet.Properties

/-!
# BlindBudet: where the Lean body and the C# body part ways, proved

Three results that bound how far a theorem about the Lean bodies can be wrong about the C# that runs.

- `throws_iff`: from a well-formed state, the C# throws on exactly the inputs `throwsOn` names. On every other
  input it returns a `Result`, and the Lean `outcome` is that result.
- `winnerProfit_unit`: the score does not depend on the unit amounts are counted in, which is what lets a C#
  `decimal` be read as an integer count of a common unit.
- `sampleLots_spec`: the sampling of a mini pack keeps its promise for every random source, not only for the fixed
  one of the hand-written C# test.
-/

namespace BlindBudet

/-! ## The inputs on which the C# throws -/

/-- From a well-formed state the C# `Decide` throws on exactly these inputs: a bid or a reveal on a lot index the
deck does not have, and ending an auction that has no player. -/
def throwsOn (state : State) : Command → Prop
  | .PlaceBid _ _ lotIndex amount =>
    state.phase.isNone = false ∧ ¬amount < 0 ∧ lotAt? state.lots lotIndex = none
  | .RevealLot _ lotIndex => lotAt? state.lots lotIndex = none
  | .EndAuction _ => state.players = []
  | _ => False

theorem throws_iff {state : State} (hs : state.WF) (command : Command) (context : Context) :
    (∃ site, outcome state command context = .throws site) ↔ throwsOn state command := by
  cases command with
  | OpenAuction hostName packId =>
    simp only [throwsOn]
    cases hf : context.findPack packId with
    | none => simp [outcome, decideOpenAuction, hf]
    | some pack => simp [outcome, decideOpenAuction, hf]
  | JoinAuction joinCode playerName =>
    simp only [throwsOn]
    cases hph : state.phase with
    | none => simp [outcome, decideJoinAuction, hph]
    | some ph =>
      by_cases hn : (state.players.any fun p => p.name == playerName) = true <;>
        cases ph <;> simp [outcome, decideJoinAuction, hph, hn]
  | StartAuction gameId =>
    simp only [throwsOn]
    by_cases hp : state.phase.isNone = true
    · simp [outcome, decideStartAuction, hp]
    · by_cases hl : state.players.length < 2
      · simp [outcome, decideStartAuction, hp, hl]
      · simp [outcome, decideStartAuction, hp, hl]
  | PlaceBid gameId playerId lotIndex amount =>
    simp only [throwsOn]
    by_cases hp : state.phase.isNone = true
    · simp [outcome, decidePlaceBid, hp]
    · by_cases ha : amount < 0
      · simp [outcome, decidePlaceBid, hp, ha]
      · cases hl : lotAt? state.lots lotIndex with
        | none => simp [outcome, decidePlaceBid, hp, ha, hl]
        | some round =>
          by_cases hr : round.resolved = true
          · simp [outcome, decidePlaceBid, hp, ha, hl, hr]
          · by_cases hb : (round.bids.lookup playerId).isSome = true
            · simp [outcome, decidePlaceBid, hp, ha, hl, hr, hb]
            · simp [outcome, decidePlaceBid, hp, ha, hl, hr, hb]
  | RevealLot gameId lotIndex =>
    simp only [throwsOn]
    cases hl : lotAt? state.lots lotIndex with
    | none => simp [outcome, decideRevealLot, hl]
    | some round =>
      have hdef := resolve_profit_defined state.players round (hs round (mem_of_lotAt? hl)).bids_nonneg
      by_cases hpend : (pendingIn state.players round).isEmpty = true
      · by_cases hres : round.resolved = true
        · simp [outcome, decideRevealLot, hl, hpend, hres]
        · cases hprofit : winnerProfit round.lot.trueWorth (resolve state.players round).winningBid
              (resolve state.players round).winnerIds with
          | none => exact absurd hprofit hdef
          | some pw => simp [outcome, decideRevealLot, hl, hpend, hres, hprofit]
      · simp [outcome, decideRevealLot, hl, hpend]
  | AskNextLot gameId => simp [outcome, decideAskNextLot, throwsOn]
  | EndAuction gameId =>
    simp only [throwsOn]
    cases hp : state.players with
    | nil => simp [outcome, decideEndAuction, hp]
    | cons p ps => simp [outcome, decideEndAuction, hp]

/-- On a reachable state, away from those inputs, `decide` is the C# `Result`: `ok` for `Ok`, `error` for `Err`. -/
theorem decide_is_the_result {state : State} (hr : Reachable state) {command : Command} (context : Context)
    (hno : ¬throwsOn state command) :
    (∃ events, outcome state command context = .ok events ∧ decide state command context = .ok events) ∨
    (∃ r, outcome state command context = .rejected r ∧ decide state command context = .error r) := by
  rw [decide_eq_outcome]
  cases ho : outcome state command context with
  | ok events => exact Or.inl ⟨events, rfl, rfl⟩
  | rejected r => exact Or.inr ⟨r, rfl, rfl⟩
  | throws site => exact absurd ((throws_iff (reachable_wf hr) command context).mp ⟨site, ho⟩) hno

/-! ## The unit of an amount -/

theorem roundHalfAway_unit {k n d : Int} (hk : 0 < k) (hn : 0 ≤ n) (hd : 0 < d) :
    roundHalfAway (k * n) (k * d) = roundHalfAway n d := by
  rw [roundHalfAway_of_nonneg (Int.mul_nonneg (Int.le_of_lt hk) hn) (Int.mul_pos hk hd),
    roundHalfAway_of_nonneg hn hd]
  have e1 : 2 * (k * n) + k * d = k * (2 * n + d) := by rw [Int.mul_add, Int.mul_left_comm]
  have e2 : 2 * (k * d) = k * (2 * d) := by rw [Int.mul_left_comm]
  rw [e1, e2]
  exact Int.mul_ediv_mul_of_pos _ _ hk

/-- Counting the worth and the winning bid in a unit `k` times finer gives the same profit. So an amount may be
read as an integer count of any unit fine enough for every amount in play: the score cannot tell. -/
theorem winnerProfit_unit {k : Int} (hk : 0 < k) {trueWorth winningBid : Int} (winnerIds : List Guid)
    (hnonneg : 0 ≤ winningBid) (hvalid : winningBid ≤ trueWorth) :
    winnerProfit (k * trueWorth) (k * winningBid) winnerIds = winnerProfit trueWorth winningBid winnerIds := by
  have hk0 : k ≠ 0 := by omega
  unfold winnerProfit
  by_cases he : winnerIds.isEmpty = true
  · simp [he]
  · by_cases hw : winningBid = trueWorth
    · simp [he, hw]
    · have hw' : ¬k * winningBid = k * trueWorth := fun h => hw ((Int.mul_eq_mul_left_iff hk0).mp h)
      have ht : ¬trueWorth = 0 := by omega
      have ht' : ¬k * trueWorth = 0 := by
        intro h
        rcases Int.mul_eq_zero.mp h with h | h
        · exact hk0 h
        · exact ht h
      have e : (k * trueWorth - k * winningBid) * 100 = k * ((trueWorth - winningBid) * 100) := by
        rw [← Int.mul_sub, Int.mul_assoc]
      have hround :=
        roundHalfAway_unit (n := (trueWorth - winningBid) * 100) (d := trueWorth) hk (by omega) (by omega)
      simp [he, hw, hw', ht, ht', e, hround]

/-! ## Sampling a mini pack, for every random source -/

theorem length_swapAt (xs : List Lot) (i j : Nat) : (swapAt xs i j).length = xs.length := by
  unfold swapAt
  split <;> simp

theorem mem_swapAt {xs : List Lot} {i j : Nat} {x : Lot} (h : x ∈ swapAt xs i j) : x ∈ xs := by
  unfold swapAt at h
  split at h
  · next a b ha hb =>
    rcases List.mem_or_eq_of_mem_set h with h | h
    · rcases List.mem_or_eq_of_mem_set h with h | h
      · exact h
      · rw [h]
        exact List.mem_of_getElem? hb
    · rw [h]
      exact List.mem_of_getElem? ha
  · exact h

theorem length_shuffle (next : Nat → Nat → Nat) :
    ∀ (i call : Nat) (xs : List Lot), (shuffle next i call xs).length = xs.length
  | 0, _, _ => rfl
  | i + 1, call, xs => by
    simp only [shuffle]
    rw [length_shuffle next i (call + 1), length_swapAt]

theorem mem_shuffle (next : Nat → Nat → Nat) :
    ∀ (i call : Nat) (xs : List Lot) (x : Lot), x ∈ shuffle next i call xs → x ∈ xs
  | 0, _, _, _, h => h
  | i + 1, call, xs, x, h => by
    simp only [shuffle] at h
    exact mem_swapAt (mem_shuffle next i (call + 1) _ x h)

/-- Whatever the random source draws, a sample has `min count (size of the pool)` lots and each is a lot of the
pool. (Not proved: that no lot of the pool is drawn twice.) -/
theorem sampleLots_spec (pool : List Lot) (count : Nat) (next : Nat → Nat → Nat) :
    (sampleLots pool count next).length = min count pool.length ∧
    ∀ x ∈ sampleLots pool count next, x ∈ pool := by
  unfold sampleLots
  split
  · next h => exact ⟨by omega, fun x hx => hx⟩
  · next h =>
    refine ⟨?_, fun x hx => mem_shuffle next _ _ _ x (List.mem_of_mem_take hx)⟩
    rw [List.length_take, length_shuffle]

end BlindBudet
