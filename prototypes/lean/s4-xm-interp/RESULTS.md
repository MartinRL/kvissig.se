# S4 results: Lean as reference resolver and judge for xm

STATUS: complete (2026-12-19). Judged against `../PROTOCOL.md` as registered.

## Summary

- A total Lean function `resolve em xm persona cell` gives the abstract surfaces of a
  persona in a cell (no phase, or one phase of one decision model), Defaults included.
  It is 270 lines (174 of code). The whole Lean side is 1,044 lines.
- The prose specification left 17 points to decide before the resolver could be written;
  9 of them are open in the sense that two honest implementers could differ
  (`DEFINITION.md`).
- Theorem `conformance`, for all documents, no `sorry`: the resolver never renders a
  command to a persona whose role the Event Model's initiator set excludes, and never
  drops the bare form of a command the xm left uncomposed.
- The three checks find **no failure** in any of the four documents. They list 30 notes,
  among them facts no linter reports today (below).
- The C# has no resolver to compare with. Where the two sides can be compared they agree on
  everything that is written in the documents (580 of 580 facts) and disagree on 23 of 57
  runtime situations, all 23 because the shipped C# does not implement two rows of the
  specification's own Defaults table.
- P11 held (with a caveat on coverage). P12 held. P13 held, but not for the reason given.

## What was built

All in `prototypes/lean/s4-xm-interp/`. Nothing outside the folder was changed; nothing was
committed.

| File | Lines (all / code) | What |
| --- | --- | --- |
| `S4/Model.lean` | 156 / 100 | The part of em that xm resolves against, and xm, as Lean types; role normalization |
| `S4/Load.lean` | 229 / 178 | JSON to model with core `Lean.Json` (follows `EmParser.cs` / `XmParser.cs`) |
| `S4/Resolve.lean` | 270 / 174 | The resolver: activation, default surfaces, tiers, role clause, enablement, destination, entry, navigation, selection, unidentified viewer |
| `S4/Check.lean` | 174 / 127 | Checks C-i, C-ii, C-iii and the reach computation |
| `S4/Conform.lean` | 88 / 60 | Theorems `never_grants`, `bare_form_kept`, `conformance`, `unsent_nil` |
| `S4/Emit.lean` | 86 / 63 | The resolved document as JSON |
| `XmResolve.lean`, `S4.lean` | 41 / 24 | Executable `xm-resolve` |
| `yaml2json.py` | 40 | YAML to JSON, structure only, raw scalars, key order and line numbers kept |
| `csharp/Program.cs` (+ csproj, nuget.config) | 86 | What Xmlang 0.6.1 / Emlang 0.5.0 say of a pair (parser, model, linter), as JSON |
| `compare.py` | 268 | The differential comparison; writes `out/compare.md` |
| `summary.py` | 52 | Prints a resolved document as text |
| `fixtures/toy.{em,xm}.yaml` | | A made-up pair used to develop on before the real documents were run |
| `DEFINITION.md` | 218 | Every choice, fixed before the first build |

Lean totals: 1,044 lines, 726 of code. Model 156, loader 229, resolver 270, checks 174,
proof 88, emit and main 127.

## Commands and outcomes

```
python yaml2json.py <doc>.xm.yaml <doc>.em.yaml > out/<doc>.json
LEAN_NUM_THREADS=2 lake build                    # cold: 9.2 s wall, 27 jobs, 0 warnings
.lake/build/bin/xm-resolve.exe out/<doc>.json out/<doc>.resolved.json > out/<doc>.findings.txt
dotnet build csharp/XmDump.csproj -c Release -m:1
dotnet csharp/bin/Release/net11.0/XmDump.dll <doc>.xm.yaml out/<doc>.csharp.json
dotnet build-server shutdown
python compare.py                                # writes out/compare.md
python summary.py out/<doc>.resolved.json [--bound]
```

| Document | Findings | Notes | Resolve + check + write | Whole process |
| --- | --- | --- | --- | --- |
| blindbudet | 0 | 3 | 9 ms | 146 ms |
| tank-till-tusen | 0 | 3 | 9 ms | 151 ms |
| mer-eller-mindre | 0 | 4 | 19 ms | 145 ms |
| lob-ap | 0 | 20 | 171 ms | 311 ms |

