# K3: confirm, disabled with its reason, and only who may send it can send it

Builder's results for the three xm promises on the application side, 2026-12-20. Work copy:
`C:\code\GitHub\kvissig-work`. Nothing committed, nothing written to `C:\code\GitHub\kvissig.se`.

**Outcome.** The three promises are kept in all three games. A start asks for the viewer's
assent with the copy of a `$confirm` label; with one player in the lobby the start command is
drawn disabled with the label of `NotEnoughPlayers`, because the decider was asked; and a
start, a "next" or an answer is executed only for a viewer it is drawn to. 49 HTTP tests were
written before the change and 31 of them failed on the application as it stood. 610 tests pass
now (549 before), the CodeHealth gate is green with every touched file at 10.0, and `xm lint`
went from 4 warnings per document to 3. Three things are still false, on purpose, and are
listed in section 9.

## 0. Read this before copying files back

Copy back the 24 files of section 1 and nothing else. Two files differ between the two
directories that I did not touch: `docs/analysis/examples-to-laws/REPORT.md` and
`results/E2-types-invariants-language.md` are newer in the real repository (20:40 and 20:35)
than in my copy. `out/` at the root of the copy is K1's and K2's.

Every file keeps the line ending it has in the real repository: `GameEndpoints.cs`,
`playful.css` and `docs/adr/README.md` are CRLF there, the rest LF, new files LF.

## 1. Files changed

Lines before are the real repository's, lines after the copy's; added and removed by
`git diff --no-index --numstat`.

| File | Before | After | Added | Removed |
| --- | ---: | ---: | ---: | ---: |
| `specs/blindbudet.xm.yaml` | 281 | 281 | 4 | 4 |
| `specs/mer-eller-mindre.xm.yaml` | 324 | 324 | 4 | 4 |
| `specs/tank-till-tusen.xm.yaml` | 279 | 279 | 4 | 4 |
| `specs/bugs.md` | 101 | 113 | 12 | 0 |
| `docs/adr/README.md` | 32 | 33 | 1 | 0 |
| `docs/adr/024-confirm-disabled-senders.md` (new) | 0 | 145 | 145 | 0 |
| `src/MerEllerMindre.Web/Xm/RenderModel.cs` | 43 | 49 | 8 | 2 |
| `src/MerEllerMindre.Web/Xm/Commands.cs` (new) | 0 | 44 | 44 | 0 |
| `src/MerEllerMindre.Web/Components/Xm/ActionForm.razor` | 24 | 37 | 18 | 5 |
| `src/MerEllerMindre.Web/wwwroot/css/playful.css` | 313 | 313 | 1 | 1 |
| `src/MerEllerMindre.Web/Presentation/AuctionSurfaces.cs` | 267 | 330 | 84 | 21 |
| `src/MerEllerMindre.Web/Presentation/GameSurfaces.cs` | 360 | 431 | 90 | 19 |
| `src/MerEllerMindre.Web/Presentation/TankSurfaces.cs` | 287 | 355 | 87 | 19 |
| `src/MerEllerMindre.Web/AuctionEndpoints.cs` | 198 | 214 | 30 | 14 |
| `src/MerEllerMindre.Web/GameEndpoints.cs` | 284 | 307 | 53 | 30 |
| `src/MerEllerMindre.Web/TankEndpoints.cs` | 218 | 236 | 34 | 16 |
| `src/MerEllerMindre.Web/Infrastructure/AuctionApplicationService.cs` | 111 | 107 | 14 | 18 |
| `src/MerEllerMindre.Web/Infrastructure/GameApplicationService.cs` | 89 | 86 | 14 | 17 |
| `src/MerEllerMindre.Web/Infrastructure/TankApplicationService.cs` | 111 | 107 | 13 | 17 |
| `src/MerEllerMindre.Web.Tests/AuctionEndpointsTests.cs` | 284 | 285 | 2 | 1 |
| `src/MerEllerMindre.Web.Tests/GameEndpointsTests.cs` | 424 | 427 | 5 | 2 |
| `src/MerEllerMindre.Web.Tests/TankEndpointsTests.cs` | 275 | 276 | 2 | 1 |
| `src/MerEllerMindre.Web.Tests/ConfirmDisabledSendersTests.cs` (new) | 0 | 419 | 419 | 0 |
| `src/MerEllerMindre.Web.Tests/WhoMaySendTests.cs` (new) | 0 | 312 | 312 | 0 |
| **24 files** | 4305 | 5510 | 1400 | 195 |

