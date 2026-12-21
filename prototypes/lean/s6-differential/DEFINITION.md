# S6: what "agree" means, what is set aside, and how histories are made

Written 2026-12-19 before the harness existed and before any comparison was run (PROTOCOL-2,
rule for S6). It is not changed after the first run; a change would be listed as a departure
in `RESULTS.md`.

## 1. The two subjects

- **C#**: `Blindbudet.Domain.Decider.Decide` and `Decider.Evolve`, built from a copy of
  `src/Blindbudet.Domain`, `src/Emlang.Generators` and `specs/blindbudet.em.yaml` under
  `out/refsrc/` (the copy is checked byte for byte against the tree before a run).
- **Lean**: S2's `BlindBudet.outcome` (its `decide` with the throw sites still visible),
  `BlindBudet.evolve` and `BlindBudet.initial`, used unmodified as a Lake dependency by path.

A **history** is a sequence of commands played from the empty state. A **decision** is one
command of a history, decided against the state the earlier accepted decisions folded into.
The C# runs first and records, per decision: the command with its concrete values, every id the
context minted during it (in order), every reading of the clock (in order), every random draw
(bound and value, in order), and what happened. The Lean replays the same commands with a
context that hands out the same ids, the first clock reading and the same draws.

## 2. "Agree", for one decision

All of the following:

1. **The same class**: accepted (C# returns `Ok`, Lean `Outcome.ok`), rejected (`Err`,
   `Outcome.rejected`) or thrown (C# `Decide`, or the `Evolve` of its events, throws any
   exception; Lean `Outcome.throws`).
2. If rejected: **the same rejection**, by name (the C# type name of the error case is the
   Lean constructor name).
3. If accepted: **the same events**: the same number, in the same order, each of the same type,
   and every prop equal. On the C# side the props are every stored property of the generated
   record, read by reflection, so none is left out by hand; on the Lean side every argument of
   the constructor. Lists are compared in order. A C# `decimal` and a Lean `Int` are equal when
   they are the same number.
4. If accepted: **the same state after folding**. Each side folds its OWN events with its own
   `evolve`, and all ten stored fields are compared: `gameId`, `joinCode`, `packId`, `phase`
   (C# `NotCreated` is Lean `none`), `hostPlayerId`, `players` (in order: id, name, host flag),
   `currentLotIndex`, `lots` (in order; per lot the card, `bids` and `profits` as lists of
   pairs in the order the C# dictionary enumerates them, `trueWorth`, `winnerIds` in order,
   `pricePaid`, `resolved`), `finalScoreboard` (in order) and `winnerIds` (in order).
   The two empty states are compared once, before the first history.

Not compared: the derived members of the C# state (`PendingBidPlayerIds`, `AllBidsIn`,
`CurrentLotResolved`, `HasNextLot`, `TotalScore`) except through the events they feed, and the
projections (`Projections.cs`), which S2 marks as chosen and proves nothing about.

A history is compared up to and including its first decision that does not agree. After that the
two sides are in different states, so the rest of that history is counted as not compared.
The report gives, per history, the first step that differs, with both answers.

## 3. What is set aside, and why

