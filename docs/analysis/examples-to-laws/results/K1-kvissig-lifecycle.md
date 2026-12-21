# K1: the lifecycle declared in the kvissig specs, guards and phase folding generated

Builder's results for step 1 on the application side, 2026-12-20. Work copy:
`C:\code\GitHub\kvissig-work`. Nothing committed, nothing written to `C:\code\GitHub\kvissig.se`.

**Outcome.** The three specs declare the lifecycle of all 23 commands and 9 phase-moving
events (58 keys). The generator emits one guard per command and the phase assignment per
event. 20 hand-written guards and 9 phase assignments are gone from the bodies. All 69 refused
command-by-position cells are answered by generated code; 39 of them had no guard before.
No scenario was added, changed or removed. 472 tests pass (335 before), the CodeHealth gate
is green, the new linter says OK on the three specs.

## 1. Files changed (mine only, compared with `C:\code\GitHub\kvissig.se`)

| | File | Lines before | after | + | - |
| --- | --- | --- | --- | --- | --- |
| M | `specs/blindbudet.em.yaml` | 1062 | 1082 | 36 | 16 |
| M | `specs/mer-eller-mindre.em.yaml` | 1440 | 1462 | 50 | 28 |
| M | `specs/tank-till-tusen.em.yaml` | 1163 | 1183 | 37 | 17 |
| M | `src/Blindbudet.Domain/Decider.Impl.cs` | 311 | 292 | 10 | 29 |
| M | `src/MerEllerMindre.Domain/Decider.Impl.cs` | 556 | 533 | 10 | 33 |
| M | `src/TankTillTusen.Domain/Decider.Impl.cs` | 300 | 281 | 10 | 29 |
| M | `src/Blindbudet.Domain/State.cs` (enum comment) | 95 | 97 | 4 | 2 |
| M | `src/MerEllerMindre.Domain/State.cs` (enum comment) | 129 | 131 | 4 | 2 |
| M | `src/TankTillTusen.Domain/State.cs` (enum comment) | 111 | 113 | 4 | 2 |
| M | `src/Emlang.Generators/CodeGen/SpecModel.cs` | 131 | 189 | 71 | 13 |
| A | `src/Emlang.Generators/CodeGen/Lifecycle.cs` | 0 | 159 | 159 | 0 |
| M | `src/Emlang.Generators/CodeGen/DeciderEmitter.cs` | 55 | 103 | 50 | 2 |
| M | `src/Emlang.Generators/CodeGen/TestsEmitter.cs` | 332 | 371 | 39 | 0 |
| M | `src/Emlang.Generators/CodeGen/EmitTarget.cs` | 16 | 28 | 13 | 1 |
| M | `src/Emlang.Generators/EmlangRecordsGenerator.cs` (comment) | 66 | 67 | 3 | 2 |
| A | `src/Emlang.Generators.Tests/LifecycleTests.cs` | 0 | 252 | 252 | 0 |
| A | `src/Emlang.Generators.Tests/LifecycleEmitterTests.cs` | 0 | 253 | 253 | 0 |
| A | `src/Emlang.Generators.Tests/LifecycleFactsTests.cs` | 0 | 105 | 105 | 0 |
| M | `src/Emlang.Generators.Tests/DeciderEmitterTests.cs` | 54 | 62 | 11 | 3 |
| M | `src/Emlang.Generators.Tests/TestsEmitterTests.cs` | 108 | 113 | 7 | 2 |
| M | `src/Emlang.Generators.Tests/Fixture.cs` | 23 | 27 | 4 | 0 |
| M | `src/Emlang.Generators.Tests/Emlang.Generators.Tests.csproj` | 31 | 39 | 8 | 0 |
| M | `src/MerEllerMindre.Web/AuctionEndpoints.cs` | 212 | 213 | 1 | 0 |
| M | `src/MerEllerMindre.Web/GameEndpoints.cs` | 304 | 305 | 1 | 0 |
| M | `src/MerEllerMindre.Web/TankEndpoints.cs` | 233 | 234 | 1 | 0 |
| A | `docs/adr/022-declared-lifecycle-generated-guards.md` | 0 | 102 | 102 | 0 |
| M | `docs/adr/README.md` (index row) | 30 | 31 | 1 | 0 |
| M | `CLAUDE.md` (emlang syntax, workflow step 3) | 161 | 175 | 19 | 5 |
| M | `specs/CLAUDE.md` (cheat-sheet) | 355 | 386 | 59 | 28 |
| A | `docs/analysis/examples-to-laws/results/K1-kvissig-lifecycle.md` | | | | |

