# K8: the stranger at a started game, and the host who joins her own game

Builder's results for the two cases K6 stopped on and the older defect it met (K6, section 9,
rows 4 and 5). 2026-12-21, 09:15 to 09:55. Work copy: `C:\code\GitHub\kvissig-work2`. Nothing
committed, nothing written to `C:\code\GitHub\kvissig.se` or to `C:\code\GitHub\xmlang`.
STATUS: **complete**.

**Outcome.** Task 1 was one line of YAML per document and no line of C#: `Väntan` now says
`for: [Värd, Spelare]`, and the resolver stopped resolving a viewer without a persona to a
surface headed "Ditt bud är lagt ✓". Once somebody has answered she keeps the round, which is
what the application already drew, so that case is un-pinned and held at 20 moments of a
started game. The round results stay pinned, with a different resolver answer than before (the
card of the round, no longer the waiting surface), and a decision for the owner. Task 2 is a
rule of the shell, 8 code lines per game: a client that already is somebody at a game does not
join it again; she is sent to the game and nothing is appended. 12 of its 15 tests failed on
the code as it stood. 877 tests pass (842 before), lint is unchanged at 0 errors and 2 warnings
per document, the conformance test is unchanged at 51 agreeing and 6 pinned, the CodeHealth
gate exits 0 with the six touched production files at 10.0.

## 0. Read this before copying files back

- Copy the 16 files of section 1 (15 changed, 1 new) and this file.
- Line endings are kept: `src/MerEllerMindre.Web/GameEndpoints.cs` is CRLF, the rest LF.
- **The three xm documents**: my change is one hunk each, five lines inserted under `Väntan:`
  in `surfaces:` (four of comment, one `for:`). A builder who adds label lines for new
  rejections touches `labels:`, far below: the two changes do not overlap.
- **`specs/bugs.md`**: one entry inserted as the first under `## Buggar`. Another builder's new
  entry would go in the same place: keep both.
- No package changed. Not touched: the em documents, the deciders, the Domain projects and
  their tests, `src/Emlang.Generators*`, `Xm/Experience.cs`, the Razor components,
  `XmConformanceTests.cs`, `DESIGN.md`, `REPORT.md`, `proposals/`, the other results,
  `BOARD.md`, `prototypes/`, `local-nuget/`.
- I ran the built application of this copy on `127.0.0.1:5247` three times for `curl` and
  stopped it each time. `dotnet build-server shutdown` after every build and test run.

## 1. Files changed

Against a snapshot taken before my first edit; added and removed by
`git diff --no-index --numstat`.

| File | Before | After | Added | Removed |
| --- | ---: | ---: | ---: | ---: |
| `specs/blindbudet.xm.yaml` | 278 | 283 | 5 | 0 |
| `specs/mer-eller-mindre.xm.yaml` | 322 | 327 | 5 | 0 |
| `specs/tank-till-tusen.xm.yaml` | 276 | 281 | 5 | 0 |
| `specs/bugs.md` | 133 | 137 | 4 | 0 |
| `docs/adr/027-resolver-in-the-application.md` | 145 | 225 | 80 | 0 |
| `src/MerEllerMindre.Web/AuctionEndpoints.cs` | 243 | 251 | 9 | 1 |
| `src/MerEllerMindre.Web/GameEndpoints.cs` | 337 | 345 | 9 | 1 |
| `src/MerEllerMindre.Web/TankEndpoints.cs` | 264 | 272 | 9 | 1 |
| `src/MerEllerMindre.Web/Presentation/AuctionSurfaces.cs` | 341 | 355 | 14 | 0 |
| `src/MerEllerMindre.Web/Presentation/GameSurfaces.cs` | 451 | 465 | 14 | 0 |
| `src/MerEllerMindre.Web/Presentation/TankSurfaces.cs` | 375 | 389 | 14 | 0 |
| `src/MerEllerMindre.Web.Tests/AlreadyInTheGameTests.cs` (new) | 0 | 154 | 154 | 0 |
| `src/MerEllerMindre.Web.Tests/ViewerWhoIsNobodyTests.cs` | 198 | 275 | 103 | 26 |
| `src/MerEllerMindre.Web.Tests/PlayedGame.cs` | 259 | 261 | 5 | 3 |
| `src/MerEllerMindre.Web.Tests/WhoMaySendTests.cs` | 418 | 422 | 6 | 2 |
| `src/MerEllerMindre.Web.Tests/ConfirmDisabledSendersTests.cs` | 419 | 425 | 9 | 3 |
| **16 files** | 4,459 | 4,867 | 445 | 37 |

