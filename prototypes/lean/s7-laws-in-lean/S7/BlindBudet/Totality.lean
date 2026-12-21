import S7.BlindBudet.Properties

/-!
# BlindBudet: where the Lean body and the C# body part ways, proved

Three results that bound how far a theorem about the Lean bodies can be wrong about the C# that runs.

- `throws_iff`: from a well-formed state, the C# throws on exactly the inputs `throwsOn` names. On 19 December
  those were three kinds of input; tonight one is left, and no reachable state offers it (`no_throw_is_reachable`).
  So on a reachable state `decide` is the C# `Result`, with no exception (`decide_is_the_result`).
- `winnerProfit_unit`: the score does not depend on the unit amounts are counted in, which is what lets a C#
  `decimal` be read as an integer count of a common unit.
- `sampleLots_spec`: the sampling of a mini pack keeps its promise for every random source, not only for the fixed
  one of the hand-written C# test.
-/

namespace BlindBudet

/-! ## The inputs on which the C# throws

S2 proved that from a well-formed state the C# `Decide` throws on exactly three kinds of input: a bid or a reveal on
a lot index the deck does not have, and ending an auction that has no player. Tonight the lifecycle answers before a
body is asked, and the lot gate lets an index of the deck through and no other. Under S2's own hypothesis one kind
is left, and no reachable state offers it.

Not modelled, as in S2 (item 7) and S6 (probe 1): a random source that draws outside its bound makes the C#
`SampleLots` throw on the swap, where `swapAt` swaps nothing. The statements below are about the model; read about
the C#, "no throw" assumes a random source inside its contract. -/

/-- From a well-formed state the C# `Decide` throws on exactly these inputs: ending a started auction whose last
lot is resolved and that has no player (`Max` of an empty scoreboard). -/
def throwsOn (state : State) : Command → Prop
  | .EndAuction _ =>
    state.phase = some .started ∧ currentLotResolved state = true ∧ hasNextLot state = false ∧ state.players = []
  | _ => False

theorem Outcome.lift_throws {ρ ε : Type} {f : ρ → Rejection} {g : ε → Event} {o : Outcome ρ ε} {site : String} :
    o.lift f g = .throws site ↔ o = .throws site := by
  cases o <;> simp [Outcome.lift]

theorem openAuction_never_throws (state : State) (hostName packId : String) (context : Context) (site : String) :
    decideOpenAuction state hostName packId context ≠ .throws site := by
  unfold decideOpenAuction
  split <;> simp

theorem joinAuction_never_throws (state : State) (joinCode : Guid) (playerName : String) (context : Context)
    (site : String) : decideJoinAuction state joinCode playerName context ≠ .throws site := by
  unfold decideJoinAuction
  split <;> simp

theorem startAuction_never_throws (state : State) (gameId : Guid) (context : Context) (site : String) :
    decideStartAuction state gameId context ≠ .throws site := by
  unfold decideStartAuction
  split <;> simp

theorem askNextLot_never_throws (state : State) (gameId : Guid) (context : Context) (site : String) :
    decideAskNextLot state gameId context ≠ .throws site := by
  unfold decideAskNextLot
  split <;> (try split) <;> simp

/-- The deck is indexed with the lot a command names only after the lot gate, and the gate lets an index of the
deck through: the `ArgumentOutOfRangeException` of 19 December is dead, for every state. -/
theorem placeBid_never_throws (state : State) (gameId playerId : Guid) (lotIndex amount : Int) (context : Context)
    (site : String) : decidePlaceBid state gameId playerId lotIndex amount context ≠ .throws site := by
  unfold decidePlaceBid
  split
  · simp
  · split
    · simp
    · split
      · simp
      · next hgate =>
        obtain ⟨round, hround⟩ := lotAt?_of_inDeck (isCurrent_iff.mp (lotGate_none hgate).2).2
        simp only [hround]
        split <;> simp

/-- The same for the reveal; and its division by zero is dead while no bid is negative, as S2 proved. -/
theorem revealLot_never_throws {state : State} (hs : state.WF) (gameId : Guid) (lotIndex : Int) (context : Context)
    (site : String) : decideRevealLot state gameId lotIndex context ≠ .throws site := by
  unfold decideRevealLot
  split
  · simp
  · next hgate =>
    obtain ⟨round, hround⟩ := lotAt?_of_inDeck (isCurrent_iff.mp (lotGate_none hgate).2).2
    have hdef := resolve_profit_defined state.players round (hs round (mem_of_lotAt? hround)).bids_nonneg
    simp only [hround]
    split
    · simp
    · cases hprofit : winnerProfit round.lot.trueWorth (resolve state.players round).winningBid
          (resolve state.players round).winnerIds with
      | none => exact absurd hprofit hdef
      | some profitOfWinner => simp

