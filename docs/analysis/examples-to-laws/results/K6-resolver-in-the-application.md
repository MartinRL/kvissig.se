# K6: the resolver in the application

Builder's results for the application side of the xm resolver. 2026-12-20, 21:50, to 2026-12-21,
09:15. Work copy: `C:\code\GitHub\kvissig-work2`. Nothing committed, nothing written to
`C:\code\GitHub\kvissig.se` or to `C:\code\GitHub\xmlang`. STATUS: **complete**.

**Outcome.** The web project runs on `Xmlang 0.9.3`. The three documents say `roles:`. A test
holds the shipped screens against the package's resolver in all 57 situations: **51 agree, 6
are pinned** as the documented difference, **0 findings** among the 57. Which commands a viewer
is shown and may send is now the resolver's answer, looked up in a table built once per
document; the three hand-written `MaySend` switches and `Xm/Commands.cs` are gone. A viewer who
is nobody is no longer told "Du är med!": in a lobby she is sent to the join form, and the join
form is drawn disabled with its reason once the game has started. 752 tests pass (657 before),
the CodeHealth gate is green with every touched file at 10.0. The finding of the run came from
outside the 57: for the viewer who is nobody the resolver's own answer, once somebody has
answered, is a screen that says "Ditt bud är lagt ✓". I stopped there, as the brief asks.

## 0. Read this before copying files back

- Copy the 28 files of section 1 (21 changed, 6 new, 1 deleted: `src/MerEllerMindre.Web/Xm/Commands.cs`).
- **The real repository needs the 0.9.3 packages first.** `MerEllerMindre.Web.csproj` asks for
  `Xmlang 0.9.3`, which exists only in this copy's `local-nuget/` (`Xmlang.0.9.3.nupkg`,
  `Emlang.0.9.3.nupkg`). My restore put both in the global cache
  (`~/.nuget/packages/xmlang/0.9.3`, `emlang/0.9.3`): a later repack of 0.9.3 with other
  content is NOT picked up until those two folders are deleted.
- Line endings are kept: `GameEndpoints.cs` and `docs/adr/README.md` are CRLF, the rest LF.
- A benchmark in my scratchpad referenced the web project, so `bin/Release` and `obj/Release`
  exist under the projects of this copy. Ignored by git; do not copy.
- Not touched: the em documents, the deciders, the Domain projects and their tests,
  `src/Emlang.Generators*` (still on `Emlang 0.9.2`), `DESIGN.md`, `REPORT.md`, `proposals/`,
  the other results, `BOARD.md`, `prototypes/`.

## 1. Files changed

Against a snapshot of the copy taken before my first edit; added and removed by
`git diff --no-index --numstat`. "Code" is lines that are neither blank nor comment.