- The first build failed once on a type error of mine (a `CommandItem` passed where its
  name was wanted); the proofs went through on the first attempt.
- `lake exe xm-resolve` works on this machine; the non-ASCII profile path gave no trouble.
- The checks are not vacuous: the toy pair gives 3 findings, and a copy of
  `blindbudet.xm.yaml` with `LobbyVärd` given to `Spelare` and one `then` misspelt gives 3
  (`out/mut.findings.txt`): StartAuction rendered to nobody, a `then` naming no surface, a
  journey step nobody can perform.
- All times were measured with six other agents building on the same machine, with
  `LEAN_NUM_THREADS=2`. They are data points, not benchmarks.
- Machine, not code: two early read-only shell commands died with Cygwin fork errors
  ("Resource temporarily unavailable"); the session was restarted once mid-work. No Lean or
  dotnet build failed for memory.

## Construct table

| xm construct (spec section) | Status | Note |
| --- | --- | --- |
| `xmlang`, `model` (Overview, One-way dependency) | simplified | Version read and unused; the model files are given on the command line and merged by concatenation |
| Personas: name, `role` (Personas) | modelled | |
| Persona `props` | skipped | Free-form |
| Implicit personas (Defaults) | modelled, not exercised | All four documents declare personas |
| Surfaces: `compose`, item order (Surfaces) | modelled | Two ordered lists, views then commands |
| `for` | modelled | |
| `during`, list and map form, per decision model | modelled | Games use the map form, LOB the list form |
| Surface `props` | skipped | |
| View item `fields` tiers and the primary default | modelled | Unlisted `(@param)` props are not defaulted (D9) |
| View item `self` | simplified | Carried through; the member path is not resolved |
| Command `prominence` | modelled | |
| Command `confirm`, `$confirm` copy | modelled | |
| Command `then` | modelled | Overrides the destination; checked in C-iii |
| Journeys | simplified | Read and checked (C-iii); no chained scenarios are produced |
| Labels: element `$self` or string form | modelled | First locale only; heading and command label |
| Labels: field labels, `$empty` (BlindBudet, LOB use it), `$values`, ICU arguments, `register`, more locales | skipped | Lookups, nothing to derive from the em |
| Tokens | skipped | |
| Defaults: surfaces per slice, bare forms, labels | modelled | D6 |
| Navigation defaults: entry, global navigation | modelled | D12, D13 |
| Destination after a command | simplified | A candidate set: the em has no "resulting phase" (D14) |
| Selection within a cell | modelled | Per slice whose event may have fired last (D15) |
| Enablement: role clause | modelled | D7 |
| Enablement: by state | simplified | At the grain of a phase (D8) |
| Required input, bulk actions, links | skipped | |
| Unidentified viewer | modelled | D16 |
| Lint rules | not rebuilt | Three that overlap the resolver are recomputed and agree with `xm lint` |
| Several YAML documents in a file | simplified | First document only, as the C# |

em side: slices, initiators (`a`, `auto`, legacy), first command, views with props and
`(@param)`, states with the `phase` enum, decision tests as scenarios are modelled. Events,
rejection steps as a list, fold tests and projection tests are skipped.

## The choices (`DEFINITION.md`)

Written before the first build; sha256 `a8142040...` at 16:01 UTC. Two sentences were
reworded before anything was built or run, because their grammar was ambiguous (D6: which
views a default surface holds; D8: what `silent` means); sha256 since then `9e5c2325...`.
No definition was changed after the first run.

