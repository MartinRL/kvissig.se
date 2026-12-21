import S8.BlindBudet.Vocabulary

/-!
# BlindBudet: fixtures

The values the spec's tests name (`hostMartin`, `lot0BothIn`, `sbNils5`, ...), after
`src/Blindbudet.Domain.Tests/Fixtures.cs`. A test names a fixture; a name with no definition here stops the build.
Since S8 the document does not need them to elaborate: `em_model` collects the names its scenarios use into the
structure `FixtureSet`, and the last line of this file fills that structure from the definitions below.
-/

namespace BlindBudet.Fixtures

def martinId : Guid := ⟨0x11111111111111111111111111111111⟩
def nilsId : Guid := ⟨0x22222222222222222222222222222222⟩
def svenId : Guid := ⟨0x33333333333333333333333333333333⟩
def gameId : Guid := ⟨0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa⟩
def joinCode : Guid := ⟨0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb⟩

/-- A join code or game id that resolves to nothing. -/
def unknown : Guid := ⟨0xffffffffffffffffffffffffffffffff⟩

def hostMartin : Player := { playerId := martinId, name := "Martin", isHost := true }
def playerNils : Player := { playerId := nilsId, name := "Nils", isHost := false }
def playerSven : Player := { playerId := svenId, name := "Sven", isHost := false }

def lot0 : Lot := { description := "lot0", trueWorth := 100, unit := "lot0U" }
def lot1 : Lot := { description := "lot1", trueWorth := 50, unit := "lot1U" }

def pack : AuctionPack := { packId := "blindbudet", name := "Blindbudet", lots := [lot0, lot1] }

/-- A pool of ten lots under a "mini" slug, to exercise the sampling (`miniAuctionSize = 7`). -/
def miniPack : AuctionPack :=
  { packId := "blindbudet-mini"
    name := "Blindbudet mini"
    lots :=
      [⟨"lot0", 0, "u"⟩, ⟨"lot1", 10, "u"⟩, ⟨"lot2", 20, "u"⟩, ⟨"lot3", 30, "u"⟩, ⟨"lot4", 40, "u"⟩,
       ⟨"lot5", 50, "u"⟩, ⟨"lot6", 60, "u"⟩, ⟨"lot7", 70, "u"⟩, ⟨"lot8", 80, "u"⟩, ⟨"lot9", 90, "u"⟩] }

/-- The fixed clock. -/
def now : DateTimeOffset := ⟨2026010112⟩
def openedAt : DateTimeOffset := now
def joinedAt : DateTimeOffset := now
def startedAt : DateTimeOffset := now
def bidAt : DateTimeOffset := now
def endedAt : DateTimeOffset := now

/-! ## Rounds -/

def lot0Fresh : LotRound := { lot := lot0 }
def lot1Fresh : LotRound := { lot := lot1 }
def lot0Nils50 : LotRound := { lot := lot0, bids := [(nilsId, 50)] }
def lot0MartinOnly : LotRound := { lot := lot0, bids := [(martinId, 70)] }
def lot0BothIn : LotRound := { lot := lot0, bids := [(martinId, 70), (nilsId, 90)] }
def lot0MartinOverbid : LotRound := { lot := lot0, bids := [(martinId, 120), (nilsId, 80)] }
def lot0Tied80 : LotRound := { lot := lot0, bids := [(martinId, 80), (nilsId, 80)] }
def lot0Exact100 : LotRound := { lot := lot0, bids := [(martinId, 100), (nilsId, 100)] }
def lot0AllOverbid : LotRound := { lot := lot0, bids := [(martinId, 120), (nilsId, 150)] }
def lot1BothIn : LotRound := { lot := lot1, bids := [(martinId, 40), (nilsId, 30)] }

def lot0Resolved : LotRound :=
  { lot := lot0, bids := [(martinId, 60), (nilsId, 90)], trueWorth := some 100, winnerIds := [nilsId]
    pricePaid := some 90, profits := [(martinId, 0), (nilsId, 10)], resolved := true }

def lot0Scored : LotRound :=
  { lot := lot0, trueWorth := some 100, winnerIds := [nilsId], pricePaid := some 90
    profits := [(martinId, 0), (nilsId, 10)], resolved := true }

def lot0ResolvedFull : LotRound :=
  { lot := lot0, bids := [(martinId, 70), (nilsId, 90)], trueWorth := some 100, winnerIds := [nilsId]
    pricePaid := some 90, profits := [(martinId, 0), (nilsId, 10)], resolved := true }

def lot0Profits20And0 : LotRound := { lot := lot0, profits := [(martinId, 20), (nilsId, 0)], resolved := true }
def lot1Profits0And5 : LotRound := { lot := lot1, profits := [(martinId, 0), (nilsId, 5)], resolved := true }
def lot0Profits10Each : LotRound := { lot := lot0, profits := [(martinId, 10), (nilsId, 10)], resolved := true }
def lot1Profits5Each : LotRound := { lot := lot1, profits := [(martinId, 5), (nilsId, 5)], resolved := true }

/-! ## View rows -/

def ob0AllPending : OutstandingBid := { lotIndex := 0, pendingPlayerIds := [martinId, nilsId], allBidsIn := false }
def ob1AllPending : OutstandingBid := { lotIndex := 1, pendingPlayerIds := [martinId, nilsId], allBidsIn := false }
def ob0NilsPending : OutstandingBid := { lotIndex := 0, pendingPlayerIds := [nilsId], allBidsIn := false }
def ob0AllIn : OutstandingBid := { lotIndex := 0, pendingPlayerIds := [], allBidsIn := true }

def ppMartin0 : PlayerProfit := { playerId := martinId, profit := 0, totalScore := 0 }
def ppNils10 : PlayerProfit := { playerId := nilsId, profit := 10, totalScore := 10 }

def sbMartin20 : ScoreboardEntry := { playerId := martinId, playerName := "Martin", totalScore := 20 }
def sbNils5 : ScoreboardEntry := { playerId := nilsId, playerName := "Nils", totalScore := 5 }
def sbMartin15 : ScoreboardEntry := { playerId := martinId, playerName := "Martin", totalScore := 15 }
def sbNils15 : ScoreboardEntry := { playerId := nilsId, playerName := "Nils", totalScore := 15 }

/-- The stub context: a fixed clock, the two fixture packs, and a random source that always draws 0.
The C# fixture mints real Guids (asserted only as "not default"); here the k-th Guid of a decision is fixed. -/
def context : Context :=
  { newGuid := fun k => ⟨0xc0000000 + k⟩
    now := now
    findPack := fun slug =>
      if slug = "blindbudet" then some pack else if slug = "blindbudet-mini" then some miniPack else none
    nextRandom := fun _ _ => 0 }

end BlindBudet.Fixtures

/-! The obligation `FixtureSet` of the generated document, discharged by name. -/
em_fixtures BlindBudet from BlindBudet.Fixtures
