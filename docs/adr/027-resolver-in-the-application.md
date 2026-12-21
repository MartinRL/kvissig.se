---
status: Accepted
type: architecture
created: 2026-12-21
---

# ADR 027: The resolver of the xm package says which commands a viewer is shown and may send; the shipped screens are held to it by a conformance test

## Context
The xm specification has a table called Defaults: what a viewer is shown where the Experience
Model is silent. Until `Xmlang 0.9.3` no code computed it. The package linted documents; the
"default experience" was a description. Two things followed in this application.

| What | How it stood |
| --- | --- |
| Who may send what | Said by hand, once per game: `AuctionSurfaces.MaySend`, `GameSurfaces.MaySend`, `TankSurfaces.MaySend`, a switch of four arms each (ADR 024), written "so that it can be replaced by the resolver's answer". `confirm` and its copy were read off the document by `Xm/Commands.cs` |
| Whether the screens are what the two documents say | Held by nothing. A table read off the C# on 2026-12-19 (`prototypes/lean/s4-xm-interp/out/compare.md`) found the shipped selectors and an independent implementation of the Defaults differing in 23 of 57 situations, and no test noticed |
| A viewer who is nobody | A client that knows the link of a game and has neither opened nor joined it was drawn the player's lobby and told "Du är med! 🎉" (ADR 024, "still false") |

`Xmlang 0.9.3` contains the function: `XmResolver.Resolve`, pure, from the Event Model, the
Experience Model, a viewer (a persona, or none), a position (absent, or a phase of the decision
model) and the slice that last advanced the viewer, to the surfaces she has, her commands with
the role clause, confirm, enablement and destination, and the surface she is on. It also has
several roles per persona (`roles:`, a list; `role:` is an error).

## Decision

### 1. The package and the documents
- The web project references `Xmlang 0.9.3`. Nothing in it had to change for the library's
  breaking changes (it never read `XmPersona.Role`). The generator stayed on the version before (it moved to 0.9.3 the same day: ADR 025, amendment).
- The three Experience Models say `roles:`. The host holds two, `[host, Player]`: one person
  in two capacities. That one line is what makes a bid the host's to send.
- Nine `then:` are deleted (three per document). Each restated the destination default.
- `xm lint` under 0.9.3: 0 errors, 2 warnings, 1 info per document. The two warnings are the
  documented difference of section 4.

### 2. A conformance test over every situation
`XmConformanceTests` holds the shipped screens against the resolver in the 57 situations of
the three games (17 + 17 + 23). For each row:

| Step | How |
| --- | --- |
| Drive the application to the state | Over HTTP, one client per participant, the script of the row (`PlayedGame`, `Table`) |
| Read what is rendered | Two data attributes and nothing else: `data-surface` on the wrapper, `data-command` on each command form (`SurfaceRenderer`, `ActionForm`, `CommandDefaultPage` and the four hand-written screens). A disabled command is read with its reason |
| Ask the resolver the same question | Persona: `PersonaFor` on the role she has acted in, read off the domain state. Position: the state's phase. History: the script's acts, each with whether she sent it, through `LastAdvancing`. Then `Resolve` |
| Compare | The rendered surface is `Current`; the rendered commands are the `Rendered` commands of that surface; a disabled command carries the label of the lifecycle's rejection, or of one of the state guards the resolver names for the decider |

Each row also names the surface the table of 2026-12-19 gave, so a script that does not reach
its situation fails instead of agreeing by accident. Mer eller Mindre 13 is a navigation (the
tap-through, a GET): the surface she went to must be one the resolver gives her there, and
before she went she was on `Current`.

**51 rows agree. Six differ and are pinned**, each as the exact difference it is, with the
reason, so that the test turns red the day either side changes (section 4).

Surface selection stays hand-written (`*Surfaces.Select`). The selection default needs the last
advancing slice, which the request path does not have; this test is what holds the three
selectors to it.

