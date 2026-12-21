import S2.BlindBudet.Spec

/-!
# BlindBudet: the bodies (stratum 2)

`decide` and `evolve`, written after `src/Blindbudet.Domain/Decider.Impl.cs`, with the derived methods of `State.cs`
and the projections of `Projections.cs`. One Lean function per C# partial method, in the same order and with the
same guard order.

Where the C# throws instead of returning a `Result`, the body says so with `Outcome.throws` and the name of the
site. Every other place where a meaning had to be chosen is marked `CHOSEN`. RESULTS.md lists them all (P8).
-/

namespace BlindBudet

/-- What a C# `Decide*` body does with a command: it returns `Ok`, it returns `Err`, or it throws. -/
inductive Outcome where
  | ok (events : List Event)
  | rejected (rejection : Rejection)
  | throws (site : String)
  deriving DecidableEq, Repr

/-- The obligation's type has no third case. CHOSEN: where the C# throws, nothing is appended, so no events. -/
def Outcome.toExcept : Outcome → Except Rejection (List Event)
  | .ok events => .ok events
  | .rejected rejection => .error rejection
  | .throws _ => .ok []

/-- C# `Decider.MiniAuctionSize`. -/
def miniAuctionSize : Nat := 7

/-- C# `AuctionState.Initial`: the empty state. `phase := none` is the C# sentinel `AuctionPhase.NotCreated`. -/
def initial : State where
  gameId := default
  joinCode := default
  packId := ""
  phase := none
  hostPlayerId := default
  players := []
  currentLotIndex := -1
  lots := []
  finalScoreboard := []
  winnerIds := []

/-! ## Derived state (`State.cs`) -/

/-- C# `PendingBidPlayerIds`, for a lot already looked up. -/
def pendingIn (players : List Player) (round : LotRound) : List Guid :=
  (players.filter fun p => !(round.bids.lookup p.playerId).isSome).map (·.playerId)

/-- C# `TotalScore`: `Lots.Where(l => l.Resolved).Sum(l => l.Profits.TryGetValue(id, out var s) ? s : 0)`.
The C# sum is checked (`OverflowException` past 2^31 - 1); this one is unbounded (`totalScore_le`). -/
def totalScore (state : State) (playerId : Guid) : Int :=
  ((state.lots.filter (·.resolved)).map fun l => (l.profits.lookup playerId).getD 0).sum

/-! ## Scoring -/

