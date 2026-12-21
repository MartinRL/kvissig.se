# S7: definitions, written before any proof is attempted

Written 2026-12-20 between 21:07 and 21:25, after reading and before the notation, the bodies or
any proof was touched (`PROTOCOL-3.md`, rule for S7). It is not changed after the first build of a
proof or the first comparison; a change would be listed as a departure in `RESULTS.md`.

## 0. Times and copies

- 20:54: reading started.
- 21:06:03: the sources of S2 (`s2-em-dsl/S2/**`, `scripts/EmitYaml.lean`) and of S6
  (`S6/Replay.lean`, `Main.lean`, `runner/`, `scripts/`, `Directory.Build.props`) were copied
  into this folder. The only edit before the baseline was taken: the module prefixes `S2.` and
  `S6.Replay` became `S7.`. That renamed copy is kept under `out/baseline/` and is what step 6
  measures against. `S2/BlindBudet/SpecTestsByHand.lean` (S2's hand-ported cross-check of its 40
  tests) is not carried.
- **21:07:05: the C# was copied from the real tree** into `out/refsrc/`:
  `src/Blindbudet.Domain` and `src/Emlang.Generators` (without `bin/`, `obj/`),
  `specs/blindbudet.em.yaml`, `Directory.Build.props`, `global.json`, `NuGet.config`. The tree
  was at commit `56c052c` with uncommitted changes in those paths (`out/kvissig-src-status.txt`);
  the sha256 of every copied file is in `out/refsrc.sha256`. This copy is "tonight's C#" for
  everything below. A later change of the application is not followed.

## 1. The theorems of S2 that are re-examined: all 75

Status in S2: **P** proved for all inputs or all reachable states; **Ph** proved under a
hypothesis the statement names; **C** a concrete game checked by `decide` (a behaviour no test
pins); **R** a concrete game that refutes a property (the theorem is proved, the property is
false). The auxiliary lemmas are listed too: each one is re-examined, even if only to say
"unchanged".

`S2/BlindBudet/Decider.lean` (1): `decide_eq_outcome` P.

`S2/BlindBudet/Properties.lean` (43), all P unless marked:

| Group | Theorems |
| --- | --- |
| Association lists | `mem_of_lookup`, `lookup_of_mem_nodup`, `mem_upsert`, `mem_keys_upsert`, `nodup_keys_upsert` |
| Lots by index | `mem_of_lotAt?`, `mapLotFrom_forall` |
| Rounding | `roundHalfAway_of_nonneg`, `roundHalfAway_range` |
| The highest valid bid | `le_maxValue`, `mem_le_maxValue`, `maxValue_mem`, `resolve_nil`, `resolve_cons`, `resolve_cases`, `mem_winnerIds` |
| Property 3 | `winners_share_highest_valid_bid` (3a), `no_winner_of_all_overbid` (3b), `all_overbid_of_no_winner` (3c, **Ph**: one bid per player, and every bidder is a player) |
| Property 2 | `overbid_never_wins` |
| Properties 1 and 4 | `winnerProfit_range` (Ph: bid not negative, not an overbid), `resolve_profit_range` (Ph: no bid negative), `resolve_profit_defined` (Ph: no bid negative), `exact_bid_wins` (Ph: the bidder is a player) |
| Property 5 | `sum_profits_bounds`, `totalScore_bounds` |
| Accepted decisions | `decide_ok`, `revealLot_ok`, `reveal_event_resolution`, `reveal_event_score`, `reveal_overbid_scores_zero` (2b), `reveal_exact_bid_scores_ten` (4b) |
| Property 6 | `initial_wf`, `evolve_wf`, `outcome_events_ok`, `foldl_evolve_wf`, `reachable_wf`, `reachable_events_ok`, `profit_within_0_100` (1), `totals_never_negative` (5), `bids_never_negative`, `reachable_profit_defined`, `reachable_totalScore_bounds` |

`S2/BlindBudet/Totality.lean` (9), all P: `throws_iff` (hypothesis: the state is well formed),
`decide_is_the_result` (hypothesis: the input is not one of the three kinds that throw),
`roundHalfAway_unit`, `winnerProfit_unit`, `length_swapAt`, `mem_swapAt`, `length_shuffle`,
`mem_shuffle`, `sampleLots_spec`.

`S2/BlindBudet/Counterexamples.lean` (22):

| Theorem | S2 status |
| --- | --- |
| `reachable_step`, `reachable_foldl_step`, `reachable_play` | P |
| `stranger_outbids_the_room` | **R**: refutes "every bidder is a player" and "no winner implies every bid is an overbid" |
| `stranger_takes_the_win_from_a_player` | C |
| `lot_index_leaves_the_deck` | **R**: refutes "the current lot index stays inside the deck" |
| `ask_next_lot_on_the_empty_state` | C |
| `starting_twice_rewinds`, `an_ended_auction_restarts`, `bids_before_start_and_on_a_later_lot`, `join_ignores_the_join_code`, `opening_twice_starts_over` | C |
| `end_auction_without_players_throws`, `bid_on_a_missing_lot_throws`, `reveal_on_the_empty_state_throws`, `a_bid_in_the_lobby_at_the_current_index_throws` | C (throws) |
| `a_lot_worth_nothing`, `a_lot_worth_less_than_nothing`, `a_winner_can_score_nothing`, `a_negative_bid_would_score_above_100`, `the_division_by_zero` | C / P (scoring edges) |
| `a_repeating_guid_source_gives_two_players_one_id` | C |

