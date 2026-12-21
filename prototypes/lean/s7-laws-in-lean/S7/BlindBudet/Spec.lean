import S7.Em.Notation
import S7.BlindBudet.Fixtures

/-!
# BlindBudet: the em document, in Lean

`specs/blindbudet.em.yaml`, all 16 slices and all 54 tests of 2026-12-20, in the notation of `S7/Em/Notation.lean`. Elaborating
this file generates `Command`, `Event`, `Rejection`, `AuctionPhase`, `State`, the view structures, the obligations
`Bodies` and one `SpecTest.*` per test; `Decider.lean` discharges the obligations and `SpecTests.lean` proves the
tests. `BlindBudet.model` is this document as a value; the YAML is written back from it.

Departures from the YAML, all in the `s: Game` element of the last slice:
- `packId`, `finalScoreboard` and `winnerIds` are added: the C# `AuctionState` has them and the YAML does not;
- `lots` is annotated `LotRound[]` where the YAML says `IReadOnlyList<LotRound>` (the same type to the generator);
- `absent:` follows the props of `s: Game`, where the YAML writes it before them.
The comments of the YAML are not carried.
-/

open BlindBudet.Fixtures

em_model BlindBudet
  types string := String, int := Int, decimal := Int, bool := Bool
where

slice "👀 Auction Catalog"
  v: "Pack catalog" { packs: AuctionPack[] }

slice "✍️ Open Auction"
  a: "🧑‍🏫 host" / "Auction catalog"
  c: OpenAuction { hostName: string, packId: string }
    during: absent
    otherwise: AuctionAlreadyExists
  x: AuctionPackNotFound
  e: Game / AuctionOpened {
    gameId: Guid, hostPlayerId: Guid, hostName: string, joinCode: Guid, packId: string, lots: Lot[],
    openedAt: DateTimeOffset }
    enters: lobby
  v: "Roster"
  test "auction can be created"
    given s: Game
    when c: OpenAuction { hostName: Martin, packId: blindbudet }
    then e: Game / AuctionOpened {
      hostPlayerId: minted, hostName: Martin, joinCode: minted, packId: blindbudet, lots: [lot0, lot1],
      openedAt: openedAt }
  test "cannot open auction with unknown pack"
    given s: Game
    when c: OpenAuction { packId: unknown }
    then x: AuctionPackNotFound