| File | Before | After | Added | Removed |
| --- | ---: | ---: | ---: | ---: |
| `specs/blindbudet.xm.yaml` | 281 | 278 | 2 | 5 |
| `specs/mer-eller-mindre.xm.yaml` | 324 | 321 | 2 | 5 |
| `specs/tank-till-tusen.xm.yaml` | 279 | 276 | 2 | 5 |
| `specs/bugs.md` | 113 | 117 | 4 | 0 |
| `docs/adr/README.md` | 34 | 35 | 1 | 0 |
| `docs/adr/027-resolver-in-the-application.md` (new) | 0 | 145 | 145 | 0 |
| `src/MerEllerMindre.Web/MerEllerMindre.Web.csproj` | 26 | 26 | 1 | 1 |
| `src/MerEllerMindre.Web/Xm/Experience.cs` (new) | 0 | 239 | 239 | 0 |
| `src/MerEllerMindre.Web/Xm/Commands.cs` (deleted) | 44 | 0 | 0 | 44 |
| `src/MerEllerMindre.Web/Xm/XmCatalog.cs` | 53 | 62 | 9 | 0 |
| `src/MerEllerMindre.Web/Xm/RenderModel.cs` | 49 | 49 | 1 | 1 |
| `src/MerEllerMindre.Web/Presentation/AuctionSurfaces.cs` | 330 | 341 | 59 | 48 |
| `src/MerEllerMindre.Web/Presentation/GameSurfaces.cs` | 431 | 451 | 53 | 33 |
| `src/MerEllerMindre.Web/Presentation/TankSurfaces.cs` | 355 | 375 | 53 | 33 |
| `src/MerEllerMindre.Web/AuctionEndpoints.cs` | 214 | 243 | 46 | 17 |
| `src/MerEllerMindre.Web/GameEndpoints.cs` | 307 | 337 | 53 | 23 |
| `src/MerEllerMindre.Web/TankEndpoints.cs` | 236 | 264 | 50 | 22 |
| `src/MerEllerMindre.Web/Components/Xm/SurfaceRenderer.razor` | 115 | 115 | 1 | 1 |
| `src/MerEllerMindre.Web/Components/Xm/ActionForm.razor` | 37 | 37 | 2 | 2 |
| `src/MerEllerMindre.Web/Components/Xm/CommandDefaultPage.razor` | 42 | 62 | 25 | 5 |
| `src/MerEllerMindre.Web/Components/Screens/QuestionScreen.razor` | 145 | 145 | 4 | 4 |
| `src/MerEllerMindre.Web/Components/Screens/DirectionResultsScreen.razor` | 38 | 38 | 1 | 1 |
| `src/MerEllerMindre.Web/Components/TankTillTusen/PuzzleScreen.razor` | 193 | 193 | 2 | 2 |
| `src/MerEllerMindre.Web.Tests/WhoMaySendTests.cs` | 312 | 418 | 192 | 86 |
| `src/MerEllerMindre.Web.Tests/PlayedGame.cs` (new) | 0 | 259 | 259 | 0 |
| `src/MerEllerMindre.Web.Tests/XmConformanceTests.cs` (new) | 0 | 271 | 271 | 0 |
| `src/MerEllerMindre.Web.Tests/ViewerWhoIsNobodyTests.cs` (new) | 0 | 198 | 198 | 0 |
| **27 files** | 3,958 | 5,295 | 1,675 | 338 |

This file is the 28th. By kind: production C# (9 files) 1,474 code lines before, 1,645 after;
Razor 35 added and 15 removed in 6 files, of which the two data attributes are 10 lines in 5
files; tests 920 added and 86 removed in 4 files; the three documents 6 and 15; docs 150 added.

## 2. The library's breaking changes, and what each cost