**Do not copy back** `docs/analysis/examples-to-laws/DESIGN.md` and `REPORT.md`: I did not touch
them, and the real repository's copies are newer than mine (an xm section and a report entry
were added there after my copy was made). The step 1 text is identical in both.

`out/before/` and `out/after/` in the copy (git-ignored) hold the emitted generated files, the
test logs and the probe outputs.

## 2. Per game

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen | Sum |
| --- | --- | --- | --- | --- |
| `Decider.Impl.cs` lines, before to after | 311 to 292 | 556 to 533 | 300 to 281 | 1167 to 1106 |
| Guards on the empty state or the phase removed | 6 | 8 | 6 | 20 |
| Phase assignments removed | 3 | 3 | 3 | 9 |
| Lifecycle keys added (`during` / `otherwise` / `enters` / `absent`) | 18 (7/7/3/1) | 22 (9/9/3/1) | 18 (7/7/3/1) | 58 |
| `x:` steps dropped as redundant (rule 7) | 6 (14 to 8) | 8 (22 to 14) | 6 (15 to 9) | 20 |
| Scenarios, before and after | 43, 43 | 51, 51 | 46, 46 | 140, 140 |
| of which decision / fold / projection | 28 / 5 / 10 | 33 / 5 / 13 | 31 / 5 / 10 | |
| Rejections added | `AuctionAlreadyExists` | `GameAlreadyExists` | `GameAlreadyExists` | 3 |
| Cells (commands x 4 positions) | 28 | 36 | 28 | 92 |
| taken / refused | 7 / 21 | 9 / 27 | 7 / 21 | 23 / 69 |
| refused cells guarded by hand before / open before | 9 / 12 | 12 / 15 | 9 / 12 | 30 / 39 |
| refused cells with a scenario / without | 7 / 14 | 7 / 20 | 7 / 14 | 21 / 48 |
| Generated refused-cell facts in `SpecTests.g.cs` | 21 | 27 | 21 | 69 |
| `Decider.g.cs` lines, before to after | 51 to 120 | 61 to 148 | 51 to 120 | 163 to 388 |
| `Errors.g.cs` lines, before to after | 19 to 20 | 25 to 26 | 20 to 21 | |

Scenario changes forced by the declaration: **none**. Every existing scenario agrees with it
(DESIGN rules 6 and 8). The census in `TestModelTests.cs` (46 / 31 / 5 / 10 for the tank spec)
is unchanged. The 21 existing scenarios of refused positions now run against generated guards.

Declared, for every game the same shape: the creating command is `during: absent`,
`otherwise: <X>AlreadyExists`; join and start are `during: lobby`, `otherwise: <X>AlreadyStarted`;
every play and gear command is `during: started`, `otherwise: <X>NotStarted`; the opened, started
and ended events `enters:` lobby, started, ended; the state element is `absent: <X>NotFound`.

The matrix of BlindBudet, as the new `em matrix` prints it (the generator's own matrix is
pinned row by row in `LifecycleEmitterTests` for all three games and agrees):

```
Game
  command      | absent              | lobby                 | started                   | ended
  -------------+---------------------+-----------------------+---------------------------+--------------------------
  OpenAuction  | taken (1)           | AuctionAlreadyExists  | AuctionAlreadyExists      | AuctionAlreadyExists
  JoinAuction  | AuctionNotFound (1) | taken (1)             | AuctionAlreadyStarted (1) | AuctionAlreadyStarted
  StartAuction | AuctionNotFound (1) | taken (1)             | AuctionAlreadyStarted (1) | AuctionAlreadyStarted (1)
  PlaceBid     | AuctionNotFound (1) | AuctionNotStarted (1) | taken (1)                 | AuctionNotStarted
  RevealLot    | AuctionNotFound     | AuctionNotStarted     | taken (6)                 | AuctionNotStarted
  AskNextLot   | AuctionNotFound     | AuctionNotStarted     | taken (1)                 | AuctionNotStarted
  EndAuction   | AuctionNotFound     | AuctionNotStarted     | taken (2)                 | AuctionNotStarted
  7 commands x 4 positions = 28 cells: 7 taken, 21 refused, 0 not declared; 14 have a scenario, 14 have none
```

Mer eller Mindre: `9 commands x 4 positions = 36 cells: 9 taken, 27 refused, 0 not declared; 16 have a scenario, 20 have none`.
Tänk Till Tusen: `7 commands x 4 positions = 28 cells: 7 taken, 21 refused, 0 not declared; 14 have a scenario, 14 have none`.

## 3. The generated `Decider.g.cs` of BlindBudet

Obtained with `dotnet build src/Blindbudet.Domain/Blindbudet.Domain.csproj -m:1 --no-incremental
-p:EmitCompilerGeneratedFiles=true -p:CompilerGeneratedFilesOutputPath=<copy>/out/{before,after}/Blindbudet`.
51 lines before, 120 after.