slice "👀 Auction Lobby"
  v: "Roster" { gameId: Guid, joinCode: Guid, players: Player[] }
  test "lobby lists the host and joined players"
    given e: Game / AuctionOpened { hostPlayerId: martinId, hostName: Martin, joinCode: joinCode, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
    then v: "Roster" { joinCode: joinCode, players: [hostMartin, playerNils] }

slice "✍️ Join Auction"
  a: "🧑‍🎓 Player" / "Join form"
  c: JoinAuction { joinCode: Guid, playerName: string }
    during: lobby
    otherwise: { started: AuctionAlreadyStarted, ended: AuctionAlreadyEnded }
  x: NameAlreadyTaken
  e: Game / PlayerJoined { gameId: Guid, playerId: Guid, playerName: string, joinedAt: DateTimeOffset }
  v: "Roster"
  test "player can join lobby"
    given s: Game { phase: lobby, joinCode: joinCode, players: [hostMartin] }
    when c: JoinAuction { joinCode: joinCode, playerName: Nils }
    then e: Game / PlayerJoined { playerId: minted, playerName: Nils, joinedAt: joinedAt }
  test "cannot join nonexistent auction"
    given s: Game
    when c: JoinAuction { joinCode: unknown, playerName: Nils }
    then x: AuctionNotFound
  test "cannot join started auction"
    given s: Game { phase: started, joinCode: joinCode, players: [hostMartin, playerNils] }
    when c: JoinAuction { joinCode: joinCode, playerName: Sven }
    then x: AuctionAlreadyStarted
  test "cannot join with name already taken"
    given s: Game { phase: lobby, joinCode: joinCode, players: [hostMartin, playerNils] }
    when c: JoinAuction { joinCode: joinCode, playerName: Nils }
    then x: NameAlreadyTaken

slice "✍️ Start Auction"
  a: "🧑‍🏫 host" / "Auction lobby"
  c: StartAuction { gameId: Guid }
    during: lobby
    otherwise: { started: AuctionAlreadyStarted, ended: AuctionAlreadyEnded }
  x: NotEnoughPlayers
  e: Game / AuctionStarted { gameId: Guid, hostPlayerId: Guid, firstLotIndex: int, startedAt: DateTimeOffset }
    enters: started
  v: "Lot card"
  test "auction can be started"
    given s: Game { phase: lobby, players: [hostMartin, playerNils] }
    when c: StartAuction { gameId: gameId }
    then e: Game / AuctionStarted { firstLotIndex: 0, startedAt: startedAt }
  test "cannot start nonexistent auction"
    given s: Game
    when c: StartAuction { gameId: unknown }
    then x: AuctionNotFound
  test "cannot start without enough players"
    given s: Game { phase: lobby, players: [hostMartin] }
    when c: StartAuction { gameId: gameId }
    then x: NotEnoughPlayers
  test "cannot start an already started auction"
    given s: Game { phase: started, players: [hostMartin, playerNils] }
    when c: StartAuction { gameId: gameId }
    then x: AuctionAlreadyStarted
  test "cannot start an ended auction"
    given s: Game { phase: ended, players: [hostMartin, playerNils] }
    when c: StartAuction { gameId: gameId }
    then x: AuctionAlreadyEnded

slice "👀 Lot"
  v: "Lot card" { gameId: Guid, lotIndex: int, totalLots: int, description: string, unit: string }
  test "current lot presented with content and progress"
    given e: Game / AuctionOpened { hostPlayerId: martinId, hostName: Martin, lots: [lot0, lot1] }
          e: Game / AuctionStarted { firstLotIndex: 0 }
    then v: "Lot card" { lotIndex: 0, totalLots: 2, description: lot0, unit: lot0U }

slice "✍️ Place Bid"
  a: "🧑‍🎓 Player" / "Lot"
  c: PlaceBid { gameId: Guid, playerId: Guid, lotIndex: int, amount: decimal }
    during: started
    otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }
  x: PlayerNotInAuction
  x: BidNegative
  x: LotAlreadyResolved
  x: NotCurrentLot
  x: AlreadyBid
  e: Game / BidPlaced { gameId: Guid, playerId: Guid, lotIndex: int, amount: decimal, bidAt: DateTimeOffset }
  v: "Bid progress"
  test "bid placed successfully"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils], lots: [lot0Fresh] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: 0, amount: 90 }
    then e: Game / BidPlaced { playerId: nilsId, lotIndex: 0, amount: 90, bidAt: bidAt }
  test "cannot bid in nonexistent auction"
    given s: Game
    when c: PlaceBid { gameId: unknown, playerId: nilsId, lotIndex: 0, amount: 90 }
    then x: AuctionNotFound
  test "cannot bid before the auction has started"
    given s: Game { phase: lobby, players: [hostMartin, playerNils], lots: [lot0Fresh] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: -1, amount: 90 }
    then x: AuctionNotStarted
  test "negative bid rejected"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils], lots: [lot0Fresh] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: 0, amount: -5 }
    then x: BidNegative
  test "cannot bid twice on same lot"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils], lots: [lot0Nils50] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: 0, amount: 70 }
    then x: AlreadyBid
  test "cannot bid on an already-resolved lot"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils], lots: [lot0Resolved] }
    when c: PlaceBid { gameId: gameId, playerId: martinId, lotIndex: 0, amount: 80 }
    then x: LotAlreadyResolved
  test "cannot bid as a non-member"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils], lots: [lot0Fresh] }
    when c: PlaceBid { gameId: gameId, playerId: svenId, lotIndex: 0, amount: 90 }
    then x: PlayerNotInAuction
  test "cannot bid on a lot that is not the current one"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0Fresh, lot1Fresh] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: 1, amount: 40 }
    then x: NotCurrentLot
  test "cannot bid on a lot outside the deck"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0Fresh, lot1Fresh] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: 2, amount: 40 }
    then x: NotCurrentLot
  test "a late bid on an earlier lot learns that it is resolved"
    given s: Game { phase: started, currentLotIndex: 1, players: [hostMartin, playerNils],
                    lots: [lot0Scored, lot1Fresh] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: 0, amount: 90 }
    then x: LotAlreadyResolved
  test "cannot bid in an ended auction"
    given s: Game { phase: ended, currentLotIndex: 1, players: [hostMartin, playerNils],
                    lots: [lot0Profits20And0, lot1Profits0And5] }
    when c: PlaceBid { gameId: gameId, playerId: nilsId, lotIndex: 1, amount: 40 }
    then x: AuctionAlreadyEnded

