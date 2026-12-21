---
status: Accepted
type: architecture
created: 2026-12-20
---

# ADR 024: Three promises of the Experience Model are kept: confirm, disabled with its reason, and only who may send it can send it

## Context
The xm specification makes promises about a composed command. The three games shipped
without keeping three of them, and nothing noticed, because each was a sentence of the
specification that no code read.

| Promise | The specification's words (`xmlang-spec.md`) | What the application did |
| --- | --- | --- |
| `confirm` | "`confirm: true` states that the transformer MUST obtain the viewer's explicit assent before issuing the command; the form of assent (dialog, inline second step, typed re-entry) is transformer-defined and MUST NOT be expressed in the model". "The assent copy is the command's `$confirm` label; absent, transformers MUST use the command's own label in a generic question" | Nine command items carried `confirm: true` (start, next and end in each game). No document had a `$confirm` label, and nothing read the key: `ActionForm.razor` posted at once |
| Disabled, never hidden | "A command the Event Model shows would be rejected for this viewer in the current state independent of typed input [...] is rendered disabled with the blocking rejection's label, never hidden by state alone" | With one player in the lobby the start command was left out and a footer said "Behöver minst 2 spelare · 1 ansluten(a)". The condition `Players.Count >= 2` stood in three presentation files: the decider's sentence written a second time |
| Only who may send it | "A composed command is rendered only to personas whose `role` matches one of the command's initiator roles" | A rule about buttons, and nothing more. `PostStart` and `PostNext` executed for any caller who knew the join code. The join code is what the host holds up to the room as a QR code, and the join page hands every client a valid antiforgery token: a joined player, or a stranger with the link, could start or advance somebody's game. And a viewer with no identity who opened a started game was drawn the answer form, though her post did nothing |

The third row is a defect, not a difference of interpretation. `DESIGN.md` (xm point 6) says
what the sentence has to mean to be worth anything: "Enforced where it is sent, not only where
it is drawn. [...] The role clause is otherwise a rule about buttons."

Before anything was changed, 49 HTTP tests were written for the three promises in the three
games and run on the application as it stood: 31 failed (`ConfirmDisabledSendersTests`).

## Decision

### 1. `confirm` is the platform's own confirmation, on the three start commands
- The form carries `hx-confirm` with the assent question. The bundled htmx (2.0.4) shows the
  browser's own confirmation before it issues the request, and issues nothing on "cancel".
  "Dialog" is the first form of assent the specification names, and the form is the
  transformer's to choose. No script was written.
- The question is a label of the document, `$confirm` on the command. Absent, it is the
  command's own label and a question mark, as the specification says.
- **Six `confirm: true` are deleted**, on next and end in the three documents. They were never
  judgments of the product: the documents say "reverse-engineered AS-IMPLEMENTED" and the
  product never asked. Implemented as written they would put a dialog on every round, which
  is what the specification's own `xm-confirm-habituation` exists to prevent. Three stay: a
  start closes the lobby for everybody who has not joined yet, a consequence to others.
- `Xm/Commands.cs` builds every command the renderer draws from the document: the command
  item of the surface gives `confirm`, the label entry gives the copy. No surface writes
  `new CommandModel(...)` by hand any more, which is how `confirm` went unread; and a command
  the surface does not compose cannot be drawn at all (it throws).

| Game | Command | `$confirm` |
| --- | --- | --- |
| BlindBudet | `StartAuction` | Starta auktionen? Sedan kan ingen fler gå med. |
| Mer eller Mindre | `StartGame` | Starta omgången? Sedan kan ingen fler gå med. |
| Tänk Till Tusen | `StartGame` | Starta spelet? Sedan kan ingen fler gå med. |

### 2. "Would it be refused now?" is the decider's to answer, and it is asked
- Each application service has `Refusal(state, command)`: `Decide` on the state the render
  already holds, nothing appended, answering the name of the rejection or null. It is a dry
  run of the real decision, generated lifecycle guards included.
- A surface puts every command it can form without the viewer's input to that dry run before
  it draws it (start, next, end: `*Surfaces.Offer`). A refused command is drawn disabled, with
  the label of the rejection beneath it and tied to the button for a screen reader. The label
  is the one ADR 023 put in the document: `NotEnoughPlayers: Det behövs minst 2 spelare.`
- A command that needs typed input (a bid, a direction, a difference, a solution) is not
  asked about: the specification reports those after the attempt.
- The footer and `canStart` are gone from the three surfaces files. The roster's own pill
  already says how many have joined.
- **Cost.** One `Decide` per drawn command per render, on a state that is already folded: no
  second fold, no lock, no I/O. Measured on the real BlindBudet decider (Release, best of five
  runs of two million calls): 21 ns and 48 bytes when the answer is `NotEnoughPlayers`, 94 ns
  and 128 bytes when the command would be taken, beside the 733 to 866 ns and 2.5 to 2.9 kB
  the fold of that lobby's stream costs every render anyway. The host's lobby polls once a
  second (`hx-trigger="every 1s"`), so an open lobby asks once a second.

### 3. One place per game says who may send what, and the endpoints ask it
`AuctionSurfaces.MaySend`, `GameSurfaces.MaySend` and `TankSurfaces.MaySend`:

