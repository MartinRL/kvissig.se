import S7.BlindBudet.Spec

/-!
# BlindBudet: the bodies (stratum 2)

`decide` and `evolve`, written after `src/Blindbudet.Domain/Decider.Impl.cs` as it stands on 2026-12-20, with the
derived methods of `State.cs` and the projections of `Projections.cs`. One Lean function per C# partial method, in
the same order and with the same gate order (ADR 023).

As in the C#, a body holds nothing of the lifecycle: no guard on the empty state or on the phase, and no phase
assignment. The elaborator generated those from the document (`Lifecycle.refusal`, `evolveWith`). A body answers
in the rejections and the events of its own slice (`PlaceBidRejection`, `PlaceBidEvent`), so it cannot return a
lifecycle rejection.

Where the C# throws instead of returning a `Result`, the body says so with `Outcome.throws` and the name of the
site. Every other place where a meaning had to be chosen is marked `CHOSEN`. RESULTS.md lists them all (P8).
-/

namespace BlindBudet

/-- What a C# `Decide*` body does with a command: it returns `Ok`, it returns `Err`, or it throws. `ρ` and `ε` are
the rejections and the events of the body's own slice. -/
inductive Outcome (ρ ε : Type) where
  | ok (events : List ε)
  | rejected (rejection : ρ)
  | throws (site : String)
  deriving DecidableEq, Repr

/-- The obligation's type has no third case. CHOSEN: where the C# throws, nothing is appended, so no events. -/
def Outcome.toExcept {ρ ε : Type} : Outcome ρ ε → Except ρ (List ε)
  | .ok events => .ok events
  | .rejected rejection => .error rejection
  | .throws _ => .ok []

/-- A body's answer in the model's rejections and events (what `Em.lift` does to the obligation). -/
def Outcome.lift {ρ ε : Type} (f : ρ → Rejection) (g : ε → Event) : Outcome ρ ε → Outcome Rejection Event
  | .ok events => .ok (events.map g)
  | .rejected rejection => .rejected (f rejection)
  | .throws site => .throws site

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

/-- C# `InDeck`: whether `i` names a lot of the deck. -/
def inDeck (state : State) (i : Int) : Bool :=
  Decidable.decide (0 ≤ i) && Decidable.decide (i < state.lots.length)

/-- C# `IsCurrent`: whether `i` names the lot being played. False for every `i` while there is no current lot (the
current index is -1 before the start). -/
def isCurrent (state : State) (i : Int) : Bool :=
  i == state.currentLotIndex && inDeck state i

/-- C# `IsPlayer`: whether the id is that of a player of this auction. -/
def isPlayer (state : State) (playerId : Guid) : Bool :=
  state.players.any fun p => p.playerId == playerId

/-- C# `InDeck(i) && Lots[i].Resolved`. (`lotAt?` is the lot exactly when `i` is inside the deck.) -/
def lotResolved (state : State) (i : Int) : Bool :=
  match lotAt? state.lots i with
  | some round => round.resolved
  | none => false

/-- C# `CurrentLotResolved`: whether the current lot has been revealed. False while there is none. -/
def currentLotResolved (state : State) : Bool :=
  lotResolved state state.currentLotIndex

/-- C# `HasNextLot`: whether another lot follows the current one. -/
def hasNextLot (state : State) : Bool :=
  Decidable.decide (state.currentLotIndex + 1 < state.lots.length)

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
def scoreEvents (state : State) (lotIndex : Int) (winnerIds : List Guid) (profitOfWinner : Int) :
    List RevealLotEvent :=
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

/-! ## Decide

The bodies, with their own gates in the order the C# asks them (ADR 023): who sends the command, which lot it names,
whether the lot being played is finished. -/

def decideOpenAuction (_state : State) (hostName packId : String) (context : Context) :
    Outcome OpenAuctionRejection OpenAuctionEvent :=
  match context.findPack packId with
  | none => .rejected .AuctionPackNotFound
  | some pack =>
    let gameId := context.newGuid 0
    let hostPlayerId := context.newGuid 1
    let joinCode := context.newGuid 2
    let lots :=
      if containsMini packId then sampleLots pack.lots miniAuctionSize context.nextRandom else pack.lots
    .ok [.AuctionOpened gameId hostPlayerId hostName joinCode packId lots context.now]