| # | Point | Choice | Open |
| --- | --- | --- | --- |
| D1 | Implicit personas | One per actor initiator role; automations get none | yes |
| D2 | Role comparison | Strip leading non-letters, trim, lowercase; "letter" approximated without Unicode tables | |
| D3 | Persona without `role` | Rendered no command | |
| D4 | Cells | One phase-less cell per persona, and one per (decision model, phase); no product across models | yes |
| D5 | `during` resolution | Bare value: the one model declaring it; map key: name after the first `/` | |
| D6 | Default surfaces when `surfaces` exists | Per slice: its views and first command that no surface composes; "composed" is global, not per persona; processor-facing views are not excluded | yes |
| D7 | Role clause | Applies to composed and default items; a withheld item stays in the list as `rendered: false` | |
| D8 | Enablement by state | From scenarios per phase: enabled, mayBlock, disabled, silent; "`when` props match" read as equality | yes |
| D9 | Field tiers | As written, then unlisted props into primary in em order; unlisted `(@param)` props left out | yes (the `@param` part) |
| D10 | Order | Views, then commands | |
| D11 | Labels | First locale; heading, command label, `$confirm` | |
| D12 | Entry | First `during`-less surface that applies, whether or not it renders her anything; else first bare form she may send | yes |
| D13 | Global navigation | The `during`-less surfaces that apply | |
| D14 | Destination | `then`, else every surface for the persona composing the slice's terminal view; the phase picks | yes |
| D15 | Selection | Candidates composing the terminal view; ties: has an offerable command, then document order | yes |
| D16 | Unidentified viewer | Surfaces with no `for`, commands withheld; entry form = first bare form in em order | yes |
| D17 | Loading | Kinds per the dialect table; first YAML document | |

Checks, as fixed there:
- **C-i** every first command of a slice is automated or rendered to some persona in some
  cell.
- **C-ii** per persona and phase: terminal (no command has a success scenario in that
  phase), acts, waits (an automation or another persona acts with a command that can
  succeed there), else stuck. "Another moves the phase on" is decided from the em's success
  scenarios per phase, because the em carries no phase transition function.
- **C-iii** a `then` names a surface that exists, applies to every persona of the composing
  surface and is in the persona's reach; a journey step names a slice that exists and that
  the persona performs, observes, or (view slice) sees on a reachable surface.

## The theorem