### 3. At run time the resolver answers, once per document
`Xm/Experience.cs`: one per game, built by `XmCatalog` at startup. It resolves every viewer
(each persona and the viewer without one) in every position, 12 situations per document, and
answers from that table.

| Question | Asked by | Answered from |
| --- | --- | --- |
| Is this command rendered to her on this surface | A surface, before it draws it; an endpoint choosing a hand-written answer idiom | `XmResolvedCommand.Rendered` |
| Is it confirmed, and with what words | The same | `Confirm`, `XmLabels.Confirm` |
| Does the lifecycle refuse it where the game is | The same | `XmEnablement.Refused`: drawn disabled with that rejection's label. On a surface about no instance (`PerInstance`): `XmResolver.Enablement` with the game's position |
| Would a state guard refuse it now | The same, for a command that needs no typed input | `XmEnablement.Taken`: the dry run of the decider (ADR 024), unchanged |
| May she send this posted command | Every endpoint that executes one | Rendered to her on some surface she has there, and not refused by the lifecycle |
| Where does a viewer without a persona belong | The shell and the fragment | `Current`, when it is a bare form |

What the application still says by hand, and why:

| Still by hand | Why |
| --- | --- |
| Who the viewer is and where the game is (`*Surfaces.Situation`, six lines per game) | Facts of an instance; neither model holds them. The opener has acted as host, a joiner as player, anybody else in nothing |
| Which surface she is on (`*Surfaces.Select`) | Needs the history; pinned by the conformance test |
| Which of next and end the host is drawn (`*Surfaces.Next`) | Nothing in the models says; ADR 024 |
| Routes, materializers, the answer idioms | The concrete stratum |

**Cost.** A resolve costs 40 to 200 microseconds and 65 to 140 kB (measured on the three
documents, Release, a busy machine), 100 times the fold of a lobby's stream, and a lobby polls
once a second per phone. So nothing is resolved on the request path: the table costs about one
millisecond and one megabyte per document at startup, and a render pays a lookup: 40 to 50 ns
for the situation, 60 to 100 ns per question. The hand-written switch it replaces cost 4 to 6 ns.

### 4. The documented difference
The Event Model gives next and end to a processor (`auto: System`). The product has the host
press a button. The resolver renders them to nobody, correctly: no role a persona holds is an
automation's. `DESIGN.md` (xm point 8) leaves the product as it is until the owner decides.

So the application draws ONE thing the resolver does not, in one place (`Experience.Draws`): a
command the Event Model gives to a processor, composed on a surface, is drawn to the persona
who has that surface. It is two commands per game, the two `xm-command-trigger-mismatch`
warns about, and the six pinned rows. A test searches every viewer, position, surface and
command for a third and finds none.

### 5. An endpoint refuses what the resolver does not render enabled
- Start, next and an answer: as in ADR 024, through `MaySend`, which is now the resolver's
  answer. A start posted in a started game is no longer put to the decider at all: no surface
  she has there composes it.
- Join: asked like the others. After the start the lifecycle refuses it, and the post is
  answered `400` with that rejection's label without being executed.
- Open: asked at no instance of a viewer without a persona, the only one who can open.

### 6. The viewer who is nobody
By the specification she lacks an identity, not a role: she sees the surfaces that are for
nobody in particular, is rendered only a command that can be sent without an identity, and at
a game is routed to the bare form of the first such command taken where the game is.

| Where | Before | Now |
| --- | --- | --- |
| A lobby | The player's lobby: "Du är med! 🎉" | The join form. The shell answers `302` to `/join`; a fragment (also the answer to a refused post) answers `HX-Redirect` there and draws nothing |
| A started game, the round open | The round without a form (ADR 024) | The same; it is the resolver's answer |
| An ended game | The final standings | The same; it is the resolver's answer |
| The join form after the start | Drawn enabled; the post answered `400` | Drawn disabled with the rejection's label ("Auktionen har redan startat."); the post answered the same, by the resolver |