/-- C# `Math.Round(n / d, MidpointRounding.AwayFromZero)` on the exact quotient: the nearest integer, a half going
away from zero. For `d = 0` this is `0` (Lean's `x / 0 = 0`); the C# throws `DivideByZeroException` there, and
`winnerProfit` says so before calling it. -/
def roundHalfAway (n d : Int) : Int :=
  let an : Int := n.natAbs
  let ad : Int := d.natAbs
  let q := (2 * an + ad) / (2 * ad)
  if (n < 0 ∧ 0 < d) ∨ (0 < n ∧ d < 0) then -q else q

/-- C# `round.Bids.Where(kv => kv.Value <= trueWorth)`: the bids that are not overbids. -/
def validBids (trueWorth : Int) (bids : List (Guid × Int)) : List (Guid × Int) :=
  bids.filter fun kv => kv.2 ≤ trueWorth

/-- C# `Max(kv => kv.Value)` over a sequence known to be non-empty: its first value, then the rest. -/
def maxValue : Int → List (Guid × Int) → Int
  | m, [] => m
  | m, kv :: rest => maxValue (max m kv.2) rest

/-- Who wins a lot and on which bid. -/
structure Resolution where
  winnerIds : List Guid
  winningBid : Int
  deriving DecidableEq, Repr

/-- The 0-100 rule of `DecideRevealLot`: an overbid is out; the highest valid bid wins; every player on it wins. -/
def resolve (players : List Player) (round : LotRound) : Resolution :=
  match validBids round.lot.trueWorth round.bids with
  | [] => { winnerIds := [], winningBid := 0 }
  | kv :: rest =>
    let winningBid := maxValue kv.2 rest
    { winnerIds := (players.filter fun p => round.bids.lookup p.playerId == some winningBid).map (·.playerId)
      winningBid := winningBid }

/-- C# `winnerProfit`. `none` is the one input on which the C# divides by zero. -/
def winnerProfit (trueWorth winningBid : Int) (winnerIds : List Guid) : Option Int :=
  if winnerIds.isEmpty then some 0
  else if winningBid = trueWorth then some 10
  else if trueWorth = 0 then none
  else some (roundHalfAway ((trueWorth - winningBid) * 100) trueWorth)

/-- One `RoundScored` per player, in the order of `Players`. -/
def scoreEvents (state : State) (lotIndex : Int) (winnerIds : List Guid) (profitOfWinner : Int) : List Event :=
  state.players.map fun p =>
    let profit := if winnerIds.contains p.playerId then profitOfWinner else 0
    .RoundScored state.gameId lotIndex p.playerId profit (totalScore state p.playerId + profit)

/-! ## Sampling a mini pack -/

/-- C# `command.PackId.Contains("mini")`: ordinal substring. -/
def isInfix : List Char → List Char → Bool
  | [], _ => true
  | _ :: _, [] => false
  | p, c :: cs => p.isPrefixOf (c :: cs) || isInfix p cs

def containsMini (packId : String) : Bool :=
  isInfix "mini".toList packId.toList

/-- C# `(copy[i], copy[j]) = (copy[j], copy[i])`. CHOSEN: an index out of range changes nothing; the C# throws. -/
def swapAt (xs : List Lot) (i j : Nat) : List Lot :=
  match xs[i]?, xs[j]? with
  | some a, some b => (xs.set i b).set j a
  | _, _ => xs

/-- The Fisher-Yates loop `for (i = Count - 1; i > 0; i--)`, drawing `next(i + 1)` each round. -/
def shuffle (next : Nat → Nat → Nat) : Nat → Nat → List Lot → List Lot
  | 0, _, xs => xs
  | i + 1, call, xs => shuffle next i (call + 1) (swapAt xs (i + 1) (next call (i + 2)))

/-- C# `SampleLots`. -/
def sampleLots (pool : List Lot) (count : Nat) (next : Nat → Nat → Nat) : List Lot :=
  if pool.length ≤ count then pool else (shuffle next (pool.length - 1) 0 pool).take count

/-! ## Decide -/

def decideOpenAuction (_state : State) (hostName packId : String) (context : Context) : Outcome :=
  match context.findPack packId with
  | none => .rejected .AuctionPackNotFound
  | some pack =>
    let gameId := context.newGuid 0
    let hostPlayerId := context.newGuid 1
    let joinCode := context.newGuid 2
    let lots :=
      if containsMini packId then sampleLots pack.lots miniAuctionSize context.nextRandom else pack.lots
    .ok [.AuctionOpened gameId hostPlayerId hostName joinCode packId lots context.now]

def decideJoinAuction (state : State) (_joinCode : Guid) (playerName : String) (context : Context) : Outcome :=
  match state.phase with
  | none => .rejected .AuctionNotFound
  | some .lobby =>
    if state.players.any (fun p => p.name == playerName) then .rejected .NameAlreadyTaken
    else .ok [.PlayerJoined state.gameId (context.newGuid 0) playerName context.now]
  | some _ => .rejected .AuctionAlreadyStarted

def decideStartAuction (state : State) (_gameId : Guid) (context : Context) : Outcome :=
  if state.phase.isNone then .rejected .AuctionNotFound
  else if state.players.length < 2 then .rejected .NotEnoughPlayers
  else .ok [.AuctionStarted state.gameId state.hostPlayerId 0 context.now]

def decidePlaceBid (state : State) (_gameId playerId : Guid) (lotIndex : Int) (amount : Int)
    (context : Context) : Outcome :=
  if state.phase.isNone then .rejected .AuctionNotFound
  else if amount < 0 then .rejected .BidNegative
  else
    match lotAt? state.lots lotIndex with
    | none => .throws "PlaceBid: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)"
    | some round =>
      if round.resolved then .rejected .LotAlreadyResolved
      else if (round.bids.lookup playerId).isSome then .rejected .AlreadyBid
      else .ok [.BidPlaced state.gameId playerId lotIndex amount context.now]

def decideRevealLot (state : State) (_gameId : Guid) (lotIndex : Int) (_context : Context) : Outcome :=
  match lotAt? state.lots lotIndex with
  -- With players the C# throws inside `AllBidsIn`, without players one line later: it throws either way.
  | none => .throws "RevealLot: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)"
  | some round =>
    if !(pendingIn state.players round).isEmpty then .rejected .NotAllBidsIn
    else if round.resolved then .rejected .LotAlreadyResolved
    else
      let r := resolve state.players round
      match winnerProfit round.lot.trueWorth r.winningBid r.winnerIds with
      | none => .throws "RevealLot: (trueWorth - winningBid) / trueWorth (DivideByZeroException)"
      | some profitOfWinner =>
        .ok (.LotRevealed state.gameId lotIndex round.lot.trueWorth r.winnerIds r.winningBid ::
          scoreEvents state lotIndex r.winnerIds profitOfWinner)

def decideAskNextLot (state : State) (_gameId : Guid) (_context : Context) : Outcome :=
  .ok [.NextLotStarted state.gameId (state.currentLotIndex + 1)]

def decideEndAuction (state : State) (_gameId : Guid) (context : Context) : Outcome :=
  let scoreboard := state.players.map fun p => ScoreboardEntry.mk p.playerId p.name (totalScore state p.playerId)
  match scoreboard with
  | [] => .throws "EndAuction: scoreboard.Max on an empty sequence (InvalidOperationException)"
  | first :: rest =>
    let maxTotal := rest.foldl (fun m e => max m e.totalScore) first.totalScore
    let winnerIds := (scoreboard.filter fun e => e.totalScore == maxTotal).map (·.playerId)
    .ok [.AuctionEnded state.gameId scoreboard winnerIds context.now]

/-! ## Evolve -/

def evolveAuctionOpened (state : State) (gameId hostPlayerId : Guid) (hostName : String) (joinCode : Guid)
    (packId : String) (lots : List Lot) (_openedAt : DateTimeOffset) : State :=
  { state with
    gameId := gameId
    joinCode := joinCode
    packId := packId
    hostPlayerId := hostPlayerId
    phase := some .lobby
    players := [{ playerId := hostPlayerId, name := hostName, isHost := true }]
    lots := lots.map fun l => { lot := l } }

def evolvePlayerJoined (state : State) (_gameId playerId : Guid) (playerName : String)
    (_joinedAt : DateTimeOffset) : State :=
  { state with players := state.players ++ [{ playerId := playerId, name := playerName, isHost := false }] }

def evolveAuctionStarted (state : State) (_gameId _hostPlayerId : Guid) (firstLotIndex : Int)
    (_startedAt : DateTimeOffset) : State :=
  { state with phase := some .started, currentLotIndex := firstLotIndex }

def evolveBidPlaced (state : State) (_gameId playerId : Guid) (lotIndex : Int) (amount : Int)
    (_bidAt : DateTimeOffset) : State :=
  { state with lots := mapLot state.lots lotIndex fun l => { l with bids := upsert playerId amount l.bids } }

def evolveLotRevealed (state : State) (_gameId : Guid) (lotIndex : Int) (trueWorth : Int)
    (winnerIds : List Guid) (pricePaid : Int) : State :=
  { state with
    lots := mapLot state.lots lotIndex fun l =>
      { l with trueWorth := some trueWorth, winnerIds := winnerIds, pricePaid := some pricePaid, resolved := true } }

def evolveRoundScored (state : State) (_gameId : Guid) (lotIndex : Int) (playerId : Guid) (profit : Int)
    (_totalScore : Int) : State :=
  { state with lots := mapLot state.lots lotIndex fun l => { l with profits := upsert playerId profit l.profits } }

def evolveNextLotStarted (state : State) (_gameId : Guid) (lotIndex : Int) : State :=
  { state with currentLotIndex := lotIndex }

def evolveAuctionEnded (state : State) (_gameId : Guid) (finalScoreboard : List ScoreboardEntry)
    (winnerIds : List Guid) (_endedAt : DateTimeOffset) : State :=
  { state with phase := some .ended, finalScoreboard := finalScoreboard, winnerIds := winnerIds }

/-! ## Projections (`Projections.cs`)

CHOSEN throughout: where the C# throws (a lot index out of range, a player with no profit, a worth not yet
revealed) the projection reads an empty round, `0` and `0`. No theorem of `Properties.lean` is about a projection. -/

