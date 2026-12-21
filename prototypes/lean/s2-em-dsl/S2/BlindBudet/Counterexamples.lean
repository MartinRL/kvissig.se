import S2.BlindBudet.Properties
import S2.BlindBudet.Fixtures

/-!
# BlindBudet: what no test pins

Each theorem here is a concrete game, checked by the kernel (`decide`), that shows a behaviour of the bodies no spec
test fixes: an edge case, a refuted property, or an input on which the C# throws. The states are built by playing
commands through `decide` and `evolve` from the empty state, so each one is `Reachable` by construction
(`reachable_play`): they are not hand-made states the decider could never produce.

For each, RESULTS.md says what the C# does on the same input, from reading `Decider.Impl.cs` and the web shell.
-/

namespace BlindBudet

/-- One step of a game: decide, then fold what was decided. A rejection changes nothing. -/
def step (state : State) (cc : Context × Command) : State :=
  match decide state cc.2 cc.1 with
  | .ok events => events.foldl evolve state
  | .error _ => state

/-- A game played from the empty state. -/
def play (script : List (Context × Command)) : State :=
  script.foldl step initial

theorem reachable_step {state : State} (h : Reachable state) (cc : Context × Command) :
    Reachable (step state cc) := by
  unfold step
  split
  · next events hd => exact .step h hd
  · exact h

theorem reachable_foldl_step :
    ∀ (script : List (Context × Command)) (state : State), Reachable state → Reachable (script.foldl step state)
  | [], _, h => h
  | cc :: rest, state, h => reachable_foldl_step rest (step state cc) (reachable_step h cc)

/-- Whatever is played from the empty state is reachable. -/
theorem reachable_play (script : List (Context × Command)) : Reachable (play script) :=
  reachable_foldl_step script initial .initial

namespace Counterexamples

/-- The fixture context, minting different Guids at each step of a script. -/
def contextAt (n : Nat) : Context :=
  { Fixtures.context with newGuid := fun k => ⟨0xc0000000 + 16 * n + k⟩ }

def script (commands : List Command) : List (Context × Command) :=
  commands.zipIdx.map fun ci => (contextAt ci.2, ci.1)

/-- The Guids the script mints: step 0 opens (game, host, join code), step 1 is the join of Nils. -/
def game : Guid := ⟨0xc0000000⟩
def host : Guid := ⟨0xc0000001⟩
def nils : Guid := ⟨0xc0000010⟩

/-- Someone who never joined. -/
def stranger : Guid := ⟨0xbad⟩

/-- Martin opens the two-lot fixture pack (worths 100 and 50), Nils joins, Martin starts. -/
def opening : List Command :=
  [.OpenAuction "Martin" "blindbudet", .JoinAuction default "Nils", .StartAuction game]

/-! ## Refuted: "the winner list is empty exactly when every bid is an overbid" -/

/-- Both players overbid the worth of 100; a stranger bids 95. `PlaceBid` has no guard on membership. -/
def strangerRoom : State :=
  play (script (opening ++ [.PlaceBid game host 0 120, .PlaceBid game nils 0 150, .PlaceBid game stranger 0 95]))

/-- The stranger's bid is accepted, it is the highest valid bid, and the reveal reports NO winner at a price paid
of 95: a valid bid exists, yet the winner list is empty. This is why `all_overbid_of_no_winner` needs the hypothesis
that every bidder is a player, and it refutes the invariant "every bidder is a joined player". -/
theorem stranger_outbids_the_room :
    Reachable strangerRoom ∧
    outcome strangerRoom (.RevealLot game 0) Fixtures.context =
      .ok [.LotRevealed game 0 100 [] 95, .RoundScored game 0 host 0 0, .RoundScored game 0 nils 0 0] :=
  ⟨reachable_play _, by decide⟩