By kind: production code 490 added and 179 removed in 13 files; tests 740 added and 4
removed in 5 files; the three xm documents 12 and 12; docs 158 added. This file is the 25th.

Not changed: the em documents, the deciders, the generator, anything in
`C:\code\GitHub\xmlang`. No `roles:` was added to the xm documents.

## 2. The evidence that it was false: tests first

`ConfirmDisabledSendersTests` (49 cases, 16 facts over the three games plus one for Mer eller
Mindre) drives the real web application over HTTP, one client per participant. A stranger is
a client that knows the join link and nothing else. It was written first and run on the
unchanged application: **31 failed, 18 passed**.

| Test (each for the 3 games unless noted) | Before | After |
| --- | --- | --- |
| `Only_the_start_command_is_composed_with_confirm` | failed: 3 command items per document | pass |
| `The_assent_copy_is_the_confirm_label_of_the_document` | failed: no `$confirm` label | pass |
| `The_host_is_asked_before_the_start_is_sent` | failed: no `hx-confirm` | pass |
| `Next_is_sent_without_a_question` | passed (nothing asked anywhere) | pass |
| `With_one_player_the_start_command_is_drawn_disabled_with_the_label_of_the_rejection` | failed: no button | pass |
| `With_two_players_the_start_command_is_drawn_enabled_and_without_a_reason` | passed | pass |
| `A_disabled_start_posted_by_hand_starts_nothing` | passed (the decider refused) | pass |
| `A_stranger_cannot_start_the_game` | **failed: the game started** | pass |
| `A_player_who_is_not_the_host_cannot_start_the_game` | **failed: the game started** | pass |
| `The_host_starts_the_game` | passed | pass |
| `A_stranger_cannot_advance_the_game` | **failed: the next round came** | pass |
| `A_player_who_is_not_the_host_cannot_advance_the_game` | **failed: the next round came** | pass |
| `The_host_advances_the_game` | passed | pass |
| `A_stranger_at_a_started_game_is_drawn_no_command` | failed: the answer form | pass |
| `A_strangers_answer_is_not_executed` | failed: the answer was skipped, but she was answered with the form | pass |
| `A_players_answer_is_executed` | passed | pass |
| `A_stranger_is_not_handed_the_difference_form` (Mer eller Mindre, 1) | failed | pass |

The stranger needs nothing but the link. The join page (`GET /<game>/<code>/join`) renders a
form, and the form carries a valid antiforgery token for whoever asked. The code is what the
host holds up to the room as a QR code.

## 3. Promise 1: `confirm`