def projectRoster (state : State) : RosterView :=
  { gameId := state.gameId, joinCode := state.joinCode, players := state.players }

def projectLotCard (state : State) : LotCardView :=
  let lot := ((lotAt? state.lots state.currentLotIndex).getD default).lot
  { gameId := state.gameId
    lotIndex := state.currentLotIndex
    totalLots := state.lots.length
    description := lot.description
    unit := lot.unit }

def projectBidProgress (state : State) : BidProgressView :=
  let round := (lotAt? state.lots state.currentLotIndex).getD default
  { gameId := state.gameId
    lotIndex := state.currentLotIndex
    submittedPlayerIds := (state.players.filter fun p => (round.bids.lookup p.playerId).isSome).map (·.playerId)
    pendingPlayerIds := pendingIn state.players round }

def projectOutstandingBids (state : State) : OutstandingBidsView :=
  { gameId := state.gameId
    lots := state.lots.zipIdx.map fun li =>
      { lotIndex := li.2
        pendingPlayerIds := pendingIn state.players li.1
        allBidsIn := (pendingIn state.players li.1).isEmpty } }

/-- C# `RunningTotal`: a player's profits over the resolved lots up to and including one index. -/
def runningTotal (state : State) (playerId : Guid) (upToIndex : Int) : Int :=
  ((state.lots.zipIdx.filter fun li => li.1.resolved && Decidable.decide ((li.2 : Int) ≤ upToIndex)).map
    fun li => (li.1.profits.lookup playerId).getD 0).sum

