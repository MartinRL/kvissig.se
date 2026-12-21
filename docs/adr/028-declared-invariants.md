---
status: Accepted
type: architecture
created: 2026-12-21
---

# ADR 028: Invariants are declared on the state element; their predicates are generated and checked on every random history

## Context
"Examples say what can happen. Declarations say what must never happen." The specs declare
the lifecycle (ADR 022), the types and their ranges (ADR 025), and a generated test of random
histories holds the compiled decider to both (ADR 026). That test asks, after every decision:
did it throw, did it answer what its slice lists, did a declared range hold. It cannot ask
whether the state it is looking at makes sense.

ADR 026 said what that leaves open, and its mutation table named it: a bid held for someone
who is not a player, a lot skipped by "next", the wrong winner, and a game that is stuck for
ever. In each, nothing throws and no range is broken. Three of them were seen only as an
absence (a rejection nothing answers any more), and the stuck game was seen by nothing: it
was pinned in a hand-written test as an open question, and a proof assistant found the same
state a day later as the one hypothesis its invariant needed
(`prototypes/lean/s7-laws-in-lean/RESULTS.md`, section 5).

The dialect can say such a thing (Emlang 0.9.2): `invariants:` and `derived:` on the state
element, each `holds:` a predicate in a small closed language that the library parses, types
and lints. No spec of the application declared one, and the generated test had an empty hook.

## Decision

### 1. What is declared
On the state element of each game, beside `props:`: a mapping from a SENTENCE to what must
hold of every state an accepted decision leaves behind. `holds:` is one predicate or a list
(a conjunction whose members are checked, counted and reported one by one). `during:` lists
the phases the sentence speaks of; without it, every phase. `derived:` declares a function of
the state that a predicate may read and whose body is hand-written.

23, 19 and 20 sentences (35, 29 and 29 predicates) in BlindBudet, Mer eller Mindre and Tänk
Till Tusen: the roster, where the game is in its deck, who holds what and when, the rule of
the score as far as it can be said without arithmetic, and the end.

### 2. What is generated
`Emlang.Generators` turns every `holds:` into C# in the Tests project's `Histories.g.cs`:

- **The predicate** over the typed state (`PredicateEmitter.Holds`), one walk over the
  library's checked tree. `all x in xs where w, p` is `xs.Where(x => w).All(x => p)`; `x at i`
  goes through `Select((x, i) => (x, i))`; the entry of a map is `kv.Key` and `kv.Value`; an
  optional is entered by a pattern (`o is not { } v || p`); `implies` is `!a || b`; `in` is
  `Contains` or `ContainsKey`; a derived prop is the member of the state record of that name.
- **When a state exercises it** (`PredicateEmitter.Exercised`), below.
- **A row of the harness's table**: the sentence, the predicate as written, its `during:`,
  the derived props it stands on, and the two methods.

The emitter decides nothing. A name is resolved and a term is typed by the library; a
predicate the emitter has no C# for is an `#error` in the generated file.

### 3. When it is checked
After every accepted decision of every history, on the state with ALL of the decision's
events folded, in the positions of its `during:`. Not between two events of one decision:
after `LotRevealed` and before its `RoundScored` the state is in between by design. A broken
invariant ends the history and is reported like every other failure: the sentence, the
predicate as written, the command and the position, the whole state, and the shortest history
that breaks it with its replay line. A predicate cannot throw; a derived prop can, and that is
a failure under the name of the derived prop.

### 4. An invariant must have been exercised
An invariant that is true for want of anything to speak about says nothing, and one that no
state of a run exercised fails the run with the same standing as a broken one (C5, on the
fixed seed). A state exercises a predicate when:

| Form | Is exercised by a state in which |
| --- | --- |
| `all x in xs [where w], p` | some `x` of `xs` (after `w`) exercises `p` |
| `a implies b` | `a` holds and `b` is exercised |
| `a and b` | both are |
| anything else | it is checked |

This follows the design's definition ("every outermost `all` ranged over something, and the
premise of an outermost `implies` held") INWARD: "every bidder is a player" is not exercised
by a deck that holds no bid. The consequence is a rule of writing: `(a implies b) and (not a
implies c)` is exercised by no state, so the two halves are written as two members of a
`holds:` list, each with its own count.

### 5. What a red invariant means, and what is not done about it
The body is wrong, or the sentence is. It is fixed there, spec first.