/-- A stranger's bid also takes the win from a player: Nils bids 80 and would win; the stranger's 95 is the
"winning bid", nobody is on it, and Nils scores 0. -/
theorem stranger_takes_the_win_from_a_player :
    outcome
      (play (script (opening ++ [.PlaceBid game host 0 70, .PlaceBid game nils 0 80, .PlaceBid game stranger 0 95])))
      (.RevealLot game 0) Fixtures.context =
      .ok [.LotRevealed game 0 100 [] 95, .RoundScored game 0 host 0 0, .RoundScored game 0 nils 0 0] := by
  decide

/-! ## Refuted: "the current lot index stays in range" -/

/-- `AskNextLot` has no guard at all: asked three times on a two-lot deck, with nothing bid or revealed, it is
accepted each time and leaves the current lot index at 3. -/
theorem lot_index_leaves_the_deck :
    (play (script (opening ++ [.AskNextLot game, .AskNextLot game, .AskNextLot game]))).currentLotIndex = 3 ∧
    (play (script (opening ++ [.AskNextLot game, .AskNextLot game, .AskNextLot game]))).lots.length = 2 := by
  decide

/-- It is accepted on the empty state too: a `NextLotStarted` on a stream that has no auction. -/
theorem ask_next_lot_on_the_empty_state :
    decide initial (.AskNextLot game) Fixtures.context = .ok [.NextLotStarted default 0] := by
  rfl

/-! ## Unpinned: commands in a phase no test covers -/

/-- `StartAuction` checks only "not created" and "two players". Started again on lot 1, it is accepted and rewinds
the game to lot 0. -/
theorem starting_twice_rewinds :
    (play (script (opening ++ [.AskNextLot game]))).currentLotIndex = 1 ∧
    (play (script (opening ++ [.AskNextLot game, .StartAuction game]))).currentLotIndex = 0 := by
  decide

/-- An ended auction can be started again: the phase goes back from ended to started. -/
theorem an_ended_auction_restarts :
    (play (script (opening ++ [.EndAuction game]))).phase = some .ended ∧
    (play (script (opening ++ [.EndAuction game, .StartAuction game]))).phase = some .started := by
  decide

/-- A bid is accepted in the lobby, before the auction starts, and on a lot that is not the current one. -/
theorem bids_before_start_and_on_a_later_lot :
    (decide (play (script [.OpenAuction "Martin" "blindbudet"])) (.PlaceBid game host 1 40) Fixtures.context).isOk =
      true := by
  decide

/-- `JoinAuction` does not read the join code: any code joins (the web shell resolves the code first). -/
theorem join_ignores_the_join_code :
    (decide (play (script [.OpenAuction "Martin" "blindbudet"])) (.JoinAuction stranger "Nils")
      Fixtures.context).isOk = true := by
  decide

/-- `OpenAuction` on a running auction is accepted, and folding it drops the players and every bid. -/
theorem opening_twice_starts_over :
    (play (script (opening ++ [.PlaceBid game host 0 70, .OpenAuction "Sven" "blindbudet"]))).players.length = 1 ∧
    (play (script (opening ++ [.PlaceBid game host 0 70, .OpenAuction "Sven" "blindbudet"]))).phase =
      some .lobby := by
  decide

/-! ## Where the C# throws -/

/-- `EndAuction` on the empty state: the C# takes `Max` of an empty scoreboard and throws. -/
theorem end_auction_without_players_throws :
    outcome initial (.EndAuction game) Fixtures.context =
      .throws "EndAuction: scoreboard.Max on an empty sequence (InvalidOperationException)" ∧
    decide initial (.EndAuction game) Fixtures.context = .ok [] := by
  exact ⟨by decide, rfl⟩

/-- `PlaceBid` with a lot index the deck does not have: the C# indexes the list and throws. -/
theorem bid_on_a_missing_lot_throws :
    outcome (play (script opening)) (.PlaceBid game host 7 40) Fixtures.context =
      .throws "PlaceBid: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)" := by
  decide

/-- `RevealLot` on the empty state does not answer "not found": the C# indexes an empty list and throws. -/
theorem reveal_on_the_empty_state_throws :
    outcome initial (.RevealLot game 0) Fixtures.context =
      .throws "RevealLot: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)" := by
  decide