| Change in 0.9.3 (X1, section 8) | Met where | Cost |
| --- | --- | --- |
| `role:` is `xm-unknown-key`, an error; `roles:` is a list | The three documents; `XmCatalog` fails fast on lint errors, so the application would not have started | 2 lines per document |
| `XmPersona.Role` is gone (`Roles`) | Nowhere: the web project never read it | 0 |
| `Emlang.Linting.EmElement` is `EmNode` | Nowhere in the web project (the generator's, which stays on 0.9.2) | 0 |
| `EmSpec.Of` no longer throws on a misplaced lifecycle key | Nowhere: `XmCatalog` asks the linter, it never caught an exception | 0 |
| `xm-phase-uncovered` removed, `xm-confirm-habituation` needs two commands, other rule changes | The lint output (section 3) | 0 |

`dotnet build` of the web project against 0.9.3 with no source change: 0 warnings, 0 errors.
Two versions of `Emlang` now load in one build (0.9.2 inside the analyzer, 0.9.3 behind
`Xmlang`); the whole solution builds and tests green that way.

## 3. The three documents, before and after

Each document changed in the same five lines and no other.

| | Before | After |
| --- | --- | --- |
| Host persona | `role: 🧑‍🏫 host` | `roles: [🧑‍🏫 host, 🧑‍🎓 Player]` |
| Player persona | `role: 🧑‍🎓 Player` | `roles: [🧑‍🎓 Player]` |
| `then:` on start, next, end | 3 per document | deleted: each restated the destination default |

`xm lint`, per document:

| Document | 0.9.2 (PATH), as it was | 0.9.3, as it was | 0.9.3, after |
| --- | --- | --- | --- |
| BlindBudet | 0 errors, 3 warnings, 3 info | 2 errors, 10 warnings, 3 info | 0 errors, 2 warnings, 1 info |
| Mer eller Mindre | 0, 3, 3 | 2, 13, 3 | 0, 2, 1 |
| Tänk Till Tusen | 0, 3, 3 | 2, 10, 3 | 0, 2, 1 |

- 0.9.2: `xm-confirm-habituation` on `LobbyVärd`, two `xm-command-trigger-mismatch` (next,
  end), three `xm-then-restates-default`.
- 0.9.3 as it was: two `xm-unknown-key` (`role:`), then every consequence of two personas who
  hold nothing: 5 (6 in Mer eller Mindre) `xm-command-trigger-mismatch` and 5 (7)
  `xm-journey-step-unperformable`.
- 0.9.3 after, BlindBudet (the other two differ in names only):

```
warning xm-command-trigger-mismatch: surface 'RundresultatVärd' composes 'AskNextLot' for Värd, and none of them holds the role of one of its actor initiators (auto system): it is rendered to nobody there
warning xm-command-trigger-mismatch: surface 'RundresultatVärd' composes 'EndAuction' for Värd, and none of them holds the role of one of its actor initiators (auto system): it is rendered to nobody there
info    xm-persona-waits: persona 'Spelare' waits in phase 'lobby' of 'Game': JoinAuction, StartAuction are taken there, and her surfaces (LobbySpelare) render her none of them
0 error(s), 2 warning(s), 1 info
```

**Against the prediction (X1, 4.2 and 9.1): it held in every number.** As they were: "2, 10, 3"
and "2, 13, 3". With two roles: "0, 2, 4", of which 3 info are the `then:`; with those deleted,
0, 2, 1. Nothing was off.

One resolved situation per game (`out/tools/xm resolve`, 0.9.3), shortened to the surface the
viewer is on:

```
BlindBudet, --persona Värd --position Game.lobby --history "✍️ Open Auction*"
  Game.lobby, after ✍️ Open Auction: on LobbyVärd
    LobbyVärd (written, bound)
      c StartAuction: primary, confirm; rendered; taken, ask the decider about NotEnoughPlayers; to Budgivning

Mer eller Mindre, --persona Värd --position Game.started --history "✍️ Open Lobby*;✍️ Join Game;✍️ Start Game*;✍️ Submit Direction"
  Game.started, after ✍️ Start Game: on Riktningsfråga          (a player's answer does not move a host who also plays)
    Riktningsfråga (written, bound)
      c SubmitDirection: primary; rendered; taken; to Väntan
    RundresultatVärd (written, bound)
      c AskNextQuestion: primary; withheld; taken, ask the decider about QuestionNotScored, NoNextQuestion; to Riktningsfråga
      c EndGame: primary; withheld; taken, ask the decider about QuestionsRemain; to Slutställning

Tänk Till Tusen, --persona none --position Game.lobby --history "✍️ Open Lobby;✍️ Join Game"
  Game.lobby: on ✍️ Join Game
    ✍️ Join Game (bare form)
      c JoinGame: primary; rendered; per instance; stay
conformance: never grants, never removes (3 viewers by 4 positions)
```

## 4. The conformance test over the 57 situations

`XmConformanceTests` (61 tests: 57 rows, one total, three on the linter). Per row it drives the
real application over HTTP with one client per participant, reads the fragment through
`data-surface` and `data-command` (and a disabled button with its reason), asks the resolver
(`PersonaFor` on the role read off the domain state, the state's phase as position, the script
as history through `LastAdvancing`, then `Resolve`), and compares. Each row also carries the
surface the table of 2026-12-19 named, so a script that does not reach its situation fails
instead of agreeing by accident.

**Result: 51 agree, 6 pinned, 0 findings.** It was so on the application as it stood, before
any run-time change (the test was written first), and is so after.

| Rows | Viewer | Situation | The application draws | The resolver resolves | Outcome |
| --- | --- | --- | --- | --- | --- |
| BB 1, TTT 1, MEM 1 | Värd | opened, alone | `LobbyVärd`, start disabled: "Det behövs minst 2 spelare." | `LobbyVärd`, start, ask the decider: `NotEnoughPlayers` | agrees |
| BB 2, TTT 2, MEM 2 | Värd | a player joins | `LobbyVärd`, start | the same | agrees |
| BB 3, 4, TTT 3, 4, MEM 3, 4 | Spelare | joined; another joins | `LobbySpelare`, no command | the same | agrees |
| BB 5, 6, TTT 5, 6, MEM 5, 6 | both | host has started | the card with the answer (`Budgivning`+`PlaceBid`, `Pussel`+`SubmitSolution`, `Riktningsfråga`+`SubmitDirection`) | the same | agrees |
| BB 7, TTT 7, MEM 7 | Spelare | she has answered | `Väntan` | `Väntan` | agrees |
| BB 8, TTT 8, MEM 8 | Spelare | another answers, she has not | the card with the answer | the same | agrees |
| BB 9, TTT 9, MEM 9 | Värd | host has answered | `Väntan` | `Väntan` | agrees |
| BB 10, TTT 10, MEM 10 | Värd | a player answers, host has not | the card with the answer | the same | agrees |
| MEM 11, 12 | both | direction revealed | `Riktningsavslöjande`, no command | the same | agrees |
| MEM 13 | Spelare | taps through (a GET, no event) | `Skillnadsfråga`+`SubmitDifference` | a surface she has there, with `SubmitDifference`; before she went she was on `Current` | agrees |
| MEM 14, 15 | both | has sized the difference | `Väntan` | `Väntan` | agrees |
| MEM 16 | Värd | a player sizes it, host has not | `Riktningsavslöjande` | the same | agrees |
| **BB 11, TTT 11, MEM 17** | Värd | round scored, rounds left | `RundresultatVärd` with `AskNextLot` / `AskNextPuzzle` / `AskNextQuestion` | `RundresultatVärd` with no command | **pinned** |
| **BB 12, TTT 12, MEM 18** | Värd | last round scored | `RundresultatVärd` with `EndAuction` / `EndGame` / `EndGame` | `RundresultatVärd` with no command | **pinned** |
| BB 13, TTT 13, MEM 19 | Spelare | round scored | `RundresultatSpelare`, no command | the same | agrees |
| BB 14, 15, TTT 14, 15, MEM 20, 21 | both | next round begins | the card with the answer | the same | agrees |
| BB 16, 17, TTT 16, 17, MEM 22, 23 | both | game has ended | `Slutställning`, no command | the same | agrees |

All 57 rows one by one are written by the test to `xm-conformance.md` beside the test assembly.

The six are pinned with their exact text and one reason: the Event Model gives next and end to
a processor, the product has the host press a button, and `DESIGN.md` (xm point 8) leaves that
to the owner. A second test shows they are what `xm lint` warns about, and a third searches
every viewer, position, surface and command for anything else the application draws beyond the
resolver, and finds only these two commands per game.

**Does the test catch anything?** I broke the application twice on purpose and put it back.

| Mutation | Failed |
| --- | --- |
| The Tänk Till Tusen selector keeps a viewer who has answered on the puzzle | 3 of 61: rows 7 and 9, and the total |
| The application stops drawing the host's button for next and end | 19 of 61: the 6 pinned rows, the total, and the 12 rows after a "next", whose scripts could no longer advance the game |

## 5. What is derived at run time, and what is still written by hand

`Xm/Experience.cs`, one per game, built by `XmCatalog` at startup.

| Derived from the resolver now | Was |
| --- | --- |
| Is the command rendered to this viewer (the role clause) | `*Surfaces.MaySend`, a switch of four arms per game |
| Is it confirmed, and the question (`XmLabels.Confirm`) | `Xm/Commands.cs` reading the surface's command item |
| Refused by the lifecycle where the game is: disabled with that label | Not drawn at all: the join form was enabled after the start |
| On a surface about no instance (`PerInstance`): `XmResolver.Enablement` with the game's position | The same gap |
| Taken by the lifecycle: ask the decider (the dry run of ADR 024, unchanged) | The dry run |
| May she send this posted command: rendered to her on a surface she has there, and not refused | `MaySend`, which did not know the phase |
| Where a viewer without a persona belongs | Nothing: she was drawn the player's surface |

| Still by hand | Lines | Why |
| --- | --- | --- |
| Who she is and where the game is (`*Surfaces.Situation`) | 7 per game | Facts of an instance: the opener has acted as host, a joiner as player |
| Which surface she is on (`*Surfaces.Select`) | unchanged | Needs the history; pinned by the conformance test |
| Which of next and end is drawn (`*Surfaces.Next`) | unchanged | Nothing in the models says |
| The documented difference (`Experience.Draws`) | 2, once | A processor's command composed on a surface is drawn to the persona who has it |
| Routes, materializers, the three answer idioms | unchanged | The concrete stratum |

**Lines.** Out: the three switches (21 lines, 12 arms) and `Commands.cs` (44 lines, 19 of code).
In: `Situation` (21 lines, 7 per game) and `Experience.cs` (239 lines, 119 of code). Production
code went from 1,474 to 1,645 code lines. It did not get shorter; the rule moved from three
files into two documents, and the endpoints gained the join page, the routing and the two
checks they did not have (58 code lines).

**An endpoint refuses exactly what the resolver does not render enabled.** Start, next and the
answers go through `MaySend` as before, now with the phase: a start posted at a started game is
refused before the decider is asked. A join is asked too, and after the start it is answered
`400` with the lifecycle's label without being executed. An open is asked at no instance, of a
viewer without a persona. `WhoMaySendTests` pins the table: every command of each Event Model
by three phases by stranger, player and host.

**What a resolve costs, and what I chose.** Release, this machine while other agents were
building, best of five runs.

| | ns per call | bytes per call |
| --- | ---: | ---: |
| `PersonaFor` (three documents) | 7,900 to 28,000 | 8,500 to 9,500 |
| `Resolve`, one situation (three documents, four situations) | 39,000 to 198,000 | 66,000 to 140,000 |
| `XmResolver.Enablement`, one command in one position | 7,000 to 8,700 | 5,000 to 5,800 |
| `new Experience(em, xm)`: all 12 situations, once per document | 800,000 to 1,850,000 | 830,000 to 1,060,000 |
| After: `Situation(state, viewer)` | 41 to 51 | 64 |
| After: `MaySend(x, state, viewer, command)` | 82 to 98 | 48 |
| After: `Composed(at, surface, command)` | 60 to 67 | 0 |
| After: `Composed(...).Offer(...)`, taken; refused by the dry run | 136 to 139; 163 to 171 | 80; 160 |
| Before: the hand-written switch | 4 to 6 | (24: the harness boxes the answer) |

A resolve per render would cost 50 to 200 times the fold of a lobby's stream (733 to 866 ns,
K3), once a second per phone. The resolver is a pure function of the two models, a viewer and a
position, and a game has 3 viewers by 4 positions. **So I compute once per document**, at
startup: about 1 ms and 1 MB each. A render pays lookups: about 0.3 µs for a host's lobby
(route check, situation, one offer). Per game or per request there is nothing to compute.

