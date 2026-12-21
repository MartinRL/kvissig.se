import S2.BlindBudet.Decider
import S2.BlindBudet.Fixtures

/-!
# BlindBudet: the spec's 40 tests, ported by hand (step 3 baseline)

Every test of `specs/blindbudet.em.yaml`, in document order, as a kernel-checked `example`. This file was written
before the notation existed, to pin the shape the generator must produce; `SpecTests.lean` is the same 40 tests
generated from the document by `em_check`.

The three shapes are those of `TestsEmitter.cs` (ADR 017):

- a decision test (`when` present): the given state is the empty state with the pinned props; the command gets
  `default` for a prop the test leaves out; `then` is one rejection, or the events with the pinned props;
- a fold test (`then` one state): fold the given events, compare the pinned props;
- a projection test (`then` one view): project the folded state, compare the pinned props.

`minted` is "not the default value", as in the C#. Unlike the C#, the whole event list is matched in order.
-/

namespace BlindBudet.SpecTestsByHand

open Fixtures

/-! ### ✍️ Open Auction -/

-- auction can be created
example :
    (match decide initial (.OpenAuction "Martin" "blindbudet") context with
      | .ok [.AuctionOpened _ a b c d e f] =>
        a != default && b == "Martin" && c != default && d == "blindbudet" && e == [lot0, lot1] && f == openedAt
      | _ => false) = true := by decide

-- cannot open auction with unknown pack
example :
    (match decide initial (.OpenAuction default "unknown") context with
      | .error .AuctionPackNotFound => true
      | _ => false) = true := by decide

/-! ### 👀 Auction Lobby -/

-- lobby lists the host and joined players
example :
    (let v := projectRoster (fold
        [.AuctionOpened default martinId "Martin" joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default]);
      v.joinCode == joinCode && v.players == [hostMartin, playerNils]) = true := by decide

/-! ### ✍️ Join Auction -/

-- player can join lobby
example :
    (match decide { initial with phase := some .lobby, joinCode := joinCode, players := [hostMartin] }
        (.JoinAuction joinCode "Nils") context with
      | .ok [.PlayerJoined _ a b c] => a != default && b == "Nils" && c == joinedAt
      | _ => false) = true := by decide

-- cannot join nonexistent auction
example :
    (match decide initial (.JoinAuction unknown "Nils") context with
      | .error .AuctionNotFound => true
      | _ => false) = true := by decide

-- cannot join started auction
example :
    (match decide
        { initial with phase := some .started, joinCode := joinCode, players := [hostMartin, playerNils] }
        (.JoinAuction joinCode "Sven") context with
      | .error .AuctionAlreadyStarted => true
      | _ => false) = true := by decide

-- cannot join with name already taken
example :
    (match decide
        { initial with phase := some .lobby, joinCode := joinCode, players := [hostMartin, playerNils] }
        (.JoinAuction joinCode "Nils") context with
      | .error .NameAlreadyTaken => true
      | _ => false) = true := by decide

/-! ### ✍️ Start Auction -/

-- auction can be started
example :
    (match decide { initial with phase := some .lobby, players := [hostMartin, playerNils] }
        (.StartAuction gameId) context with
      | .ok [.AuctionStarted _ _ a b] => a == 0 && b == startedAt
      | _ => false) = true := by decide

-- cannot start nonexistent auction
example :
    (match decide initial (.StartAuction unknown) context with
      | .error .AuctionNotFound => true
      | _ => false) = true := by decide

-- cannot start without enough players
example :
    (match decide { initial with phase := some .lobby, players := [hostMartin] } (.StartAuction gameId) context with
      | .error .NotEnoughPlayers => true
      | _ => false) = true := by decide

/-! ### 👀 Lot -/

-- current lot presented with content and progress
example :
    (let v := projectLotCard (fold
        [.AuctionOpened default martinId "Martin" default default [lot0, lot1] default,
         .AuctionStarted default default 0 default]);
      v.lotIndex == 0 && v.totalLots == 2 && v.description == "lot0" && v.unit == "lot0U") = true := by decide

/-! ### ✍️ Place Bid -/

-- bid placed successfully
example :
    (match decide
        { initial with
          phase := some .started, currentLotIndex := 0, players := [hostMartin, playerNils], lots := [lot0Fresh] }
        (.PlaceBid gameId nilsId 0 90) context with
      | .ok [.BidPlaced _ a b c d] => a == nilsId && b == 0 && c == 90 && d == bidAt
      | _ => false) = true := by decide

-- cannot bid in nonexistent auction
example :
    (match decide initial (.PlaceBid unknown nilsId 0 90) context with
      | .error .AuctionNotFound => true
      | _ => false) = true := by decide

-- negative bid rejected
example :
    (match decide
        { initial with
          phase := some .started, currentLotIndex := 0, players := [hostMartin, playerNils], lots := [lot0Fresh] }
        (.PlaceBid gameId nilsId 0 (-5)) context with
      | .error .BidNegative => true
      | _ => false) = true := by decide