**The sentence that allows a native dialog** (`xmlang-spec.md`, Command items): "`confirm:
true` states that the transformer MUST obtain the viewer's explicit assent before issuing the
command; the form of assent (dialog, inline second step, typed re-entry) is
transformer-defined and MUST NOT be expressed in the model". And for the copy: "The assent copy
is the command's `$confirm` label (see Labels); absent, transformers MUST use the command's own
label in a generic question".

| | Before | Now |
| --- | --- | --- |
| The documents | 9 command items with `confirm: true` (start, next, end per game; in the documents since commit `488ad7e`, 2026-09-15), 0 `$confirm` labels | 3 command items (the starts), 3 `$confirm` labels |
| The code | Nothing read `XmCommandItem.Confirm`; `ActionForm.razor` posted at once | `Xm/Commands.cs` builds every drawn command from the surface's command item and the label entry; `ActionForm.razor` puts `hx-confirm` on the form |
| The browser | The game started on the tap | htmx 2.0.4 shows the browser's own confirmation with the label's text and sends nothing on "cancel" |

Rendered (the running application, `curl`, the host's lobby with two players, BlindBudet):

```html
<form hx-post="/blindbudet/CODE/start" hx-target="#screen" hx-swap="innerHTML" hx-confirm="Starta auktionen? Sedan kan ingen fler gå med." action="/blindbudet/CODE/state">
<button type="submit" class="btn">Starta auktion</button>
```

The six deleted keys were on `AskNextLot`, `EndAuction`, `AskNextQuestion`, `EndGame` (twice),
`AskNextPuzzle`. The round results render without `hx-confirm`
(`Next_is_sent_without_a_question`).

## 4. Promise 2: disabled with its reason, never hidden

| | Before | Now |
| --- | --- | --- |
| One player in the lobby | No button. Footer: "Behöver minst 2 spelare · 1 ansluten(a)" | The button, disabled, and the label of `NotEnoughPlayers` beneath it |
| Where the rule stood | `var canStart = c.State.Players.Count >= 2;` in three presentation files, beside `if (state.Players.Count < 2)` in three deciders | In the three deciders only |

Rendered, the host's lobby with one player (BlindBudet; the other two differ only in route,
label and id):

```html
<form hx-post="/blindbudet/CODE/start" hx-target="#screen" hx-swap="innerHTML" hx-confirm="Starta auktionen? Sedan kan ingen fler gå med." action="/blindbudet/CODE/state">
<button type="submit" class="btn" disabled aria-describedby="why-not-StartAuction">Starta auktion</button>
<p class="muted center" id="why-not-StartAuction">Det behövs minst 2 spelare.</p>
```

### How "would be rejected now" is decided, and what it costs

**By asking the decider.** Each application service has
`string? Refusal(state, command)`: `Decider.Decide` on the state, the context the service
already holds, nothing appended; the answer is the name of the rejection, or null. A surface
puts every command it can form without the viewer's input to it before drawing
(`*Surfaces.Offer`): start in the lobby, next or end on the round results. The generated
lifecycle guards run too, since they are part of `Decide`
(`*_a_dry_run_names_the_rejection_and_appends_nothing`: `NotEnoughPlayers` from a body,
`AuctionNotStarted` / `GameNotStarted` from the lifecycle, and the state is the same after).

**Cost per render.** One `Decide` per drawn command, on the state the render has just folded:
no second fold, no lock, no I/O. Measured on the real BlindBudet decider (.NET 11, Release, this
machine, best of five runs of 2,000,000 calls):

| | ns per call | bytes per call |
| --- | ---: | ---: |
| Dry run, `StartAuction`, one player: `NotEnoughPlayers` | 21.4 | 48 |
| Dry run, `StartAuction`, two players: taken | 93.7 | 128 |
| Fold of the lobby's stream, one player (1 event), paid by every render | 732.7 | 2,528 |
| Fold of the lobby's stream, two players (2 events), paid by every render | 865.6 | 2,864 |

The dry run adds 3 % (refused) to 11 % (taken) to the fold a render pays anyway. The host's
lobby polls once a second (`hx-trigger="every 1s"` in `SurfaceRenderer.razor`; the brief and
the comments in the three shells say two seconds), so an open lobby asks once a second.

### Other commands hidden by state alone

| Where | What | Done |
| --- | --- | --- |
| `LobbyVärd`, all three | Start with one player | **Fixed** |
| `RundresultatVärd`, all three | Of next and end, one is drawn, by has-next | **Not fixed, on purpose** (`DESIGN.md`, xm point 8). See section 9 |
| The join form (bare form), all three | The opposite: drawn enabled at a started or ended game, where the lifecycle refuses the join whatever is typed | **Not fixed**: it is the join flow, and the answer is the declared lifecycle's, the resolver's first layer |
| `Väntan` after an answer | Not hidden: the viewer is on a surface that does not compose the command | nothing to do |

## 5. Promise 3: only who may send it can send it

| | Before | Now |
| --- | --- | --- |
| `POST /<game>/<code>/start` | Executed for any caller | Executed for the host |
| `POST /<game>/<code>/next` | Executed for any caller | Executed for the host |
| `POST .../bid`, `.../direction`, `.../difference`, `.../solution` | Skipped for a caller with no identity cookie; the decider refuses a stranger's id (ADR 023) | Executed for a viewer who is a player of the game, asked in the same place as the two above |
| `GET /games/<code>/difference` | The slider form for any caller | For a player; anybody else gets her own screen |
| A viewer with no identity at a started game | Drawn the answer form (bid keypad, direction picker, räknartejp) | Drawn the same surface, no command |

**What a refused post answers.** Nothing is executed, and the answer is `200` with the
poster's own screen, the same as an accepted post. That is what a post without an identity
always answered here (`PostBid` skipped it and re-rendered); the specification says "a rejected
command always re-presents the issuing surface"; and a `403` with a text would need copy for a
refusal the Event Model does not declare, which a label cannot hold (`xm-orphan-label`).

From the running application (`curl`, BlindBudet; the other two answer the same way):

```text
3. a stranger posts /blindbudet/CODE/start: HTTP 200; she is answered:
      <h1>Du är med! &#x1F389;</h1>
      <span class="pill">2 med</span>
   forms in her answer: 0
   host's screen after it:
      <h1>Skanna för att gå med</h1>