Left as it was, on purpose, and pinned in `ViewerWhoIsNobodyTests`:

| Where | The resolver's answer | Why not |
| --- | --- | --- |
| A started game, once somebody has answered | `Väntan` | Its heading says "Ditt bud är lagt ✓". She has placed no bid: the same false sentence as "Du är med!". She keeps the round without a form |
| The round results | `Väntan` | The same. She is still drawn the player's round results, a surface that is `for: [Spelare]`: the one place a surface for a persona is still drawn to her |

Both come from one fact of the documents: `Väntan` has no `for:` and its copy addresses
somebody who has answered. What a spectator sees is the owner's to say.

## Consequences
- **What a new command costs.** Nothing in C# for who may send it: its initiator in the Event
  Model and its place in the Experience Model say so. A route, and a materializer if it has a
  surface of its own.
- **A changed document changes the product.** Removing `player` from the host's roles takes the
  bid form from her; the conformance test says in how many rows.
- **The selectors can drift only until the next test run.** Breaking the Tänk Till Tusen
  selector on purpose turned the conformance test red in the rows it concerned.
- **The code did not get shorter.** `Xm/Commands.cs` is gone (44 lines, 19 of code) with the
  three `MaySend` switches (21 lines, 12 arms). In their place each game has `Situation`, also
  7 lines, which says who she is instead of what she may do, and `Xm/Experience.cs` holds the
  resolver's answers for all three (239 lines, 119 of code). What moved is where the rule is
  written: in two documents, not in three files.
- **Not done.** Selection from the resolver (`Select` becomes `Current`): it needs the event log
  on the request path and each event's slice and actor, which the generator could emit. The
  conformance test already pins the selectors to the derivation.

## Amendment (2026-12-21): the waiting surface is for somebody, and a client joins a game once

Two things this decision left open, both named by the builder who made it (K6, section 9, rows
4 and 5). Results: `docs/analysis/examples-to-laws/results/K8-stranger-and-double-join.md`.

### A. `Väntan` is for the two who can have answered