One command's dispatch:

```csharp
    private static Result<AuctionEvent[]> GuardPlaceBid(AuctionState state, PlaceBid command, AuctionContext context) =>
        state.Phase switch
        {
            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),
            AuctionPhase.Lobby => new Err(new AuctionNotStarted()),
            AuctionPhase.Started => DecidePlaceBid(state, command, context),
            AuctionPhase.Ended => new Err(new AuctionNotStarted()),
        };
```

It replaces this, hand-written at the top of `DecidePlaceBid` (and nothing at all at the top
of `DecideRevealLot`, `DecideAskNextLot`, `DecideEndAuction` and `DecideOpenAuction`):

```csharp
        if (state.Phase == AuctionPhase.NotCreated)
            return new Err(new AuctionNotFound());

        // Bids are taken only while the auction runs: before the start the current lot index
        // is -1, and indexing the lots with it threw.
        if (state.Phase != AuctionPhase.Started)
            return new Err(new AuctionNotStarted());
```

### Before (51 lines)

```csharp
// <auto-generated/> Generated by Emlang.Generators from blindbudet.em.yaml. Do not edit.
#nullable enable
using System;
using System.Collections.Generic;

namespace Blindbudet.Domain;

public static partial class Decider
{
    public static AuctionState Evolve(AuctionState state, AuctionEvent @event) =>
        @event switch
        {
            AuctionOpened e => EvolveAuctionOpened(state, e),
            PlayerJoined e => EvolvePlayerJoined(state, e),
            AuctionStarted e => EvolveAuctionStarted(state, e),
            BidPlaced e => EvolveBidPlaced(state, e),
            LotRevealed e => EvolveLotRevealed(state, e),
            RoundScored e => EvolveRoundScored(state, e),
            NextLotStarted e => EvolveNextLotStarted(state, e),
            AuctionEnded e => EvolveAuctionEnded(state, e),
        };

    public static Result<AuctionEvent[]> Decide(AuctionState state, AuctionCommand command, AuctionContext context) =>
        command switch
        {
            OpenAuction c => DecideOpenAuction(state, c, context),
            JoinAuction c => DecideJoinAuction(state, c, context),
            StartAuction c => DecideStartAuction(state, c, context),
            PlaceBid c => DecidePlaceBid(state, c, context),
            RevealLot c => DecideRevealLot(state, c, context),
            AskNextLot c => DecideAskNextLot(state, c, context),
            EndAuction c => DecideEndAuction(state, c, context),
        };

    private static partial AuctionState EvolveAuctionOpened(AuctionState state, AuctionOpened e);
    private static partial AuctionState EvolvePlayerJoined(AuctionState state, PlayerJoined e);
    private static partial AuctionState EvolveAuctionStarted(AuctionState state, AuctionStarted e);
    private static partial AuctionState EvolveBidPlaced(AuctionState state, BidPlaced e);
    private static partial AuctionState EvolveLotRevealed(AuctionState state, LotRevealed e);
    private static partial AuctionState EvolveRoundScored(AuctionState state, RoundScored e);
    private static partial AuctionState EvolveNextLotStarted(AuctionState state, NextLotStarted e);
    private static partial AuctionState EvolveAuctionEnded(AuctionState state, AuctionEnded e);

    private static partial Result<AuctionEvent[]> DecideOpenAuction(AuctionState state, OpenAuction command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideJoinAuction(AuctionState state, JoinAuction command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideStartAuction(AuctionState state, StartAuction command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecidePlaceBid(AuctionState state, PlaceBid command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideRevealLot(AuctionState state, RevealLot command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideAskNextLot(AuctionState state, AskNextLot command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideEndAuction(AuctionState state, EndAuction command, AuctionContext context);
}
```

### After (120 lines)