4. Nils (a player, not the host) posts /blindbudet/CODE/start: HTTP 200; he is answered:
      <h1>Du är med! &#x1F389;</h1>
   host's screen after it:
      <h1>Skanna för att gå med</h1>
5. the host posts /blindbudet/CODE/start: HTTP 200; answered:
      <span class="pill">Budrunda 1 / 7 · BlindBudet</span>
      <form hx-post="/blindbudet/CODE/bid" hx-target="#screen" hx-swap="innerHTML" action="/blindbudet/CODE/start">
6. a stranger opens the started game (GET /blindbudet/CODE/state):
      <span class="pill">Budrunda 1 / 7 · BlindBudet</span>
      <h1 style="margin-top:1.1rem">Djupet till Challengerdjupet i Marianergraven</h1>
   forms in her screen: 0
   Nils's screen has: hx-post="/blindbudet/CODE/bid"
```

Line 3 shows the next false sentence: the stranger is told "Du är med!" (section 9).

### The one place per game that says who may send what

| Game | Place |
| --- | --- |
| BlindBudet | `AuctionSurfaces.MaySend(AuctionState, Guid? viewer, string command)` in `Presentation/AuctionSurfaces.cs` |
| Mer eller Mindre | `GameSurfaces.MaySend(GameState, Guid? viewer, string command)` in `Presentation/GameSurfaces.cs` |
| Tänk Till Tusen | `TankSurfaces.MaySend(TankState, Guid? viewer, string command)` in `Presentation/TankSurfaces.cs` |

```csharp
public static bool MaySend(AuctionState state, Guid? viewer, string command) => command switch
{
    nameof(OpenAuction) or nameof(JoinAuction) => true,
    nameof(StartAuction) or nameof(AskNextLot) or nameof(EndAuction) => viewer is { } id && id == state.HostPlayerId,
    nameof(PlaceBid) => viewer is { } id && state.IsPlayer(id),
    _ => false,
};
```

- A surface draws a command only through it (`Offer`, and one check before a typed-input form).
- An endpoint executes only through it: `Sent` (start, next) and `Sender` (an answer), and the
  dispatch to a hand-written answer idiom in `Rendered`.
- It is keyed by the command's name, as the resolver's answer will be, and it fails closed: a
  command it does not name is nobody's. `WhoMaySendTests` holds a table of every rule against
  every command the Event Model declares (7, 9 and 7 commands), so a new command fails a test
  until somebody says whose it is.
- To put the resolver in: replace the body of `MaySend` with "is the command rendered to this
  viewer", and the two arguments of `Commands.Of(...).BlockedBy(...)` in `Offer` with the
  resolver's confirm and enablement. Nothing else asks.

## 6. The copy

| Game | Command | Label | `$confirm` | Disabled reason (`NotEnoughPlayers`) |
| --- | --- | --- | --- | --- |
| BlindBudet | `StartAuction` | Starta auktion | Starta auktionen? Sedan kan ingen fler gå med. | Det behövs minst 2 spelare. |
| Mer eller Mindre | `StartGame` | Starta omgång | Starta omgången? Sedan kan ingen fler gå med. | Det behövs minst 2 spelare. |
| Tänk Till Tusen | `StartGame` | Starta spel | Starta spelet? Sedan kan ingen fler gå med. | Det behövs minst 2 spelare. |

All of it is in the xm documents. The reason is the label ADR 023 wrote; no C# or Razor file
holds either text. Gone from C#: "Behöver minst 2 spelare · N ansluten(a)", three times.

## 7. Tests, CodeHealth, lint

`dotnet test -m:1`, whole solution:

| Project | Before | After |
| --- | ---: | ---: |
| `Blindbudet.Domain.Tests` | 81 | 81 |
| `Emlang.Generators.Tests` | 148 | 148 |
| `MerEllerMindre.Domain.Tests` | 143 | 143 |
| `MerEllerMindre.Web.Tests` | 71 | 132 |
| `TankTillTusen.Domain.Tests` | 106 | 106 |
| **Total, all passing** | **549** | **610** |

The 61 new: 49 in `ConfirmDisabledSendersTests`, 12 in `WhoMaySendTests` (3 tables of who may
send what, 3 dry runs, 5 on `Commands`, 1 pin of section 9). Three existing tests asserted the
footer text; they now assert the reason, and two more gained an assertion that the reason is
gone once a second player has joined. `HostSeesStartOnlyAfterASecondPlayerJoins` is renamed
`HostCanStartOnlyAfterASecondPlayerJoins`, since she sees it from the start now.

`bash .claude/hooks/codehealth.sh --changed < /dev/null`: exit 0.

| File | Before | After |
| --- | ---: | ---: |
| `Presentation/AuctionSurfaces.cs`, `GameSurfaces.cs`, `TankSurfaces.cs` | 10.0 | 10.0 |
| `AuctionEndpoints.cs`, `GameEndpoints.cs`, `TankEndpoints.cs` | 10.0 | 10.0 |
| `Infrastructure/AuctionApplicationService.cs`, `GameApplicationService.cs`, `TankApplicationService.cs` | 10.0 | 10.0 |
| `Xm/Commands.cs` (new) | | 10.0 |
| `Xm/RenderModel.cs` | no score (records only) | no score |

On the way the three endpoints files stood at 9.38 and the gate failed: `PostStart` and
`PostNext` had become the same lines. That finding is where decision 5 of section 8 came
from.

`xm lint specs/<game>.xm.yaml` (xm 0.9.1), the same for each of the three documents:

| | Before | After |
| --- | --- | --- |
| Summary | 0 error(s), 4 warning(s), 3 info | 0 error(s), 3 warning(s), 3 info |
| `xm-confirm-habituation` on `RundresultatVärd` | 1 | 0 |
| `xm-confirm-habituation` on `LobbyVärd` | 1 | 1 |
| `xm-command-trigger-mismatch` (next, end) | 2 | 2 |
| `xm-then-restates-default` (info) | 3 | 3 |

## 8. Decisions the design did not settle

1. **A refused post answers `200` with the poster's own screen.** Reasons in section 5.
2. **The dry run takes the state, not the game id.** The proposal sketches
   `Probe(gameId, command)`. The render has the folded state in its hand; a second fold would
   cost 8 to 40 times the question itself (section 4).
3. **Every command that needs no typed input is asked about, not only start.** One function
   (`Offer`) and no special case. It costs one more `Decide` per render of the host's round
   results and makes "disabled with its reason" true by construction for whatever the owner
   decides about next and end.
4. **Who may send is asked by the command's name, in the surfaces file.** It is the shape of
   the resolver's answer, and the surfaces file already owned selection and the route table.
5. **The endpoint sends the command the surface drew, and the three progression "gears" are
   deleted.** `*Surfaces.Next(state)` picks next or end; the round results draw it and the
   `/next` route executes it. `RunNextGear` / `RunProgressionGear` were a second copy of the
   same choice. This narrows ADR 023, decision 2 ("the application services keep their
   checks"), for progression only: the reveal and score gears are untouched, and what refuses
   a "next" out of turn is the decider's own gate. If the lead wants the gears back it is 14
   lines per service and one delegate.
6. **A viewer with no identity at a started game gets the same surface without the command**,
   drawn by the xm renderer from the surface's view (two small materializers, `Watched`, in
   Mer eller Mindre and Tänk Till Tusen, since their idioms are built around the answer
   form), and it polls. `Select` is unchanged, so the conformance test that pins it is not
   affected.
7. **`GET /games/<code>/difference` renders for the real viewer.** It passed `viewer: null`
   when the state was not ready; with commands now withheld from a null viewer, a player with
   a stale tab would have been drawn a screen without a form.
8. **A command the surface does not compose cannot be drawn**: `Commands.Of` throws.
9. **`hx-confirm` stays on the form while the command is disabled**, and the reason is tied
   to the button with `aria-describedby`. `.btn:disabled` got the look `aria-disabled` had.
10. **The generic question** for a `confirm: true` without a `$confirm` label is the label and
    a question mark. No document needs it today; a test holds it.

## 9. Where DESIGN.md or the proposal turned out wrong, and what is still false

| Text | What I found |
| --- | --- |
| Proposal 9.2, option "A plus a rejection": cost "1 rejection, 1 label and 1 scenario per game; the body's guard", and "`EndAuction` is taken any time in `started` (ending early becomes a feature)" | Overtaken the same day by ADR 023. The rejections exist (`NoNextLot`, `LotsRemain` and their sisters), they have labels, and "end" is refused while rounds remain, so there is no early end. With `Offer` in place, drawing both commands on the round results, one of them disabled with its reason, is two lines per game and no vocabulary. What is left of the owner's call is one question: should the host see two buttons on every round. Pinned in `BlindBudet_the_progression_command_the_host_is_not_drawn_is_one_the_decider_refuses_by_name` |
| DESIGN xm point 6: "An endpoint MUST refuse a command the resolver does not render enabled to the viewer" | True, and it has two halves with two owners. "To the viewer" is the endpoint's check (`MaySend`). "Enabled" needs no check at the endpoint: executing the command is asking the decider, and since ADR 023 it refuses by itself. A dry run before the execute would be the rule written twice |
| Proposal 4.3: `Probe(gameId, command)` | Works, and folds the stream a second time per render. See decision 2 |
| Proposal 9.2: "an unidentified viewer at a started game is rendered the bid form" | True, and not the whole of it. In the lobby and on the round results she is drawn the player's surface, both `for: [Spelare]`: a stranger whose start is refused is answered "Du är med! 🎉" |
| The brief: "the lobby polls every two seconds" | Once a second (`every 1s`). The comments in the three shells say 2 s too |
| Proposal 4.4: `xm-confirm-habituation` keeps firing on `LobbyVärd` after the deletion | Confirmed: 1 warning per document remains |

Still false, deliberately:

- **Next and end** are sent by the host's button while the Event Model gives them to a
  processor; one of the two is hidden by has-next (above).
- **The lobby and the round results for a viewer with no identity** (above). Ruling D16 routes
  her to the join form. It changes what the join flow shows, so I stopped there, as the brief
  asks.
- **The join form at a started or ended game** is drawn enabled (section 4).
- **Who the host is, is said by hand** until the language has `roles:` and the package a
  resolver.

## 10. What I could not do

- **The dialog itself in a browser.** I exercised the application over HTTP with `curl` and
  through the test host: the attribute is in the HTML, and htmx 2.0.4 is what the page loads.
  I did not click the button in a browser, so "the dialog appears and cancel sends nothing"
  rests on htmx's documented behaviour of `hx-confirm`, not on something I saw.
- **The resolver** is not in the package yet; `MaySend` says by hand what it will derive.
- **The measurement** of the dry run is BlindBudet's only. The other two start decisions are
  the same two lines.
- The `curl` session and the benchmark are scripts in the session's scratch directory, not in
  the repository (`prototypes/` was off limits): `scratchpad/curl/session.sh` (30 lines, run
  for the three games against `dotnet MerEllerMindre.Web.dll --urls http://127.0.0.1:5199`)
  and `scratchpad/bench/probe-cost.cs` (59 lines, `dotnet run -c Release`).

## 11. For the article

The surprise was how little stood between a stranger and somebody's game: the antiforgery
token looks like a lock, but the join page hands one to anybody, so the QR code the host holds
up to the room was the whole credential, and since the first game shipped the only thing that
kept a guest from starting it was that nobody drew her a button. Keeping the `confirm` promise meant
deleting two thirds of its uses: nine keys stood in documents headed "nothing here is
invented", six of them invented, and implementing them as written would have put a dialog on
every round. Asking the decider turned out cheaper than not asking: 21 nanoseconds on a state
the render had already folded, and three copies of "at least two players" left the
presentation code. A reader would not expect the refused post to answer `200`: any text for a
`403` would be a label for a rejection the Event Model never declared, and the linter calls
that an orphan. And the code-health gate, not the design, made the last move: it flagged the
start and next handlers as duplicates, and removing the duplication is what made the endpoint
send the very command the surface had drawn.