Section 6 pinned two cases, and both came from one fact of the documents: `Väntan` declared no
`for:`, and its heading addresses somebody who has answered ("Ditt bud är lagt ✓", "Ditt svar
är låst ✓", "Du har gissat ✓"). A viewer who holds no role is advanced by every player's answer,
so the resolver gave her that surface. The falsehood was a premise, and a derivation repeats
its premises.

- **The documents.** `Väntan` says `for: [Värd, Spelare]` in the three Experience Models: one
  line each. The other 11 surfaces that declare no `for:` were read for the same fault and none
  has it in its document.
- **Nothing else moved.** `xm lint` is as it was: 0 errors, 2 warnings, 1 info per document. A
  host and a player had the surface and have it: the 57 situations are 51 agreeing and 6 pinned,
  the same rows. No C# changed for this part.

What the resolver resolves a viewer without a persona to, and what the application draws her:

| Where | The resolver, before | The resolver, now | The application (unchanged) |
| --- | --- | --- | --- |
| A lobby | the bare form of the join | the same | routes her to it |
| A started game, the round open | the card (`Budgivning`, `Pussel`, `Riktningsfråga`) | the same | the card, no command |
| Once somebody has answered | `Väntan` | the card | the card, no command |
| Mer eller Mindre: the direction is revealed | `Riktningsavslöjande` | the same | the same |
| Mer eller Mindre: somebody has sized the difference | `Väntan` | `Riktningsavslöjande` | the same |
| The round results | `Väntan` | the card (Mer eller Mindre: `Riktningsavslöjande`) | `RundresultatSpelare` |
| The next round | the card | the same | the card, no command |
| An ended game | `Slutställning` | the same | the same |

**Un-pinned: once somebody has answered.** The application already drew the round; now that is
the resolver's answer too, `ViewerWhoIsNobodyTests` asserts the agreement, and a theory holds it
at every moment of a started game except the round results (20 cases over the three games).

**Still pinned: the round results.** The round results are for the host and for a player, and
no surface for nobody in particular composes them, so the scoring of a round moves a viewer
without a persona nowhere: the resolver leaves her on the card of a round that is over. The
application draws her `RundresultatSpelare`, a surface that is `for: [Spelare]`. Neither is
plainly right, and the application is left as it was. **The owner decides** what somebody who is
not in the game is shown when a round is scored:

| | What it is | What it takes |
| --- | --- | --- |
| 1 | The resolver's answer as the documents stand: she stays on the card until the next round | One line per selector: only the host and a player are given the round results. She is shown a round that is over as if it were open, while the table reads the result |
| 2 | The round results are for nobody in particular | Delete `for: [Spelare]` on `RundresultatSpelare`, one line per document. Tried on a copy of the BlindBudet document: lint unchanged, the host still resolves to `RundresultatVärd`, a viewer without a persona to `RundresultatSpelare` after the reveal. The application then already draws the resolver's answer. The surface's name and its footer ("Väntar på att värden går vidare…") were written for a player |
| 3 | Nobody watches: a started game is for those who are in it | A change to the specification's row for the unidentified viewer, or `for:` on every surface of the started phase; then she has no surface there and `Current` is null |

### B. Somebody who is in the game does not join it again

Section 5 said that an endpoint refuses what the resolver does not render enabled. It now
refuses one thing more, and that refusal is not the resolver's.

- **The defect** (older than this decision). The host holds the player role and no surface of
  hers composes the join, so by the Defaults the join form of her own game is hers; the same
  holds for a player. The join carries a name and no identity: the shell mints the player's id
  and keeps it in the client's cookie. So a join posted from a client that was already in the
  game appended a second player and replaced the cookie. The host's phone was then drawn the
  player's lobby and nobody could start the game; a player's first seat stayed behind as a
  player nobody answers for, and no round could be closed.
- **The rule, in the shell** (`AuctionSurfaces.AlreadyIn`, `GameSurfaces.AlreadyIn`,
  `TankSurfaces.AlreadyIn`, asked by `GetJoin` and `PostJoin`): a client that has a persona at
  the game (she opened it or has joined it) is sent to the game. The page answers `302`; the
  form's post answers `HX-Redirect`, executes nothing and appends nothing, and her cookie stays
  what it was. In every phase: after the start she is not shown the disabled form either.
- **Why the shell.** Neither model can refuse it. A persona is a set of roles, and "has joined
  THIS game" is a fact of the instance that neither model holds; the decider cannot tell a
  second join from a first, because the command does not say who sends it. The shell routes a
  command to its stream (ADR 023), and it is the one that knows the client.
- **It does not contradict the resolver; it is narrower.** The resolver still gives the host and
  a player the bare form as a surface they have, rendered and taken in a lobby, and never puts
  them on it (`Current` is their lobby). `WhoMaySendTests` still pins that row as the documents'
  answer ("SPH" in the lobby) and says in words that the shell refuses its P and its H;
  `AlreadyInTheGameTests` pins both sides (15 cases, 12 of which failed on the code as it stood).
- **What would retire the rule.** The Event Model saying who joins (the join carries an
  identity, so the decider can answer "already in"), or the specification saying that a persona
  at an instance she has acted in is not owed the bare form of the command that brought her in.

## Amendment (2026-12-21, later): the application on Xmlang 0.9.4

Three things this decision worked around were the resolver's to say (K6, section 9, rows 1, 3
and 4), and since 0.9.4 it says them. Results:
`docs/analysis/examples-to-laws/results/K10-application-on-0.9.4.md`.

