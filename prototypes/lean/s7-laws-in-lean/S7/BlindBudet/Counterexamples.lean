import S7.BlindBudet.Properties
import S7.BlindBudet.Fixtures

/-!
# BlindBudet: what no test pins

Each theorem here is a concrete game, checked by the kernel (`decide`), that shows a behaviour of the bodies no spec
test fixes: an edge case, a refuted property, or an input on which the C# throws. The states are built by playing
commands through `decide` and `evolve` from the empty state, so each one is `Reachable` by construction
(`reachable_play`): they are not hand-made states the decider could never produce.

For each, RESULTS.md says what the C# does on the same input, from reading `Decider.Impl.cs` and the web shell.

S7: twelve of the games S2 recorded on 19 December end differently tonight. Each is restated under a new name with
what happens now, and S2's own statement is negated and proved in `FalseTonight` at the end of this file.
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

/-! ## What S2 refuted with a stranger's bid, tonight -/

/-- Martin and Nils have both overbid the worth of 100. -/
def bothOverbid : State :=
  play (script (opening ++ [.PlaceBid game host 0 120, .PlaceBid game nils 0 150]))

/-- The same game after a stranger has tried to bid 95. On 19 December `PlaceBid` had no guard on membership and
the bid was taken. -/
def strangerRoom : State :=
  play (script (opening ++ [.PlaceBid game host 0 120, .PlaceBid game nils 0 150, .PlaceBid game stranger 0 95]))

/-- Was `stranger_outbids_the_room`. The stranger is refused by name, the state is what it was before, and the
reveal names no winner at a price paid of 0: "no winner" means again that every bid is an overbid
(`no_winner_means_all_overbid`). -/
theorem the_stranger_is_refused :
    Reachable strangerRoom ∧
    outcome bothOverbid (.PlaceBid game stranger 0 95) Fixtures.context = .rejected .PlayerNotInAuction ∧
    strangerRoom = bothOverbid ∧
    outcome strangerRoom (.RevealLot game 0) Fixtures.context =
      .ok [.LotRevealed game 0 100 [] 0, .RoundScored game 0 host 0 0, .RoundScored game 0 nils 0 0] :=
  ⟨reachable_play _, by decide⟩

/-- Was `stranger_takes_the_win_from_a_player`. Nils bids 80 and wins the lot: the stranger's 95 was never taken. -/
theorem the_stranger_takes_nothing :
    outcome
      (play (script (opening ++ [.PlaceBid game host 0 70, .PlaceBid game nils 0 80, .PlaceBid game stranger 0 95])))
      (.RevealLot game 0) Fixtures.context =
      .ok [.LotRevealed game 0 100 [nils] 80, .RoundScored game 0 host 0 0, .RoundScored game 0 nils 20 20] := by
  decide

/-! ## What S2 refuted with "next", tonight -/

/-- Was `lot_index_leaves_the_deck`. "Next" before the reveal is refused, each of the three times, and the current
lot index stays at 0. -/
theorem the_lot_index_stays_in_the_deck :
    outcome (play (script opening)) (.AskNextLot game) Fixtures.context = .rejected .LotNotResolved ∧
    (play (script (opening ++ [.AskNextLot game, .AskNextLot game, .AskNextLot game]))).currentLotIndex = 0 := by
  decide

/-- Was `ask_next_lot_on_the_empty_state`: the empty state answers "not found". -/
theorem ask_next_lot_on_the_empty_state_is_refused :
    decide initial (.AskNextLot game) Fixtures.context = .error .AuctionNotFound := by
  rfl

/-! ## Commands outside their position: the generated guard refuses every one -/

/-- Was `starting_twice_rewinds`. -/
theorem starting_twice_is_refused :
    outcome (play (script opening)) (.StartAuction game) Fixtures.context = .rejected .AuctionAlreadyStarted := by
  decide

/-- The fixture deck played to its end by two players: lot 0 goes to Nils (10 points), lot 1 to Martin (20). -/
def fullGame : List Command :=
  opening ++
    [.PlaceBid game host 0 70, .PlaceBid game nils 0 90, .RevealLot game 0, .AskNextLot game,
     .PlaceBid game host 1 40, .PlaceBid game nils 1 30, .RevealLot game 1, .EndAuction game]