def decideJoinAuction (state : State) (_joinCode : Guid) (playerName : String) (context : Context) :
    Outcome JoinAuctionRejection JoinAuctionEvent :=
  if state.players.any (fun p => p.name == playerName) then .rejected .NameAlreadyTaken
  else .ok [.PlayerJoined state.gameId (context.newGuid 0) playerName context.now]

def decideStartAuction (state : State) (_gameId : Guid) (context : Context) :
    Outcome StartAuctionRejection StartAuctionEvent :=
  if state.players.length < 2 then .rejected .NotEnoughPlayers
  else .ok [.AuctionStarted state.gameId state.hostPlayerId 0 context.now]

/-- C# `LotGate`: the gate of a command that names a lot. A lot that is already resolved answers so wherever the
auction has moved since; every other lot than the one being played is refused, which covers a later lot and any
index outside the deck. `none`: the command is let through, and the lot it names is in the deck. -/
def lotGate {ρ : Type} (resolved notCurrent : ρ) (state : State) (lotIndex : Int) : Option ρ :=
  if lotResolved state lotIndex then some resolved
  else if isCurrent state lotIndex then none
  else some notCurrent

def decidePlaceBid (state : State) (_gameId playerId : Guid) (lotIndex : Int) (amount : Int)
    (context : Context) : Outcome PlaceBidRejection PlaceBidEvent :=
  if !isPlayer state playerId then .rejected .PlayerNotInAuction
  else if amount < 0 then .rejected .BidNegative
  else
    match lotGate (ρ := PlaceBidRejection) .LotAlreadyResolved .NotCurrentLot state lotIndex with
    | some refused => .rejected refused
    | none =>
      match lotAt? state.lots lotIndex with
      -- Dead: the gate lets an index of the deck through and no other (`throws_iff`).
      | none => .throws "PlaceBid: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)"
      | some round =>
        if (round.bids.lookup playerId).isSome then .rejected .AlreadyBid
        else .ok [.BidPlaced state.gameId playerId lotIndex amount context.now]

def decideRevealLot (state : State) (_gameId : Guid) (lotIndex : Int) (_context : Context) :
    Outcome RevealLotRejection RevealLotEvent :=
  match lotGate (ρ := RevealLotRejection) .LotAlreadyResolved .NotCurrentLot state lotIndex with
  | some refused => .rejected refused
  | none =>
    match lotAt? state.lots lotIndex with
    -- Dead, as in `decidePlaceBid`.
    | none => .throws "RevealLot: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)"
    | some round =>
      if !(pendingIn state.players round).isEmpty then .rejected .NotAllBidsIn
      else
        let r := resolve state.players round
        match winnerProfit round.lot.trueWorth r.winningBid r.winnerIds with
        | none => .throws "RevealLot: (trueWorth - winningBid) / trueWorth (DivideByZeroException)"
        | some profitOfWinner =>
          .ok (.LotRevealed state.gameId lotIndex round.lot.trueWorth r.winnerIds r.winningBid ::
            scoreEvents state lotIndex r.winnerIds profitOfWinner)

def decideAskNextLot (state : State) (_gameId : Guid) (_context : Context) :
    Outcome AskNextLotRejection AskNextLotEvent :=
  if !currentLotResolved state then .rejected .LotNotResolved
  else if !hasNextLot state then .rejected .NoNextLot
  else .ok [.NextLotStarted state.gameId (state.currentLotIndex + 1)]

