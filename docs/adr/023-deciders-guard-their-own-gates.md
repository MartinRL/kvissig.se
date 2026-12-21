---
status: Accepted
type: architecture
created: 2026-12-20
---

# ADR 023: The deciders guard their own gates; the copy of a rejection is a label

## Context
ADR 022 put the lifecycle in the spec and generated its guards. It left the guards on data
hand-written, and four kinds of them were not written at all. On the morning of 2026-12-20
that was a decision: "unchanged on purpose, none reachable through the web shell"
(`prototypes/lean/edge-cases/RESULTS.md`). The gears of the application services read the
state before they send a gear command, and the player id comes from a protected cookie, so
the shell never sends a lot index outside the deck, "next" after the last lot, or a
stranger's bid.

Two things ended that answer.

1. **A generated test knows the decider and not the shell.** The run plans a test of random
   histories derived from the Event Model
   (`docs/analysis/examples-to-laws/DESIGN.md`, step 3). It draws commands from the document.
   Either it is told what the shell never sends, which is a hand-written policy again (the
   one of the differential spike missed a cell), or the decider refuses by itself. DESIGN
   step 1c and ruling 6 chose the second and withdrew the morning's decision.
2. **The prediction held.** `proposals/types-and-invariants.md`, section 4.8, registered
   before anything was built which commands would still throw once ADR 022 was in place.
   `prototypes/lean/edge-cases/predicted.cs` sent those inputs to the real deciders as they
   stood: all 12 threw `ArgumentOutOfRangeException` (an index taken from the command in six
   commands of three games, and a submission after "next" had run past the last question).
   The seeded probe of 10,000 random histories against BlindBudet (`fuzz.cs`) had a finding in
   2,423 of them. Beside the throws, the probes showed accepted decisions no rule of the games
   allows: a bid on a lot that is not open yet, a stranger's bid that decides the lot (no
   winner, yet a price paid), "next" before the reveal, "end" before the first lot.

A third thing was a cost. Each `*Endpoints.cs` held an exhaustive C# switch from rejection to
Swedish text. The compiler kept it exhaustive, and every rejection cost an arm: the one ADR
022 added took `GameEndpoints.cs` from CodeHealth 10.0 to 9.47, at the complexity threshold
configured for the file. The gates below add 14 rejections and the lifecycle 3 more.

## Decision

### 1. A decider refuses these itself
Spec first: every gate is an `x:` step of its slice with at least one scenario, then the body
in `Decider.Impl.cs`.

| Gate | Commands | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | --- | --- | --- | --- |
| The sender is a player | bid, answer, solution | `PlayerNotInAuction` (new) | `PlayerNotInGame` (existed) | `PlayerNotInGame` (new) |
| A command that names a round names the one being played | bid, reveal, score, solution | `NotCurrentLot` | `NotCurrentQuestion` | `NotCurrentRound` |
| "Next" follows a finished round | ask next | `LotNotResolved` | `QuestionNotScored` | `RoundNotScored` |
| "Next" needs a round to follow | ask next | `NoNextLot` | `NoNextQuestion` | `NoNextPuzzle` |
| "End" needs every round finished | end | `LotsRemain` | `QuestionsRemain` | `RoundsRemain` |

14 rejections, each with one reason. What was kept small:

- **One rejection for "not the current round" covers an index outside the deck.** The current
  index is always inside the deck while a game runs, so "outside the deck" is a case of "not
  the current one" and needs no name of its own.
- **One rejection for "end".** "Rounds remain" and "the current round is not finished" are
  one fact for the person who asked: a round is left to play.
- **Two for "next".** "Not finished yet" and "there is no next one" are different facts, and
  the second is what tells the caller to end instead.

**Order of the gates in a body**: who sends it, then which round it names, then what the
body already checked, in the order it had. For the round, a round of the deck that is
already finished answers its existing rejection first (`LotAlreadyResolved`,
`DirectionAlreadyRevealed`, `QuestionAlreadyScored`, `RoundAlreadyScored`), wherever the game
has moved since: a late bid on an earlier lot learns that the lot is closed, not that it
named the wrong one. Every other round than the current one answers `NotCurrent...`. In three
bodies (`RevealLot`, `RevealDirection`, `ScoreDifference`) this moved "already finished"
ahead of "not everyone has answered"; no scenario depended on the old order. One scenario per
game pins "finished answers before not-current".

