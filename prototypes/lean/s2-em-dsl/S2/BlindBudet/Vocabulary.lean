/-!
# BlindBudet: the vocabulary the em document refers to

The prop types an em document names but does not define (`Guid`, `decimal`, `Lot[]`, `Player[]`, `LotRound`, ...),
and the `Context` the decider is handed. In the C# these are `Lots.cs`, `State.cs`, the row records of
`Projections.cs` and `AuctionContext` in `Decider.Impl.cs`: hand-written, stratum 2.

Every type below is a place where the meaning in Lean and in C# may differ. RESULTS.md lists them (prediction P8).
-/

namespace BlindBudet

/-- C# `Guid`: 128 bits. Here any natural number; `default` is `Guid.Empty`. Freshness is not modelled. -/
structure Guid where
  val : Nat
  deriving DecidableEq, Repr, Inhabited

/-- C# `DateTimeOffset`. Only ever copied and compared for equality. -/
structure DateTimeOffset where
  ticks : Int
  deriving DecidableEq, Repr, Inhabited

/-! The primitive annotations of an em document, and the Lean type each one is read as (the header of the
document says so, `types string := String, ...`). Each line is a place where the two languages differ:

- `string` is `String`: C# is UTF-16 with ordinal comparison, Lean is Unicode scalar values compared by code point.
- `int` is `Int`: C# has 32 bits and wraps or throws, Lean is unbounded.
- `decimal` is `Int`: C# has a 96-bit mantissa and a scale of 0..28. Here an amount is an integer count of one
  common unit (for instance 10^-28): order, equality, subtraction and the ratio a score is built on are the same in
  any unit (`winnerProfit_unit`). An `abbrev decimal := Int` would have read better, but `omega` does not look
  through an abbreviation, so the types are written as the Lean types they are.
- `bool` is `Bool`. -/


structure Player where
  playerId : Guid
  name : String
  isHost : Bool
  deriving DecidableEq, Repr, Inhabited

structure Lot where
  description : String
  trueWorth : Int
  unit : String
  deriving DecidableEq, Repr, Inhabited

structure AuctionPack where
  packId : String
  name : String
  lots : List Lot
  deriving DecidableEq, Repr, Inhabited

/-- The lot card and how it is being bid on. C# keys `Bids` and `Profits` by player in a `Dictionary`; here they are
association lists in insertion order, which is the order a .NET `Dictionary` without removals enumerates in. -/
structure LotRound where
  lot : Lot
  bids : List (Guid × Int) := []
  trueWorth : Option Int := none
  winnerIds : List Guid := []
  pricePaid : Option Int := none
  profits : List (Guid × Int) := []
  resolved : Bool := false
  deriving DecidableEq, Repr, Inhabited

structure ScoreboardEntry where
  playerId : Guid
  playerName : String
  totalScore : Int
  deriving DecidableEq, Repr, Inhabited

structure OutstandingBid where
  lotIndex : Int
  pendingPlayerIds : List Guid
  allBidsIn : Bool
  deriving DecidableEq, Repr, Inhabited

structure PlayerProfit where
  playerId : Guid
  profit : Int
  totalScore : Int
  deriving DecidableEq, Repr, Inhabited

/-- C# `AuctionContext`: four impure functions. Here a decision sees them as values:
the k-th Guid it mints, the one instant it reads, the pack resolver, and the k-th random draw below a bound. -/
structure Context where
  newGuid : Nat → Guid
  now : DateTimeOffset
  findPack : String → Option AuctionPack
  nextRandom : Nat → Nat → Nat

/-! ## Dictionaries and indexing, as the C# uses them -/

/-- C# `new Dictionary<K, V>(d) { [k] = v }`: replace in place, or append. -/
def upsert {κ α : Type} [DecidableEq κ] (k : κ) (v : α) : List (κ × α) → List (κ × α)
  | [] => [(k, v)]
  | (k', v') :: rest => if k' = k then (k, v) :: rest else (k', v') :: upsert k v rest

/-- C# `Lots[index]`. Where the C# throws `ArgumentOutOfRangeException` this gives `none`. -/
def lotAt? (lots : List LotRound) (index : Int) : Option LotRound :=
  if index < 0 then none else lots[index.toNat]?

def mapLotFrom (f : LotRound → LotRound) (index : Int) : Int → List LotRound → List LotRound
  | _, [] => []
  | k, l :: ls => (if k = index then f l else l) :: mapLotFrom f index (k + 1) ls

/-- C# `MapLot`: `lots.Select((l, i) => i == index ? map(l) : l)`. An index out of range changes nothing. -/
def mapLot (lots : List LotRound) (index : Int) (f : LotRound → LotRound) : List LotRound :=
  mapLotFrom f index 0 lots

end BlindBudet