/-! ## Edge cases of the score -/

/-- A lot worth 0: only a bid of exactly 0 wins, and it scores the flat 10. Any other bid is an overbid. -/
theorem a_lot_worth_nothing :
    resolve [⟨host, "Martin", true⟩] { lot := ⟨"nothing", 0, "kr"⟩, bids := [(host, 0)] } =
      { winnerIds := [host], winningBid := 0 } ∧
    winnerProfit 0 0 [host] = some 10 ∧
    resolve [⟨host, "Martin", true⟩] { lot := ⟨"nothing", 0, "kr"⟩, bids := [(host, 1)] } =
      { winnerIds := [], winningBid := 0 } := by
  decide

/-- A lot with a negative worth (the CSV parser accepts one): no bid a player can place is valid. -/
theorem a_lot_worth_less_than_nothing (players : List Player) (round : LotRound)
    (hworth : round.lot.trueWorth < 0) (hbids : ∀ kv ∈ round.bids, 0 ≤ kv.2) :
    (resolve players round).winnerIds = [] :=
  (no_winner_of_all_overbid players round (fun kv hkv => by have h := hbids kv hkv; omega)).1

/-- A winner can score 0: within half a percent under the worth the profit rounds to 0, the same as a loser, while
an exact bid scores 10 and a bid half a percent under scores 1 (the midpoint goes away from zero). -/
theorem a_winner_can_score_nothing :
    winnerProfit 1000 996 [host] = some 0 ∧ winnerProfit 1000 995 [host] = some 1 ∧
    winnerProfit 1000 1000 [host] = some 10 := by
  decide

/-- Why property (1) needs "no bid is negative": a negative winning bid scores above 100. `PlaceBid` rejects a
negative bid, so no reachable state holds one (`bids_never_negative`); a state built by hand can. -/
theorem a_negative_bid_would_score_above_100 : winnerProfit 100 (-100) [host] = some 200 := by
  decide

/-- With a worth of 0 and a negative winning bid the C# divides by zero. Lean's `x / 0 = 0` would have answered 0
here; `winnerProfit` answers `none` instead, and `reachable_profit_defined` shows the case is never reached. -/
theorem the_division_by_zero : winnerProfit 0 (-1) [host] = none ∧ roundHalfAway 100 0 = 0 := by
  decide

/-! ## Guids are assumed fresh -/

/-- Nothing in the decider makes a minted Guid new. With a Guid source that repeats itself, two players get the
same id: both joins are accepted. The C# relies on `Guid.NewGuid`; the model relies on nothing, which is why no
theorem of `Properties.lean` assumes distinct player ids. -/
theorem a_repeating_guid_source_gives_two_players_one_id :
    ((play [(Fixtures.context, .OpenAuction "Martin" "blindbudet"), (Fixtures.context, .JoinAuction default "Nils"),
      (Fixtures.context, .JoinAuction default "Sven")]).players.map (·.playerId)) =
      [⟨0xc0000001⟩, ⟨0xc0000000⟩, ⟨0xc0000000⟩] := by
  decide

end Counterexamples

end BlindBudet

namespace BlindBudet.Counterexamples

/-- The web shell sends `PlaceBid` with the current lot index of the state (`AuctionEndpoints.PostBid`), and does
not look at the phase. In the lobby that index is -1, so a bid posted by a joined player before the start reaches
the indexing of the deck with -1: the C# throws. Read from the C#, not run. -/
theorem a_bid_in_the_lobby_at_the_current_index_throws :
    (play (script [.OpenAuction "Martin" "blindbudet"])).currentLotIndex = -1 ∧
    outcome (play (script [.OpenAuction "Martin" "blindbudet"])) (.PlaceBid game host (-1) 40) Fixtures.context =
      .throws "PlaceBid: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)" := by
  decide

end BlindBudet.Counterexamples