def projectRoundScores (state : State) : RoundScoresView :=
  let round := (lotAt? state.lots state.currentLotIndex).getD default
  { gameId := state.gameId
    lotIndex := state.currentLotIndex
    trueWorth := round.trueWorth.getD 0
    winnerIds := round.winnerIds
    pricePaid := round.pricePaid.getD 0
    playerProfits := state.players.map fun p =>
      { playerId := p.playerId
        profit := (round.profits.lookup p.playerId).getD 0
        totalScore := runningTotal state p.playerId state.currentLotIndex } }

def projectAuctionProgress (state : State) : AuctionProgressView :=
  { gameId := state.gameId
    lotIndex := state.currentLotIndex
    totalLots := state.lots.length
    resolvedLotCount := (state.lots.filter (·.resolved)).length
    hasNextLot := Decidable.decide (state.currentLotIndex + 1 < state.lots.length) }

def projectScoreboard (state : State) : ScoreboardView :=
  { gameId := state.gameId, finalScoreboard := state.finalScoreboard, winnerIds := state.winnerIds }

/-! ## The obligations, discharged -/

def bodies : Bodies where
  initial := initial
  decideOpenAuction := fun s hostName packId ctx => (decideOpenAuction s hostName packId ctx).toExcept
  decideJoinAuction := fun s joinCode playerName ctx => (decideJoinAuction s joinCode playerName ctx).toExcept
  decideStartAuction := fun s gameId ctx => (decideStartAuction s gameId ctx).toExcept
  decidePlaceBid := fun s gameId playerId lotIndex amount ctx =>
    (decidePlaceBid s gameId playerId lotIndex amount ctx).toExcept
  decideRevealLot := fun s gameId lotIndex ctx => (decideRevealLot s gameId lotIndex ctx).toExcept
  decideAskNextLot := fun s gameId ctx => (decideAskNextLot s gameId ctx).toExcept
  decideEndAuction := fun s gameId ctx => (decideEndAuction s gameId ctx).toExcept
  evolveAuctionOpened := evolveAuctionOpened
  evolvePlayerJoined := evolvePlayerJoined
  evolveAuctionStarted := evolveAuctionStarted
  evolveBidPlaced := evolveBidPlaced
  evolveLotRevealed := evolveLotRevealed
  evolveRoundScored := evolveRoundScored
  evolveNextLotStarted := evolveNextLotStarted
  evolveAuctionEnded := evolveAuctionEnded
  projectRoster := projectRoster
  projectLotCard := projectLotCard
  projectBidProgress := projectBidProgress
  projectOutstandingBids := projectOutstandingBids
  projectRoundScores := projectRoundScores
  projectAuctionProgress := projectAuctionProgress
  projectScoreboard := projectScoreboard

/-- `decide : State → Command → Context → Except Rejection (List Event)`. -/
def decide (state : State) (command : Command) (context : Context) : Except Rejection (List Event) :=
  decideWith bodies state command context

/-- `evolve : State → Event → State`. -/
def evolve (state : State) (event : Event) : State :=
  evolveWith bodies state event

/-- C# `Decider.Fold`. -/
def fold (events : List Event) : State :=
  foldWith bodies events

/-- `decide` before the third case is folded away: what the C# does, a throw included. -/
def outcome (state : State) (command : Command) (context : Context) : Outcome :=
  match command with
  | .OpenAuction hostName packId => decideOpenAuction state hostName packId context
  | .JoinAuction joinCode playerName => decideJoinAuction state joinCode playerName context
  | .StartAuction gameId => decideStartAuction state gameId context
  | .PlaceBid gameId playerId lotIndex amount => decidePlaceBid state gameId playerId lotIndex amount context
  | .RevealLot gameId lotIndex => decideRevealLot state gameId lotIndex context
  | .AskNextLot gameId => decideAskNextLot state gameId context
  | .EndAuction gameId => decideEndAuction state gameId context

theorem decide_eq_outcome (state : State) (command : Command) (context : Context) :
    decide state command context = (outcome state command context).toExcept := by
  cases command <;> rfl

end BlindBudet