slice "👀 Waiting For Bids"
  v: "Bid progress" { gameId: Guid, lotIndex: int, submittedPlayerIds: Guid[], pendingPlayerIds: Guid[] }
  test "shows who has bid and who is still pending"
    given e: Game / AuctionOpened { hostPlayerId: martinId, hostName: Martin, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / BidPlaced { playerId: martinId, lotIndex: 0, amount: 70 }
    then v: "Bid progress" { lotIndex: 0, submittedPlayerIds: [martinId], pendingPlayerIds: [nilsId] }

slice "📋 Outstanding Bids"
  v: Todo / "Outstanding bids" { gameId: Guid, lots: OutstandingBid[] }
  test "every lot opens for every player when the auction starts"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
    then v: Todo / "Outstanding bids" { lots: [ob0AllPending, ob1AllPending] }
  test "a placed bid checks off that player on its lot"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / BidPlaced { playerId: martinId, lotIndex: 0, amount: 70 }
    then v: Todo / "Outstanding bids" { lots: [ob0NilsPending, ob1AllPending] }
  test "a lot shows all bids in once every player has bid"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / BidPlaced { playerId: martinId, lotIndex: 0, amount: 70 }
          e: Game / BidPlaced { playerId: nilsId, lotIndex: 0, amount: 90 }
    then v: Todo / "Outstanding bids" { lots: [ob0AllIn, ob1AllPending] }

slice "✍️ Reveal Lot"
  e: Game / BidPlaced
  v: Todo / "Outstanding bids"
  auto: "⚙️ System" / "Reveal lot"
  c: RevealLot { gameId: Guid, lotIndex: int }
    during: started
    otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }
  x: LotAlreadyResolved
  x: NotCurrentLot
  x: NotAllBidsIn
  e: Game / LotRevealed { gameId: Guid, lotIndex: int, trueWorth: decimal, winnerIds: Guid[], pricePaid: decimal }
  e: Game / RoundScored { gameId: Guid, lotIndex: int, playerId: Guid, profit: int, totalScore: int }
  v: "Round scores"
  test "highest bid wins and pays its bid"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0BothIn, lot1Fresh] }
    when c: RevealLot { gameId: gameId, lotIndex: 0 }
    then e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 90 }
         e: Game / RoundScored { playerId: martinId, profit: 0, totalScore: 0 }
         e: Game / RoundScored { playerId: nilsId, profit: 10, totalScore: 10 }
  test "overbidding excludes from winning, never negative"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0MartinOverbid, lot1Fresh] }
    when c: RevealLot { gameId: gameId, lotIndex: 0 }
    then e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 80 }
         e: Game / RoundScored { playerId: martinId, profit: 0, totalScore: 0 }
         e: Game / RoundScored { playerId: nilsId, profit: 20, totalScore: 20 }
  test "tie on the winning bid is shared"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0Tied80, lot1Fresh] }
    when c: RevealLot { gameId: gameId, lotIndex: 0 }
    then e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [martinId, nilsId], pricePaid: 80 }
         e: Game / RoundScored { playerId: martinId, profit: 20, totalScore: 20 }
         e: Game / RoundScored { playerId: nilsId, profit: 20, totalScore: 20 }
  test "exact guess scores ten for all"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0Exact100, lot1Fresh] }
    when c: RevealLot { gameId: gameId, lotIndex: 0 }
    then e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [martinId, nilsId], pricePaid: 100 }
         e: Game / RoundScored { playerId: martinId, profit: 10, totalScore: 10 }
         e: Game / RoundScored { playerId: nilsId, profit: 10, totalScore: 10 }
  test "all overbid yields no winner"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0AllOverbid, lot1Fresh] }
    when c: RevealLot { gameId: gameId, lotIndex: 0 }
    then e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [], pricePaid: 0 }
         e: Game / RoundScored { playerId: martinId, profit: 0, totalScore: 0 }
         e: Game / RoundScored { playerId: nilsId, profit: 0, totalScore: 0 }
  test "scores accumulate across lots"
    given s: Game { phase: started, currentLotIndex: 1, players: [hostMartin, playerNils],
                    lots: [lot0Scored, lot1BothIn] }
    when c: RevealLot { gameId: gameId, lotIndex: 1 }
    then e: Game / LotRevealed { lotIndex: 1, trueWorth: 50, winnerIds: [martinId], pricePaid: 40 }
         e: Game / RoundScored { playerId: martinId, profit: 20, totalScore: 20 }
         e: Game / RoundScored { playerId: nilsId, profit: 0, totalScore: 10 }
  test "cannot reveal before all bids in"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0MartinOnly, lot1Fresh] }
    when c: RevealLot { gameId: gameId, lotIndex: 0 }
    then x: NotAllBidsIn
  test "cannot reveal an already-resolved lot"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0Resolved, lot1Fresh] }
    when c: RevealLot { gameId: gameId, lotIndex: 0 }
    then x: LotAlreadyResolved
  test "cannot reveal a lot that is not the current one"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0MartinOnly, lot1BothIn] }
    when c: RevealLot { gameId: gameId, lotIndex: 1 }
    then x: NotCurrentLot
  test "cannot reveal a lot outside the deck"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0BothIn, lot1Fresh] }
    when c: RevealLot { gameId: gameId, lotIndex: 2 }
    then x: NotCurrentLot

