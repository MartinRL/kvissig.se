# S6: BlindBudet's Lean decider and C# decider on the same random histories (RESULTS)

Spike S6 of `../PROTOCOL-2.md`, built and run 2026-12-19, 19:11 to 19:46. All six steps are done.

**P19 held**: on 10,000 histories the two deciders agree on every one of 317,626 decisions, and
on every one of the 291,102 states folded after an accepted decision. **P20 failed** on lines
(705 against 400) and held on time (97 s against 120 s). Ten of twelve planted mutations are
noticed within the first 76 histories; one is missed because the histories never send the input
that shows it; one is believed to be no change at all on reachable states.

## 1. What was built

| File | Raw lines | Code lines | What it is |
| --- | ---: | ---: | --- |
| `DEFINITION.md` | | | What "agree" means, what is set aside, the generator, the mutations, the measures. Written first; sha256 `8c34e86e…`, unchanged since |
| `runner/Program.cs` | 415 | 376 | History generator, C# runner, coverage counting, three probe histories (24 lines) |
| `runner/Runner.csproj`, `Directory.Build.props` | 25 | 18 | The console project; it references the copy under `out/refsrc/` and builds into `out/` |
| `S6/Replay.lean` | 211 | 156 | Lean runner and comparison: JSON for the types, the context, replay, report |
| `Main.lean` | 17 | 12 | S2's `outcome`, `evolve`, `initial` plugged in, unmodified |
| `lakefile.toml` | 37 | 25 | S2 required by path; targets `s6` and `s6mut` (12 lines) |
| **What the main run needs** | **705** | **587** | |
| `scripts/mutants.py` | 94 | 80 | Step 5: thirteen copies of S2's `Decider.lean`, one change each |
| `scripts/coverage.py` | 64 | 49 | Formats the coverage table (reporting only) |
| `scripts/SpecTestsOnMutants.lean` | 39 | 30 | Beside step 5: the spec's 40 tests evaluated on each mutant |
| **Everything** | **902** | **746** | |

"Code" is lines that are neither blank nor comment. Nothing of S2 was changed: the sha256 over
its sources is the same before and after (`19d2e90b…`). No `sorry`, `axiom` or `native_decide`.

How the two sides are tied, in one paragraph. The C# runner serialises commands, events and the
state by reflection over the real records (every stored property, camelCase; an id and an
instant as numbers; a dictionary as a list of pairs in enumeration order). The Lean side
derives `ToJson`/`FromJson` for the types the S2 notation generated. So the field names on both
sides come from the spec's prop names, no event prop can be forgotten by hand, and a prop added
on one side only shows as a difference. Per decision the C# context records the ids it minted,
its clock readings and its random draws; the Lean context hands the same ones out.

## 2. Commands and outcomes

All from `prototypes/lean/s6-differential/`.

```bash
# the copy (src/Blindbudet.Domain, src/Emlang.Generators, specs/blindbudet.em.yaml,
# Directory.Build.props, global.json, NuGet.config) is under out/refsrc/, identical to the tree at 56c052c
dotnet build runner/Runner.csproj -c Release -m:1 -nologo && dotnet build-server shutdown
out/runner/bin/Release/net11.0/Runner.exe 10000 20261219 out/main.jsonl out/main.coverage.tsv
export PATH="$HOME/.elan/bin:$PATH"; export LEAN_NUM_THREADS=2
lake build s6
.lake/build/bin/s6.exe out/main.jsonl > out/main.compare.txt
python scripts/coverage.py out/main.coverage.tsv > out/main.coverage.md
python scripts/mutants.py && lake build s6mut && .lake/build/bin/s6mut.exe out/main.jsonl > out/mutants.compare.txt
lake env lean scripts/SpecTestsOnMutants.lean
out/runner/bin/Release/net11.0/Runner.exe 3 20261219 out/probes.jsonl out/probes.coverage.tsv probes
.lake/build/bin/s6.exe out/probes.jsonl
```

- `dotnet build`: 0 warnings, 0 errors (warnings are errors). `lake build`: `Build completed
  successfully`, no warning.
- The Lean runner is a built executable (112 MB), run from `.lake/build/bin/` directly.
  `lake exe` was not tried, so the known path problem was not met.
- `out/main.compare.txt`, whole:

```
== S2: S2/BlindBudet/Decider.lean, unmodified ==
histories 10000; decisions compared 317626; decisions not compared (after a history's first difference) 0; histories with a difference 0; first at history number none
  both throw, 1723 decisions: C# "ArgumentOutOfRangeException" | Lean PlaceBid: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)
  both throw, 1783 decisions: C# "ArgumentOutOfRangeException" | Lean RevealLot: state.Lots[command.LotIndex] (ArgumentOutOfRangeException)
  both throw, 23 decisions: C# "InvalidOperationException" | Lean EndAuction: scoreboard.Max on an empty sequence (InvalidOperationException)
time: reading and parsing 26637 ms, replaying and comparing 15075 ms (1 decider(s))
```

## 3. The definition of "agree" (`DEFINITION.md`, in short)

One decision agrees when: the class is the same (accepted, rejected, thrown); a rejection has
the same name; an accepted decision has the same events in the same order with every prop
equal; and after each side folds its own events, all ten stored fields of the state are equal
(bids and profits as ordered lists, in the order the C# dictionary enumerates). The two empty
states are compared once. A history is compared up to its first difference.

Set aside, each with its reason in the file: the values of minted ids and the clock (inputs,
fed to the Lean); the type and text of an exception (tabulated beside the result: the Lean
site names the same exception type in all 3,529 cases); a random source that breaks its
contract; amounts that are not whole numbers or beyond 10^15; 32-bit overflow; ill-formed
strings; the projections; `Outcome.toExcept`.

Amounts and worths are whole numbers throughout, because S2 models `decimal` as `Int`.

## 4. Coverage of the histories

10,000 histories, seed 20261219, history `h` from `new Random(20261219 + h)`. 317,626 decisions:
291,102 accepted, 22,995 rejected, 3,529 thrown. That is 31.8 decisions and 29.1 accepted
decisions per history (the lead's uniform probe: 1.8 accepted per history).

**Decisions per command per phase: accepted / rejected / thrown.** All 28 cells are exercised.

| Command | NotCreated | Lobby | Started | Ended | All phases |
| --- | ---: | ---: | ---: | ---: | ---: |
| OpenAuction | 10000 / 135 / 0 | 88 / 528 / 0 | 639 / 3111 / 0 | 142 / 845 / 0 | 10869 / 4619 / 0 |
| JoinAuction | 0 / 24 / 0 | 27185 / 509 / 0 | 0 / 637 / 0 | 0 / 141 / 0 | 27185 / 1311 / 0 |
| StartAuction | 0 / 21 / 0 | 10704 / 19 / 0 | 3185 / 0 / 0 | 903 / 1 / 0 | 14792 / 41 / 0 |
| PlaceBid | 0 / 496 / 0 | 1143 / 552 / 259 | 143166 / 10394 / 1174 | 189 / 4262 / 290 | 144498 / 15704 / 1723 |
| RevealLot | 0 / 0 / 93 | 0 / 154 / 182 | 40288 / 924 / 1202 | 28 / 242 / 306 | 40316 / 1320 / 1783 |
| AskNextLot | 24 / 0 / 0 | 68 / 0 / 0 | 39658 / 0 / 0 | 155 / 0 / 0 | 39905 / 0 / 0 |
| EndAuction | 0 / 0 / 23 | 77 / 0 / 0 | 10965 / 0 / 0 | 2495 / 0 / 0 | 13537 / 0 / 23 |

**Rejections and throws.** All nine rejections of the spec occur: `LotAlreadyResolved` 8,630,
`AuctionPackNotFound` 4,619, `BidNegative` 4,602, `AlreadyBid` 2,557, `AuctionAlreadyStarted`
778, `NotAllBidsIn` 739, `AuctionNotFound` 541, `NameAlreadyTaken` 509, `NotEnoughPlayers` 20.
Thrown: `ArgumentOutOfRangeException` 3,506, `InvalidOperationException` 23.
`DivideByZeroException`: never, as S2 proves for reachable states.

**How far the histories get.**

| | Histories |
| --- | ---: |
| reach `started` | 9,935 |
| reach `ended` | 9,998 |
| end in place (`EndAuction` accepted in `started` with every lot resolved) | 9,017 |
| stopped by the 150-step cap while `started` | 3 |
| players at the end: 1 / 2 / 3 / 4 / 5 / 6 | 21 / 2,495 / 2,499 / 2,487 / 2,461 / 37 |
| lots resolved at the end: 0 / 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 | 161 / 189 / 2,093 / 2,088 / 3,623 / 42 / 91 / 1,164 / 549 |

| Decisions in a history | 0-9 | 10-19 | 20-29 | 30-39 | 40-49 | 50-59 | 60-69 | 70-79 | 80-99 | 100-150 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Histories | 127 | 1,895 | 3,436 | 2,288 | 997 | 524 | 381 | 190 | 97 | 65 |
| Histories, by accepted decisions | 146 | 2,693 | 3,366 | 2,069 | 722 | 488 | 301 | 98 | 78 | 39 |

Packs: `duo` 2,000, `trio` 2,000, `quad` 2,000, `odd` 1,997, `Mini-caps` 673, `gemini-pool` 670,
`mini-seven` 660.

**The out-of-place kinds**, counted from the command and the state it met, not from the intent:

| Kind | Decisions | accepted | rejected | thrown |
| --- | ---: | ---: | ---: | ---: |
| command out of its phase | 21,303 | 9,136 | 11,014 | 1,153 |
| bidder not in the roster (a stranger's bid) | 4,993 | 2,934 | 2,059 | 0 |
| lot index outside the deck | 4,002 | 0 | 496 | 3,506 |
| lot index in the deck but not the current lot | 5,591 | 1,269 | 4,322 | 0 |
| repeated start (`StartAuction` in started or ended) | 4,089 | 4,088 | 1 | 0 |
| amount below 0 | 4,741 | 0 | 4,741 | 0 |
| amount above the worth (an overbid) | 67,323 | 61,596 | 5,727 | 0 |
| amount above 1000 times the worth | 4,622 | 2,672 | 1,950 | 0 |
| amount of 10^15 | 2,419 | 1,363 | 1,056 | 0 |
| lot worth 0 | 11,628 | 10,903 | 725 | 0 |
| lot worth less than 0 | 9,858 | 9,156 | 702 | 0 |
| lot already resolved | 10,134 | 0 | 10,134 | 0 |
| bidder already bid on the lot | 11,240 | 0 | 11,240 | 0 |
| reveal with bids pending | 739 | 0 | 739 | 0 |
| name already taken (lobby only: see section 6) | 509 | 0 | 509 | 0 |
| unknown pack | 4,619 | 0 | 4,619 | 0 |
| game id or join code of another auction | 4,567 | 4,567 | 0 | 0 |
| id source repeats a player's id (by intent) | 527 | 527 | 0 | 0 |

The full tables, with the generator's intents, are in `out/main.coverage.md`.

**Which of S2's fifteen difference points the histories touch.**

| # | Point | Touched? |
| --- | --- | --- |
| 1 | Division by zero | Only its safe side: 11,628 decisions on a lot worth 0, 2,167 reveals of one won by a bid of 0 (flat 10, before the division). The division by zero itself: 0 times, so the `throws` branch of `winnerProfit` is never run |
| 2 | Rounding | Yes: 19,582 reveals through the percentage formula, 2,511 exactly on a half, 8,464 with a quotient that is neither whole nor half. Beyond S2's bound: probe 2, where the two differ |
| 3 | `decimal` as `Int` | Whole numbers only, up to 10^15. A fractional amount is never sent, though 17 of the 175 lots of the live pack have a fractional worth (the smallest is 0.24) |
| 4 | 32-bit `int` | No |
| 5 | Ids | Yes: 38,054 decisions mint one or three ids; 527 joins get a repeated id |
| 6 | Clock | Yes, trivially: never read twice in a decision |
| 7 | Randomness | Yes, inside the contract: 751 opens with 11 draws each. Outside it: probe 1, where the two differ |
| 8 | Dictionary order | Yes: in 32,570 of 40,316 reveals the bid order differs from the player order, 8,872 of them with a shared win; bids and profits are compared as ordered lists in 291,102 states |
| 9 | Strings | Yes: `Åsa` and `🦊 Räven` as names; `Mini-caps` (not sampled) and `gemini-pool` (sampled) for the ordinal `Contains("mini")` |
| 10 | Throwing | Yes: all three kinds of `throws_iff` (1,723 + 1,783 + 23) |
| 11 | Lazy LINQ | Yes: `RevealLot` of a missing lot with no players (93) and with players (1,690) |
| 12 | The empty state | Yes: the two empty states are equal; 10,816 decisions are taken on it |
| 13 | State fields `packId`, `finalScoreboard`, `winnerIds` | Yes: compared in every state |
| 14 | Projections | No: not compared |
| 15 | Test semantics | No: not about the deciders |

## 5. The comparison

| | |
| --- | ---: |
| Histories | 10,000 |
| Decisions compared | 317,626 |
| Decisions that differ | 0 |
| States compared (after each accepted decision) | 291,102 |
| Histories with a difference | 0 |

There is no difference in the main run to classify: no (a), no (b), no (c). Since no
transcription error was found, no theorem of S2 is named as resting on one, and no fix was
needed.

Three things did differ outside the main run. All are listed so that nothing is hidden.

1. **Pilot 1** (the first 1,000 histories): 1,000 of 1,000 differed at step 1. Not the deciders:
   Lean's derived `ToJson` writes an unset `trueWorth`/`pricePaid` as `null`, the runner left a
   null out. One line of the runner was changed. Pilot 2: 31,777 decisions, 0 differences.
2. **Probe 1, class (c), set aside in advance**: a random source that hands out a draw equal to
   its bound. `OpenAuction` on `gemini-pool`: the C# throws `ArgumentOutOfRangeException` at the
   swap (`Decider.Impl.cs:124-125`), the Lean accepts (`Decider.lean:115-119`, `swapAt`, marked
   CHOSEN; S2 item 7). Consequence for named theorems, when they are read as statements about
   the C#: `throws_iff` and `decide_is_the_result` (`Totality.lean:29`, `:87`) quantify over
   every context and say `OpenAuction` never throws; `sampleLots_spec` (`Totality.lean:167`)
   says "for every random source". For the C# all three need the hypothesis "the random source
   stays below its bound". Production passes `Random.Shared.Next`, which does.
3. **Probe 2, class (c), set aside in advance**: worth `10^27 + 1`, winning bid
   `995·10^24 + 1`. The exact percentage is a half less `5·10^-28`. The C# scores 1, the Lean 0
   (`Decider.Impl.cs:218`, `Decider.lean:61-65` and `:96`). This is S2's item 2: its pen-and-paper
   bound of "about 26 significant digits" is real, and beyond it the two do differ. The largest
   worth in the live pack (`blindbudet-mini.csv`, 175 lots) is 150,000,000: nine digits.

On (b): the comparison cannot say the C# is wrong where the Lean copies it. It does turn S2's
column "C#: same (read, not run)" into "run": a stranger's bid is accepted 2,934 times,
`StartAuction` on a started auction 3,185 times and on an ended one 903 times, `AskNextLot` on
the empty state 24 times, `OpenAuction` on a running auction 869 times, and in each case the
two sides emit the same events and reach the same state. One stale comment, found by reading:
`Decider.Impl.cs:50-51` says "the earliest top bidder wins a tie", while the code and the spec
share the win.

## 6. Sensitivity

Each mutation is one change in a copy of S2's `Decider.lean` (`out/mutants/Mut/Mxx.lean`; a copy
differs from the original by its namespace, the adapter at the end and the one change), compared
with the same 10,000 histories. The last column is not in the brief: the spec's 40 tests, which
were the only link S2 had, evaluated on the mutant.

| # | Mutation | First history that notices | Histories that notice | The 40 spec tests |
| --- | --- | ---: | ---: | --- |
| M00 | none (control) | never | 0 | 40 pass |
| M01 | overbid test `<=` becomes `<` | 1 | 7,902 | 1 fails |
| M02 | an exact bid scores 0 (the percentage), not the flat 10 | 1 | 7,856 | 1 fails |
| M03 | rounding: a half goes down | 4 | 2,196 | 40 pass |
| M04 | `PlaceBid`: already-resolved check after already-bid check | 1 | 4,417 | 1 fails |
| M05 | winners in bid order, not player order | 1 | 4,577 | 40 pass |
| M06 | `JoinAuction`: name check before the phase check | **never** | 0 | 40 pass |
| M07 | rounding: a half goes to the even neighbour | 4 | 1,858 | 40 pass |
| M08 | `totalScore` sums over all lots, not only resolved ones | **never** | 0 | 40 pass |
| M09 | `evolve` of `AuctionStarted` never moves the index backward | 1 | 2,903 | 40 pass |
| M10 | `EndAuction`: only the first tied leader wins | 7 | 1,949 | 1 fails |
| M11 | `sampleLots`: `<=` becomes `<` | 76 | 660 | 40 pass |
| M12 | `evolve` of `RoundScored` appends instead of replacing | 24 | 504 | 40 pass |

- The comparison notices 10 of 12, all within the first 76 histories. The 40 shared tests notice
  4 of 12. Six mutations pass every test of the spec and are caught only by the comparison
  (both rounding rules, winner order, the restart, the sampling boundary, the repeated id).
- **M06 is a finding about the histories.** The generator sends a taken name only in the lobby,
  and "Zed", a name nobody holds, in the other phases. So the order of the two join guards
  outside the lobby was never exercised, and "they agree" said nothing about it. I added probe 3
  afterwards (open, join, start, join as "Martin"): the C# and S2 both answer
  `AuctionAlreadyStarted`, M06 answers `NameAlreadyTaken`. So S2's order is right; the main run
  did not show it. I wrote the generator after reading both bodies, and still missed a cell.
- **M08 is believed to be no change on reachable states**: a lot gets profits only from
  `RoundScored`, which `RevealLot` emits right after the `LotRevealed` that resolves the same lot,
  and only `OpenAuction` clears lots. Argued, not proved. M12 is noticed only through the 527
  joins with a repeated id, M09 only through repeated starts, M11 only through the pack of
  exactly seven: without those out-of-place kinds three more mutations would have passed.
- Two state-only mutations (M09, M12) emit the right events and are caught by the state
  comparison alone.

## 7. Measures

Machine under load throughout (0.5 to 0.7 GB of 15.5 GB free, another agent building).

**Main run, 10,000 histories** (the run whose comparison is reported), and a repeat:

| Part | Main run | Repeat |
| --- | ---: | ---: |
| C#: choosing commands (generation) | 0.8 s | 0.8 s |
| C#: `Decide` and `Evolve` | 1.6 s | 1.5 s |
| C#: serialising and writing (472 MB) | 48.9 s | 44.0 s |
| C# process, wall | 54.9 s | 49.6 s |
| Lean: reading and parsing | 26.6 s | 21.9 s |
| Lean: replaying and comparing | 15.1 s | 12.5 s |
| Lean process, wall | 42.3 s | 34.6 s |
| **Total** | **97.2 s** | **84.2 s** |

The Lean decisions and the comparison are one timer, not two. Writing and parsing JSON is 78
percent of the time (75.5 of 97.2 s): the deciders themselves take 1.6 s in C# and under 15 s in
Lean. About 78 percent of the bytes are the state written after every accepted decision
(measured on 200 histories).

Other times: build of the copied domain 15.5 s, of the runner 12.0 s; `S6.Replay` 34 s (171 s on
one attempt under load); `s6` 53 s including six object files of S2; the thirteen mutants and
their executable 103 s; the mutant run 165 s (parsing 25.6 s, thirteen replays 122.9 s); the
spec tests on the mutants 28 s (interpreted).

## 8. Predictions

| # | Prediction | Result |
| --- | --- | --- |
| P19 | On at least 10,000 random histories the two deciders agree on every decision | **HELD**: 10,000 histories, 317,626 decisions, 0 differ; 291,102 folded states, 0 differ. Inside the envelope of `DEFINITION.md`; the two probes outside it differ, as registered |
| P20 | The harness is under 400 lines beyond S2, and 10,000 histories take under two minutes | **FAILED**: 705 raw lines for what the main run needs (587 without blanks and comments; 902 with the mutation, coverage and spec-test scripts). The time part held: 97.2 s |

Where the lines went: in `Program.cs` about 130 are the state-aware command policy (catalog,
in-place and out-of-place commands, the loop), about 90 the coverage counting and 24 the probes.
Without coverage and probes the main run needs about 590 raw lines: still over. The prediction
underestimated the harness by about three quarters.

## 9. Departures

- Two pilot runs of 1,000 histories preceded the main run; the first led to a one-line fix of
  the runner's JSON (section 5). The pilot file is byte for byte the first 1,000 histories of
  the main file.
- The runner was changed twice after the main run: an overflow in the coverage classifier on
  the probe's 28-digit worth, and probe 3. After the first change the main file was regenerated
  and is byte-identical; after the second the first 1,000 histories are.
- Probe 3 and the "40 spec tests on each mutant" column are additions to the brief and to
  `DEFINITION.md`.
- The Lean decisions and the comparison are timed together.
- Lake wrote 18 files into `s2-em-dsl/.lake/build/ir/` (object files for six modules). No
  existing file there changed and no source of S2 changed.
- `DEFINITION.md` says the lobby's `PlaceBid` at the current index is at -1. After a stray
  `AskNextLot` the index is 0, and the generator sends whatever it is.
- In probe 1 the Lean's lots look shuffled. That is the harness's stand-in for draws the C# never
  made after it threw, not S2's behaviour; the class difference does not depend on it.
- Not run: `lake env lean --run`. Nothing outside this folder was changed, apart from the Lake
  build output above. Nothing was committed.

## 10. Frankly

**How much do S2's theorems now say about the C# that runs?** More than before, and it is now
a measured amount. Before, the link was 40 shared tests, and those 40 tests pass for 8 of my
12 planted transcription errors, both wrong rounding rules among them. Now the Lean body and
the C# body gave the same answer and the same state on every decision of 10,000 histories that
cover all 28 command-by-phase cells, all nine rejections and all three kinds of throw. The
port is right wherever those histories go. So `profit_within_0_100`, `overbid_never_wins`,
`winners_share_highest_valid_bid`, `reveal_exact_bid_scores_ten`, `totals_never_negative`,
`reachable_wf` and `throws_iff` are statements about a model that the running C# has not been
seen to depart from in 317,626 tries. That is tested confidence, not proof, and it has edges:

- The theorems are for all inputs; the link is for the inputs my generator makes. M06 shows
  what that means: a wrong guard order survived 10,000 histories because no history asked.
- Three theorems claim more than the C# does: `throws_iff`, `decide_is_the_result` and
  `sampleLots_spec` hold for every random source, and the C# throws on one that breaks its
  contract.
- Not linked at all: the projections; fractional amounts; worths of 26 digits or more (the two
  differ); 32-bit overflow. The fractional case is the one that matters in play: 17 of the 175
  live lots have a fractional worth, the comparison sent whole numbers only, and the bridge is
  `winnerProfit_unit` (a theorem about the model) with nothing run. Comparing those needs the
  Lean side to count in a finer unit than the C#, which this harness does not do.

**What would it cost to keep alive?** One run is two minutes and a 472 MB temporary file. The
standing cost is elsewhere. When the spec changes, the C# records and their JSON follow by
themselves; the Lean document (`Spec.lean`), the Lean bodies and the command policy in
`Program.cs` do not: three hand edits, by whoever changes the decider, before merging, on a
machine with the Lean toolchain (the owner has declined Lean in CI, so this is a local step
that can be skipped). The dangerous failure is silent: a new command that the policy never
sends makes the comparison agree on less, with exit code 0. The coverage table is the guard,
and it should fail the run when a command-by-phase cell is empty; today it only prints. About
two thirds of `Replay.lean` and a third of `Program.cs` would carry over to another game; the
policy would not, and it was written from knowledge of the bodies, not derived from the spec.

**A working option or a curiosity?** By the protocol's own test it is a working option: the two
can be compared mechanically, at about twice the stated line cost and within the stated time,
and the comparison is sensitive. For this codebase I would still call it a tool to run when a
decider changes, not a fixture. Its result here was that S2's port has no error, which is worth
knowing once. What earned its keep is the state-aware generator, which is plain C#: it reaches
the end of the auction in 9,998 of 10,000 histories and would serve invariant checks on the C#
alone. The Lean oracle adds two things to that: every output value is checked, not only
invariants (the six mutations that pass all 40 tests are value errors), and the 75 theorems
come along. Whether that is worth a second body kept in step by hand depends on what the
theorems are for. For three party games, not much. For a decider about money and authority it
is the cheapest way I can see to make a proof say something about the code that runs.