| Who | May send |
| --- | --- |
| Anybody, with or without an identity | open, join (the command carries no actor identity; its event mints one) |
| The host | start, next, end |
| A player (the host is one) | a bid, a direction, a difference, a solution |
| Nobody | the reveal and score commands (the gears'), and any command the function does not name |

- **Drawn and taken cannot drift apart.** A surface draws a command only through `MaySend`
  (`Offer`, and the two-line check before a typed-input form), and an endpoint executes a
  posted command only through it (`Sent` for start and next, `Sender` for an answer). The
  check is by the command's name, so the place is fail-closed: a command nobody named is
  nobody's. `WhoMaySendTests` holds the table against every command each Event Model
  declares, so a new command fails a test until somebody says whose it is.
- **What a refused post answers.** It executes nothing and answers `200` with the poster's
  own screen, like an accepted post. Three reasons: it is what a post without an identity
  always did here (a bid from a client with no cookie was skipped and the screen re-rendered);
  the specification says "a rejected command always re-presents the issuing surface"; and a
  `403` with a text would need copy for a refusal the Event Model does not declare, which no
  label can hold (`xm-orphan-label`).
- **The endpoint sends the command the surface drew.** `*Surfaces.Next(state)` picks
  `AskNext...` or `End...` on has-next; the round results draw that command and the `/next`
  route executes that command. The three progression "gears" of the application services
  (`RunNextGear`, `RunProgressionGear`) were the second copy of the same choice and are
  deleted. This narrows ADR 023, decision 2, for progression only: the reveal and score gears
  stay as they are, and the decider's own gates (ADR 023) are what refuses a "next" out of turn.
- **A viewer with no identity at a started game** is drawn the same surface with the answer
  command withheld: the round, the question or the puzzle, and no form. The three hand-written
  idioms (the direction picker and the slider, the tap-through, the räknartejp) are built
  around the answer, so they are for a viewer who may answer; for anybody else the surface is
  drawn from its view by the renderer, and it polls, since there is no typed input to wipe.
  `GET /games/{code}/difference`, a second door to an answer form, asks the same question.

This function is what the resolver planned for the language's package replaces (`DESIGN.md`,
xm points 4 to 6): given the two models, a viewer and a position, it will say which commands
are rendered to her, enabled or not. Until then the rule is said by hand, in one place per game.

## What is deliberately still false
- **Next and end are sent by the host's button while the Event Model says a processor sends
  them** (`auto: System`; `DESIGN.md`, xm point 8: the owner's call). `MaySend` gives them to
  the host by hand, the linter keeps reporting `xm-command-trigger-mismatch` twice per game,
  and of the two commands the round results compose, exactly one is drawn, chosen by has-next:
  hidden by state alone, on purpose. Everything needed to stop hiding it exists since ADR 023:
  the decider refuses the other one by name (`NoNext...`, `...Remain`), the name has a label,
  and `Offer` would draw it disabled with that label. Whether the host should see two buttons
  on every round is a decision about the product, not about the code.
- **A viewer with no identity in the lobby and on the round results** is still drawn the
  player's surface ("Du är med! 🎉", "Väntar på att värden går vidare…"), both `for: [Spelare]`.
  The ruling (proposal D16) routes her to the join form. That changes what the join flow
  shows, so it was left for its own step.
- **The join form at a started or ended game** is drawn enabled, and the decider refuses the
  join by lifecycle whatever name is typed. The specification wants it disabled with the
  rejection's label. Knowing that without the viewer's input is the declared lifecycle's
  answer, which is the resolver's first layer; and it is the join flow again.
- **Who is the host is said by hand.** The language has no `roles:` yet, so `MaySend` compares
  the viewer with `state.HostPlayerId`. It is the one place to change.
- **`xm-confirm-habituation` still fires on `LobbyVärd`** in the three documents: one of one
  commands is "more than half". The rule should need two commands on the surface.

## Consequences
- **What a browser gets.** With one player: `<button type="submit" class="btn" disabled
  aria-describedby="why-not-StartAuction">Starta auktion</button>` and beneath it `<p
  class="muted center" id="why-not-StartAuction">Det behövs minst 2 spelare.</p>`. With two:
  the same button enabled, on a form with `hx-confirm="Starta auktionen? Sedan kan ingen
  fler gå med."`. A start posted by a player who is not the host, or by a stranger: `200`,
  the poster's own lobby, and the game still in the lobby.
- **What a new command costs.** Beside ADR 023's list: a line in `MaySend` saying whose it
  is. Without it the command is nobody's, and a test says so.
- **What a new `confirm: true` costs.** The key in the document and a `$confirm` label. No C#.
- **What the linter says.** Four warnings per document before, three after: the habituation
  warning on the round results is gone with the six keys.
- **`*ApplicationService.cs`** lose a method each and gain one: the services no longer choose
  between next and end.

## Amendment (2026-12-21): who sends next and end is settled; one button or two is not

ADR 031 closes the first half of the first item of "deliberately still false": the host sends
next and end in the Event Models too, `MaySend` gives them to her by the resolver's role
clause and by nothing written by hand, and the linter has nothing to warn about. The second
half stands as written: of the two commands her round results compose, exactly one is drawn,
chosen by has-next, and the other is hidden by state alone. The conformance test pins exactly
that as its six rows (ADR 031). Drawing both is still one line per game, and still a decision
about the product.

The second item is closed by ADR 027 and its amendments: in a lobby a viewer with no identity
is routed to the join form, and the round results are for everyone (the owner's ruling of
2026-12-21), so the surface she is drawn there is no longer somebody else's.