- **The seam is not taught to stop sending what breaks** (ADR 026).
- **A sentence that is red only for what the seam deals and no catalog holds, where the remedy
  is a product question, is not declared.** It stays in the spec as a comment where it would
  stand, with the evidence. "player ids are unique" is that: it holds exactly when the context
  mints distinct ids, ADR 023 says the deciders trust the context for it, and the id source of
  the histories repeats 1 time in 100. The owner has since ruled, and the sentence is
  declared: see the amendment.
- **Nothing is declared that would settle an open product question by the back door**: no
  sentence about a blank name, none about a card value below zero.

### 6. Decision laws
The dialect has no key for a law about one decision (the state before, the command, the
events, the state after). The harness keeps its second hook, empty. None of the mutations of
ADR 026's table needed one: where the fold stores what the decision computed (the winners, the
profits, the scores), the law is an invariant of the state.

## Consequences
- **The first run** (prediction registered before it, `examples-to-laws/results/K7-prediction.md`):
  five invariants red from two causes, as predicted, and nothing else. "The current round is a
  round of the deck" was red in BlindBudet and Tänk Till Tusen: a game opened on nothing
  started and could never end. Both now refuse at open (`AuctionPackEmpty`, `PuzzleSetEmpty`),
  each with its `x:` step, scenario and label, and the hand-written test that pinned the stuck
  game pins the refusal. "Player ids are unique" was red in all three and was not declared
  then (it is now: see the amendment).
- **A removed gate now has a name.** The mutations that the histories saw only as a hole in
  coverage, or not at all, are caught by a sentence
  (`examples-to-laws/results/K7-invariants.md` has the table).
- **A new prop of the state is a question**: what holds of it? A fold that forgets to store
  something breaks a sentence about "a resolved lot" instead of surviving until a view shows it.
- **A new invariant must be reachable by the policy.** One that speaks of a state the random
  histories never reach fails the run as never exercised; that is the point, and the cost.
- **What still cannot be said**: a rounding and a formula (arithmetic is refused: it would be
  the body written twice), which rejection answers first, anything about two states (the
  roster after the start), the text of a string, two records compared. The table in
  `specs/CLAUDE.md` says what to write instead.
- **An invariant on a derived prop is independent of the bodies in its logic and not in its
  vocabulary.** The test's report counts them (4, 3 and 4 predicates): `totalScore` is read by
  the decider too, `solutionReplays` only by its invariant.
- **Cost**: the predicates are evaluated on every accepted decision (about 7 500 to 9 500
  states a game on the fixed seed, 29 to 35 predicates each). The run reports the time spent.

## Amendment (2026-12-21): "player ids are unique" is declared

Section 5 held one sentence back: "player ids are unique", red only because the id source of
the histories repeated an id, with the remedy (refuse the join, or trust the context) a
product question. The owner answered it (`examples-to-laws/DESIGN.md`, "The owner's rulings",
3; ADR 023, amendment): the context is trusted, an id it mints is new, and the id source of
the histories no longer repeats (ADR 026, amendment).

The sentence is declared in the three specs, in the roster, after the names:

```yaml
player ids are unique:
  holds: all p in players, count(q in players where q.playerId == p.playerId) == 1
```

- **The count.** 24, 20 and 21 sentences now (36, 30 and 30 predicates) in BlindBudet, Mer
  eller Mindre and Tänk Till Tusen.
- **Exercised.** By every state that has a player, which is every state an accepted decision
  leaves behind: 6 850, 7 323 and 9 032 states on the fixed seed. Green there and on five
  other seeds of the day.
- **It bites.** A join body that takes an id the roster already holds, instead of minting
  one, breaks it in 400 of 400 histories of the fixed seed, in each game, at the first join:
  the shortest history is "open, join". It was planted twice. With the host's id read off the
  state, one scenario a game fails too ("player can join lobby": its state names no host, so
  the joined id is the empty one). With the first player's id no scenario and no hand-written
  test of the game fails, and the sentence is the only thing that does.
- **No sibling.** No other sentence was held back for the repeated id. With two players on
  one id every other declared sentence held (`examples-to-laws/results/K7-invariants.md`,
  section 13), so there was nothing else to restore.

The rule of section 5 stands as a rule: a sentence that is red only for what the test deals,
where the remedy is a product question, is held back as a comment with its evidence until the
owner answers. This was the one such sentence.

What kind of sentence it is. It holds by the contract of the context and by a body that mints
each id there, not by a guard: the invariant states an assumption of the model. It is worth
its line all the same. It is what a proof takes as a hypothesis, said where a reader of the
spec meets it, and it turns a body that breaks the assumption into a failure with a name.
`examples-to-laws/results/K11-fresh-ids.md` has the numbers.