By kind: the three documents 15 lines in (3 of them `for:`, 12 comment), 0 out; production C#
69 lines in and 3 out in 6 files, of which **24 code lines in and 3 out** (the rest is
comment): 8 in and 1 out per game; tests 277 in and 34 out in 5 files; docs 84 in.

## 2. Task 1: the waiting surface is for nobody in particular

### 2.1 The surfaces

The fault is a surface whose copy addresses a participant and that declares no `for:`. The
three documents have 14 surfaces without `for:`. I read every one.

| Document | Surface | Its copy in the document | Addresses a participant | Change |
| --- | --- | --- | --- | --- |
| BlindBudet | `Katalog` | "Välj lek" | No: whoever is about to open a game; it is about no game | none |
| BlindBudet | `Budgivning` | no heading (the lot's description). "Lägg bud!" and "Ditt bud" are the command's, and the command is withheld from her | No | none |
| BlindBudet | **`Väntan`** | **"Ditt bud är lagt ✓"** | **Yes** | `for: [Värd, Spelare]` |
| BlindBudet | `Slutställning` | "Slutställning" | No | none |
| Tänk Till Tusen | `Katalog` | "Välj nivå" | No | none |
| Tänk Till Tusen | `Pussel` | no heading; the view's label for `target` is "Nå så nära du kan" | An instruction, not a statement about her (decision 2) | none |
| Tänk Till Tusen | **`Väntan`** | **"Ditt svar är låst ✓"** | **Yes** | `for: [Värd, Spelare]` |
| Tänk Till Tusen | `Slutställning` | "Slutställning" | No | none |
| Mer eller Mindre | `Katalog` | "Välj Mer eller Mindre-kviss" | No | none |
| Mer eller Mindre | `Riktningsfråga` | no heading (the card's question). "Gissa!" and "Vilken är mer?" are the command's | No | none |
| Mer eller Mindre | **`Väntan`** | **"Du har gissat ✓"** | **Yes** | `for: [Värd, Spelare]` |
| Mer eller Mindre | `Riktningsavslöjande` | the view's label "Mer eller Mindre" | No | none |
| Mer eller Mindre | `Skillnadsfråga` | no heading. "Gissa!" is the command's | No | none |
| Mer eller Mindre | `Slutställning` | "Slutställning" | No | none |

Three surfaces changed, the three the brief named. No fourth has the fault in its document.

Seen on the way, in the C# residue and not in the documents, and left as it was:

- `*Surfaces.Standings` gives everybody at an ended game the share button with the text "Vi
  spelade just BlindBudet, …" (and the two sisters). A viewer without a persona is drawn it
  too. "We just played" in her share sheet is a sentence of the same kind.
- `*Surfaces.RoundResults` draws the footer "Väntar på att värden går vidare…" to whoever is
  not offered next: part of the pinned case of 2.4.

### 2.2 Lint

`out/tools/xm lint`, 0.9.3, the three documents, before and after: **identical output**, 0
errors, 2 warnings, 1 info each. BlindBudet (the other two differ in names only):

```
warning xm-command-trigger-mismatch: surface 'RundresultatVärd' composes 'AskNextLot' for Värd, and none of them holds the role of one of its actor initiators (auto system): it is rendered to nobody there
warning xm-command-trigger-mismatch: surface 'RundresultatVärd' composes 'EndAuction' for Värd, and none of them holds the role of one of its actor initiators (auto system): it is rendered to nobody there
info    xm-persona-waits: persona 'Spelare' waits in phase 'lobby' of 'Game': JoinAuction, StartAuction are taken there, and her surfaces (LobbySpelare) render her none of them
0 error(s), 2 warning(s), 1 info
```

The linter said nothing about the fault before, and says nothing now that it is gone (section 6,
row 1).

### 2.3 What a viewer without a persona is resolved to, and drawn

`xm resolve <document> --persona none`, the part that changed (BlindBudet):

```
before                                                              after
  Game.started: on Budgivning                                         Game.started: on Budgivning
    after ✍️ Start Auction (another role's: it moves her): Budgivning   Budgivning (written, bound)
    after 👀 Lot (no actor: it moves everyone): Budgivning                 c PlaceBid: primary; withheld; taken, ask the decider about LotAlreadyResolved; stay
    after ✍️ Place Bid (another role's: it moves her): Väntan
    after 👀 Waiting For Bids (no actor: it moves everyone): Väntan
    after ✍️ Next Lot (no actor: it moves everyone): Budgivning
    Budgivning (written, bound)
      c PlaceBid: primary; withheld; taken, ask the decider about LotAlreadyResolved; to Väntan
    Väntan (written, bound)
```

A diff of the full `xm resolve` output of each document, every viewer, before and after: only
the block of the viewer without a persona differs. Nothing changed for `Värd` or `Spelare`.

Every kind of history, each asked with `--position` and `--history` (the CLI) and again through
the library by the tests, which also read what the application draws. The application drew the
same before and after: no C# changed for this task.

| Game | What has happened | The resolver, before | The resolver, after | The application draws | Before | After |
| --- | --- | --- | --- | --- | --- | --- |
| BlindBudet | a lobby | bare form `✍️ Join Auction` | the same | routes her to `/join` | agrees | agrees |
| | started, the round open | `Budgivning`, bid withheld | the same | `Budgivning`, no command | agrees | agrees |
| | one bid is in | **`Väntan`** | `Budgivning` | `Budgivning`, no command | pinned | **agrees** |
| | the round results | **`Väntan`** | `Budgivning` | `RundresultatSpelare` | pinned | pinned |
| | the next round | `Budgivning` | the same | `Budgivning` | agrees | agrees |
| | one bid in the next round | **`Väntan`** | `Budgivning` | `Budgivning` | (not held) | **agrees** |
| | the last round results | **`Väntan`** | `Budgivning` | `RundresultatSpelare` | (not held) | pinned |
| | ended | `Slutställning` | the same | `Slutställning` | agrees | agrees |
| Tänk Till Tusen | a lobby | bare form `✍️ Join Game` | the same | routes her to `/join` | agrees | agrees |
| | started, the round open | `Pussel`, answer withheld | the same | `Pussel`, no command | agrees | agrees |
| | one answer is in | **`Väntan`** | `Pussel` | `Pussel`, no command | pinned | **agrees** |
| | the round results | **`Väntan`** | `Pussel` | `RundresultatSpelare` | pinned | pinned |
| | the next round | `Pussel` | the same | `Pussel` | agrees | agrees |
| | the last round results | **`Väntan`** | `Pussel` | `RundresultatSpelare` | (not held) | pinned |
| | ended | `Slutställning` | the same | `Slutställning` | agrees | agrees |
| Mer eller Mindre | a lobby | bare form `✍️ Join Game` | the same | routes her to `/join` | agrees | agrees |
| | started, the question open | `Riktningsfråga`, answer withheld | the same | `Riktningsfråga`, no command | agrees | agrees |
| | one direction is in | **`Väntan`** | `Riktningsfråga` | `Riktningsfråga`, no command | pinned | **agrees** |
| | the direction is revealed | `Riktningsavslöjande` | the same | `Riktningsavslöjande` | (not held) | agrees |
| | one difference is in | **`Väntan`** | `Riktningsavslöjande` | `Riktningsavslöjande` | (not held) | **agrees** |
| | the round results | **`Väntan`** | `Riktningsavslöjande` | `RundresultatSpelare` | pinned | pinned |
| | the next question | `Riktningsfråga` | the same | `Riktningsfråga` | agrees | agrees |
| | ended | `Slutställning` | the same | `Slutställning` | agrees | agrees |

Before, the resolver answered `Väntan` in 10 of these 23 rows. After, in none.

### 2.4 Un-pinned, still pinned, and the decision

**Un-pinned: once somebody has answered** (three cases, one per game). The test was
`After_an_answer_the_resolver_would_tell_her_she_has_answered_and_the_application_does_not`
and asserted a difference. It is
`After_an_answer_she_keeps_the_round_and_is_not_told_she_has_answered` and asserts: the
document gives `Väntan` to the two personas; the resolver does not give it to her; her
`Current` is the card; the application draws `Current`, no command, and the heading is not in
what she is sent; the player who answered is on `Väntan`. Beside it a new theory,
`Whatever_has_happened_she_is_drawn_what_the_resolver_resolves`, holds the application to the
resolver at every moment of a started game except the round results: 6 moments in BlindBudet,
6 in Tänk Till Tusen, 8 in Mer eller Mindre, 20 cases. In each the surface she is drawn is
`Current` and is a surface that declares no `for:`.

**Still pinned: the round results** (three cases, each now run at the first and at the last
round's results).

| | BlindBudet | Tänk Till Tusen | Mer eller Mindre |
| --- | --- | --- | --- |
| The resolver answers | `Budgivning`, the bid withheld | `Pussel`, the answer withheld | `Riktningsavslöjande`, no command |
| Why | The round results are for the host and for a player; no surface for nobody in particular composes `Round scores`; so the scoring of a round moves her nowhere, and she stays on the last surface a slice moved her to | the same | the same; the last slice that moved her was the reveal of the direction |
| The application draws | `RundresultatSpelare`: the true value, who won, everybody's bid and score, and "Väntar på att värden går vidare…" | `RundresultatSpelare`: target, a sample solution, the scores, the same footer | `RundresultatSpelare`: the answer, the bars, the scores, the same footer |

The resolver's answer is no longer a false sentence. It is a round that is over, drawn as if it
were open, while everybody at the table reads the result. The application's is a surface the
documents give to somebody else (`for: [Spelare]`). Neither is plainly something she should
see, so by the brief the application is left as it was and the case is pinned with that reason.

**The decision the owner has to make: what is somebody who is not in the game shown when a
round is scored, until the next one begins?**

| | Answer | What it takes | What she then sees |
| --- | --- | --- | --- |
| 1 | The resolver's, as the documents stand | One condition per selector (`*Surfaces.SelectStarted`): only the host and a player are given the round results. No document changes | The card of the finished round, no result, until the host goes on. Less than today |
| 2 | The round results are for nobody in particular | Delete `for: [Spelare]` on `RundresultatSpelare`: one line per document, no C#. Tried on a scratch copy of the BlindBudet document: lint unchanged (0 errors, 2 warnings, 1 info); the host still resolves to `RundresultatVärd` after the reveal; a viewer without a persona resolves to `RundresultatSpelare`. The application already draws exactly that, and the pin becomes an agreement | What she sees today. The surface's name and its footer were written for a player; a rename to `Rundresultat` would be honest. It makes watching a feature: anybody with the link reads every result |
| 3 | Nobody watches: a started game is for those who are in it | A change to the specification (the Unidentified viewer row routes her to the bare form only where its command is taken), or `for:` on every surface of the started phase, after which she has no surface there and `Current` is null | Not the game. For example the join form, disabled, with "Auktionen har redan startat.", which she is already drawn at `/join` |

I did not choose. Answer 2 is the smallest change that makes the two sides agree; answers 1 and
3 take something away from a person who has it today.

### 2.5 Tests first

The new stranger tests, run on the documents as they were (the old three files put back, the
C# as it is now): **16 of 44 failed**: the 3 "after an answer", 10 of the 20 moments (every
moment after somebody has answered, and the difference in Mer eller Mindre), and the 3 round
results (the resolver answered `Väntan`, not the card). On the new documents: 44 of 44 pass.

## 3. Task 2: a host who joins her own game locks it

### 3.1 Reproduced first

`AlreadyInTheGameTests`, 15 cases (5 per game), on the code as it stood: **12 failed, 3 passed**.
The 3 that passed ask the resolver only (3.4).

| Test, per game | Failed on the old code with |
| --- | --- |
| `A_host_who_posts_the_join_form_of_her_own_game_is_still_its_host` | the game has two players, Martin and Eva |
| `A_player_who_posts_the_join_form_again_is_still_the_one_player_she_was` | the game has three players |
| `The_join_page_sends_somebody_who_is_in_the_game_to_the_game` | `200`, the form, where `302` is expected |
| `After_the_start_she_is_sent_to_the_game_all_the_same` | `200`, the disabled form |
| `The_resolver_gives_her_the_join_form_and_never_puts_her_on_it` | (passed) |

The same on the running application, before (`curl`, BlindBudet; the other two identical but
for route and surface names):

```text
M's screen: data-surface="LobbyVärd"  2 med
--- the host posts the join form of her own game as Eva
  POST /blindbudet/CODE/join: HTTP/1.1 200 OK HX-Redirect: /blindbudet/CODE
  M's screen now: data-surface="LobbySpelare"  3 med
  M GET /blindbudet/CODE/join: HTTP/1.1 200 OK
--- the player Nils posts the join form again as Olle
  POST /blindbudet/CODE/join: HTTP/1.1 200 OK HX-Redirect: /blindbudet/CODE
  N's screen now: data-surface="LobbySpelare"  4 med
--- M starts
  POST /blindbudet/CODE/start: HTTP/1.1 200 OK
  M's screen: data-surface="LobbySpelare"    N's screen: data-surface="LobbySpelare"
```

Four players on two phones, the host's phone on the player's lobby, and the start does nothing:
nobody is the host any more. The player's case is as bad later: her first seat stays in the
game as a player nobody answers for, so "everybody has answered" never becomes true and no
round can be closed.

### 3.2 The fix

One function per game, in the sister files, and two callers:

```csharp
// AuctionSurfaces (GameSurfaces and TankSurfaces alike)
public static string GamePath(AuctionState state) => $"/blindbudet/{state.JoinCode:N}";

public static string? AlreadyIn(XmSituation at, AuctionState state) => at.Viewer is null ? null : GamePath(state);

// GetJoin
if (AuctionSurfaces.AlreadyIn(at, state) is { } hers)
    return Results.Redirect(hers);

// PostJoin, before the resolver is asked and before anything is executed
if (AuctionSurfaces.AlreadyIn(at, state) is { } hers)
    return Xm.Routed.To(http, hers);
```

"Already in" is "has a persona at this game": `Situation` gives one to the client whose cookie
names the host or a player of the game, and none to anybody else. `Routed.To` is the idiom K6
added: `200`, `HX-Redirect`, an empty body. Nothing is appended to the stream and the cookie is
not written. No em document and no decider changed.

### 3.3 What a person now sees

- **The host scans her own QR code**, or opens the join link under it: she lands on her lobby,
  not on a name form. If the form was already open in a tab and she submits it: she lands on
  her lobby, still the host, and the game still has the players it had.
- **A player scans the code again** (a locked phone, a closed tab): she lands on her own screen,
  wherever the game is: her lobby, the round, the results.
- **After the start** she is sent to the game too, and is not shown the disabled form.
- Nothing tells her why: no message. The redirect is silent (decision 6).
- A stranger is unaffected: the form in a lobby, the disabled form afterwards.

After, on the running application:

```text
M's screen: data-surface="LobbyVärd"  2 med
--- the host posts the join form of her own game as Eva
  POST /blindbudet/CODE/join: HTTP/1.1 200 OK HX-Redirect: /blindbudet/CODE
  M's screen now: data-surface="LobbyVärd"  2 med
  M GET /blindbudet/CODE/join: HTTP/1.1 302 Found Location: /blindbudet/CODE
--- the player Nils posts the join form again as Olle
  POST /blindbudet/CODE/join: HTTP/1.1 200 OK HX-Redirect: /blindbudet/CODE
  N's screen now: data-surface="LobbySpelare"  2 med
  N GET /blindbudet/CODE/join: HTTP/1.1 302 Found Location: /blindbudet/CODE
--- M starts
  POST /blindbudet/CODE/start: HTTP/1.1 200 OK
  M's screen: data-surface="Budgivning"    N's screen: data-surface="Budgivning"
```

The answer to the post is the same line before and after (`200`, `HX-Redirect` to the game):
what differs is what happened behind it.

### 3.4 What the resolver says, and what the tests needed

`xm resolve specs/blindbudet.xm.yaml --persona Värd`, shortened to the lines about the join:

```
persona Värd (roles: 🧑‍🏫 host, 🧑‍🎓 Player)
  in every position
    ✍️ Join Auction (bare form)
      c JoinAuction: primary; rendered; per instance; to LobbyVärd
  Game.lobby: on LobbyVärd
```

The resolver gives the host (and a player) the join's bare form as a surface she has: rendered,
and taken by the lifecycle in a lobby. It never puts her on it: `Current` is her lobby. And it
says the join leads her to `LobbyVärd`.

**Does the shell's refusal contradict the resolver?** It does not grant anything the resolver
withholds. It withholds one thing the resolver renders: the application is **narrower** than
the documents here, on a fact the documents do not hold. A persona is a set of roles; "has
joined THIS game" is a fact of the instance. Before the fix the resolver's own destination was
false in the product (a host who sent the join landed on `LobbySpelare`); with the shell's
redirect it is true.

| Test | What it needed |
| --- | --- |
| `XmConformanceTests` | Nothing. No row goes to the join page as a host or a player. 57 rows, 51 agree, 6 pinned, the same rows, 0 findings. The file is unchanged |
| `PlayedGame.Table.Post` (the harness under it) | The token for a hand-made post was read off the join page by every client. For somebody in the game that page now redirects. It is read off the page that opens a game, which hands a token to anybody. Not an assertion |
| `ConfirmDisabledSendersTests.Post` | The same change to the same helper. Not an assertion |
| `WhoMaySendTests` | The table still says `JoinAuction` / `JoinGame` in a lobby is "SPH": it pins `*Surfaces.MaySend`, which is the documents' answer, and that answer has not changed. It was, in part, describing where the defect came from, so the comment that tells how to read the table now says that the shell refuses the P and the H of that row and where that is tested. I did not change the cells: turning them into "S--" would make the table claim the documents say something they do not |
| `AlreadyInTheGameTests` (new) | Pins both sides: the resolver gives her the form (3 cases), the application sends her to the game and appends nothing (12 cases) |

The sentence of ADR 027, section 5, "an endpoint refuses what the resolver does not render
enabled", is no longer the whole truth; the amendment says what was added.

## 4. Tests, lint, CodeHealth, curl

`dotnet test MerEllerMindre.slnx -m:1`, all passing, none skipped:

| Project | Before | After |
| --- | ---: | ---: |
| `Blindbudet.Domain.Tests` | 84 | 84 |
| `Emlang.Generators.Tests` | 261 | 261 |
| `MerEllerMindre.Domain.Tests` | 156 | 156 |
| `MerEllerMindre.Web.Tests` | 227 | 262 |
| `TankTillTusen.Domain.Tests` | 114 | 114 |
| **Total** | **842** | **877** |

The 35 new: 15 in `AlreadyInTheGameTests`, 20 in `ViewerWhoIsNobodyTests` (24 to 44). No test
was deleted or skipped. Two tests changed their claim, both in `ViewerWhoIsNobodyTests` and both
because the resolver's answer changed with the documents: the "after an answer" case went from
asserting a difference to asserting agreement (and gained three assertions), and the round
results case still asserts the application's `RundresultatSpelare` but against the resolver's
new answer, at two moments where it had one.

Red before green:

| Run | Result |
| --- | --- |
| `AlreadyInTheGameTests` on the code as it stood | 12 failed, 3 passed |
| `ViewerWhoIsNobodyTests` on the documents as they were | 16 failed, 28 passed |
| `XmConformanceTests` on the documents as they were, and as they are | 61 passed, both times |

Lint: section 2.2. CodeHealth: `CLAUDE_PROJECT_DIR=… bash .claude/hooks/codehealth.sh --changed
< /dev/null` exits 0. Per file, `cs review`:

| File | Before | After |
| --- | ---: | ---: |
| `AuctionEndpoints.cs`, `GameEndpoints.cs`, `TankEndpoints.cs` | 10.0 | 10.0 |
| `Presentation/AuctionSurfaces.cs`, `GameSurfaces.cs`, `TankSurfaces.cs` | 10.0 | 10.0 |

`curl`, the stranger at a started game after somebody has answered (the application as built
from this copy, after; before it printed the same lines, since this part is the documents'):

```text
--- a stranger S, the round open
  S GET /blindbudet/CODE: HTTP/1.1 200 OK
  S's screen: data-surface="Budgivning"  forms: 0
--- N answers
  POST /blindbudet/CODE/bid: HTTP/1.1 200 OK
  N's screen: data-surface="Väntan"
  S's screen: data-surface="Budgivning"  forms: 0; headings: <h1 style="margin-top:1.1rem">Vikten av en curlingsten</h1>
  S GET /blindbudet/CODE/join: <button type="submit" class="btn" disabled aria-describedby="why-not-JoinAuction">Gå med</button> <p class="muted center" id="why-not-JoinAuction">Auktionen har redan startat.</p>
```

and what the resolver says of that same moment, before and after the document change:

```text
xm resolve blindbudet.xm.yaml --persona none --position Game.started --history "✍️ Open Auction;✍️ Join Auction;✍️ Start Auction;✍️ Place Bid"
before:  Game.started, after ✍️ Place Bid: on Väntan
after:   Game.started, after ✍️ Start Auction: on Budgivning
```

Tänk Till Tusen and Mer eller Mindre print the same with `Pussel` and `Riktningsfråga`
("Spelet har redan startat.", "Omgången har redan startat."). The host posting the join form of
her own game: section 3.1 (before) and 3.3 (after).

## 5. Decisions nothing settled

1. **`for: [Värd, Spelare]`, both personas written out.** The host holds the player role, but
   `for:` names personas and not roles.
2. **Only copy that states something about the viewer is the fault.** "Nå så nära du kan" (the
   label of the puzzle's target, drawn to a stranger above the number) is an instruction to a
   player; I left it. Making `Pussel` a persona's surface would leave a stranger with nothing at
   a started game, which is answer 3 of the owner's decision, not mine.
3. **Copy in the C# residue is not the documents' fault** and is not touched: the share text
   and the round results' footer (2.1).
4. **The rule lives beside `RoutedTo` in each `*Surfaces`**, not in `Xm/Experience.cs`. That
   class holds what the two models say, and this is exactly what they do not say. Three small
   functions, as the sister files do everything.
5. **In every phase.** After the start a client who is in the game is sent to the game as well,
   where the brief spoke of the lobby: a disabled join form for a game she is playing is wrong
   in the same way.
6. **Silent.** No copy says "du är redan med": she is where she belongs. A new sentence would
   be an invention.
7. **The post answers `200` with `HX-Redirect`, not `400`.** Nothing is wrong from where she
   stands. It also means a player who submits the form with her own name is sent to the game,
   where before she was answered "Namnet är upptaget.".
8. **The token of a test's hand-made post** comes off a page that opens a game (3.4).
9. **The `WhoMaySendTests` table keeps "SPH"** for the join in a lobby, with the reading
   corrected (3.4).
10. **The moments theory leaves the round results out**; they are the pinned test, at both the
    first and the last round.
11. **K6's entry in `specs/bugs.md` is not edited.** Its last sentences ("Resolverns svar där
    är väntesidan …") describe the state before this run. One entry was asked for, and it is
    the new one.

## 6. Where the resolver or the specification turned out wrong

The resolver cannot be changed today. What should change, exactly:

| # | Where | What I found | What should change |
| --- | --- | --- | --- |
| 1 | `xm lint` | Silent about the fault in all three documents, before and after | An info, `xm-self-without-for` or the like: a written surface that composes a view with `self:` and declares no `for:`. `self:` says the viewer has a row of her own in the view; a viewer without a persona has none, and without `for:` the surface can be given to her. Counted by hand on the documents: before, 4 hits (the three `Väntan`, and `Riktningsavslöjande` of Mer eller Mindre); after, 1 (`Riktningsavslöjande`, where it is harmless: she has no row and none is marked). It is sharper than the rule K6 proposed in row 4, which would also fire on the card after the host's start |
| 2 | The specification, selection (D15) with the unidentified viewer (D16) | Still as K6 found it: an act by any person "advances" a viewer who holds no role, because she holds none of the actor's roles. The documents no longer give her a surface to be advanced to, so in the three games the rule is now harmless. It is not gone: the next surface without `for:` that composes the terminal view of a person's slice brings it back | For a viewer without a persona, an event advances her only when its slice has no actor (the reveal, the scoring, the next round). An act by a person moves the personas it concerns, and she is none of them. Reasoned by hand, not run: on the documents as they WERE this alone would have kept her on the card after an answer; the round results would be as they are |
| 3 | The specification, D6 (b), with the persona as a set of roles | The join's bare form is the host's and a player's, at a game they are in, and `Destination` says it leads the host to `LobbyVärd`. In the product it led her to `LobbySpelare` and locked the game. The models have no notion of a command that changes who the viewer is: joining is how somebody without a persona becomes `Spelare` | Not the resolver's code: the specification. Either a persona at an instance she has acted in is not owed the bare form of a command no surface of hers composes (then the bare form is the unidentified viewer's only, and the shell's rule becomes the resolver's answer), or the Event Model says who joins (the join carries the joiner's identity, and the decider can answer "already in"). Until one of them, the shell's rule stands, and `AlreadyInTheGameTests` pins that the resolver still renders the form |
| 4 | `XmResolved` | A round that is over is resolved, for her, to the surface of the open round, because nothing moved her. The resolver cannot say "nothing of hers composes what just happened" | Nothing in the code. It is the owner's decision of 2.4 in another form: whether somebody is meant to be there |

Not wrong: the resolver did exactly what the documents said, before and after. One line of
`for:` changed ten of its answers and none for a host or a player.

## 7. What I could not do

- **A browser.** That htmx navigates on `HX-Redirect` rests on its documentation and on K6's
  use of the same idiom; I saw the headers with `curl` and in the test host, not a navigation.
- **The round results** (2.4): left by rule, with the decision.
- **The lint rule and the two specification changes** of section 6: the package is not mine to
  change today. Rows 2 and 3 are reasoned, not run.
- **The copy in the C# residue** (2.1) and **K6's entry in `specs/bugs.md`** (decision 11).
- **A second client of the same person.** The rule knows a client by its cookie. A host who
  opens the join link on another phone, or in a private window, is a stranger there and can
  join as a second player. That is not a defect of the shell: it is two clients.
- The scripts are in the session's scratch directory, not in the repository: `k8/session.sh`
  (curl), `k8/edit_tests.py`, the `before/` snapshot, and the outputs `curl-before.txt`,
  `curl-before-stranger.txt`, `curl-after.txt`, `red-double-join.txt`,
  `red-old-documents.txt`, `baseline-test.txt`, `final-test.txt`.

## 8. For the article

The stranger who was told "Ditt bud är lagt ✓" was fixed with one line of YAML per game and no
code: the surface said who it is for, the function derived from the documents changed ten of
its 23 answers for a viewer who is nobody and none for anybody else, and a case pinned as a
difference became an agreement held at 20 moments, while the linter printed the same three
lines before and after. The host who locked her own game could not be fixed that way, because
neither language can say "she is already in": a persona is a set of roles and joining is how
one gets them, so the shell refuses, in 8 lines per game, something the resolver still renders
and a test now says so out loud. What was left over is not a defect at all but a product
question nobody had asked, which the resolver could only answer with a round that is over drawn
as if it were open: is there such a thing as a spectator?