- **A bare form at a game is answered for that game.** `Resolve` used to answer `PerInstance`
  for a command on a surface without `during`, so `Experience` kept a second table, every
  command by every position, filled from `XmResolver.Enablement`. The resolver now answers
  `Taken` or `Refused` when an instance of the command's model is in view, and the table is
  gone: what the join form is drawn disabled with, and what a refused join is answered with,
  is read off the resolved command. One case is left, and it is no table. With NO game in
  view a command that addresses a game still comes back `PerInstance`, "decided for the
  instance the command addresses"; from there it addresses none, its model is absent, and
  `Experience` asks `XmResolver.Enablement` what the lifecycle answers there. Dropping that
  as well makes a join "hers to send" with no game in view, and three cases of
  `WhoMaySendTests` say so.
- **Routed to a form is the resolver's own answer.** `XmResolved.Routed` is the command of
  the form a viewer without a persona is routed to. `Experience.RoutedTo` is
  `Seen(at).Routed?.Command`, where it found a surface by the name in `Current`, checked its
  kind and took its first command. `Current` is the surface itself, not its name.
- **A viewer without a persona is advanced only by what nobody in particular causes.** On the
  documents as they are (`Väntan` says `for:`, amendment above) every moment the tests hold
  resolves as before.
- **The catalog is asked about with no persona.** The application always did
  (`Experience.Nowhere`); the specification now says why: a persona taken by acting is held
  at the instance she acted in.
- The conformance test says what it said: 51 rows agree and 6 are pinned, the same rows.
  `xm lint` prints 0 errors and 2 warnings per document, and one info more for Mer eller
  Mindre: `xm-self-without-for` on `Riktningsavslöjande`, a surface that tells the viewer
  something about herself and is also shown to a viewer without a persona. It is left as it
  is: what a spectator sees is the owner's decision.

## Amendment (2026-12-21, last): the one exception is gone, and the round results are for everyone

Two rulings of the owner on the same day, each on a difference this decision had pinned.
Results: `docs/analysis/examples-to-laws/results/K10-application-on-0.9.4.md`.

### A. The host sends next and end (ADR 031)
The Event Models follow the product: next and end are the host's, from her round results.
`Experience.Draws`, the one place where the application drew a command the resolver did not
render, is deleted with the set of processors' commands it needed; `WhoMaySendTests` now holds
that nothing is drawn to a viewer the resolver does not render it to. The six pinned rows of
the conformance test are the same rows and a smaller difference: the resolver renders the
host both commands, each to be put to the decider, and the product draws the one that would
be taken (ADR 024, "still false": one button or two is the owner's call).

### B. The round results are for everyone
The amendment above ("Still pinned: the round results") put three answers to the owner. He
chose the second: it is a party game, and the result is what everybody in the room wants to
see. `RundresultatSpelare` declares no `for:` any more, in the three documents; one line each,
no C#. When a round is scored the resolver now resolves a viewer without a persona to the
round results, which is what the application drew all along: un-pinned. The surface keeps its
name and its footer, both written for a player, and `xm lint` says so with one info per
document (`xm-self-without-for`: it composes a view with `self:` and is also shown to a viewer
who has no entry of her own). Expected, and accepted.

### C. What the two do together to a viewer without a persona, and the clause that went away
Xmlang 0.9.4 had a clause of its own for such a viewer: she is advanced only by an event of a
slice that has no actor initiator. With A, "next" became a person's act, and under that clause
the resolver left her on the round results of the round that was over while the application
drew her the card of the round being played: 6 of the 26 moments of a game
`ViewerWhoIsNobodyTests` holds (8 in BlindBudet, 8 in Tänk Till Tusen, 10 in Mer eller Mindre),
two per game, measured on 0.9.4 and pinned for an hour. The language builder measured the same
on his own table (X3, "Selection for nobody": 9 of 39 moments) and withdrew the clause. In
Xmlang 0.9.5 an event advances every viewer but a peer, and a viewer who holds no role is
nobody's peer: she follows the game. The application ends on 0.9.5: all 26 moments agree, and
nothing is pinned. What keeps her off `Väntan` is the document's `for:` (amendment above) and
the half of the selection default that was always there: an event moves a viewer only to a
surface of her cell that composes its slice's view.