/-- Was `an_ended_auction_restarts`. An auction cannot be ended before its lots are played; played to its end it is
ended, Martin has won, and it rests: a start answers "already ended". -/
theorem an_ended_auction_rests :
    outcome (play (script opening)) (.EndAuction game) Fixtures.context = .rejected .LotsRemain ∧
    (play (script fullGame)).phase = some .ended ∧
    (play (script fullGame)).winnerIds = [host] ∧
    outcome (play (script fullGame)) (.StartAuction game) Fixtures.context = .rejected .AuctionAlreadyEnded := by
  decide

/-- Was `bids_before_start_and_on_a_later_lot`: neither is taken. -/
theorem bids_before_start_and_on_a_later_lot_are_refused :
    outcome (play (script [.OpenAuction "Martin" "blindbudet"])) (.PlaceBid game host 1 40) Fixtures.context =
      .rejected .AuctionNotStarted ∧
    outcome (play (script opening)) (.PlaceBid game host 1 40) Fixtures.context = .rejected .NotCurrentLot := by
  decide

/-- `JoinAuction` does not read the join code: any code joins (the web shell resolves the code first). Unchanged
tonight, and on purpose: a command that names another game is the shell's to refuse (DESIGN.md, ruling 11). -/
theorem join_ignores_the_join_code :
    (decide (play (script [.OpenAuction "Martin" "blindbudet"])) (.JoinAuction stranger "Nils")
      Fixtures.context).isOk = true := by
  decide

/-- Was `opening_twice_starts_over`. -/
theorem opening_twice_is_refused :
    outcome (play (script (opening ++ [.PlaceBid game host 0 70]))) (.OpenAuction "Sven" "blindbudet")
      Fixtures.context = .rejected .AuctionAlreadyExists := by
  decide

/-! ## Where the C# threw on 19 December -/

/-- Was `end_auction_without_players_throws`. -/
theorem end_auction_on_the_empty_state_is_refused :
    outcome initial (.EndAuction game) Fixtures.context = .rejected .AuctionNotFound := by
  decide

/-- Was `bid_on_a_missing_lot_throws`: an index outside the deck is "not the current lot". -/
theorem a_bid_on_a_missing_lot_is_refused :
    outcome (play (script opening)) (.PlaceBid game host 7 40) Fixtures.context = .rejected .NotCurrentLot := by
  decide

/-- Was `reveal_on_the_empty_state_throws`. -/
theorem reveal_on_the_empty_state_is_refused :
    outcome initial (.RevealLot game 0) Fixtures.context = .rejected .AuctionNotFound := by
  decide

/-- Was `a_bid_in_the_lobby_at_the_current_index_throws`: what the web shell could send on 19 December (the
current lot index of the lobby, which is -1) is refused before any lot is looked up. -/
theorem a_bid_in_the_lobby_at_the_current_index_is_refused :
    (play (script [.OpenAuction "Martin" "blindbudet"])).currentLotIndex = -1 ∧
    outcome (play (script [.OpenAuction "Martin" "blindbudet"])) (.PlaceBid game host (-1) 40) Fixtures.context =
      .rejected .AuctionNotStarted := by
  decide

/-! ## New in S7: a deck with no lots -/

/-- A catalog that holds a pack with no lots. The C# pack parser refuses an empty file; the decider is handed a
catalog and does not ask. -/
def voidContext : Context :=
  { Fixtures.context with findPack := fun _ => some { packId := "void", name := "void", lots := [] } }

def voidGame : State :=
  play [(voidContext, .OpenAuction "Martin" "void"), (contextAt 1, .JoinAuction default "Nils"),
    (contextAt 2, .StartAuction game)]

/-- Why `current_lot_in_deck` needs "the deck has a lot": this state is reachable, it is started, its current lot
index is 0 and its deck is empty. Nothing throws. Every command that would move the game is refused by name, so
such an auction can never end. -/
theorem an_empty_deck_has_no_current_lot :
    Reachable voidGame ∧ voidGame.phase = some .started ∧ voidGame.currentLotIndex = 0 ∧ voidGame.lots = [] ∧
    inDeck voidGame voidGame.currentLotIndex = false ∧
    outcome voidGame (.PlaceBid game host 0 10) Fixtures.context = .rejected .NotCurrentLot ∧
    outcome voidGame (.RevealLot game 0) Fixtures.context = .rejected .NotCurrentLot ∧
    outcome voidGame (.AskNextLot game) Fixtures.context = .rejected .LotNotResolved ∧
    outcome voidGame (.EndAuction game) Fixtures.context = .rejected .LotsRemain :=
  ⟨reachable_play _, by decide⟩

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

/-! ## S2's statements that are false tonight (P26)

