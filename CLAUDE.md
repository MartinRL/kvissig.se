# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project: Mer eller Mindre

Ett quizspel där spelarna gissar:
1. **Riktning**: Är A mer eller mindre än B?
2. **Differens**: Hur stor är skillnaden? (normaliserad 0-100)

Inspirerat av [0-100](https://playmig.com/produkter/0-100-vit/).

### Poängsättning

```
roundScore = |gissad_diff - faktisk_diff| + (rätt_riktning ? -10 : 0)
```

- Differenspoäng alltid 0-100
- Rätt riktning = -10 bonus
- **Lägsta totala poäng vinner**
- Negativa poäng möjliga (-10 vid rätt riktning + exakt diff)

## Commands

```bash
dotnet build
dotnet test
dotnet test --filter "GameCanBeCreated"
dotnet run --project src/MerEllerMindre.Web
```

## Architecture

### Decider Pattern (Event Sourcing)

```
Evolve: (State, Event) → State
Decide: (State, Command, GameContext) → Result<Event[]>
```

- Both use exhaustive switch expressions
- `GameContext` provides external dependencies (ID generators, clock)
- `Result<T>` with `Match()` for success/failure handling
- `Fold()` aggregates events into state

### Domain Structure

What a person writes, and what the build generates from the spec into `obj/` (never on disk
in `src/`; ADR 016, 018, 030). The same split holds for `Blindbudet.Domain` and
`TankTillTusen.Domain`.

```
MerEllerMindre.Domain/               HAND-WRITTEN: what a declaration cannot say
├── Decider.Impl.cs    # the decide/evolve bodies, Fold, Result<T>, GameContext
├── State.cs           # partial record GameState: its DERIVED members (TotalScore, HasNextQuestion, ...)
├── Projections.cs     # Projections.X(GameState): how each view is read off the state
├── Questions.cs       # QuestionPack and its CSV parser
└── QuestionChecks.cs  # authoring checks for tools/pack.cs

obj/                                 GENERATED from specs/mer-eller-mindre.em.yaml
├── Commands.g.cs, Events.g.cs, Errors.g.cs   # the c:, e:, x: records and their unions
├── Types.g.cs         # the enums and records of `types:` (GamePhase, Direction, Player, Question, QuestionRound, ...)
├── State.g.cs         # partial record GameState: the props of `s: Game`, what each starts at, Initial,
│                      #   and the declaration of each `derived:` prop (its body is in State.cs)
├── Views.g.cs         # one record per `v:` that has props (RosterView, RoundScoresView, ...)
└── Decider.g.cs       # the Evolve/Decide switches, the lifecycle guards, the type of each body
```

Never hand-write an enum, a record, a state prop or a view record: declare it in the spec
(`types:`, the `s:` element, a `v:` element) and it is C# at the next build. A hand-written
declaration of a declared name does not compile, and the hand-written part of a generated
record computes and stores nothing (`HandWrittenPartsTests`).

### Source of Truth

```
specs/mer-eller-mindre.em.yaml   # emlang YAML spec (CLI v1.0.0) — ALL behavior defined here
BOARD.md                         # Work board (Obsidian Kanban): Backlog / Doing / Done
specs/tasks.md                   # Historical implementation checklist (all done)
.claude/constitution.md          # Coding standards
```

### emlang Syntax (decider dialect, in `specs/*.em.yaml`)

YAML element types (one key per element, plus optional `props`):

- `a:` / `auto:` — Initiator: an actor (role + originating screen) / an automation (gear)
- `c:` — Command
- `e:` — Event (carries the stream, e.g. `Game / LobbyOpened`)
- `x:` — Rejection (a business refusal a hand-written body returns)
- `v:` — View (read model)
- `s:` — State (the decision model, `s: Game`; its `phase` prop lists the phases)
- `tests:` — decision test (`given:` one `s:`, `when:` a command, `then:` events or one `x:`),
  fold test (`given:` events, `then:` one `s:`), projection test (`given:` events, `then:` a view)

Lifecycle keys (ADR 022; siblings of `props:`, in `steps` only):

- `during:` on a command — the positions it is taken in (`absent`, a phase, or a list)
- `otherwise:` on a command — the rejection it answers in every other phase: one name, or a
  mapping from phase to name (`{ lobby: GameNotStarted, ended: GameAlreadyEnded }`)
- `enters:` on an event — the phase the model is in after it (none: the phase cannot move)
- `absent:` on the state element — the rejection a command answers on the empty state

The generator turns them into the guards of `Decide` and the phase assignments of `Evolve`.
Never hand-write a guard on the phase or the empty state, a `Phase = ...`, or a `return` of a
lifecycle rejection in `Decider.Impl.cs`. The last does not compile: a decide body returns the
type of its own slice (ADR 029), `<Command>Decision`, whose cases are the slice's `x:` steps
and `Ok` of the events that follow the command (`return new NotCurrentLot();`,
`return new Ok<PlaceBidEvent[]>([...])`).

Invariant keys (ADR 028; on the state element, siblings of `props:`):

- `invariants:` — a mapping from a sentence to what must hold of every state an accepted
  decision leaves behind: `holds:` (one predicate of the dialect's closed predicate language,
  or a list) and an optional `during:` (the phases it speaks of)
- `derived:` — a function of the state a predicate may read, its parameters named
  (`totalScore: Guid playerId -> int`). The generator declares it in the state record as a
  partial member (`public partial int TotalScore(Guid playerId);`); its body is the
  hand-written implementing part in `State.cs`, and a missing one is CS8795

The generator turns every `holds:` into a C# predicate in `Histories.g.cs`; the random
histories check it after every accepted decision, and a run fails for an invariant that is
broken AND for one that no state exercised. A red invariant is a finding: fix the body or the
sentence, spec first, and never the seam.

Gates and rejection copy (ADR 023): a body guards its own gates (the sender is a player, the
round named is the current one, "next" and "end" come in turn) and never relies on the web
shell not sending something. Every rejection has its Swedish text as a label in the game's
`specs/<game>.xm.yaml` (`labels: sv:`, keyed by the rejection's name); there is no C# switch
from rejection to text, and the site refuses to start if a declared rejection has no label.

See `specs/CLAUDE.md` for the full cheat-sheet.

## Constraints

**Required:**
- All public types are records
- No exceptions for business logic — use `Result<T>`
- Exhaustive pattern matching (no default/discard cases)
- Collections use `IReadOnlyList<T>`

**Forbidden:**
- SignalR, WebSockets, SSE
- Entity Framework, databases
- Blazor Server & interactive render modes (WebSocket-circuit). Static SSR with Razor
  Components (`RazorComponentResult<T>`, no `@rendermode`, no `blazor.web.js`) is the chosen
  renderer — see ADR 007.
- `dynamic` or reflection in domain

## Workflow

1. **Spec first**: Update `specs/mer-eller-mindre.em.yaml`, and `em lint` until `OK`. A new
   enum, record, state prop or view prop is declared THERE (`types:`, the `s:` element, a `v:`
   element): its C# is generated at the next build (ADR 030)
2. **Decider**: Write the new bodies in `Decider.Impl.cs` (the switches, the lifecycle guards
   and the phase folding are generated; a missing body is CS8795, and a body returns the
   generated type of its own slice, ADR 029). A new rejection needs an `x:` step, a scenario
   and a label in the xm document. A new `derived:` prop is declared in the generated state
   and needs its `partial` body in `State.cs` (CS8795 until it is written), a new view its
   method in `Projections.cs`
3. **Tests**: the scenarios of the spec's `tests:` ARE the tests (`SpecTests.g.cs`, ADR 017),
   beside the random histories and the invariants (`Histories.g.cs`, ADR 026, 028).
   Hand-write a test only for what a scenario cannot say
4. **Web**: HTMX endpoints and Razor pages

## Game ideas / scaling

New game ideas are proven in **mini-scale** before full prod, to test the concept cheaply
(a "fråga" = one round: direction + difference):

- **Mini = 175 cards, 7-question round.** Marker: pack-slug contains `mini`. Such packs play
  `Decider.MiniGameSize` (7) and are **exempt** from the 1085-card contract test.
- **Prod = 1085 cards, 21-question round.** Everything without `mini` plays
  `Decider.FullGameSize` (21) and the `EveryFullDeckIsExactly1085Cards` test guards it.
- **Promote path:** when the concept is validated, rename the pack (drop the `mini` marker)
  + grow content to 1085 → it automatically becomes a 21-question prod deck the 1085 test
  guards.

## Copy / typografi (svensk site-copy)

- **Ingen em dash (—) i svensk copy.** Läses som osvenskt/AI-genererat. Struktura om med
  komma, parentes eller kolon. Gäller ENDAST kvissig.se site-copy, INTE artiklar utanför
  sajten, INTE kod/engelska kommentarer. En dash (–, tankstreck) och `Given–When–Then` är OK.
- **SEO-titlar med brand-suffix är OK att behålla** (t.ex. `Spel som 0-100 — prova Mer eller
  Mindre` / `... | Mer eller Mindre`) — separatorn får stå.
- **Ordet "gratis" får ALDRIG förekomma** (UI, copy, schema, docs) — kilen är twist +
  online-tillsammans, aldrig pris.

## Naming

- Commands: verb noun (`OpenLobby`, `SubmitGuess`)
- Events: noun past-tense (`LobbyOpened`, `GuessSubmitted`)
- Errors: descriptive (`GameNotFound`, `DifferenceOutOfRange`)

## Tools

`tools/` holds .NET file-based apps, run from repo root as `dotnet run tools/<name>.cs`.
Each `#:project`s the Domain so band/parsing logic has ONE source of truth (no re-implemented
formulas). No `.csproj`, no global tool.

- `tools/pack.cs` — question-pack band-histogram report (style-guide thresholds 20/60/85,
  targets 15/40/30/15) + direction split, top units, duplicate `questionText` flags.
  - `report` (default, read-only) on the live pack; `report --staging` over all
    `question-staging/*.csv` candidates.
  - `merge --out <path>` concats + dedups staging into a valid pack CSV; `--out` required,
    refuses the live-pack path unless `--force`.
- emlang codegen = `src/Emlang.Generators`, THIS repo's own Roslyn analyzer (ProjectReference,
  `OutputItemType="Analyzer"`): Commands/Events/Errors + Decider.g.cs + Types/State/Views.g.cs
  (the enums, records, state and view records the spec declares) + SpecTests.g.cs are
  generated into obj/ from `EmlangPrefix`-tagged AdditionalFiles (ADR 016-018, 022, 025, 030;
  ADR 020 is superseded in part: generators are per app, the xmlang repo holds only the two DSLs).
  It has NO YAML reader of its own: it consumes the `Emlang` NuGet package (shipped inside the
  analyzer, from `local-nuget/`), the code `em lint` runs. **A spec that does not lint does not
  build**: a lint error is the compiler error `EM0002` on the line of the spec (`EM0001` = not
  an emlang document, `EM0003` = a lint warning, `EM0004` = valid emlang this generator has no
  convention for). `.emlang.yaml` is an AdditionalFiles item too, so the build ignores exactly
  the rules the CLI ignores.
  Specs are in the emlang decider dialect and TYPED (root `types:` section; `s: Game` state
  element, `a:`/`auto:` initiators, declared lifecycle, folds by reference): see
  `specs/CLAUDE.md` and github.com/MartinRL/xmlang/blob/main/emlang-dialect.md
- Random histories (ADR 026): each `*.Domain.Tests` project also gets `Histories.g.cs`, a test
  of random command histories of the game's decision model, generated from what the spec
  DECLARES (the matrix, the slices, `enters:`, the types and their ranges). Hand-written per
  game: `HistorySeam.cs` only (the context, the packs it can be opened on, a draw the types
  cannot make well; and, optionally, `Decided`: a second opinion on every decision, for a
  recorder or a second decider). A failure prints the shortest failing history and two numbers. Replay it:
  `EM_SEED=<seed> EM_HISTORY=<n> dotnet test src/<Game>.Domain.Tests --filter "FullyQualifiedName~Histories" --logger "console;verbosity=detailed"`
  (PowerShell: `$env:EM_SEED = '<seed>'; $env:EM_HISTORY = '<n>'` first). `EM_HISTORIES=10000`
  is a deep run of the fixed seed, `EM_TODAY=yyyyMMdd` another seed of the day. **A red run is
  a finding about a body or about the spec: fix those, spec first. Never teach the seam not to
  send what breaks, and never turn an assertion into a warning.**
- em CLI = the `Emlang.Cli` global tool (github.com/MartinRL/xmlang):
  `dotnet tool install -g Emlang.Cli`, then `em lint specs/<game>.em.yaml` (reads
  `.emlang.yaml` from repo root) and `em matrix specs/<game>.em.yaml` (the command-by-position
  matrix of the declared lifecycle: taken, or the rejection that answers there).
- xm CLI = the `Xmlang.Cli` global tool (github.com/MartinRL/xmlang), 0.9.5:
  `dotnet tool install -g Xmlang.Cli`, then `xm lint specs/<x>.xm.yaml` and
  `xm resolve specs/<x>.xm.yaml` (per viewer and position: the surface she is on and the
  commands she is shown and may send; `--persona`, `--position`, `--last` / `--history`,
  `--json`). In an xm document a persona's `roles:` is a list (the host holds
  `[host, Player]`: one person in two capacities) and `role:` is an error (`xm-unknown-key`).
  The `Xmlang` package the web project references holds that resolver, `XmResolver`: the
  application takes from it which commands a viewer is shown and may send, and
  `XmConformanceTests` holds the shipped screens to it (ADR 027).

## Plans

Plans live in `~/.claude/plans/`; the user reads/edits them in Obsidian. ALWAYS end any
plan-related message with the plan's file name (e.g. `logical-questing-teapot.md`) on the
last line so it's easy to find/open in Obsidian.
