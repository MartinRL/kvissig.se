# Edge cases run against the real deciders

Run by the lead on 2026-12-19, after a reader of the decide bodies listed inputs no spec test pins.
`edge.cs` calls the real `Decide` and `Evolve` of BlindBudet and Mer eller Mindre and prints what
happens. It changes nothing. From the repository root:

```
dotnet run prototypes/lean/edge-cases/edge.cs
```

## Output, verbatim

```
BB1 EndAuction on the initial state (no players): THROWS InvalidOperationException: Sequence contains no elements
BB2 PlaceBid 90 on a lot worth 100 by someone who never joined: accepted
BB3 RevealLot after it (players bid 50 and 60): winners=0 pricePaid=90 profits=[0,0]
BB4 RevealLot with lot index 99: THROWS ArgumentOutOfRangeException: Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')
BB5 winning bid 996 on a lot worth 1000: winners=1 profits=[0,0]
BB6 AskNextLot after the last lot: accepted; currentLotIndex=2 with 2 lots
BB7 StartAuction on an ended auction: accepted; phase Ended -> Started, currentLotIndex 1 -> 0
MEM1 NormalizeDifference(1e27, 0.5): THROWS OverflowException: Value was either too large or too small for a Decimal.
MEM2 EndGame on the initial state (no players): THROWS InvalidOperationException: Sequence contains no elements
BB8 PlaceBid by the host while still in the lobby: THROWS ArgumentOutOfRangeException: Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')
BB9 StartAuction again in the middle of a started auction: accepted; currentLotIndex 1 -> 0, and lot 0 is resolved=True
MEM3 setup: open, join, start, both directions, reveal (card values 30 and 20): ok, question 0, direction revealed=True
MEM4 SubmitDifference with a guess of 7e28: accepted
MEM5 the other player guesses 5: accepted
MEM6 ScoreDifference for that question: THROWS OverflowException: Value was either too large or too small for a Decimal.
```

## Reach through the web shell

Read from the endpoints, not run over HTTP.

| Case | Through the web shell | Where |
| --- | --- | --- |
| BB7, BB9 start again | Reachable: `PostStart` executes `StartAuction` with no phase check and no host check | `src/MerEllerMindre.Web/AuctionEndpoints.cs`, `PostStart` |
| BB8 bid in the lobby | Reachable by a joined player: `PostBid` sends `state.CurrentLotIndex`, which is -1 before the start | same file, `PostBid` |
| MEM4, MEM6 unbounded guess | Reachable by a joined player with a hand-written POST, when the card's larger value is under 100: `PostDifference` parses an unbounded decimal and the decider rejects only negatives | `src/MerEllerMindre.Web/GameEndpoints.cs`, `PostDifference` |
| BB2, BB3 a stranger's bid | Not reachable: the player id comes from a protected per-game cookie | `Infrastructure/PlayerIdentity.cs` |
| BB1, MEM2, BB6 | Not reachable: the gears return early unless the game is started and check `HasNextLot` | `Infrastructure/AuctionApplicationService.cs` |
| BB5 a winner scoring 0 | Reachable in ordinary play; by design or not, no test says | `Decider.Impl.cs:214-218` |

## What the existing linter already says

`.emlang.yaml` suppresses `em-phase-transition-uncovered`. With the suppression lifted, `em lint`
0.5.0 reports 14, 17 and 14 warnings on BlindBudet, Mer eller Mindre and Tänk Till Tusen. Among them:

```
specs/blindbudet.em.yaml:928:9: warning: state 'Game': command 'StartAuction' has no scenario in phase 'started' [em-phase-transition-uncovered]
specs/blindbudet.em.yaml:928:9: warning: state 'Game': command 'StartAuction' has no scenario in phase 'ended' [em-phase-transition-uncovered]
specs/blindbudet.em.yaml:928:9: warning: state 'Game': command 'PlaceBid' has no scenario in phase 'lobby' [em-phase-transition-uncovered]
specs/mer-eller-mindre.em.yaml:1301:9: warning: state 'Game': command 'StartGame' has no scenario in phase 'ended' [em-phase-transition-uncovered]
```

Those are the cells BB7, BB8 and BB9 sit in. The rule says a cell has no scenario; it does not say
what the body does there. It says nothing of the unbounded guess, the stranger's bid or the empty state.

## Also checked by the lead

- The web runtime never reads `Confirm`, `Then`, `During`, `Prominence` or a role from the xm
  (grep over `src/MerEllerMindre.Web`, no hit). The three xm files carry `confirm: true` on nine
  commands, and `xmlang-spec.md:168` says the transformer MUST obtain the viewer's explicit assent.
- `xmlang-spec.md:304` says the Defaults rows are what "every shipped interpreter and every
  clean-room probe computed identically".
- The architecture tests pass: 18 of 18. No tracked file was changed.

## A random-history probe (`fuzz.cs`)

Added by the lead after the spikes, to put evidence behind the claim that randomized histories on
the real C# would see what the Lean model saw. 87 lines, no library, seeded: 10,000 histories of up
to 40 uniformly random commands from the initial state, against the real BlindBudet decider. Each
history stops at the first throw or the first broken invariant. Wall time 7 s, build included.

```
dotnet run prototypes/lean/edge-cases/fuzz.cs
```