Each theorem below is a statement S2 proved on 19 December, under S2's name, negated and proved: the behaviour
changed on purpose. Where S2's statement was a conjunction with a part that still holds (`Reachable ...`, a deck
size), the part that changed is the one negated. -/

namespace FalseTonight

theorem stranger_outbids_the_room :
    ¬(outcome strangerRoom (.RevealLot game 0) Fixtures.context =
      .ok [.LotRevealed game 0 100 [] 95, .RoundScored game 0 host 0 0, .RoundScored game 0 nils 0 0]) := by
  decide

theorem stranger_takes_the_win_from_a_player :
    ¬(outcome
      (play (script (opening ++ [.PlaceBid game host 0 70, .PlaceBid game nils 0 80, .PlaceBid game stranger 0 95])))
      (.RevealLot game 0) Fixtures.context =
      .ok [.LotRevealed game 0 100 [] 95, .RoundScored game 0 host 0 0, .RoundScored game 0 nils 0 0]) := by
  decide

theorem lot_index_leaves_the_deck :
    ¬((play (script (opening ++ [.AskNextLot game, .AskNextLot game, .AskNextLot game]))).currentLotIndex = 3) := by
  decide

theorem ask_next_lot_on_the_empty_state :
    ¬(decide initial (.AskNextLot game) Fixtures.context = .ok [.NextLotStarted default 0]) := by
  intro h
  rw [ask_next_lot_on_the_empty_state_is_refused] at h
  cases h

theorem starting_twice_rewinds :
    ¬((play (script (opening ++ [.AskNextLot game]))).currentLotIndex = 1 ∧
      (play (script (opening ++ [.AskNextLot game, .StartAuction game]))).currentLotIndex = 0) := by
  decide

theorem an_ended_auction_restarts :
    ¬((play (script (opening ++ [.EndAuction game]))).phase = some .ended ∧
      (play (script (opening ++ [.EndAuction game, .StartAuction game]))).phase = some .started) := by
  decide

theorem bids_before_start_and_on_a_later_lot :
    ¬((decide (play (script [.OpenAuction "Martin" "blindbudet"])) (.PlaceBid game host 1 40)
      Fixtures.context).isOk = true) := by
  decide

theorem opening_twice_starts_over :
    ¬((play (script (opening ++ [.PlaceBid game host 0 70, .OpenAuction "Sven" "blindbudet"]))).players.length = 1 ∧
      (play (script (opening ++ [.PlaceBid game host 0 70, .OpenAuction "Sven" "blindbudet"]))).phase =
        some .lobby) := by
  decide

theorem end_auction_without_players_throws :
    ¬(outcome initial (.EndAuction game) Fixtures.context =
      .throws "EndAuction: scoreboard.Max on an empty sequence (InvalidOperationException)") := by
  decide

theorem bid_on_a_missing_lot_throws :
    ¬(outcome (play (script opening)) (.PlaceBid game host 7 40) Fixtures.context =
      .throws "PlaceBid: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)") := by
  decide

theorem reveal_on_the_empty_state_throws :
    ¬(outcome initial (.RevealLot game 0) Fixtures.context =
      .throws "RevealLot: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)") := by
  decide

theorem a_bid_in_the_lobby_at_the_current_index_throws :
    ¬(outcome (play (script [.OpenAuction "Martin" "blindbudet"])) (.PlaceBid game host (-1) 40) Fixtures.context =
      .throws "PlaceBid: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)") := by
  decide

/-- S2's `throwsOn`: the three kinds of input on which the C# threw on 19 December. -/
def throwsOnS2 (state : State) : Command → Prop
  | .PlaceBid _ _ lotIndex amount =>
    state.phase.isNone = false ∧ ¬amount < 0 ∧ lotAt? state.lots lotIndex = none
  | .RevealLot _ lotIndex => lotAt? state.lots lotIndex = none
  | .EndAuction _ => state.players = []
  | _ => False

/-- S2's `throws_iff`: a reveal on the empty state was one of its throws; tonight it is refused by name. -/
theorem throws_iff :
    ¬(∀ (state : State), state.WF → ∀ (command : Command) (context : Context),
        ((∃ site, outcome state command context = .throws site) ↔ throwsOnS2 state command)) := by
  intro h
  obtain ⟨site, hsite⟩ := (h initial initial_wf (.RevealLot game 0) Fixtures.context).mpr rfl
  rw [reveal_on_the_empty_state_is_refused] at hsite
  cases hsite

end FalseTonight

end Counterexamples

end BlindBudet