In plain words: **the Experience Model arranges what the Event Model allows; the resolver
neither grants nor quietly removes it.** For every Event Model, every Experience Model,
every persona and every cell: (1) if the resolver renders a command to a persona, on a
written or a default surface, then the persona has a role and that role, normalized, is the
role of an actor initiator of a slice headed by that command; (2) if a command heads a
slice, no surface of the xm composes it, and the persona's role is admitted for it, then
the resolver renders it to that persona in that cell ("bare command forms MUST remain
reachable").

```lean
theorem conformance (em : Em) (xm : Xm) (p : Persona) (cell : Cell) :
    (∀ s ∈ resolve em xm p cell, ∀ o ∈ s.commands, o.rendered = true →
      ∃ r, p.role = some r ∧ ∃ i ∈ em.initiatorsOf o.name, i.auto = false ∧ i.norm = normRole r) ∧
    (∀ c ∈ em.commands, xm.composesCommand c = false → admits em p c = true →
      ∃ s ∈ resolve em xm p cell, ∃ o ∈ s.commands, o.name = c ∧ o.rendered = true)
```

`#print axioms`, from the build log:

```
'S4.conformance' depends on axioms: [propext, Classical.choice, Quot.sound]
'S4.unsent_nil' depends on axioms: [propext, Classical.choice, Quot.sound]
```

No `sorry`, no `axiom`, no `native_decide`. `unsent_nil` says that where C-i finds nothing,
every command is automated or rendered to somebody.

What the theorem is worth, frankly: it is true by construction and took 60 lines. Its
second half is deliberately weaker than "the xm never removes a command": under D6 that
stronger statement is false, since composing a command only on a surface whose `for` leaves
out an admitted persona hides it from her. The mutation run shows C-i catching exactly that.

## Findings per document

No document fails C-i, C-ii or C-iii. What the checks list beside that:

**blindbudet.xm.yaml**
- C-i note, lines 115 and 119: `RundresultatVärd` composes `AskNextLot` and `EndAuction`,
  rendered to none of its personas; initiators are `auto: System` (em lines 784, 821).
  `xm lint` reports the same (`xm-command-trigger-mismatch`).
- C-ii: Värd acts in lobby and WAITS in `started`; Spelare acts in both. The host is
  rendered no command that can succeed during the game: `PlaceBid` on `Budgivning` (line
  90) names only `a: Player` (em line 348), and the surface has no `for`, so the linter's
  rule, which looks at `for`-scoped surfaces only, says nothing.
- C-iii note, line 144: journey `VärdensAuktion` for Värd walks `Place Bid`, which only
  Spelare performs.

**tank-till-tusen.xm.yaml**: the same three, at lines 111, 115 (`AskNextPuzzle`,
`EndGame`), line 86 with em line 357 (`SubmitSolution`), and line 140 (journey
`VärdensSpel`, step `Submit Solution`).

**mer-eller-mindre.xm.yaml**: the same, at lines 146, 150 (`AskNextQuestion`, `EndGame`),
lines 97 and 133 with em lines 433 and 533 (`SubmitDirection`, `SubmitDifference`), and
line 175 (journey `VärdensSpel`, two steps). `Skillnadsfråga` is selected by no event:
after Start Game and Ask Next Question it ties with `Riktningsfråga` and loses on document
order. The C# agrees: it is reached by a GET, never by `Select`.

**lob-ap.xm.yaml**
- C-ii: nobody is stuck. 14 (persona, phase) cells have no `during`-bound surface:
  Approver in draft, rejected, paid; Controller in draft, rejected, scheduled, paid; Admin
  in all seven non-terminal phases. The document's own comment at line 291 says
  `InvoiceClosed` is for "voided / discarded / rejected-for-approver / paid-for-non-clerk";
  its `during` at line 292 lists only `[voided, discarded]`. `xm-phase-uncovered` cannot
  see this: it is not per persona, and it returns early whenever any surface has no
  `during`, which is the case in all four documents.
- C-iii notes, lines 313 and 336: journeys `RegisterToPaid` (Clerk) and
  `DisputeAndRelease` (Controller) walk `Approve Invoice`, which only Approver performs.
- From the comparison: 13 view compositions leave 1 to 5 props out of every tier, which the
  specification then puts in `primary`. `InvoiceDraft` shows `holdReason`,
  `rejectionReason`, `voidReason`, `paymentDate`, `bankReference` as primary on a draft. No
  lint rule reports an unlisted field.

How much the zero is worth: the Defaults table makes C-i and C-ii hard to fail. An
uncomposed command always has a bare form, so a command can only go missing through a
`for` that excludes its role. The notes carry more than the zero does.

## Differential comparison

### What exists on the C# side

- `Xmlang` 0.6.1 holds `XmParser`, `XmModel`, `XmLinter` and nothing else. There is no
  function from (em, xm, persona, phase or state) to a surface, and nothing implements the
  Defaults table. The repository README lists an "interpreter (resolves xm specs against em
  specs)" in the package; there is none.
- In kvissig the function lives per game, hand-written:
  `{Auction,Game,Tank}Surfaces.Select(state, viewer) -> string` picks a surface name from
  domain state, and `Screen(XmSpec, RenderContext) -> XmScreenModel` builds fields and
  commands from domain state. Both are pure and callable without Razor, but they are not
  derived from the pair.
- From the xm the runtime reads: a surface by name, the tier lists of its view items in
  order, labels, tokens. It never reads personas or roles, `for`, `during`, `prominence`,
  `confirm`, `then`, `self` or journeys (no use in `src/MerEllerMindre.Web`), and it reads
  the em only to lint at startup (`XmCatalog.cs:33-36`).

So the comparison is at two levels.

### L1: parser, model and linter against the Lean loader and resolver

Mechanical, all four documents (`out/compare.md`): personas and normalized roles, commands,
initiator sets with origin and kind, terminal views, phases, live commands per phase,
surfaces with `for`, `during`, views, tiers, `self`, commands with prominence, `confirm`,
`then`, and three lint rules recomputed from the resolver (`xm-command-trigger-mismatch`,
`xm-then-restates-default`, `xm-command-phase-mismatch`).

