---
status: Accepted
type: architecture
created: 2026-12-21
---

# ADR 031: The Host Sends "Next" and "End"; the Event Models Follow the Product

## Context
In the three Event Models the commands that advance and end a game (`AskNextLot` /
`EndAuction`, `AskNextQuestion` / `EndGame`, `AskNextPuzzle` / `EndGame`) stood in slices
initiated by an automation (`auto: ⚙️ System / Next lot`), each gated by a `Todo /` read model
that said whether a round follows. The product never had that processor. The host presses a
button on her round results, "Nästa budrunda" or "Visa slutställning", and one route (`/next`)
forms the command.

The disagreement was known, written down and carried (`DESIGN.md`, xm point 8: the owner's
call). What it cost:

- two `xm-command-trigger-mismatch` warnings per xm document: "surface 'RundresultatVärd'
  composes 'AskNextLot' for Värd, and none of them holds the role of one of its actor
  initiators (auto system): it is rendered to nobody there";
- an exception in `Xm/Experience.cs` (`Draws`, with the set of processors' commands it needed):
  a command the Event Model gives to a processor and the Experience Model composes on a
  surface is drawn to the persona who has that surface. It was the one place where the
  application drew what the resolver did not render (ADR 027);
- six pinned rows of `XmConformanceTests`, and a test that tied them to the lint warnings;
- "finding 3" in the header of each xm document, a `# see finding 3` on each of the two
  composed commands, and the first item of ADR 024's "deliberately still false".

## Decision
The owner's ruling (2026-12-21): **the product is right**. Pacing is the host's social
decision: she reads the room, lets the table laugh at a result, and goes on when it is time.
The specs carried a leftover from the original board. Only the host sends the two commands, not
a player.

1. **em, six slices.** Each gets the actor initiator `🧑‍🏫 host / Round results` (the role,
   then the screen the button is on, named as the documents name a screen: by its slice,
   like `host / Game lobby` and `Player / Lot`. The language builder's fixtures write the
   view, `/Round scores`; the origin is free text to both linters, and nothing depends on it).
   The three steps of the processor pattern before the command (the event the gear reacted
   to, the `Todo /` read model, the `auto:`) are gone. Commands, lifecycle keys, `x:` steps
   and scenarios are as they were.
2. **The six events carry the host.** The dialect requires every event of an actor-initiated
   slice to carry its actor (`em-actor-identity`, an error), so `NextLotStarted`,
   `AuctionEnded` and their four sisters got `hostPlayerId: Guid`, the prop `AuctionStarted`
   and `GameStarted` already have for the same reason. The bodies fill it from the state, as
   the start does. The commands carry no sender, as the start does not: that the host sends
   them is the role clause's to hold, not a gate of the body.
3. **The progress read model is gone** (`Todo / Auction progress`, `Todo / Game progress`,
   with its slice, its two projection scenarios per game, `Projections.AuctionProgress` /
   `GameProgress` and the generated `...ProgressView`). Nothing read it any more: no
   processor, no surface of an xm document, no line of the web project. The host's screen
   picks its button from `HasNext...`, a derived member of the state and the gate of the two
   bodies; in xm's terms, from the decider's answer to the state guards the resolver names.
   Left in place it would not have been harmless: a view that no automation reads and no
   surface composes is owed by the xm Defaults to every viewer, as three default surfaces in
   every position (X3, section 8, item 2).
4. **xm, three documents.** The comments that explained the divergence are gone ("finding 3"
   is a one-line RESOLVED note, so that the other findings keep their numbers).
5. **Web.** `Experience.Draws` and the set of processors are deleted: what is drawn to a
   viewer is what the resolver renders to her, with no exception.

## What it closed, and what it did not
| | Before | After |
| --- | --- | --- |
| `xm lint`, per document | 0 errors, 2 warnings | 0 errors, 0 warnings |
| `em lint`, per spec | `OK` | `OK` |
| Drawn by the application and not rendered by the resolver | 2 commands per game, to the host | nothing |
| `XmConformanceTests` | 51 rows agree, 6 pinned | 51 rows agree, 6 pinned: the same rows, a smaller difference |

**The six rows did not close, and this decision does not close them.** They were "the
application draws the host a command the resolver renders to nobody". They are now "the
resolver renders the host BOTH next and end on her round results, each to be put to the
decider, and the application draws ONE". By the xm specification a command a state guard
refuses is drawn disabled with its reason, never hidden; the product draws one button, the
one of the two the decider would take, and hides the other by state alone. That is the other
half of ADR 024's "still false" item, and it was always the owner's: one button or two on
every round results is a decision about the product. Tried on a scratch edit, one line per
game (`Offer` both commands; the dry run and the labels exist since ADR 023): the host is then
drawn "Nästa budrunda" beside a disabled "Visa slutställning" with "Det finns budrundor kvar."
beneath it, and the conformance table says 57 agree, 0 pinned. Reverted: the product is right
until the owner says otherwise.

## Alternatives the owner rejected
- **The product follows the spec.** A timer, or an automatic advance once the result has been
  shown, would have made the Event Models true as they stood. Rejected: when the table has
  read a result is not something a clock knows, and a game that moves on while people are
  still talking is a worse game.
- **A new notion in the language: a processor's command delegated to a role.** The Event
  Model would keep `auto:` and say that a person may stand in for the gear. Rejected: it is a
  concept for one divergence in three small games, and the Event Model already has the word
  for a person who causes a command. She is an actor.

## Consequences
- **What a viewer who is nobody is resolved to depended on it, for an hour.** Xmlang 0.9.4
  advanced a viewer without a persona only by an event no person causes, and "next" is a
  person's act now: the resolver left her on the results of the round before while the table
  played on (6 of the 26 moments `ViewerWhoIsNobodyTests` holds, two per game). Xmlang 0.9.5
  withdrew that clause: an event advances every viewer but a peer. The application ends on
  0.9.5, every moment agrees, and nothing is pinned.
- **The random histories send the two commands like any command of a person**: always in turn
  where the lifecycle takes them, and refused by the body's gates most of the time. Fewer
  histories reach the end of a game inside 150 decisions (the numbers are in
  `docs/analysis/examples-to-laws/results/K10-application-on-0.9.4.md`); every coverage
  assertion holds on the fixed seed, and the three seams are untouched.
- **The Event Models are 6 scenarios shorter** (177 to 171: the two projection scenarios of
  the progress read model per game), and the three Domain assemblies lose one view record and
  one projection each; six event records have one more parameter.
- **Processors left**: the reveal in BlindBudet, the two reveals of Mer eller Mindre
  (direction, difference), the scoring in Tänk Till Tusen.
- ADR 027's `Draws` and its six rows "the Event Model gives to a processor" are history; ADR
  024's first "still false" item is half closed (who sends) and half open (one button or two).