## 6. The viewer who is nobody

Tests first: `ViewerWhoIsNobodyTests`, 24 cases, 15 failed on the application as it stood.

| Where | Before | Now | The resolver |
| --- | --- | --- | --- |
| A lobby: she opens the game's page | The shell, then the player's lobby: "Du är med! 🎉", "Väntar på att Martin startar auktionen…" | `302` to `/join`: "Gå med i auktionen", "Martin (värd)", a name field, "Gå med" | `Current` is the bare form of the join |
| A lobby: her start is refused | `200`, "Du är med! 🎉" | `200`, `HX-Redirect` to `/join`, nothing drawn | the same |
| A started game, round open | The round without a form (K3) | The same | `Budgivning` / `Pussel` / `Riktningsfråga`, the answer withheld |
| A started game: the join form | "Gå med", enabled; the post answers `400` | "Gå med" disabled, name field disabled, beneath it "Auktionen har redan startat." (or "Omgången …", "Spelet …"); the post answers `400` with the same text, not executed | `PerInstance`, then refused by the lifecycle |
| An ended game | "Slutställning", the standings, "Spela igen" | The same | `Slutställning` |
| An ended game: the join form | Enabled | Disabled: "Auktionen är redan slut." | refused by the lifecycle |

**Stopped on two cases, left as they were, and pinned** (the brief: "if the resolver's answer
is not something a person should see, stop on that case"):

| Where | The resolver's answer | She sees, before and now |
| --- | --- | --- |
| A started game, once somebody has answered | `Väntan`, whose heading is "Ditt bud är lagt ✓" / "Ditt svar är låst ✓" / "Du har gissat ✓" | The round without a form |
| The round results | `Väntan` again | The player's round results (`for: [Spelare]`) with "Väntar på att värden går vidare…" |

She holds no role, so by the selection rule every player's answer "advances" her, and the
surface that composes the answer's terminal view is for nobody in particular. Telling a
stranger that her bid is placed is the sentence this task exists to remove. The second case is
the one place where a surface that is for a persona is still drawn to her.

## 7. Tests, CodeHealth, curl

`dotnet test MerEllerMindre.slnx -m:1`, all passing, none skipped:

| Project | Before | After |
| --- | ---: | ---: |
| `Blindbudet.Domain.Tests` | 81 | 81 |
| `Emlang.Generators.Tests` | 195 | 195 |
| `MerEllerMindre.Domain.Tests` | 143 | 143 |
| `MerEllerMindre.Web.Tests` | 132 | 227 |
| `TankTillTusen.Domain.Tests` | 106 | 106 |
| **Total** | **657** | **752** |

The 95 new: 61 in `XmConformanceTests`, 24 in `ViewerWhoIsNobodyTests`, 10 net in
`WhoMaySendTests` (12 to 22). The five tests of the deleted `Commands` are re-aimed at
`ComposedCommand.Offer` on the real BlindBudet pair; one changed its claim with the code: "a
command the surface does not compose cannot be drawn" threw, and now it is not drawn. No
existing test of another class was edited.

`bash .claude/hooks/codehealth.sh --changed < /dev/null`: exit 0.

| File | Before | After |
| --- | ---: | ---: |
| `Presentation/AuctionSurfaces.cs`, `GameSurfaces.cs`, `TankSurfaces.cs` | 10.0 | 10.0 |
| `AuctionEndpoints.cs`, `GameEndpoints.cs`, `TankEndpoints.cs` | 9.68 | 10.0 |
| `Xm/XmCatalog.cs` | 10.0 | 10.0 |
| `Xm/Commands.cs` (deleted) | 10.0 | |
| `Xm/Experience.cs` (new) | | 10.0 |
| `Xm/RenderModel.cs` | no score | no score |

On the way `Experience.cs` stood at 9.09 and the gate failed: `Offer` took five arguments and
41 % of the arguments in the file were strings. That is where `ComposedCommand` came from.

`curl`, the running application (`dotnet MerEllerMindre.Web.dll --urls http://127.0.0.1:5236`),
the three games, before and after. BlindBudet, after (the other two differ in route and copy):

```text
1. the host's lobby, one player:
      data-surface="LobbyVärd"
      <form data-command="StartAuction" hx-post="/blindbudet/CODE/start" hx-target="#screen" hx-swap="innerHTML" hx-confirm="Starta auktionen? Sedan kan ingen fler gå med." action="/blindbudet/CODE/state">
      <button type="submit" class="btn" disabled aria-describedby="why-not-StartAuction">Starta auktion</button>
      <p class="muted center" id="why-not-StartAuction">Det behövs minst 2 spelare.</p>
2. a lobby:
   a stranger opens the shell (GET /blindbudet/CODE): HTTP 302, Location: /blindbudet/CODE/join        before: HTTP 200
   her screen (GET /blindbudet/CODE/state): HTTP 200, HX-Redirect: /blindbudet/CODE/join               before: <h1>Du är med! &#x1F389;</h1>
   the join page: data-surface="✍️ Join Auction", <button type="submit" class="btn">Gå med</button>
   she posts /blindbudet/CODE/start: HTTP 200, HX-Redirect: /blindbudet/CODE/join; nothing drawn       before: <h1>Du är med! &#x1F389;</h1>
4. a started game:
   a stranger opens the shell: HTTP 200; her screen: data-surface="Budgivning", "Budrunda 1 / 7 · BlindBudet", forms: 0
   the join page: <button type="submit" class="btn" disabled aria-describedby="why-not-JoinAuction">Gå med</button>
                  <p class="muted center" id="why-not-JoinAuction">Auktionen har redan startat.</p>     before: enabled
   she posts /blindbudet/CODE/join as Eva: HTTP 400, body: "Auktionen har redan startat."
   round results: her screen: data-surface="RundresultatSpelare"                                       (left as it was)
5. an ended game (after 7 rounds):
   her screen: data-surface="Slutställning", forms: 0
   the join page: disabled, <p class="muted center" id="why-not-JoinAuction">Auktionen är redan slut.</p>
```

## 8. Decisions the design did not settle

1. **Resolve once per document.** Section 5.
2. **The documented difference is one derived sentence, not a list.** "A command the Event Model
   gives to a processor and the Experience Model composes on a surface is drawn to the persona
   who has that surface", in `Experience.Draws`. It yields exactly the two commands per game the
   linter warns about; three tests pin that. Never to a viewer without a persona.
3. **"Routed to the bare form" is a redirect to the join page that exists**: `302` for the
   shell, `HX-Redirect` with an empty body for a fragment. No second copy of the form inside
   the shell.
4. **A refused post in a lobby from a viewer without a persona answers `200` and the route**,
   K3's "the poster's own screen": her screen is the join form now.
5. **Join and open ask the resolver too.** A join the lifecycle refuses answers `400` with that
   rejection's label and is not executed. A denial by the role clause would answer `400` with
   an empty text (no rejection says "not yours"); in the games it cannot happen.
6. **The persona comes from one role**: host for the opener, else player for somebody in the
   game, else none (the proposal's mapping). Role names are the two strings `"host"` and
   `"player"` in `Situation`, matched to the Event Model's actor roles ignoring case.
7. **The position is the name of the phase enum's member**; `NotCreated` is `absent`.
8. **A hand-written answer idiom is hers when the resolver draws her the command on that
   surface.** For the tap-through of Mer eller Mindre the question is put about the surface it
   leads to (`Skillnadsfråga`).
9. **The decider is asked whenever the lifecycle takes a command that needs no input**, not
   only when the resolver names state guards; the conformance test checks that a reason drawn
   is one of the guards named.
10. **A row of the conformance test names its surface.** Two sides that agree prove nothing if
    the script never reached the situation.
11. **The history comes from the script**, gears written as acts nobody sends; persona and
    position come from the domain state.
12. **`ComposedCommand`**: the shape the gate asked for (section 7). A command a surface does
    not compose for her is null; nothing throws any more.
13. **The join page's name field is disabled with the button.**
14. **`Select` still returns `LobbySpelare` for a stranger**; no caller reaches it, because the
    route is asked first.

## 9. Where DESIGN.md, the proposal, the specification or the resolver turned out wrong

| # | Text | What I found | What should change |
| --- | --- | --- | --- |
| 1 | The resolver, D8: a bare form is `PerInstance` | At an instance in view the instance is known: the resolver itself uses its position to route her there (`Route` asks `IsTaken`). The application has to call `XmResolver.Enablement` and keep a second table | In `XmWorld.Enablement`, for a surface without `during`: when the situation's position is of the command's model, answer `EnablementAt(command, phase)`. Keep `PerInstance` for a position of no instance or of another model |
| 2 | The resolver: `XmResolver.Enablement` | It builds a world per call (7 to 9 µs, 5 kB). Harmless once per document; an invitation per render | Say so in its summary, or let `Resolve` answer (point 1) |
| 3 | The resolver: `XmResolved.Current` | "She is routed to a bare form" is told by a name; the application finds the surface by that name, checks its kind and takes its first command | A `Routed` command on `XmResolved`, or `Current` as the surface |
| 4 | The specification, selection (D15) with the unidentified viewer (D16) | "An event advances the viewer when she holds none of the roles of its slice's actors" was written for a persona of another role. A viewer with no role is advanced by every event, and lands on `Väntan`: "Ditt bud är lagt ✓" (section 6) | The documents: `Väntan` addresses somebody who has answered and should say `for: [Värd, Spelare]`; then she keeps the card through `started`. What a spectator sees at round results is the owner's call. And a lint info: a `during`-bound surface with no `for:` that the selection default gives a viewer without a persona after a slice she cannot send. `xm resolve` already prints the fact ("viewer without a persona … after ✍️ Place Bid: Väntan") |
| 5 | The specification, D6 (b): a persona keeps the bare form of a command she may send | The host holds the player role, no surface of hers composes the join, so the join form of her own game is hers. Submitted under another name it replaces her identity cookie: the same phone is then drawn `LobbySpelare`, "2 med", and nobody can start the game. Run on the application; true before this run as well | Not the resolver's: neither model can refuse it (the join carries no identity). The owner's call: the shell refuses a join from a client that has an identity at the game, or the Event Model says who joins |
| 6 | Personas are per instance, `Katalog` is about none | At a game the resolver withholds the open from `Spelare` (she holds no host role) and renders it to a stranger and to the host. The hand-written function said "anybody". Nothing depends on it: the open endpoint has no game and asks as nobody. The who-may-send table changed in 3 cells per game | A sentence in the specification's note on personas: ask about a surface without `during` as the viewer is where no instance is in view |
| 7 | Proposal 5.7, b1: "about 40 lines out, 50 in" | 40 code lines out, 171 net in. The proposal counted the role clause; the same change brought the route, the lifecycle on a bare form, two endpoints that did not ask, the table and the documented difference | Nothing; a number for the article |
| 8 | K3, section 5: "replace the body of `MaySend` … Nothing else asks" | Two more asked: the dispatch to the answer idioms asked a role question about a surface, and the answer now depends on the phase, which `MaySend(state, viewer, command)` had and did not use | Nothing |
| 9 | X1, 9.5: "the application renders her the bid form today" | Stale by an hour: K3 had withheld it | Nothing |
| 10 | The resolver, `Taken.StateGuards` for `SubmitDirection` | Empty, though the decider answers `AlreadySubmittedDirection`: no scenario pair of the shape the rule looks for. No effect (the command needs input) | None needed; noted so that nobody reads an empty list as "no guard" |

Not wrong: DESIGN's nine points, the 51 and 6, and every lint prediction.

## 10. What I could not do

- **A browser.** `302`, `HX-Redirect` and the disabled form are seen with `curl` and the test
  host. That htmx navigates on `HX-Redirect` rests on its documentation, not on something I saw.
- **The two stranger cases of section 6**: stopped by rule; they need a decision about the
  documents.
- **Selection from the resolver** (`Select` becomes `Current`): not asked for, and it needs the
  event log on the request path.
- **A quiet machine.** The timings are ranges because other builds ran beside them.
- **`CLAUDE.md` and the specs cheat-sheet** still describe `xm` as the 0.9.2 global tool; not
  in the brief, not touched.
- The scripts are in the session's scratch directory, not in the repository: `k6curl/session.sh`
  (curl, with `before-*`, `after-*` and `final-*` outputs), `k6bench/` and `k6bench2/` (cost),
  `k6_edit_*.py` (the edits).

## 11. For the article

The conformance test found nothing: 57 situations, 51 agreeing and 6 pinned, exactly as
predicted, on the first run. The finding came from the fifty-eighth situation, the one no table
listed: for a viewer who is nobody the function derived from the two documents answers, once
somebody has bid, with a screen that says "Ditt bud är lagt ✓", the same kind of false sentence
as the "Du är med!" the task set out to remove, because the falsehood sat in a document (a
surface for nobody in particular whose copy addresses somebody) and a derivation repeats its
premises faithfully. Putting the resolver in did not shrink the code: 21 lines of "who may send
what" became 21 lines of "who she is", plus 119 for the table, and each answer went from 5
nanoseconds to 90; what changed is that removing one word from a YAML file now takes the bid
form from the host, and a test says in how many rows. A reader would not expect how little the
shipped screens had to give up to be held to a function: two attributes, ten lines of markup.
Nor that the test needed a third witness: two sides that agree prove nothing when the script
never reached the situation, which the mutation showed when removing one button turned 18 rows
red, 12 of them only because the games could no longer be advanced.
