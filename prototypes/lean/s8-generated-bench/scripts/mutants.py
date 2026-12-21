# S8 step 5 (after S6 step 5): plant one small mutation at a time in a COPY of S8/BlindBudet/Decider.lean.
# Each copy lives in its own namespace (Mut.Mxx) under out/mutants/, with nothing else changed,
# and ends with the same three-line adapter Main.lean uses for the bodies themselves.
# DEFINITION.md section 4 registers the list. Run from the spike folder: python scripts/mutants.py
import io
import os

SOURCE = "S8/BlindBudet/Decider.lean"
OUT = "out/mutants"

MUTATIONS = [
    ("M00", "none (control)", None, None),
    ("M01", "overbid test <= becomes <",
     "bids.filter fun kv => kv.2 ≤ trueWorth",
     "bids.filter fun kv => kv.2 < trueWorth"),
    ("M02", "an exact bid scores what the percentage formula gives (0), not the flat 10",
     "else if winningBid = trueWorth then some 10",
     "else if winningBid = trueWorth then some 0"),
    ("M03", "rounding: a half goes down",
     "let q := (2 * an + ad) / (2 * ad)",
     "let q := (2 * an + ad - 1) / (2 * ad)"),
    ("M04", "PlaceBid: the already-bid check answers before the lot gate",
     "    match lotGate (ρ := PlaceBidRejection) .LotAlreadyResolved .NotCurrentLot state lotIndex with\n",
     "    if ((lotAt? state.lots lotIndex).bind fun round => round.bids.lookup playerId).isSome then\n"
     "      .rejected .AlreadyBid\n"
     "    else match lotGate (ρ := PlaceBidRejection) .LotAlreadyResolved .NotCurrentLot state lotIndex with\n"),
    ("M05", "winners listed in bid order, not in player order",
     "(players.filter fun p => round.bids.lookup p.playerId == some winningBid).map (·.playerId)",
     "((round.bids.filter fun kv => kv.2 == winningBid).map (·.1)).filter fun id => players.any (·.playerId == id)"),
    # M06 of S6 (JoinAuction: the name check before the phase check) cannot be planted: the phase check is the
    # elaborator's, and a body is not asked before it has answered.
    ("M07", "rounding: a half goes to the even neighbour (banker's rounding)",
     "let q := (2 * an + ad) / (2 * ad)",
     "let q := if (2 * an) % (2 * ad) = ad ∧ ((2 * an + ad) / (2 * ad)) % 2 = 1 then (2 * an + ad) / (2 * ad) - 1"
     " else (2 * an + ad) / (2 * ad)"),
    ("M08", "totalScore sums over all lots, not only resolved ones",
     "((state.lots.filter (·.resolved)).map fun l => (l.profits.lookup playerId).getD 0).sum",
     "(state.lots.map fun l => (l.profits.lookup playerId).getD 0).sum"),
    ("M09", "evolve of AuctionStarted never moves the lot index backward",
     "{ state with currentLotIndex := firstLotIndex }",
     "{ state with currentLotIndex := max state.currentLotIndex firstLotIndex }"),
    ("M10", "EndAuction: only the first of the tied leaders wins",
     "let winnerIds := (scoreboard.filter fun e => e.totalScore == maxTotal).map (·.playerId)",
     "let winnerIds := ((scoreboard.filter fun e => e.totalScore == maxTotal).map (·.playerId)).take 1"),
    ("M11", "sampleLots: <= becomes < (a pool of exactly seven is shuffled)",
     "if pool.length ≤ count then pool",
     "if pool.length < count then pool"),
    ("M12", "evolve of RoundScored appends the profit instead of replacing the player's entry",
     "{ l with profits := upsert playerId profit l.profits }",
     "{ l with profits := l.profits ++ [(playerId, profit)] }"),
    ("M13", "a gate removed: PlaceBid does not ask whether the sender is a player",
     "  if !isPlayer state playerId then .rejected .PlayerNotInAuction\n"
     "  else if amount < 0 then .rejected .BidNegative\n",
     "  if amount < 0 then .rejected .BidNegative\n"),
    ("M14", "two gates swapped: in the lot gate, not-the-current-lot answers before already-resolved",
     "  if lotResolved state lotIndex then some resolved\n"
     "  else if isCurrent state lotIndex then none\n"
     "  else some notCurrent\n",
     "  if !isCurrent state lotIndex then some notCurrent\n"
     "  else if lotResolved state lotIndex then some resolved\n"
     "  else none\n"),
    ("M15", "the current-lot check loosened to: inside the deck",
     "  else if isCurrent state lotIndex then none\n",
     "  else if inDeck state lotIndex then none\n"),
]

ADAPTER = """/-- S8: this copy, as a decider under comparison (the same adapter `Main.lean` gives the bodies themselves). -/
def decider : S8.Decider where
  initial := initial
  outcome := fun state command context =>
    match outcome state command context with
    | .ok events => .ok events
    | .rejected rejection => .rejected rejection
    | .throws site => .thrown site
  evolve := evolve

"""


def replace_once(text, old, new):
    assert text.count(old) == 1, "expected exactly one occurrence of: " + old
    return text.replace(old, new)


def main():
    original = io.open(SOURCE, encoding="utf-8").read()
    os.makedirs(os.path.join(OUT, "Mut"), exist_ok=True)
    log = []
    for name, what, old, new in MUTATIONS:
        text = original if old is None else replace_once(original, old, new)
        text = replace_once(text, "import S8.BlindBudet.Vocabulary\n", "import S8.BlindBudet.Vocabulary\nimport S8.Replay\n")
        text = replace_once(text, "\nnamespace BlindBudet\n", "\nnamespace Mut." + name + "\nopen BlindBudet\n")
        text = replace_once(text, "end BlindBudet\n", ADAPTER + "end Mut." + name + "\n")
        io.open(os.path.join(OUT, "Mut", name + ".lean"), "w", encoding="utf-8", newline="\n").write(text)
        log.append("## %s: %s\n\n```\n- %s\n+ %s\n```\n" % (name, what, old, new))
    imports = "".join("import Mut.%s\n" % m[0] for m in MUTATIONS)
    entries = ",\n".join('    ("%s: %s", Mut.%s.decider)' % (m[0], m[1], m[0]) for m in MUTATIONS)
    main_text = (imports + "\n/-! Generated by scripts/mutants.py: the comparison of S8 against mutated copies. -/\n\n"
                 "def main (args : List String) : IO UInt32 :=\n  S8.run [\n" + entries + "] args\n")
    io.open(os.path.join(OUT, "MutMain.lean"), "w", encoding="utf-8", newline="\n").write(main_text)
    io.open(os.path.join(OUT, "mutations.md"), "w", encoding="utf-8", newline="\n").write("\n".join(log))
    print("wrote %d copies under %s" % (len(MUTATIONS), OUT))


main()