```csharp
// <auto-generated/> Generated by Emlang.Generators from blindbudet.em.yaml. Do not edit.
#nullable enable
using System;
using System.Collections.Generic;

namespace Blindbudet.Domain;

public static partial class Decider
{
    public static AuctionState Evolve(AuctionState state, AuctionEvent @event) =>
        @event switch
        {
            AuctionOpened e => EvolveAuctionOpened(state, e) with { Phase = AuctionPhase.Lobby },
            PlayerJoined e => EvolvePlayerJoined(state, e),
            AuctionStarted e => EvolveAuctionStarted(state, e) with { Phase = AuctionPhase.Started },
            BidPlaced e => EvolveBidPlaced(state, e),
            LotRevealed e => EvolveLotRevealed(state, e),
            RoundScored e => EvolveRoundScored(state, e),
            NextLotStarted e => EvolveNextLotStarted(state, e),
            AuctionEnded e => EvolveAuctionEnded(state, e) with { Phase = AuctionPhase.Ended },
        };

    public static Result<AuctionEvent[]> Decide(AuctionState state, AuctionCommand command, AuctionContext context) =>
        command switch
        {
            OpenAuction c => GuardOpenAuction(state, c, context),
            JoinAuction c => GuardJoinAuction(state, c, context),
            StartAuction c => GuardStartAuction(state, c, context),
            PlaceBid c => GuardPlaceBid(state, c, context),
            RevealLot c => GuardRevealLot(state, c, context),
            AskNextLot c => GuardAskNextLot(state, c, context),
            EndAuction c => GuardEndAuction(state, c, context),
        };

    // The lifecycle the spec declares, one guard per command: absent first, then the phase,
    // then the hand-written body. Every member of the phase enum is an arm and there is no
    // default arm. An unnamed enum value is not a position: CS8524 is off, the switch throws.
#pragma warning disable CS8524
    private static Result<AuctionEvent[]> GuardOpenAuction(AuctionState state, OpenAuction command, AuctionContext context) =>
        state.Phase switch
        {
            AuctionPhase.NotCreated => DecideOpenAuction(state, command, context),
            AuctionPhase.Lobby => new Err(new AuctionAlreadyExists()),
            AuctionPhase.Started => new Err(new AuctionAlreadyExists()),
            AuctionPhase.Ended => new Err(new AuctionAlreadyExists()),
        };

    private static Result<AuctionEvent[]> GuardJoinAuction(AuctionState state, JoinAuction command, AuctionContext context) =>
        state.Phase switch
        {
            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),
            AuctionPhase.Lobby => DecideJoinAuction(state, command, context),
            AuctionPhase.Started => new Err(new AuctionAlreadyStarted()),
            AuctionPhase.Ended => new Err(new AuctionAlreadyStarted()),
        };

    private static Result<AuctionEvent[]> GuardStartAuction(AuctionState state, StartAuction command, AuctionContext context) =>
        state.Phase switch
        {
            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),
            AuctionPhase.Lobby => DecideStartAuction(state, command, context),
            AuctionPhase.Started => new Err(new AuctionAlreadyStarted()),
            AuctionPhase.Ended => new Err(new AuctionAlreadyStarted()),
        };

    private static Result<AuctionEvent[]> GuardPlaceBid(AuctionState state, PlaceBid command, AuctionContext context) =>
        state.Phase switch
        {
            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),
            AuctionPhase.Lobby => new Err(new AuctionNotStarted()),
            AuctionPhase.Started => DecidePlaceBid(state, command, context),
            AuctionPhase.Ended => new Err(new AuctionNotStarted()),
        };

    private static Result<AuctionEvent[]> GuardRevealLot(AuctionState state, RevealLot command, AuctionContext context) =>
        state.Phase switch
        {
            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),
            AuctionPhase.Lobby => new Err(new AuctionNotStarted()),
            AuctionPhase.Started => DecideRevealLot(state, command, context),
            AuctionPhase.Ended => new Err(new AuctionNotStarted()),
        };

    private static Result<AuctionEvent[]> GuardAskNextLot(AuctionState state, AskNextLot command, AuctionContext context) =>
        state.Phase switch
        {
            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),
            AuctionPhase.Lobby => new Err(new AuctionNotStarted()),
            AuctionPhase.Started => DecideAskNextLot(state, command, context),
            AuctionPhase.Ended => new Err(new AuctionNotStarted()),
        };

    private static Result<AuctionEvent[]> GuardEndAuction(AuctionState state, EndAuction command, AuctionContext context) =>
        state.Phase switch
        {
            AuctionPhase.NotCreated => new Err(new AuctionNotFound()),
            AuctionPhase.Lobby => new Err(new AuctionNotStarted()),
            AuctionPhase.Started => DecideEndAuction(state, command, context),
            AuctionPhase.Ended => new Err(new AuctionNotStarted()),
        };

#pragma warning restore CS8524

    private static partial AuctionState EvolveAuctionOpened(AuctionState state, AuctionOpened e);
    private static partial AuctionState EvolvePlayerJoined(AuctionState state, PlayerJoined e);
    private static partial AuctionState EvolveAuctionStarted(AuctionState state, AuctionStarted e);
    private static partial AuctionState EvolveBidPlaced(AuctionState state, BidPlaced e);
    private static partial AuctionState EvolveLotRevealed(AuctionState state, LotRevealed e);
    private static partial AuctionState EvolveRoundScored(AuctionState state, RoundScored e);
    private static partial AuctionState EvolveNextLotStarted(AuctionState state, NextLotStarted e);
    private static partial AuctionState EvolveAuctionEnded(AuctionState state, AuctionEnded e);

    private static partial Result<AuctionEvent[]> DecideOpenAuction(AuctionState state, OpenAuction command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideJoinAuction(AuctionState state, JoinAuction command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideStartAuction(AuctionState state, StartAuction command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecidePlaceBid(AuctionState state, PlaceBid command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideRevealLot(AuctionState state, RevealLot command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideAskNextLot(AuctionState state, AskNextLot command, AuctionContext context);
    private static partial Result<AuctionEvent[]> DecideEndAuction(AuctionState state, EndAuction command, AuctionContext context);
}
```