| Set aside | Why | What is still compared |
| --- | --- | --- |
| The values of minted ids | Lean cannot mint a `Guid`; S2 models "the k-th id of a decision" | How many ids a decision uses, in which order, and where each lands in the events and the state |
| The clock | An input in both | That the instant in an event is the one the context handed out. If the C# reads the clock more than once in a decision, the Lean is given the first reading only |
| The type and text of an exception | S2 models a throw as a named site, not as a .NET exception | That both throw. The C# exception type and the Lean site are tabulated beside the result, outside the definition |
| Random draws | An input in both | That the sampled lots are the same given the same draws. The Lean is given a draw only for the bound the C# asked for |
| A random source that breaks its contract (a draw outside `0 .. bound-1`) | S2 item 7 says in advance that the two differ there (the C# throws on the swap, the Lean swaps nothing). Not generated in the main run; one probe history shows it | |
| Amounts and worths that are not whole numbers, or beyond 10^15 in size | S2 models `decimal` as `Int` (item 3) and bounds the rounding difference only below about 26 significant digits (item 2). Main run: whole numbers, at most about 10^15 in absolute value. One probe history with a 28-digit worth shows the limit | |
| 32-bit overflow | Not reachable in a history of this length (S2 item 4) | |
| Strings that are not well-formed Unicode | S2 item 9. Names and slugs in the histories include non-ASCII letters and a character outside the BMP, all well formed | |
| The pack catalog | Both sides look a slug up in the same list of packs, by ordinal equality. That lookup is harness code on both sides | |
| `Outcome.toExcept` (S2 turns a throw into "no events" for its obligation type) | A choice S2 marks as chosen (item 10). The comparison uses `outcome`, not `decide` | |

Nothing else is set aside. If the two disagree anywhere else, that is a difference and it is
classified (a) the Lean transcription is wrong, (b) the C# is wrong against the spec's tests or
its own comments, or (c) the two were never meant to agree and this file should have said so.

## 4. The histories

Seed `20261219`. History `h` (1 to N) draws from `new System.Random(20261219 + h)`, so one
history can be regenerated alone. Main run: N = 10,000.

**Catalog** (fixed; worths are whole numbers; `description` is `<slug>#<index>`):

| Slug | Worths | Why |
| --- | --- | --- |
| `duo` | 100, 1000 | |
| `trio` | 200, 0, 7 | a lot worth 0 |
| `quad` | 40, 3, 600, 8 | worths where a profit lands on a half |
| `odd` | 1, -5, 250, 1000000007 | a lot worth less than 0; a large prime |
| `Mini-caps` | 50, 60, 70, 80, 90, 100, 110, 120 | eight lots, slug without lower-case "mini": not sampled |
| `mini-seven` | 10, 20, 30, 40, 50, 60, 70 | "mini" with exactly seven lots: the `<=` of `SampleLots` |
| `gemini-pool` | 0, 15, 25, 35, 45, 55, 65, 75, 85, 95, 400, 999 | "mini" inside a word, twelve lots: sampled to seven |

Each history picks a target of 2 to 5 players (uniform) and a pack: with probability 0.8 one of
the first four, else one of the last three (uniform within the group). Player names, in joining
order: `Martin`, `Åsa`, `Bo`, `🦊 Räven`, `Cy`, `Dee`.

**Each step.** In phase `ended` the history stops with probability 1/2; otherwise it issues an
out-of-place command. In any other phase the step is out-of-place with probability 0.15 and
in-place otherwise. A history stops after 150 steps at the latest.

**In-place** (what a well-behaved shell would send, read from the C# state):

- not created: `OpenAuction` with the history's pack;
- lobby: `JoinAuction` with the next name until the target is reached, then `StartAuction`;
- started: if the current lot index is outside the deck, `EndAuction`; if the current lot is
  resolved, `AskNextLot` when another lot follows, else `EndAuction`; if a player has not bid,
  `PlaceBid` for one of the pending players (uniform, so bid order differs from joining order);
  else `RevealLot`;
- ended: nothing is in place; if a fallback is needed it is what "started" would send.

**Bid amounts**, for a lot worth `w`, eight cases with equal probability: `w` (exact); `w - 1`;
`w + 1`; `0`; `floor(w * k / 200)` for `k` uniform in 0..200; an amount someone already bid on
this lot (a tie), or `floor(w / 2)` if nobody has; `2w + 5`; uniform in 0..1000. A negative
result is raised to 0 (a negative amount is its own out-of-place kind).

**Out-of-place**: one of twelve kinds, uniform. A kind that does not apply in the current
state falls back to the in-place command. "The bidder" is a player who has not bid on the lot
in question if there is one, else any player, else an id nobody holds.

1. `wrong-phase`: uniform from a list per phase. Not created: `JoinAuction`, `StartAuction`,
   `PlaceBid` on lot 0, `RevealLot` 0, `AskNextLot`, `EndAuction`. Lobby: `PlaceBid` on lot 0,
   `PlaceBid` at the current index (which is -1), `RevealLot` 0, `AskNextLot`, `EndAuction`,
   `OpenAuction`, `StartAuction` (early, or with one player). Started: `JoinAuction`,
   `OpenAuction`, `EndAuction`, `AskNextLot`, `RevealLot` of the current lot, whatever its
   status. Ended: `JoinAuction`, `PlaceBid` and `RevealLot` on the current lot, `AskNextLot`,
   `EndAuction`, `OpenAuction`.
2. `stranger-bid`: `PlaceBid` on the current lot (lot 0 if the index is outside the deck) by an
   id no player holds.
3. `bad-lot-index`: `PlaceBid` by the bidder or `RevealLot` (equal odds) at an index uniform
   from -1, the deck size, the deck size + 1, and a valid index other than the current one.
4. `repeated-start`: `StartAuction` in phase started or ended.
5. `negative-amount`: `PlaceBid` by the bidder on the current lot with -1 or -1000.
6. `over-high-amount`: `PlaceBid` by the bidder on the current lot with `1000 * |w| + 1` or 10^15.
7. `double-bid`: `PlaceBid` on the current lot by a player who already bid on it.
8. `late-bid`: `PlaceBid` on a resolved lot by a player.
9. `taken-name`: `JoinAuction` in the lobby with a name already in the roster.
10. `unknown-pack`: `OpenAuction` with a slug the catalog does not hold.
11. `repeated-id`: `JoinAuction` in the lobby while the id source hands out an existing
    player's id (S2 item 5: freshness is not modelled).
12. `foreign-id`: the in-place command addressed with a `gameId` (for `JoinAuction` the
    `joinCode`) that is not this auction's.

**Coverage is counted from what was sent, not from what was intended**: each decision is
classified afterwards from the command and the C# state it met (command by phase; bidder not
in the roster; lot index outside the deck, or inside it but not current; `StartAuction` in
started or ended; amount below 0; amount above the worth, and above 1000 times it; the
addressed lot worth 0, or less; the addressed lot already resolved; the bidder already in the
lot's bids; an id or join code that is not the auction's). Only `repeated-id` is counted from
the intent, since it is a property of the context and not of the command.

## 5. Sensitivity: the mutations, registered before any comparison

Each is one change in a copy of `Decider.lean` (the copy lives in its own namespace, nothing
else changed), compared with the C# on the main run's histories. Measured: the first history
(1-based) at which the comparison reports a difference, and how many of the histories do.

| # | Mutation |
| --- | --- |
| M00 | none (control: the copy itself must agree exactly as S2 does) |
| M01 | overbid test `<=` becomes `<` (`validBids`) |
| M02 | an exact bid scores the percentage formula, not the flat 10 |
| M03 | rounding: a half goes down |
| M04 | `PlaceBid`: the already-resolved check moved after the already-bid check |
| M05 | winners listed in bid order, not in player order |
| M06 | `JoinAuction`: the name check moved before the phase check |
| M07 | rounding: a half goes to the even neighbour (banker's rounding, the .NET default) |
| M08 | `totalScore` sums over all lots, not only resolved ones. Suspected to be invisible: a lot has profits only once it is resolved |
| M09 | `evolve` of `AuctionStarted` never moves the lot index backward |
| M10 | `EndAuction`: only the first of the tied leaders wins |
| M11 | `sampleLots`: `<=` becomes `<` (a pool of exactly seven is shuffled) |
| M12 | `evolve` of `RoundScored` appends the profit instead of replacing the player's entry |

## 6. The measures of P20, fixed here

- **Lines**: `wc -l` of every source file of the harness in this folder outside `out/` (C#,
  project and props files, Lean, `lakefile.toml`, scripts), not the Markdown. P20 is judged on
  the raw lines of what the main run needs (history generator, C# runner, Lean runner,
  comparison, coverage counting). The mutation script and the probe histories are listed
  separately and also in the total. Lines that are neither blank nor comment are given beside.
- **Time**: wall time of the main run, builds excluded and reported separately: the C# process
  (split inside into choosing commands, `Decide`/`Evolve`, and serialising) and the Lean process
  (split inside into reading and parsing, and replaying and comparing). P20 is judged on the
  run whose comparison is reported, not on the best of several.