The gate is written once per game where two commands share it (`LotGate`, `RoundGate`), and
the three state records gained the vocabulary it is said in: `InDeck(i)`, `IsCurrent(i)`,
`IsPlayer(id)`. `Current...Resolved` / `Current...Scored` no longer index the deck with an
index outside it.

**An accepted decision emits at least one event** (DESIGN ruling 7). It holds for all 23
bodies: the three reveal and score bodies emit one event plus one per player, every other
body exactly one. No body answers `Ok` with an empty list.

**Not guarded, on purpose.** A command that names another game is the shell's to refuse
(DESIGN ruling 11): the shell routes a command to its stream. And the deciders still trust
their context: see "Limits".

### 2. The application services keep their checks
`*ApplicationService.cs` ask the same questions before they send a gear command (is the
round finished, is there a next one). They stay: they decide which command to send, and they
spare a rejected round trip. They are no longer the only line, and they agree with the
bodies: the reveal and score gears send the current index and only when the round is
unfinished and complete; the progression gear sends "next" only when the body's two gates
pass and "end" only when the body's one does.

### 3. The copy of a rejection is a label of the Experience Model
The Swedish text of a rejection moves out of C# into `labels: sv:` of the game's xm
document, keyed by the rejection's exact name, string form only, as the xm specification's
"Labels" section already allows:

```yaml
labels:
  sv:
    NotEnoughPlayers: Det behövs minst 2 spelare.
    NotCurrentLot: Det är inte den budrundan som pågår.
```

The three `Describe` switches are gone. An endpoint answers a refused command with
`Rejections.Copy(xm, rejection)`: the label keyed by the name of the rejection's type.

Exhaustiveness does not rest on the compiler any more. It is held in three places:

- **At start-up.** `XmCatalog` takes, for each game, the rejections its Event Model declares
  (the `x:` steps, and every name in `absent:` and `otherwise:`, mapping form included) off
  the model the Emlang library parsed, and refuses to load the pair if one has no label,
  beside the lint it already ran. A missing label kills the deploy, like a broken spec does.
- **In the tests.** `RejectionLabelTests`, per game: every declared rejection has a label;
  the declared names are exactly the cases of the decider's error union, so the Emlang library
  and the repository's generator cannot read the document differently unnoticed; each case
  resolves through the real lookup; the catalog throws when a label is removed; a refused
  POST answers with the label.
- **In the xm linter.** A label whose key is no element is `xm-orphan-label`, as before.

**What the two versions of the xm linter said.** Version 0.6.1 resolved a rejection label
against `x:` steps only: it accepted `NameAlreadyTaken:` and reported `xm-orphan-label` for
`AuctionNotFound:`, which the Event Model declares by naming it in `absent:` and not as a
step. Five such errors per game, one for each lifecycle rejection. The way around it that
weakened nothing was to list those five as `x:` steps too, which the dialect allows and
which adds nothing. It was not needed in the end: the repository moved to Xmlang 0.9.1 during
this step, and 0.9.1 labels a rejection however the Event Model declares it. The three
documents lint clean under 0.9.1 with no rejection listed twice, and they are kept that way.
What the xm specification has to say, and what 0.9.1 does: a label key may be the exact name
of a rejection *an Event Model declares*, by an `x:` step or by naming it in `absent:` or
`otherwise:`.

While the copy moved, BlindBudet's texts were brought in line with the owner's rule that a
lot is a "budrunda" in Swedish copy: "på den här lotten" became "i den här budrundan",
"Lotten är redan avslöjad." became "Budrundan är redan avslöjad.", and "Lottpaketet hittades
inte." became "Leken hittades inte." (the catalog already says "Välj lek").

## Consequences
- **What the probes say now.** `predicted.cs`: none of the 12 predicted inputs throws; each
  is refused by name, or cannot be reached because "next" is refused first. `fuzz.cs`,
  unchanged: 10,000 of 10,000 histories with nothing to report (7,577 after ADR 022, 1 before
  it). `edge.cs`: the stranger's bid is refused, and the reveal after it has a winner again.