| Document | Facts compared | Differ |
| --- | --- | --- |
| blindbudet | 96 | 0 |
| tank-till-tusen | 96 | 0 |
| mer-eller-mindre | 118 | 0 |
| lob-ap | 270 | 0 |

580 facts, 0 differences. On what is written in a document, the two implementations agree.

### L2: the hand-written selectors against the Lean selection

57 situations (17 BlindBudet, 17 Tänk Till Tusen, 23 Mer eller Mindre), read by hand off
the C# with file and line and checked by `compare.py` against the Lean cell, selection and
rendered commands. This level was not run as C#: building inside the main tree was ruled
out during the spike. 34 agree, 23 differ.

| Difference | Count | Class |
| --- | --- | --- |
| Role clause. The C# renders `PlaceBid` / `SubmitSolution` / `SubmitDirection` to the host and gives the host one of the next / end buttons; Lean withholds them, since the em names `Player` and `System`. As a consequence the host's own answer "cannot happen" in Lean, and a player's answer moves the host to `Väntan` in Lean ("another persona's event advances the viewer") but not in the C# | 20 (6, 6, 8) | **C# differs from the specification as written.** Enablement: "A composed command is rendered only to personas whose `role` matches one of the command's initiator roles." The C# selects by `viewer == HostPlayerId` and reads no role. The RFC knew it for next / end ("the enablement row's role clause hides Next/End from the games' host surfaces"); for the answer commands it is not recorded. Root: the host is also a player, and a persona has one `role` |
| Hidden by state. With one player the C# omits the start command and shows its own footer text; Lean renders it, `mayBlock [NotEnoughPlayers]` | 3 (1 per game) | **C# wrong.** "rendered disabled with the blocking rejection's label, never hidden by state alone". No xm labels `NotEnoughPlayers` |

Outside the table:

| Difference | Count | Class |
| --- | --- | --- |
| `confirm: true` on the start, next and end commands is not acted on: `ActionForm.razor` posts at once, and nothing reads `Confirm` | 9 items | **C# wrong.** "the transformer MUST obtain the viewer's explicit assent" |
| `then` is not read | 9 items | No visible difference: all nine restate the default, as `xm lint` says |
| Lean gives default surfaces for the `Todo /` views and the automation commands; the C# has none. The one bare form with a human command (join) matches `CommandDefaultPage` | 17 (5, 5, 7) | **The specification leaves it open.** "A view or command not composed onto any surface remains reachable through the defaults" excludes nothing; that `Todo /` views are "never shown" is a comment convention of the em files |
| Unidentified viewer. Lean: `Katalog` with the open command withheld, routed to the join form. C#: `Katalog` offers opening to anyone | 3 | **The specification leaves it open.** "Sees only surfaces with no `for:`, with commands withheld, and is routed to the bare entry form where one exists." Every viewer is unidentified until she opens or joins, so read literally nobody could open a game. How a viewer gets a persona is not said |
| BlindBudet serves a bare page for `OpenAuction` (`AuctionEndpoints.cs:58-82`, "OpenAuction composes no view") though the xm composes it on `Katalog`; Lean gives a composed command no bare form | 1 | **The specification leaves it open** (D6) |
| Destination. Lean returns up to 7 candidate surfaces for one LOB command | n/a | **The specification leaves it open.** "in the resulting phase": the em has no command to phase function. No C# to compare for LOB |
| Which of next / end is offered. The C# picks by `hasNext`; the em has no rejection on either, so the specification enables both | n/a | A limit of the phase grain, masked by the role clause |

No difference was traced to an error in the Lean model. Its limits are stated: phase grain,
candidate sets, ASCII-only lowercasing.

Two things found on the way, by reading: the emlang implementation accepts `translator`,
`rej`, `rejection` (`EmAst.cs:91-101`, `EmParser.cs:153,161`) where the dialect's table
says `trg`, `trigger`, `err`, `exception`; and `EmParser` reads a legacy `t:` as an actor
always, where the dialect says automation for a `System` or gear lane. The four documents
use only the short forms `a`, `auto`, `x`.