The three properties S2 refuted on a reachable state because a guard was missing (P21):

1. **Every bidder is a player**: in every lot of a reachable state, every key of `bids` is the
   id of a player of that state.
2. **The current lot index stays inside the deck**: in a reachable state whose phase is
   `started` or `ended`, `0 <= currentLotIndex < lots.length`.
3. **No winner implies every bid is an overbid**, with no hypothesis other than reachability:
   for a lot of a reachable state, if `resolve` names no winner then every bid on it is above
   the worth.

Each is attempted as stated here. If one needs a further hypothesis, the hypothesis is named in
the result, the property is reported as "proved under a hypothesis", a counterexample without it
is given if there is one, and P21 is reported as not held for that property.

For every theorem the result table gives tonight's status: unchanged (statement and proof),
proof changed (statement the same), restated (old statement, new statement, why), false tonight
as S2 stated it (with what the same expression evaluates to tonight), or dropped (with why).
"False as stated tonight" (P26) is judged on the statement read against tonight's `decide` and
`evolve`, and is shown by a theorem wherever the old statement is a closed evaluation.

## 2. "Reachable"

S2's definition, word for word, over tonight's `decide` and `evolve`:

```lean
inductive Reachable : State → Prop where
  | initial : Reachable initial
  | step {state : State} {command : Command} {context : Context} {events : List Event} :
      Reachable state → decide state command context = .ok events → Reachable (events.foldl evolve state)
```

The empty state, and whatever folding the events of an accepted decision leads to: any command,
any context (any id source, clock, pack catalog and random source), any number of steps. What
changed is under it, not in it: `decide` is now the elaborator's guard (absent, then the phase)
followed by the hand-written body, and `evolve` is the hand-written fold followed by the
elaborator's phase assignment or pin. "Any context" includes a catalog that holds a pack with no
lots and a random source that draws outside its bound (S2 item 7: the model swaps nothing there,
the C# throws; S6 set this aside). No hypothesis on the context is added silently: where a
result needs one, the theorem states it.

## 3. "The proof opens no body" (P22)

A theorem about the lifecycle **opens no body** when all three hold, each of which can be
checked in the sources:

1. it is stated for an arbitrary `b : Bodies`, universally quantified: the statement is about
   `decideWith b` and `evolveWith b` (what the elaborator generated), and `BlindBudet.bodies`
   does not occur in it;
2. it is proved in a module that does not import `S7/BlindBudet/Decider.lean`, so no
   hand-written `decide*` or `evolve*` function exists where it is proved (the import graph is
   the check);
3. the statement for the game is that theorem applied to `BlindBudet.bodies` and nothing else.

"The declaration" is what the document says without a body: `during`, `otherwise`, `absent`,
`enters`, the order in which the phase enum lists its values (absent first), and the slice
itself, that is which events and which rejections a slice lists with its command.

If the generic theorem needs a hypothesis about what a body does, P22 holds only if that
hypothesis is discharged by the TYPE of the obligation (so that every `Bodies` value the
notation accepts satisfies it and nothing is proved about a body). If it has to be proved by
unfolding a body, P22 has failed, and the hypothesis is named.

Registered before building: phase monotonicity cannot follow from `during`, `enters` and the
pin alone. A body taken in `started` whose result type is "a list of events of the model" may
emit `AuctionOpened`, which enters `lobby`. Something has to tie a body to the events of its own
slice. My plan is to make the slice the type of the obligation (a body returns events of its
slice and rejections of its slice, by type). That goes beyond what the C# generator does, and it
is reported as such.

"Backward" is measured by the rank of a position: absent is 0, then the phases in the order the
enum lists them (`lobby` 1, `started` 2, `ended` 3).

## 4. "Agree" (the comparison)

S6's `DEFINITION.md` sections 2 and 3 hold unchanged: the same class (accepted, rejected,
thrown), the same rejection by name, the same events in order with every prop equal, and all ten
stored fields of the folded state equal after each accepted decision; a history is compared up
to and including its first difference. Set aside as in S6: the values of minted ids and the
clock, the type and text of an exception, a random source outside its contract, amounts that are
not whole numbers or beyond 10^15, 32-bit overflow, ill-formed strings, the projections, and
`Outcome.toExcept`. The comparison uses `outcome` (the guard, then the bodies, a throw still
visible), not `decide`.

What changes:

- **The C# under comparison** is tonight's (section 0), built from `out/refsrc/` only.
- **The class "thrown"** is still compared. If P23 holds it is empty on both sides.
- **The first run (P24)** is the first time the comparison executable reads a file of histories
  produced by tonight's C#. No pilot precedes it: the first run is the main run of 10,000
  histories, and its output is kept as `out/main.compare.first.txt` whatever it says. A
  difference is classified: (a) the Lean port is wrong (notation, generated guard, or body),
  (b) the C# is wrong against the spec, (c) set aside by this file, or (h) the harness is wrong
  (the runner or the replay, not a decider). (a) and (h) are counted separately: P24 is about
  (a).
- **Seed** `20261220`; history `h` draws from `new System.Random(20261220 + h)`.
- **Catalog**: S6's seven packs, and `void`, a pack with no lots. A history picks one of the
  first four with probability 0.78, one of the three "mini" ones with 0.20, `void` with 0.02.
- **Each step**: in `ended` the history stops with probability 1/2, otherwise it sends an
  out-of-place command; in a started auction whose deck is empty it stops with probability 1/4;
  elsewhere a step is out-of-place with probability 0.25 (S6: 0.15; a refused command no longer
  derails a history) and in-place otherwise. At most 150 steps.
- **In-place**: S6's policy, unchanged.
- **Out-of-place**: sixteen kinds, uniform; a kind that does not apply falls back to in-place.
  S6's twelve stay, with two changes: `taken-name` is sent in every phase that has a player
  (S6's mutation M06 was missed because it was sent in the lobby only), and `bad-lot-index`
  draws from the indexes outside the deck only (-1, the deck size, the deck size + 1). Four are
  new, for the gates:
  - `other-lot`: `PlaceBid` by the bidder or `RevealLot` (equal odds) at an index INSIDE the
    deck that is not the current one (uniform over those);
  - `early-next`: `AskNextLot` in a started auction whose current lot is not resolved;
  - `late-next`: `AskNextLot` in a started auction whose current lot is resolved and is the last;
  - `early-end`: `EndAuction` in a started auction with a lot left to play (the current one not
    resolved, or another one following).
- **Coverage** is counted from what was sent, as in S6: decisions per command per position,
  rejections by name (all 17 are expected to occur), and the out-of-place kinds classified from
  the command and the state it met, with three more classes for the gates (next before the
  reveal, next after the last lot, end with lots remaining).

**Mutations**, registered now. Each is one change in a copy of `S7/BlindBudet/Decider.lean`.

| # | Mutation | From |
| --- | --- | --- |
| M00 | none (control) | S6 |
| M01 | overbid test `<=` becomes `<` | S6 |
| M02 | an exact bid scores 0, not the flat 10 | S6 |
| M03 | rounding: a half goes down | S6 |
| M04 | `PlaceBid`: the already-bid check answers before the lot gate | S6's M04, restated: the resolved check it moved is now inside the gate |
| M05 | winners listed in bid order, not in player order | S6 |
| M06 | `JoinAuction`: the name check before the phase check | S6. Expected not to apply: the phase check is no longer in a body |
| M07 | rounding: a half goes to the even neighbour | S6 |
| M08 | `totalScore` sums over all lots, not only resolved ones | S6 (was invisible) |
| M09 | `evolve` of `AuctionStarted` never moves the lot index backward | S6. Expected invisible tonight: a start is taken in the lobby only |
| M10 | `EndAuction`: only the first of the tied leaders wins | S6 |
| M11 | `sampleLots`: `<=` becomes `<` | S6 |
| M12 | `evolve` of `RoundScored` appends the profit instead of replacing the player's entry | S6 |
| M13 | a gate removed: `PlaceBid` does not ask whether the sender is a player | new |
| M14 | two gates swapped: in the lot gate, "not the current lot" answers before "already resolved" | new |
| M15 | the current-lot check loosened to "inside the deck" | new |

Measured as in S6: the first history (1-based) at which the comparison reports a difference,
and how many of the 10,000 do.

## 5. Measures (P25), fixed here

- **Lines**: `git diff --no-index --numstat out/baseline/<file> <file>` per file. "Changed or
  added" is the first column (a changed line counts once as added and once as removed);
  "removed" is the second. Groups: notation (`S7/Em/*.lean`), specification text
  (`S7/BlindBudet/Spec.lean`, `Fixtures.lean`, `Vocabulary.lean`), bodies
  (`S7/BlindBudet/Decider.lean`), proofs (`Properties.lean`, `Totality.lean`,
  `Counterexamples.lean`, `SpecTests.lean` and any proof file added), runner
  (`runner/Program.cs`), replay (`S7/Replay.lean`, `Main.lean`), scripts. P25 is judged on
  notation + specification text + bodies (under 250) and on proofs (under 400).
- Proof text that the elaborator generates lives in the notation and is counted there; its line
  count is also given on its own, so that moving a proof into the elaborator cannot hide it.
- **Wall time** of the cycle from 20:54, split into reading, notation, bodies, proofs,
  comparison, from the timestamps in `out/timeline.txt`.
- **Cold build**: `rm -rf .lake/build`, then `lake build` with `LEAN_NUM_THREADS=2`, timed;
  the load on the machine is stated.