slice "👀 Round Results"
  v: "Round scores" {
    gameId: Guid, lotIndex: int, trueWorth: decimal, winnerIds: Guid[], pricePaid: decimal,
    playerProfits: PlayerProfit[] }
  test "reveals the worth, winner and per-player profit once resolved"
    given e: Game / AuctionOpened { hostPlayerId: martinId, hostName: Martin, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / BidPlaced { playerId: martinId, lotIndex: 0, amount: 70 }
          e: Game / BidPlaced { playerId: nilsId, lotIndex: 0, amount: 90 }
          e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 90 }
          e: Game / RoundScored { lotIndex: 0, playerId: martinId, profit: 0, totalScore: 0 }
          e: Game / RoundScored { lotIndex: 0, playerId: nilsId, profit: 10, totalScore: 10 }
    then v: "Round scores" {
      lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 90, playerProfits: [ppMartin0, ppNils10] }

slice "📋 Auction Progress"
  v: Todo / "Auction progress" {
    gameId: Guid, lotIndex: int, totalLots: int, resolvedLotCount: int, hasNextLot: bool }
  test "progress shows a next lot while lots remain"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 90 }
    then v: Todo / "Auction progress" { lotIndex: 0, totalLots: 2, resolvedLotCount: 1, hasNextLot: true }
  test "progress shows no next lot once the last is resolved"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 90 }
          e: Game / NextLotStarted { lotIndex: 1 }
          e: Game / LotRevealed { lotIndex: 1, trueWorth: 50, winnerIds: [martinId], pricePaid: 40 }
    then v: Todo / "Auction progress" { lotIndex: 1, totalLots: 2, resolvedLotCount: 2, hasNextLot: false }

slice "✍️ Next Lot"
  e: Game / LotRevealed
  v: Todo / "Auction progress"
  auto: "⚙️ System" / "Next lot"
  c: AskNextLot { gameId: Guid }
    during: started
    otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }
  x: LotNotResolved
  x: NoNextLot
  e: Game / NextLotStarted { gameId: Guid, lotIndex: int }
  v: "Lot card"
  test "next lot presented when one remains"
    given s: Game { phase: started, currentLotIndex: 0, lots: [lot0Scored, lot1Fresh] }
    when c: AskNextLot { gameId: gameId }
    then e: Game / NextLotStarted { lotIndex: 1 }
  test "cannot ask the next lot before the current one is revealed"
    given s: Game { phase: started, currentLotIndex: 0, lots: [lot0BothIn, lot1Fresh] }
    when c: AskNextLot { gameId: gameId }
    then x: LotNotResolved
  test "cannot ask the next lot after the last one"
    given s: Game { phase: started, currentLotIndex: 1, lots: [lot0Scored, lot1Profits0And5] }
    when c: AskNextLot { gameId: gameId }
    then x: NoNextLot