## Predictions

| # | Prediction | Result | Numbers |
| --- | --- | --- | --- |
| P11 | Resolver under 600 lines, covering the constructs the four xm documents use | **Held, with a caveat** | 270 lines (174 of code); 426 with the model. Covered: everything about surfaces, commands and navigation that the documents use. Not covered: field labels and `$empty` (used in two documents), tokens, persona `props`: lookups with nothing to derive |
| P12 | At least one difference from the C# traces to the prose leaving something open | **Held** | 4 kinds of difference are spec-open (default surfaces for processor views, unidentified viewer, form of a composed command, destination phase). The bulk is not: 20 + 3 situations and 9 `confirm` items are the C# not implementing explicit rows |
| P13 | No stuck persona and no unreachable command in the three kvissig documents | **Held, not for the reason given** | 0 stuck, 0 unsent, 0 unreachable `then` or journey step. But under the specification the host waits through the whole game in all three. They are played to the end in production because the C# ignores the role clause |

## Departures from the brief and the protocol

- The C# program is a small project (`csharp/XmDump.csproj`) and not a file-based app, so
  that its `obj/` and `bin/` stay inside this folder.
- L2 is a table read by hand, not the C# selectors executed (no build in the main tree).
- Two sentences of `DEFINITION.md` were reworded before the first build (hashes above).
- Reach adds a `then` target only when that surface exists and applies to the persona;
  `DEFINITION.md` does not say so in words.

## Calling this from .NET (not built)

1. **Golden files.** Run `xm-resolve` in CI, commit `<doc>.resolved.json`, let C# tests
   compare the selectors against it. It needs the YAML to JSON step in .NET (YamlDotNet is
   already referenced, about 30 lines) or Python in CI, and elan on the build agent. Fits
   the approval-test habit; about a day.
2. **Child process at startup**, next to the lint in `XmCatalog`. A 112 MB native
   executable per platform (it links Lean's own library for `Lean.Json`), built for Windows and for the Linux container; about 150 ms a
   document.
3. **FFI.** Export `resolve` with `@[export]`, build a shared library, P/Invoke it with
   Lean's runtime initialised and strings marshalled by hand, on two platforms. Days of
   work and a new failure class. Not worth it for this, and the request path is out of
   scope.

## Is the prose precise enough to implement twice, and what is a Lean reference worth

On what a document says, yes: two independent readers of the four pairs agree on 580 of
580 facts. On what the specification derives, no. The Defaults table is the part that is
supposed to make the em "alone determine the default experience", and it is the part
nobody has implemented: the package has no resolver, and the three shipped selectors are
hand-written, read no role, no `for`, no `during`, and contradict two rows of the table in
23 of 57 situations. The table's sentence "these rows state what every shipped interpreter
and every clean-room probe computed identically" is not true of the shipped interpreter.
Three of its rows (destination, selection, enablement by state) lean on things the em does
not carry: the phase a command leads to, the order events fired in, the state behind a
rejection. A resolver can then only return candidate sets or work at the grain of a phase.
And 9 of the 17 decisions I had to take were open. Two teams would not get the same answer.

What the Lean resolver gave: the list of those 17 decisions, which is the real product and
which any second implementation would have produced; a theorem that is cheap and shallow;
and checks whose zero failures say little, because the defaults make failure nearly
impossible, while their notes say something no linter says (the host cannot answer by the
model, six journey steps a persona cannot perform, 14 empty persona and phase cells in
LOB, 13 views with fields falling into primary unasked). Each of those notes could be a
rule of about twenty lines in `XmLinter`. What Lean adds over that is totality and one
proof about all documents; what it costs is a second toolchain, a YAML bridge, and a
standard library without Unicode case or categories. My judgement: as Judge beside the
YAML it earns a small yes only as an offline reference (golden files), and only after the
specification settles the open points. The better use of this spike is to settle them, to
decide whether a persona may hold two roles, to move the four notes into the linter, and
either to implement the role clause and `confirm` in the C# or to take the claim out of
the specification.