- **Vocabulary.** BlindBudet 11 to 17 rejections, Mer eller Mindre 17 to 22, Tänk Till Tusen
  12 to 18: 14 for the gates, 3 for "already ended" (ADR 022, addendum). 33 scenarios were
  added, 11 per game, and none had to change because of a gate: every existing scenario
  already gave a state in which its command passed.
- **What a new rejection costs.** An `x:` step, a scenario, a body line, and a label. No C#
  in the web project. ADR 022 said "a new rejection reaches the web shell as a compile
  error"; it now reaches it as a failed test and a refused start. That is later than the
  compiler and covers the same set.
- **The endpoints got their half point back.** `GameEndpoints.cs` 9.47 to 10.0; the three
  switches (49 lines) are replaced by 57 labels in three YAML documents and one lookup.
- **Limits.** The deciders trust their context for two things, as they trust it for a clock
  and for distinct ids, and both still throw if it breaks them: a deck with no rounds (Mer
  eller Mindre indexes the deck with the current index; BlindBudet and Tänk Till Tusen refuse
  every command of such a game and can never end it), and card values that cannot be
  subtracted (`decimal.MaxValue` and -1). The catalog rules both out: the pack parsers refuse
  an empty pack. Neither was in the prediction; both are rows of `predicted.cs`. The fix
  belongs to step 2a of the run: a range on the type (`Question[]` with at least one element,
  a card value above zero), which the generated test then holds every event to.

## Amendment (2026-12-21): the trust for fresh ids is stated in the specs, and the generated test assumes it

"Limits" says the deciders trust their context "for a clock and for distinct ids". For a day
that sentence had a rival. The generated random histories (ADR 026) handed a decider an id its
context had handed out before, one time in a hundred, as the proposal's draw rules asked.
Nobody had decided which of the two held (`examples-to-laws/results/K5-random-histories.md`,
section 9, item 5), and three things followed: a throw in Tänk Till Tusen (a table keyed by
player id; fixed), an invariant that could not be declared ("player ids are unique", red in
3, 4 and 5 of 400 histories, ADR 028), and a hand-written test that pinned what two players
with one id do.

The owner ruled (`examples-to-laws/DESIGN.md`, "The owner's rulings", 3):

- **An id the context mints is new.** That is the whole contract of an id generator; in
  production it is `Guid.NewGuid`. A repeated id is outside the contract and is not an input
  the types allow. The deciders go on trusting their context for it, and guard nothing.
- **The specs say so.** Each of the three Event Models declares `player ids are unique` on its
  state element (`all p in players, count(q in players where q.playerId == p.playerId) == 1`).
  The sentence holds because the context keeps its contract and a join mints its id there. It
  is the trust written down where a reader of the spec meets it, and a join body that reuses
  an id breaks it by name.
- **The generated test assumes it.** The id source of a history is a counter and never hands
  out an id twice (ADR 026, amendment). This is the one sanctioned change of what the harness
  sends, and it is made in the generated harness for every model, in no seam. An id that is
  not new still reaches a decider where the types allow one: in a command, which may carry a
  stranger's id or a stale one, and the gates of section 1 refuse it by name.

Rejected:

- **A rejection per game for a join whose minted id already exists.** A guard against what
  does not happen: an `x:` step, a scenario and a label with copy nobody will read, three
  times over.
- **Leaving the sentence unsaid.** The trust would have stayed a line of this ADR, and the
  roster would have had no sentence that a body reusing an id breaks.

In a proof the freshness of ids is a stated hypothesis: a theorem about a decider that mints
ids assumes "the ids of the context are fresh" and concludes the invariant. The spec now
states the conclusion and this amendment the hypothesis.

The limit that remains is the one "Limits" already names. A context that breaks its contract
gives two players one identity, and no decider notices. Nothing in the application can deal
one: its three contexts mint with `Guid.NewGuid`.

`examples-to-laws/results/K11-fresh-ids.md` has the change, the numbers and the three
mutations that show the sentence bites.