/-- The one throw left in a body: `EndAuction` past its gate, with nobody to rank. -/
theorem endAuction_throws_iff (state : State) (gameId : Guid) (context : Context) :
    (∃ site, decideEndAuction state gameId context = .throws site) ↔
      currentLotResolved state = true ∧ hasNextLot state = false ∧ state.players = [] := by
  constructor
  · rintro ⟨site, h⟩
    unfold decideEndAuction at h
    split at h
    · cases h
    · next hgate =>
      have hgate' : currentLotResolved state = true ∧ hasNextLot state = false := by simpa using hgate
      dsimp only at h
      split at h
      · next hboard => exact ⟨hgate'.1, hgate'.2, by simpa using hboard⟩
      · cases h
  · rintro ⟨hres, hnext, hplayers⟩
    exact ⟨"EndAuction: scoreboard.Max on an empty sequence (InvalidOperationException)",
      by simp [decideEndAuction, hres, hnext, hplayers]⟩

theorem throws_iff {state : State} (hs : state.WF) (command : Command) (context : Context) :
    (∃ site, outcome state command context = .throws site) ↔ throwsOn state command := by
  unfold outcome
  cases hno : Lifecycle.refusal command state.phase with
  | some rejection =>
    have hnot : ¬throwsOn state command := by
      cases command with
      | EndAuction gameId =>
        rintro ⟨hph, -⟩
        rw [hph] at hno
        simp [Lifecycle.refusal] at hno
      | _ => exact id
    simp [hnot]
  | none =>
    cases command with
    | OpenAuction hostName packId =>
      simp [bodyOutcome, Outcome.lift_throws, throwsOn, openAuction_never_throws]
    | JoinAuction joinCode playerName =>
      simp [bodyOutcome, Outcome.lift_throws, throwsOn, joinAuction_never_throws]
    | StartAuction gameId => simp [bodyOutcome, Outcome.lift_throws, throwsOn, startAuction_never_throws]
    | PlaceBid gameId playerId lotIndex amount =>
      simp [bodyOutcome, Outcome.lift_throws, throwsOn, placeBid_never_throws]
    | RevealLot gameId lotIndex => simp [bodyOutcome, Outcome.lift_throws, throwsOn, revealLot_never_throws hs]
    | AskNextLot gameId => simp [bodyOutcome, Outcome.lift_throws, throwsOn, askNextLot_never_throws]
    | EndAuction gameId =>
      have hph := taken_position _ _ hno
      simp [bodyOutcome, Outcome.lift_throws, throwsOn, endAuction_throws_iff, hph]

/-- No reachable state offers that input: an auction that exists has a player. -/
theorem reachable_never_throwsOn {state : State} (hr : Reachable state) (command : Command) :
    ¬throwsOn state command := by
  cases command with
  | EndAuction gameId =>
    rintro ⟨hph, -, -, hplayers⟩
    exact (reachable_played hr).players (by rw [hph]; simp) hplayers
  | _ => exact id

/-- **(P23)** No throw is reachable: on a reachable state, whatever the command and the context, the body does not
throw. Where S2 read "exactly three kinds of input throw", tonight reads "none". -/
theorem no_throw_is_reachable {state : State} (hr : Reachable state) (command : Command) (context : Context)
    (site : String) : outcome state command context ≠ .throws site :=
  fun h => reachable_never_throwsOn hr command ((throws_iff (reachable_wf hr) command context).mp ⟨site, h⟩)

/-- On a reachable state `decide` is the C# `Result`: `ok` for `Ok`, `error` for `Err`. S2 needed the hypothesis
that the input was not one of the kinds that throw. -/
theorem decide_is_the_result {state : State} (hr : Reachable state) (command : Command) (context : Context) :
    (∃ events, outcome state command context = .ok events ∧ decide state command context = .ok events) ∨
    (∃ r, outcome state command context = .rejected r ∧ decide state command context = .error r) := by
  rw [decide_eq_outcome]
  cases ho : outcome state command context with
  | ok events => exact Or.inl ⟨events, rfl, rfl⟩
  | rejected r => exact Or.inr ⟨r, rfl, rfl⟩
  | throws site => exact absurd ho (no_throw_is_reachable hr command context site)

/-- So on a reachable state an accepted `decide` emits at least one event (DESIGN.md, ruling 7): "a throw appends
nothing", which `Outcome.toExcept` CHOSE, is never what `decide` answers there. -/
theorem a_reachable_decision_emits_an_event {state : State} (hr : Reachable state) {command : Command}
    {context : Context} {events : List Event} (h : decide state command context = .ok events) : events ≠ [] := by
  rcases decide_is_the_result hr command context with ⟨es, ho, hd⟩ | ⟨r, _, hd⟩
  · rw [hd] at h
    cases h
    exact an_accepted_decision_emits_an_event ho
  · rw [hd] at h
    cases h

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
