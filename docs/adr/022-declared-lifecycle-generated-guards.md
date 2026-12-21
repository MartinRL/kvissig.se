---
status: Accepted
type: architecture
created: 2026-12-20
---

# ADR 022: The lifecycle is declared in the spec; guards and phase folding are generated

> **Superseded in part by [ADR 025](025-one-reader-typed-specs.md) (2026-12-20).** The generator no
> longer reads the keys itself: the lifecycle is the reading of the Emlang library, keys that do
> not add up are findings of its linter reported as compiler errors on the line of the spec (no
> `#error` is emitted any more), and the phase enum is named on the `phase` prop and declared in
> the root `types:` section (`phase: AuctionPhase`), not written as a note beside it. What is
> generated from the lifecycle is unchanged, byte for byte.

## Context
ADR 016 to 018 made the records, the spec tests and the `Evolve`/`Decide` switch skeletons
build artifacts of the emlang spec. What a command does in which phase stayed hand-written:
`if (state.Phase != ...) return new Err(...)` at the top of a body, and `Phase = ...` in a
fold. The spec could only show such a rule by example, one scenario per cell.

Running the real deciders on inputs no scenario pins (`prototypes/lean/edge-cases/RESULTS.md`,
2026-12-19) found what that leaves open. Three games, 23 commands, four positions each (the
empty state plus `lobby|started|ended`): 92 cells, 23 of them the place a command is meant to
run. Of the 69 others, 30 were refused by 20 hand-written `if` statements (six of those added
on 2026-12-20, with eight scenarios, to fix three defects) and 39 were not guarded at all:
ending or revealing on the empty state threw, opening a game that already exists was accepted
and moved the phase backward, and a replayed gear command was decided again. Every one sat in
a command-by-phase cell with no scenario. A scenario cannot say "never in any other phase"
without listing every other phase.

`docs/analysis/examples-to-laws/DESIGN.md` (step 1) settles the language side: four keys in
the spec, closed world.

## Decision
The lifecycle is declared in `specs/*.em.yaml` and `Emlang.Generators` derives the guards and
the phase folding from it.

### The declaration (spec)
Each key is a sibling of `props:`, in `steps` only:

| Key | On | Meaning |
| --- | --- | --- |
| `during:` | a command | The positions it is taken in: `absent`, a phase, or a list. Everywhere else it is refused before its body runs |
| `otherwise:` | a command | The rejection it answers in a phase where it is not taken |
| `enters:` | an event | The phase the model is in after the event (a list: the body picks; none: the phase stays) |
| `absent:` | the state element | The rejection a command answers on the empty state when it is not taken there |

All 23 commands and the nine phase-moving events of the three games carry them (58 keys).
Creating commands are `during: absent` with the new rejections `AuctionAlreadyExists` /
`GameAlreadyExists`; the four gear commands of each game are `during: started`.

A rejection named in `absent:` or `otherwise:` is declared by that. In these three specs the
20 `x:` steps that repeated one were dropped, so the `x:` steps of a slice now list exactly
the rejections its hand-written body may return.

### What is generated (`Decider.g.cs`)
- **Guards.** `Decide` sends each command to a generated `Guard<Command>`, a switch over the
  phase enum with one arm per member, the empty-state sentinel `NotCreated` first: a taken
  position calls the hand-written `Decide<Command>`, `NotCreated` answers the model's
  `absent:` rejection, every other member the command's `otherwise:`. No default arm.
- **Phase folding.** `Evolve` calls the hand-written `Evolve<Event>` and then assigns the phase
  of an event with a single `enters:`: `EvolveGameStarted(state, e) with { Phase = GamePhase.Started }`.
- **Vocabulary.** Rejections declared by naming are records and members of the error union.
- **Its own tests.** In the tests projects `SpecTests.g.cs` gains one fact per refused cell
  ("lifecycle: PlaceBid in lobby answers AuctionNotStarted"): the compiled `Decide` is called
  on `Initial with { Phase = ... }` with a command built from defaults, which is safe because
  a refused cell never reaches a body. 21 + 27 + 21 = 69 facts.
- **Refusal to guess.** Keys that do not add up (no `during:` on a command, a position the
  model does not have, a missing `otherwise:` or `absent:`, a key on the wrong element) become
  `#error` lines naming the spec line. The linter is the judge of a spec; the generator still
  never emits a decider with a guard silently missing.

### Conventions the generator relies on
The state type is `<Prefix>State` with a `Phase` property; the enum's name and values come
from the state element's annotation (`phase: AuctionPhase (lobby|started|ended)`); a phase
value maps to its PascalCase member and `absent` to `NotCreated`. One decision model per spec.

### The hand-written bodies (`Decider.Impl.cs`)
They hold no guard on the empty state or the phase, no phase assignment, and never return a
lifecycle rejection (DESIGN rule 6). `LifecycleEmitterTests` reads the three files as text and
fails if one does.