The error union went from 10 to 11 members: `AuctionAlreadyExists` is new, and the four
lifecycle rejections now come from being named, not from `x:` steps.

## 4. The generator

| | Before | After |
| --- | --- | --- |
| `src/Emlang.Generators` source lines (all `.cs`) | 794 | 1111 |
| `src/Emlang.Generators.Tests` source lines | 699 | 1326 |
| Generator test cases | 55 | 123 |

- `SpecModel` reads the four keys (`SpecLifecycle` on an element; a scalar reads as a list of
  one), the values of an enum note (`SpecProp.Cases`), and appends one bare `x` element per
  rejection declared by naming.
- `Lifecycle` (new, 159 lines) turns the elements into the command-by-position matrix and
  lists every way the keys fail to add up.
- `DeciderEmitter` emits the guards, the phase assignments, and one `#error` per failure.
- `TestsEmitter` emits one fact per refused cell (see decision 2).
- 68 test cases added: `LifecycleTests` (parsing, the matrix, 15 ways the keys can fail),
  `LifecycleEmitterTests` (guard text, phase folding, the union, `#error`, the declared matrix
  of each game pinned row by row, rule 6 against the three hand-written bodies),
  `LifecycleFactsTests` (the refused-cell facts). Two existing tests were updated because the
  emitted shape changed (`DeciderEmitterTests`: the Decide arm now leads to the guard;
  `TestsEmitterTests`: the fact census counts spec tests plus refused cells).

Three seams, each tried once on BlindBudet and reverted:

```
a member in the C# enum that the spec does not list (added AuctionPhase.Paused):
  Decider.g.cs(40,21): error CS8509: The switch expression does not handle all possible values of its input type (it is not exhaustive). For example, the pattern 'Blindbudet.Domain.AuctionPhase.Paused' is not covered.   (once per guard, 7 guards)
a phase in the spec that the enum lacks (phase: AuctionPhase (lobby|started|ended|paused)):
  Decider.g.cs(46,26): error CS0117: 'AuctionPhase' does not contain a definition for 'Paused'
a command with no during: (removed from AskNextLot):
  Decider.g.cs(3,8): error CS1029: #error: 'emlang lifecycle in blindbudet.em.yaml: command AskNextLot (line 835) has no during: (required on every command of a model with phases)'
```

## 5. Tests, CodeHealth, linter

`dotnet test MerEllerMindre.slnx -m:1`, whole solution, 0 failed, 0 skipped:

| Project | Before | After |
| --- | --- | --- |
| `Blindbudet.Domain.Tests` | 49 | 70 |
| `MerEllerMindre.Domain.Tests` | 105 | 132 |
| `TankTillTusen.Domain.Tests` | 74 | 95 |
| `Emlang.Generators.Tests` | 55 | 123 |
| `MerEllerMindre.Web.Tests` | 52 | 52 |
| Sum | 335 | 472 |

The exception the brief allowed for did not occur: the web tests pass. The old em parser in
the packaged `Xmlang` 0.6.1 reads the three specs with the new keys without complaint.

CodeHealth: `bash .claude/hooks/codehealth.sh --changed < /dev/null` exits 0 (run with
`CLAUDE_PROJECT_DIR` pointing at the copy). Scores, real repository to copy: the three
`Decider.Impl.cs` 10.0 to 10.0, `AuctionEndpoints.cs` and `TankEndpoints.cs` 10.0 to 10.0,
**`GameEndpoints.cs` 10.0 to 9.47**: the one new arm took `Describe` to cyclomatic complexity
19, the threshold configured for `*Endpoints.cs`. Above the gate (9.4), not fixed; see
"could not do".

New linter (read-only, the binary the other member had built at 19:09,
`xmlang/src/emlang/Emlang.Cli/bin/Debug/net10.0/Emlang.Cli.dll`, version line
`em version 0.5.0 (emlang spec 1.1.0 dialect, forked from upstream 1.0.0)`):