slice "✍️ End Auction"
  e: Game / LotRevealed
  v: Todo / "Auction progress"
  auto: "⚙️ System" / "End auction"
  c: EndAuction { gameId: Guid }
    during: started
    otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }
  x: LotsRemain
  e: Game / AuctionEnded {
    gameId: Guid, finalScoreboard: ScoreboardEntry[], winnerIds: Guid[], endedAt: DateTimeOffset }
    enters: ended
  v: "Scoreboard"
  test "highest score wins"
    given s: Game { phase: started, currentLotIndex: 1, players: [hostMartin, playerNils],
                    lots: [lot0Profits20And0, lot1Profits0And5] }
    when c: EndAuction { gameId: gameId }
    then e: Game / AuctionEnded { finalScoreboard: [sbMartin20, sbNils5], winnerIds: [martinId], endedAt: endedAt }
  test "tied highest totals share the win"
    given s: Game { phase: started, currentLotIndex: 1, players: [hostMartin, playerNils],
                    lots: [lot0Profits10Each, lot1Profits5Each] }
    when c: EndAuction { gameId: gameId }
    then e: Game / AuctionEnded {
      finalScoreboard: [sbMartin15, sbNils15], winnerIds: [martinId, nilsId], endedAt: endedAt }
  test "cannot end while lots remain"
    given s: Game { phase: started, currentLotIndex: 0, players: [hostMartin, playerNils],
                    lots: [lot0Scored, lot1Fresh] }
    when c: EndAuction { gameId: gameId }
    then x: LotsRemain
  test "cannot end before the last lot is revealed"
    given s: Game { phase: started, currentLotIndex: 1, players: [hostMartin, playerNils],
                    lots: [lot0Scored, lot1BothIn] }
    when c: EndAuction { gameId: gameId }
    then x: LotsRemain

slice "👀 Final Standings"
  v: "Scoreboard" { gameId: Guid, finalScoreboard: ScoreboardEntry[], winnerIds: Guid[] }
  test "shows the final scoreboard and winner"
    given e: Game / AuctionEnded { finalScoreboard: [sbMartin20, sbNils5], winnerIds: [martinId], endedAt: endedAt }
    then v: "Scoreboard" { finalScoreboard: [sbMartin20, sbNils5], winnerIds: [martinId] }

slice "👀 Decision Model"
  s: Game {
    gameId: Guid, joinCode: Guid, packId: string, phase: AuctionPhase (lobby|started|ended), hostPlayerId: Guid,
    players: Player[], currentLotIndex: int, lots: LotRound[], finalScoreboard: ScoreboardEntry[],
    winnerIds: Guid[] }
    absent: AuctionNotFound
  test "state folds a bid into the decision model"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / BidPlaced { playerId: martinId, lotIndex: 0, amount: 70 }
    then s: Game { phase: started, hostPlayerId: martinId, currentLotIndex: 0, lots: [lot0MartinOnly, lot1Fresh] }
  test "resolving a lot folds the reveal and profits into that lot"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / BidPlaced { playerId: martinId, lotIndex: 0, amount: 70 }
          e: Game / BidPlaced { playerId: nilsId, lotIndex: 0, amount: 90 }
          e: Game / LotRevealed { lotIndex: 0, trueWorth: 100, winnerIds: [nilsId], pricePaid: 90 }
          e: Game / RoundScored { lotIndex: 0, playerId: martinId, profit: 0, totalScore: 0 }
          e: Game / RoundScored { lotIndex: 0, playerId: nilsId, profit: 10, totalScore: 10 }
    then s: Game { phase: started, currentLotIndex: 0, lots: [lot0ResolvedFull, lot1Fresh] }
  test "an opened game waits in the lobby"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
    then s: Game { phase: lobby, hostPlayerId: martinId }
  test "the next round advances the current index"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / NextLotStarted { lotIndex: 1 }
    then s: Game { phase: started, currentLotIndex: 1 }
  test "an ended game rests in its terminal phase"
    given e: Game / AuctionOpened { joinCode: joinCode, hostPlayerId: martinId, lots: [lot0, lot1] }
          e: Game / PlayerJoined { playerId: nilsId, playerName: Nils }
          e: Game / AuctionStarted
          e: Game / AuctionEnded { winnerIds: [martinId], endedAt: endedAt }
    then s: Game { phase: ended }

/-! What follows from the lifecycle declared above, for any bodies. It is proved here, where no body exists yet:
`Decider.lean` imports this file. -/
em_laws BlindBudet