-- cannot bid twice on same lot
example :
    (match decide
        { initial with
          phase := some .started, currentLotIndex := 0, players := [hostMartin, playerNils], lots := [lot0Nils50] }
        (.PlaceBid gameId nilsId 0 70) context with
      | .error .AlreadyBid => true
      | _ => false) = true := by decide

-- cannot bid on an already-resolved lot
example :
    (match decide
        { initial with
          phase := some .started, currentLotIndex := 0, players := [hostMartin, playerNils]
          lots := [lot0Resolved] }
        (.PlaceBid gameId martinId 0 80) context with
      | .error .LotAlreadyResolved => true
      | _ => false) = true := by decide

/-! ### 👀 Waiting For Bids -/

-- shows who has bid and who is still pending
example :
    (let v := projectBidProgress (fold
        [.AuctionOpened default martinId "Martin" default default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .BidPlaced default martinId 0 70 default]);
      v.lotIndex == 0 && v.submittedPlayerIds == [martinId] && v.pendingPlayerIds == [nilsId]) = true := by decide

/-! ### 📋 Outstanding Bids -/

-- every lot opens for every player when the auction starts
example :
    (let v := projectOutstandingBids (fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default]);
      v.lots == [ob0AllPending, ob1AllPending]) = true := by decide

-- a placed bid checks off that player on its lot
example :
    (let v := projectOutstandingBids (fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .BidPlaced default martinId 0 70 default]);
      v.lots == [ob0NilsPending, ob1AllPending]) = true := by decide

-- a lot shows all bids in once every player has bid
example :
    (let v := projectOutstandingBids (fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .BidPlaced default martinId 0 70 default,
         .BidPlaced default nilsId 0 90 default]);
      v.lots == [ob0AllIn, ob1AllPending]) = true := by decide

/-! ### ✍️ Reveal Lot -/

/-- The given state of the reveal tests on lot 0. -/
def atLot0 (round : LotRound) : State :=
  { initial with
    phase := some .started, currentLotIndex := 0, players := [hostMartin, playerNils], lots := [round, lot1Fresh] }

-- highest bid wins and pays its bid
example :
    (match decide (atLot0 lot0BothIn) (.RevealLot gameId 0) context with
      | .ok [.LotRevealed _ a b c d, .RoundScored _ _ e f g, .RoundScored _ _ h i j] =>
        a == 0 && b == 100 && c == [nilsId] && d == 90 &&
        e == martinId && f == 0 && g == 0 && h == nilsId && i == 10 && j == 10
      | _ => false) = true := by decide

-- overbidding excludes from winning, never negative
example :
    (match decide (atLot0 lot0MartinOverbid) (.RevealLot gameId 0) context with
      | .ok [.LotRevealed _ a b c d, .RoundScored _ _ e f g, .RoundScored _ _ h i j] =>
        a == 0 && b == 100 && c == [nilsId] && d == 80 &&
        e == martinId && f == 0 && g == 0 && h == nilsId && i == 20 && j == 20
      | _ => false) = true := by decide

-- tie on the winning bid is shared
example :
    (match decide (atLot0 lot0Tied80) (.RevealLot gameId 0) context with
      | .ok [.LotRevealed _ a b c d, .RoundScored _ _ e f g, .RoundScored _ _ h i j] =>
        a == 0 && b == 100 && c == [martinId, nilsId] && d == 80 &&
        e == martinId && f == 20 && g == 20 && h == nilsId && i == 20 && j == 20
      | _ => false) = true := by decide

-- exact guess scores ten for all
example :
    (match decide (atLot0 lot0Exact100) (.RevealLot gameId 0) context with
      | .ok [.LotRevealed _ a b c d, .RoundScored _ _ e f g, .RoundScored _ _ h i j] =>
        a == 0 && b == 100 && c == [martinId, nilsId] && d == 100 &&
        e == martinId && f == 10 && g == 10 && h == nilsId && i == 10 && j == 10
      | _ => false) = true := by decide

-- all overbid yields no winner
example :
    (match decide (atLot0 lot0AllOverbid) (.RevealLot gameId 0) context with
      | .ok [.LotRevealed _ a b c d, .RoundScored _ _ e f g, .RoundScored _ _ h i j] =>
        a == 0 && b == 100 && c == [] && d == 0 &&
        e == martinId && f == 0 && g == 0 && h == nilsId && i == 0 && j == 0
      | _ => false) = true := by decide

-- scores accumulate across lots
example :
    (match decide
        { initial with
          phase := some .started, currentLotIndex := 1, players := [hostMartin, playerNils]
          lots := [lot0Scored, lot1BothIn] }
        (.RevealLot gameId 1) context with
      | .ok [.LotRevealed _ a b c d, .RoundScored _ _ e f g, .RoundScored _ _ h i j] =>
        a == 1 && b == 50 && c == [martinId] && d == 40 &&
        e == martinId && f == 20 && g == 20 && h == nilsId && i == 0 && j == 10
      | _ => false) = true := by decide