## Consequences
- **What moved from stratum 2 to stratum 1.** Twenty hand-written guards and nine phase
  assignments left the bodies (BlindBudet 311 to 292 lines, Mer eller Mindre 556 to 533,
  Tänk Till Tusen 300 to 281). All 69 refused cells are now answered by generated code: the
  30 that were guarded by hand and the 39 that were open. `Decider.g.cs` grew from 51, 61 and
  51 lines to 120, 148 and 120.
- **What stays in stratum 2.** Guards on data: is the bidder a player, is the lot index
  inside the deck, is there a next lot, are all bids in. `fuzz.cs` still finds them
  (`docs/analysis/examples-to-laws/results/K1-kvissig-lifecycle.md`); steps 3 and 4 of the run
  are aimed at them.
- **Scenarios stay examples.** No scenario was added, changed or removed. The 21 existing
  scenarios of refused positions now exercise generated guards instead of hand-written ones.
  A new refused cell needs no scenario and no `x:` step: the 69 generated facts check every
  refused cell against the compiled decider, the 48 without a scenario included.
- **Three compile-time seams**, beside CS8795 from ADR 018: a phase in the C# enum that the
  spec does not list is CS8509 in every guard (an error under `TreatWarningsAsErrors`); a
  phase in the spec that the enum lacks is CS0117; a lifecycle that does not add up is the
  `#error` above. CS8524 (unnamed enum values) is switched off around the guards: such a
  value is not a position, and the switch throws on one.
- **A new rejection reaches the web shell as a compile error.** `AuctionAlreadyExists` /
  `GameAlreadyExists` joined the unions, so the three exhaustive `Describe` switches needed
  an arm each before the web project built.
- **Limits, on purpose.** A model without a `phase` prop gets no guards: the generator has no
  convention for telling `absent` from `present`, and says so with a `#error` if such a spec
  uses the keys. An event that enters a list of phases, or declares none, is left to its
  body; nothing yet checks that the body stays inside the list or leaves the phase alone.
  (The second half no longer holds: see the addendum.)

## Addendum (2026-12-20, step 1c): the mapping form of `otherwise:`, and the pinned phase

The first build showed two places where the decision above was weaker than it read.
`docs/analysis/examples-to-laws/DESIGN.md` amended the language ("Amendments after the first
build", 1 and 2); this is what changed here. Results:
`docs/analysis/examples-to-laws/results/K2-gates-names-labels.md`.

### `otherwise:` is one rejection name, or a mapping from phase to rejection name
One name per command cannot tell too early from too late. Every command that is
`during: started` answered `AuctionNotStarted` / `GameNotStarted` in `ended` as well: written
as a row of the matrix, an auction that has ended "has not started", and the shell's text for
it was "Auktionen har inte startat."

```yaml
- c: PlaceBid
  during: started
  otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }
```

- With a mapping, every phase the command is refused in is a key. `absent` is never a key
  (the model's `absent:` answers there) and neither is a position the command is taken in.
  A missing key, a key that is no phase, a key for a taken position and a value that is not
  one name are each a `#error` naming the spec line, like the other keys that do not add up.
- One name stays legal and means what it meant: it answers in every refused phase.
  `OpenAuction` keeps `otherwise: AuctionAlreadyExists`, which is true in all three.
- The three games gained one rejection each for "too late": `AuctionAlreadyEnded`,
  `GameAlreadyEnded` (twice). 20 of the 23 commands use the mapping; the three creating
  commands keep one name. The matrix has the same 92 cells, 69 refused; 20 of them changed
  their answer, all in the `ended` column.
- Three scenarios contradicted the new declaration and were updated: "cannot start an ended
  auction" (BlindBudet) and "cannot start an ended game" (Mer eller Mindre, Tänk Till Tusen)
  expected `...AlreadyStarted` and now expect `...AlreadyEnded`.
- The guards, the union of rejections and the 69 refused-cell facts follow from the same
  model, so nothing else was written by hand.

### An event with no `enters:` cannot move the phase
"No `enters:`: the phase stays as it is" was a sentence about the body. It is now generated:
after the hand-written fold of such an event, `Evolve` gives the state the phase it had
before.

```csharp
PlayerJoined e => EvolvePlayerJoined(state, e) with { Phase = state.Phase },
AuctionStarted e => EvolveAuctionStarted(state, e) with { Phase = AuctionPhase.Started },
```

A body that assigned the phase there would be overruled, so the rule holds by construction
and the text test that reads the bodies is no longer the only thing behind it. Only an event
that enters a list of phases is left to its body, which picks one of them; none of the three
games has such an event (5, 8 and 5 events are pinned, 3 per game enter a phase), and the
generated test of step 3 is to assert that a body stays inside the list.

### Rule 7 still reads off the spec
The `x:` steps of a slice are exactly the rejections its hand-written body returns, as this
ADR left them: the gates of ADR 023 are `x:` steps, the five lifecycle rejections of a game
are not. That nearly changed. The Experience Model now keeps the copy of every rejection in
its labels (ADR 023), and the xm linter of version 0.6.1 resolved a label key against `x:`
steps only, so a rejection declared by naming could not be labelled without listing it as a
step as well. Version 0.9.1, which the repository moved to during this step, labels a
rejection however the Event Model declares it, and nothing is listed twice.