```
specs/blindbudet.em.yaml: OK (no issues found)
specs/mer-eller-mindre.em.yaml: OK (no issues found)
specs/tank-till-tusen.em.yaml: OK (no issues found)
```

`em matrix` prints the same 92 cells my generator derives. `.emlang.yaml` still ignores the
retired `em-phase-transition-uncovered`; I left the file alone.

## 6. The two probes

### `edge.cs`

| Case | Recorded in `RESULTS.md` | Copy before my change | After |
| --- | --- | --- | --- |
| BB1 EndAuction on the initial state | THROWS InvalidOperationException | THROWS InvalidOperationException | **rejected: AuctionNotFound** |
| MEM2 EndGame on the initial state | THROWS InvalidOperationException | THROWS InvalidOperationException | **rejected** |
| BB7 StartAuction on an ended auction | accepted, then (fix 12-20) rejected: AuctionAlreadyStarted | rejected: AuctionAlreadyStarted | same, now from the generated guard |
| BB8 PlaceBid in the lobby | THROWS, then (fix) rejected: AuctionNotStarted | rejected: AuctionNotStarted | same, generated |
| BB9 StartAuction mid-auction | accepted, then (fix) rejected: AuctionAlreadyStarted | rejected: AuctionAlreadyStarted | same, generated |
| BB2, BB3 a stranger's bid | accepted; winners=0 pricePaid=90 | unchanged | unchanged (guard on data) |
| BB4 RevealLot with lot index 99 | THROWS ArgumentOutOfRangeException | unchanged | unchanged (guard on data) |
| BB6 AskNextLot after the last lot | accepted; currentLotIndex=2 with 2 lots | unchanged | unchanged (guard on data) |
| BB5, MEM1, MEM3 to MEM6 | | unchanged | unchanged |

Output after, verbatim:

```
BB1 EndAuction on the initial state (no players): rejected: AuctionNotFound
BB2 PlaceBid 90 on a lot worth 100 by someone who never joined: accepted
BB3 RevealLot after it (players bid 50 and 60): winners=0 pricePaid=90 profits=[0,0]
BB4 RevealLot with lot index 99: THROWS ArgumentOutOfRangeException: Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')
BB5 winning bid 996 on a lot worth 1000: winners=1 profits=[0,0]
BB6 AskNextLot after the last lot: accepted; currentLotIndex=2 with 2 lots
BB7 StartAuction on an ended auction: rejected: AuctionAlreadyStarted
MEM1 NormalizeDifference(1e27, 0.5): 100
MEM2 EndGame on the initial state (no players): rejected
BB8 PlaceBid by the host while still in the lobby: rejected: AuctionNotStarted
BB9 StartAuction again in the middle of a started auction: rejected: AuctionAlreadyStarted
MEM3 setup: open, join, start, both directions, reveal (card values 30 and 20): ok, question 0, direction revealed=True
MEM4 SubmitDifference with a guess of 7e28: accepted
MEM5 the other player guesses 5: accepted
MEM6 ScoreDifference for that question: accepted
```

### `fuzz.cs` (10,000 seeded histories of up to 40 commands, BlindBudet)

Histories with a finding of each kind. A history stops at its first finding.

| Finding | `RESULTS.md` (12-19, before the hand fixes) | Copy before my change (with them) | After |
| --- | --- | --- | --- |
| Decide throws on RevealLot in NotCreated | 3368 | 3459 | **0** |
| Decide throws on EndAuction in NotCreated | 3316 | 3278 | **0** |
| phase goes backward, Ended to Lobby, on OpenAuction | 966 | 1643 | **0** |
| Decide throws on RevealLot in Lobby | 706 | 872 | **0** |
| Decide throws on RevealLot in Ended | 276 | 493 | **0** |
| phase goes backward, Started to Lobby, on OpenAuction | 140 | 192 | **0** |
| Decide throws on PlaceBid in Lobby | 615 | 0 (fixed by hand) | 0 |
| Decide throws on PlaceBid in Ended | 274 | 0 (fixed by hand) | 0 |
| phase goes backward, Ended to Started, on StartAuction | 195 | 0 (fixed by hand) | 0 |
| a bid held for someone who is not a player | 110 | 12 | 493 |
| current lot index outside the deck after AskNextLot | 5 | 9 | 722 |
| Decide throws on PlaceBid in Started (lot index from the command) | 17 | 23 | 572 |
| Decide throws on RevealLot in Started (lot index from the command) | 12 | 18 | 636 |
| Kinds of finding | 13 | 10 | 4 |
| Accepted / rejected decisions | 18,237 / 15,388 | 20,262 / 21,227 | 51,333 / 307,836 |
| Histories with nothing to report | 0 | 1 | **7,577** |