-- cannot reveal before all bids in
example :
    (match decide (atLot0 lot0MartinOnly) (.RevealLot gameId 0) context with
      | .error .NotAllBidsIn => true
      | _ => false) = true := by decide

-- cannot reveal an already-resolved lot
example :
    (match decide (atLot0 lot0Resolved) (.RevealLot gameId 0) context with
      | .error .LotAlreadyResolved => true
      | _ => false) = true := by decide

/-! ### 👀 Round Results -/

-- reveals the worth, winner and per-player profit once resolved
example :
    (let v := projectRoundScores (fold
        [.AuctionOpened default martinId "Martin" default default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .BidPlaced default martinId 0 70 default,
         .BidPlaced default nilsId 0 90 default,
         .LotRevealed default 0 100 [nilsId] 90,
         .RoundScored default 0 martinId 0 0,
         .RoundScored default 0 nilsId 10 10]);
      v.lotIndex == 0 && v.trueWorth == 100 && v.winnerIds == [nilsId] && v.pricePaid == 90 &&
      v.playerProfits == [ppMartin0, ppNils10]) = true := by decide

/-! ### 📋 Auction Progress -/

-- progress shows a next lot while lots remain
example :
    (let v := projectAuctionProgress (fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .LotRevealed default 0 100 [nilsId] 90]);
      v.lotIndex == 0 && v.totalLots == 2 && v.resolvedLotCount == 1 && v.hasNextLot == true) = true := by decide

-- progress shows no next lot once the last is resolved
example :
    (let v := projectAuctionProgress (fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .LotRevealed default 0 100 [nilsId] 90,
         .NextLotStarted default 1,
         .LotRevealed default 1 50 [martinId] 40]);
      v.lotIndex == 1 && v.totalLots == 2 && v.resolvedLotCount == 2 && v.hasNextLot == false) = true := by decide

/-! ### ✍️ Next Lot -/

-- next lot presented when one remains
example :
    (match decide { initial with phase := some .started, currentLotIndex := 0, lots := [lot0Scored, lot1Fresh] }
        (.AskNextLot gameId) context with
      | .ok [.NextLotStarted _ a] => a == 1
      | _ => false) = true := by decide

/-! ### ✍️ End Auction -/

-- highest score wins
example :
    (match decide
        { initial with
          phase := some .started, currentLotIndex := 1, players := [hostMartin, playerNils]
          lots := [lot0Profits20And0, lot1Profits0And5] }
        (.EndAuction gameId) context with
      | .ok [.AuctionEnded _ a b c] => a == [sbMartin20, sbNils5] && b == [martinId] && c == endedAt
      | _ => false) = true := by decide

-- tied highest totals share the win
example :
    (match decide
        { initial with
          phase := some .started, currentLotIndex := 1, players := [hostMartin, playerNils]
          lots := [lot0Profits10Each, lot1Profits5Each] }
        (.EndAuction gameId) context with
      | .ok [.AuctionEnded _ a b c] => a == [sbMartin15, sbNils15] && b == [martinId, nilsId] && c == endedAt
      | _ => false) = true := by decide

/-! ### 👀 Final Standings -/

-- shows the final scoreboard and winner
example :
    (let v := projectScoreboard (fold [.AuctionEnded default [sbMartin20, sbNils5] [martinId] endedAt]);
      v.finalScoreboard == [sbMartin20, sbNils5] && v.winnerIds == [martinId]) = true := by decide

/-! ### 👀 Decision Model -/

-- state folds a bid into the decision model
example :
    (let s := fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .BidPlaced default martinId 0 70 default];
      s.phase == some .started && s.hostPlayerId == martinId && s.currentLotIndex == 0 &&
      s.lots == [lot0MartinOnly, lot1Fresh]) = true := by decide

-- resolving a lot folds the reveal and profits into that lot
example :
    (let s := fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .BidPlaced default martinId 0 70 default,
         .BidPlaced default nilsId 0 90 default,
         .LotRevealed default 0 100 [nilsId] 90,
         .RoundScored default 0 martinId 0 0,
         .RoundScored default 0 nilsId 10 10];
      s.phase == some .started && s.currentLotIndex == 0 && s.lots == [lot0ResolvedFull, lot1Fresh]) = true := by
  decide

-- an opened game waits in the lobby
example :
    (let s := fold [.AuctionOpened default martinId default joinCode default [lot0, lot1] default];
      s.phase == some .lobby && s.hostPlayerId == martinId) = true := by decide

-- the next round advances the current index
example :
    (let s := fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .NextLotStarted default 1];
      s.phase == some .started && s.currentLotIndex == 1) = true := by decide

-- an ended game rests in its terminal phase
example :
    (let s := fold
        [.AuctionOpened default martinId default joinCode default [lot0, lot1] default,
         .PlayerJoined default nilsId "Nils" default,
         .AuctionStarted default default default default,
         .AuctionEnded default default [martinId] endedAt];
      s.phase == some .ended) = true := by decide

end BlindBudet.SpecTestsByHand