def decideEndAuction (state : State) (_gameId : Guid) (context : Context) :
    Outcome EndAuctionRejection EndAuctionEvent :=
  if !currentLotResolved state || hasNextLot state then .rejected .LotsRemain
  else
    let scoreboard := state.players.map fun p => ScoreboardEntry.mk p.playerId p.name (totalScore state p.playerId)
    match scoreboard with
    | [] => .throws "EndAuction: scoreboard.Max on an empty sequence (InvalidOperationException)"
    | first :: rest =>
      let maxTotal := rest.foldl (fun m e => max m e.totalScore) first.totalScore
      let winnerIds := (scoreboard.filter fun e => e.totalScore == maxTotal).map (·.playerId)
      .ok [.AuctionEnded state.gameId scoreboard winnerIds context.now]

/-! ## Evolve

No body assigns the phase: `evolveWith` gives the state the phase an event `enters:` after the fold written here,
and the phase it had before for an event that enters none. -/

def evolveAuctionOpened (state : State) (gameId hostPlayerId : Guid) (hostName : String) (joinCode : Guid)
    (packId : String) (lots : List Lot) (_openedAt : DateTimeOffset) : State :=
  { state with
    gameId := gameId
    joinCode := joinCode
    packId := packId
    hostPlayerId := hostPlayerId
    players := [{ playerId := hostPlayerId, name := hostName, isHost := true }]
    lots := lots.map fun l => { lot := l } }

def evolvePlayerJoined (state : State) (_gameId playerId : Guid) (playerName : String)
    (_joinedAt : DateTimeOffset) : State :=
  { state with players := state.players ++ [{ playerId := playerId, name := playerName, isHost := false }] }

def evolveAuctionStarted (state : State) (_gameId _hostPlayerId : Guid) (firstLotIndex : Int)
    (_startedAt : DateTimeOffset) : State :=
  { state with currentLotIndex := firstLotIndex }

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
  { state with finalScoreboard := finalScoreboard, winnerIds := winnerIds }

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

/-- What the body of a command does, in the model's rejections and events, a throw included. -/
def bodyOutcome (state : State) (command : Command) (context : Context) : Outcome Rejection Event :=
  match command with
  | .OpenAuction hostName packId =>
    (decideOpenAuction state hostName packId context).lift OpenAuctionRejection.toRejection OpenAuctionEvent.toEvent
  | .JoinAuction joinCode playerName =>
    (decideJoinAuction state joinCode playerName context).lift JoinAuctionRejection.toRejection JoinAuctionEvent.toEvent
  | .StartAuction gameId =>
    (decideStartAuction state gameId context).lift StartAuctionRejection.toRejection StartAuctionEvent.toEvent
  | .PlaceBid gameId playerId lotIndex amount =>
    (decidePlaceBid state gameId playerId lotIndex amount context).lift
      PlaceBidRejection.toRejection PlaceBidEvent.toEvent
  | .RevealLot gameId lotIndex =>
    (decideRevealLot state gameId lotIndex context).lift RevealLotRejection.toRejection RevealLotEvent.toEvent
  | .AskNextLot gameId =>
    (decideAskNextLot state gameId context).lift AskNextLotRejection.toRejection AskNextLotEvent.toEvent
  | .EndAuction gameId =>
    (decideEndAuction state gameId context).lift EndAuctionRejection.toRejection EndAuctionEvent.toEvent

/-- `decide` before the third case is folded away: what the C# does, a throw included. As in the generated
`decideWith`, the lifecycle answers first (absent, then the phase), then the body. -/
def outcome (state : State) (command : Command) (context : Context) : Outcome Rejection Event :=
  match Lifecycle.refusal command state.phase with
  | some rejection => .rejected rejection
  | none => bodyOutcome state command context

theorem lift_toExcept {ρ ε : Type} (f : ρ → Rejection) (g : ε → Event) (o : Outcome ρ ε) :
    Em.lift f g o.toExcept = (o.lift f g).toExcept := by
  cases o <;> rfl

theorem decide_eq_outcome (state : State) (command : Command) (context : Context) :
    decide state command context = (outcome state command context).toExcept := by
  unfold decide decideWith outcome
  cases Lifecycle.refusal command state.phase with
  | some rejection => rfl
  | none => cases command <;> exact lift_toExcept _ _ _

end BlindBudet