Every throw on the empty state or in a wrong phase is gone, and so is every backward phase
move. The four that remain are the guards on data the brief expected: a stranger's bid, a lot
index taken from the command (twice), next past the last lot. Their counts went up because
histories now live long enough to reach them.

Output after, verbatim:

```
10000 histories of up to 40 commands: 51333 accepted, 307836 rejected, 7577 histories with nothing to report
- current lot index outside the deck after AskNextLot: 722 histories, first is history 1 at step 39: ...id > AskNextLot > OpenAuction > StartAuction > OpenAuction > OpenAuction > JoinAuction > JoinAuction > RevealLot > JoinAuction > PlaceBid > AskNextLot
- a bid held for someone who is not a player: 493 histories, first is history 3 at step 31: ...skNextLot > RevealLot > AskNextLot > PlaceBid > PlaceBid > EndAuction > EndAuction > StartAuction > StartAuction > RevealLot > StartAuction > PlaceBid
- Decide throws ArgumentOutOfRangeException on PlaceBid in phase Started: 572 histories, first is history 5 at step 23: ...aceBid > EndAuction > PlaceBid > JoinAuction > EndAuction > PlaceBid > OpenAuction > JoinAuction > StartAuction > JoinAuction > JoinAuction > PlaceBid
- Decide throws ArgumentOutOfRangeException on RevealLot in phase Started: 636 histories, first is history 17 at step 28: ...Auction > StartAuction > JoinAuction > StartAuction > OpenAuction > StartAuction > JoinAuction > StartAuction > StartAuction > JoinAuction > RevealLot
```

Neither probe program needed a change.

## 7. Decisions DESIGN.md did not settle

1. **Rule 7: the redundant `x:` steps are dropped, in all three specs** (20 steps). The `x:`
   steps of a slice are now exactly what its hand-written body may return, so rule 6 can be
   read off the spec: lifecycle on the command, data rejections as steps.
2. **No scenario for a new refused cell; the declaration tests itself instead.** Not asked for
   in the brief. `SpecTests.g.cs` gets one fact per refused cell (69 in all): the compiled
   `Decide` on `Initial with { Phase = ... }` with a command built from `default!`, which is safe
   because a refused cell never reaches a body. Without it `AuctionAlreadyExists` and
   `GameAlreadyExists` would have been exercised by nothing at run time, and 48 refused cells
   would rest on emitter text tests alone. It is a per-cell check, not the random-history test
   of step 3; step 3 may replace it.
3. **A lifecycle that does not add up stops the build**: one `#error` per failure in
   `Decider.g.cs`, naming the spec line. DESIGN gives the linter rules and says nothing of what
   the generator does with a bad spec; a generator that skipped a guard quietly would be worse
   than none.
4. **One decision model per spec: the state element with a `phase` prop.** The generator does
   not implement rule 1 (the model of a command is the one its decision tests give). A command
   with no decision test still gets its guard. Two `s:` elements in a spec are a `#error`.
5. **A model without a `phase` prop gets no guards**, and the keys on one are a `#error`: the
   app has no convention for telling `absent` from `present`. None of the three games is
   phase-less.
6. **Shape of the guard**: a `Guard<Command>` method per command beside the unchanged
   `Decide<Command>` partial; a switch expression over the enum with the sentinel first.
   `#pragma warning disable CS8524` around the guards (see "wrong or unworkable" 2).
7. **The sentinel and the property are conventions on `EmitTarget`** (`AbsentPhase = NotCreated`,
   `PhaseProperty = Phase`, `PhaseMember(position)`), next to the other per-app facts.
8. **Rule 6 is checked by a test that reads the bodies as text**, and stricter than the rule:
   no lifecycle rejection of the game is constructed anywhere in `Decider.Impl.cs` (DESIGN
   forbids a body only its own command's `otherwise:` and the model's `absent:`), no body reads
   `state.Phase`, none assigns `Phase`. The last part must be loosened the day an event
   `enters:` a list and its body has to pick.
9. **The keys travel with whichever occurrence of an element carries them** (elements reappear
   bare as slice inputs). Two occurrences with different values are not detected by the
   generator; the linter does that.
10. **A key on the wrong kind of element is a `#error`** in the generator too, not only a lint
    finding: `enters:` on a command would otherwise be dropped without a word.
11. **Member order of the error union changed**: `x:` steps in spec order, then the rejections
    declared by naming. No behaviour depends on it.