```
10000 histories of up to 40 commands: 18237 accepted, 15388 rejected, 0 histories with nothing to report
- Decide throws ArgumentOutOfRangeException on RevealLot in phase NotCreated: 3368 histories, first is history 1 at step 2
- Decide throws InvalidOperationException on EndAuction in phase NotCreated: 3316 histories, first is history 2 at step 3
- phase goes backward, Ended -> Lobby, on OpenAuction: 966 histories, first is history 3 at step 5
- Decide throws ArgumentOutOfRangeException on RevealLot in phase Lobby: 706 histories, first is history 4 at step 5
- Decide throws ArgumentOutOfRangeException on PlaceBid in phase Lobby: 615 histories, first is history 6 at step 29
- Decide throws ArgumentOutOfRangeException on PlaceBid in phase Ended: 274 histories, first is history 27 at step 8
- phase goes backward, Started -> Lobby, on OpenAuction: 140 histories, first is history 33 at step 11
- a bid held for someone who is not a player: 110 histories, first is history 44 at step 5
- phase goes backward, Ended -> Started, on StartAuction: 195 histories, first is history 46 at step 16
- Decide throws ArgumentOutOfRangeException on RevealLot in phase Started: 12 histories, first is history 51 at step 7
- Decide throws ArgumentOutOfRangeException on RevealLot in phase Ended: 276 histories, first is history 77 at step 4
- current lot index outside the deck after AskNextLot: 5 histories, first is history 888 at step 16
- Decide throws ArgumentOutOfRangeException on PlaceBid in phase Started: 17 histories, first is history 1616 at step 10
```

What it says, and what it does not:

- Every property the Lean spike refuted is found here on the real code: the stranger's bid, the
  lot index leaving the deck, the throws, the phase going backward.
- Nothing the Lean spike proved is contradicted: no profit outside 0..100 and no negative bid in
  state, in 18,237 accepted decisions. That is absence of a counterexample, not a proof.
- The invariants are checked in a fixed order and a history stops at the first one broken, so
  "no winner, yet a price paid above 0" never shows: the stranger's bid is reported first.
- No history is clean, because the probe sends commands no caller can send (any command on the
  empty state). A generated test needs to know which commands the shell may issue in which
  phase. That is the command-by-phase matrix the suppressed lint rule asks for.

## After the fix (2026-12-20)

The owner decided the defects should be fixed. Spec first: eight new scenarios in the three em
documents, then the bodies. `edge.cs` re-run against the fixed deciders:

```
BB7 StartAuction on an ended auction: rejected: AuctionAlreadyStarted
BB8 PlaceBid by the host while still in the lobby: rejected: AuctionNotStarted
BB9 StartAuction again in the middle of a started auction: rejected: AuctionAlreadyStarted
MEM1 NormalizeDifference(1e27, 0.5): 100
MEM6 ScoreDifference for that question: accepted
```

Unchanged on purpose, none reachable through the web shell: BB1 and MEM2 (end on the empty
state), BB2 and BB3 (a stranger's bid), BB4 (a lot index from the command), BB6 (next past the
last lot). BB5 (a winner scoring 0) is a design question. See section 14 of
`docs/analysis/lean-for-xm-em.md`.

The Lean model in `s2-em-dsl/` and the comparison in `s6-differential/` describe the deciders as
they were on 2026-12-19. They were not brought in step: the Lean body is now two guards behind
the C# (`StartAuction`, `PlaceBid`).

## After step 1c (2026-12-20, evening): the deciders guard their own gates

"Unchanged on purpose, none reachable through the web shell" was withdrawn the same day: a test
generated from the Event Model knows the decider and not the shell
(`docs/analysis/examples-to-laws/DESIGN.md`, step 1c; `docs/adr/023-deciders-guard-their-own-gates.md`).
Spec first: 33 scenarios in the three em documents, then the bodies. The full account is
`docs/analysis/examples-to-laws/results/K2-gates-names-labels.md`.

### A prediction, tested before the fix (`predicted.cs`)

`proposals/types-and-invariants.md`, section 4.8, registered which commands would still throw
after the lifecycle guards, and that nothing else would. `predicted.cs` (new, a sibling of
`edge.cs`, 36 cases over the three games) sends the predicted inputs, the inputs the prediction
says do not throw, and four it never mentions.

```
dotnet run prototypes/lean/edge-cases/predicted.cs
```

On the code as it stood: all 12 predicted inputs threw `ArgumentOutOfRangeException` (rows `P-*`),
and so did the two of the same kind that are reached through "next" past the last round
(`X-BB6`, `X-TTT6`). Not predicted: a game opened on a deck with no rounds threw in all three
games (`X-BB8`, `X-MEM6`, `X-TTT9`), and a Mer eller Mindre card whose values are
`decimal.MaxValue` and -1 threw `OverflowException` when scored (`X-MEM7`).

After the fix: no predicted input throws. Of the four that were not predicted, `X-BB8` and
`X-TTT9` are refused (`NotCurrentLot`, `NotCurrentRound`); `X-MEM6` and `X-MEM7` still throw, and
are reported, not fixed: no pack of the catalog can produce either.

### `edge.cs`, unchanged, re-run

The lines that changed:

```
BB2 PlaceBid 90 on a lot worth 100 by someone who never joined: rejected: PlayerNotInAuction
BB3 RevealLot after it (players bid 50 and 60): winners=1 pricePaid=60 profits=[0,40]
BB4 RevealLot with lot index 99: rejected: NotCurrentLot
BB6 AskNextLot after the last lot: rejected: NoNextLot
BB7 StartAuction on an ended auction: rejected: AuctionAlreadyEnded
```

BB5 (a winner scoring 0) is still a design question and still prints `winners=1 profits=[0,0]`.

### `fuzz.cs`, unchanged, re-run

```
10000 histories of up to 40 commands: 49173 accepted, 350827 rejected, 10000 histories with nothing to report
```

Histories with nothing to report: 0 on 2026-12-19, 1 after the hand fixes of the morning, 7,577
after the generated lifecycle guards, 10,000 now. Neither its invariants nor what it sends were
touched: it still sends a stranger's bid one time in ten and a lot index from outside the deck.