12. **Web shell**: only the three `Describe` arms ("Auktionen finns redan.", "Spelet finns
    redan." twice). The gears in the application services keep their own phase checks: they
    read the state to pick an index before a command exists.
13. **Also corrected because the declaration made them false**: the enum comments in the three
    `State.cs`, a comment in the Mer eller Mindre spec saying start is not guarded on the
    phase, and step 3 of the workflow in `CLAUDE.md` ("update the switches").

Where the other member's linter and my generator read DESIGN.md differently (none of it
touches the three specs, which both accept):

- **Model of a command.** Linter: from its decision tests (rule 1), any number of models.
  Generator: the one state element with phases.
- **Phase-less models.** Linter: positions `absent` and `present`, `during` defaults to
  `present`. Generator: refuses the keys there (decision 5).
- **`otherwise: [X]`**, a list of one. Linter: not a single name, `em-lifecycle-unknown`.
  Generator: accepts it.
- **A key written twice with different values.** Linter: a finding. Generator: takes the
  first.
- **A rule the linter has and DESIGN does not**: a command taken in `absent` none of whose
  events declares `enters:` is `em-lifecycle-missing` ("the phase the model starts in is not
  declared"). Sensible; the generator has no such check.
- **`em-fold-unproducible`** is applied by the linter to fold tests only. The three projection
  tests "shows the final scoreboard and winner" give the ended event alone, which no walk
  from `absent` produces, and pass.

## 8. Where DESIGN.md turned out wrong or unworkable

Nothing in step 1 was unworkable for these three specs. Four things are weaker than the text
suggests:

1. **One `otherwise:` per command cannot tell "too early" from "too late".** Every command
   that is `during: started` answers `...NotStarted` in `ended` as well: ending an ended
   auction is refused with `AuctionNotStarted`, and the shell's text for it is "Auktionen har
   inte startat." The hand-written `if (phase != Started)` did the same for bids and
   submissions; the declaration extends it to the four gear commands and the matrix now
   prints it in a column. Not reachable through the web shell today. A map from position to
   rejection would say it right; DESIGN says one name, so I kept one name.
2. **"The dispatch lists every enum member; no default arm" does not compile as written** under
   `TreatWarningsAsErrors`: a C# switch expression over an enum with every named member listed
   still raises CS8524 for unnamed values. Workable with the pragma; the switch then throws on
   a value cast into the enum, which is a programming error and not a business rejection.
3. **Rule 6 is a MUST with no one to enforce it.** The linter cannot see C#, and the generator
   cannot see into a hand-written body. It took a text test (decision 8).
4. **"No `enters`: the phase stays as it is" is not enforced by generated code.** DESIGN leaves
   such an event to its body. The generated `Evolve` could pin it
   (`... with { Phase = state.Phase }`) and does not; today only the text test stops a body
   from moving the phase. The same holds for an event that enters a list: nothing checks the
   body stays inside it.

## 9. What I could not do

- **`GameEndpoints.cs` lost CodeHealth, 10.0 to 9.47.** The gate is green, but `Describe` is now
  at the configured complexity threshold, and the next rejection added to Mer eller Mindre
  will push it further. The switch has to stay exhaustive with no default arm, so I saw no
  honest way to shrink it and did not touch the thresholds.
- **Nothing was run over HTTP.** The web project builds and its 52 tests pass; the two new
  rejections are not reachable through the shell (it opens a game on a fresh stream).
- **The new linter was run from its already built binary**, not with `dotnet run --project`,
  which would have started a build in the other member's tree while they were working in it.
  That tree was still changing; a later build of it may say something else.
- **The old globally installed `em` was not used**, as instructed, and `.emlang.yaml` is
  untouched.
- **The Lean model of BlindBudet** (`prototypes/lean/s2-em-dsl/`) was not brought in step; not
  asked, and that folder is off limits.

## 10. For the article

The declaration agreed with all 140 existing scenarios and not one had to change, yet 39 of
the 69 cells it closes had no guard at all: the examples had been right about everything they
showed and silent about most of what could go wrong. Moving the guards did not make the code
smaller, it moved it: the three hand-written bodies lost 61 lines, the generated deciders grew
by 225, and the specs paid for it with 58 keys while giving back 20 rejection steps. The
random-history probe went from 1 clean history in 10,000 to 7,577, and the findings that
remain got more frequent, not rarer (a stranger's bid from 12 histories to 493), because a
history now survives long enough to reach them: closing the lifecycle made the holes in the
data guards easier to see. What a reader would not expect is that a declaration is also less
forgiving about names than an `if` is: `if (phase != Started) return NotStarted` reads fine in
code, but written as a row of a matrix it says that an auction which has ended "has not
started". And the new rejection reached the user interface as a compile error in the shell's
exhaustive switch before any test ran, at the price of half a CodeHealth point for one line
of Swedish.
