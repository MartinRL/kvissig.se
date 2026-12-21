# K4. One reader, typed specs (the application side of steps 1b and 2a)

2026-12-20. Working copy `C:\code\GitHub\kvissig-work2`. Nothing committed, nothing written
outside the copy. Every number below was measured in the copy; where something was read off
code and not run, it says so.

**In one paragraph.** The generator no longer reads YAML: its three readers (566 lines) are
deleted and it codes against the `Emlang` 0.9.2 library, shipped inside the analyzer. The three
specs are typed (6 enums, 24 records, every prop in the closed grammar, 76 ranges, 8 state
props and 3 defaults the code had and the documents lacked) and lint clean under 0.9.2 (52
errors before). A spec that does not lint does not build: every lint error is a compiler
error on the line of the spec file. All 15 generated files are byte-identical before and
after. `dotnet test -m:1`: **596 passed, 0 failed, 0 skipped** (549 before). Typing found
nothing wrong in the 173 scenarios and one thing wrong in the data: a range the scoring
formula implies is broken by one card of the real catalog.

## 1. Files changed

The copy was snapshotted (md5 of every file) before the first edit. 49 files differ: 12 new,
6 deleted, 31 changed. Lines are `wc -l`.

| File | Before | After | What |
| --- | ---: | ---: | --- |
| `specs/blindbudet.em.yaml` | 1 251 | 1 279 | typed (section 3) |
| `specs/mer-eller-mindre.em.yaml` | 1 652 | 1 706 | typed |
| `specs/tank-till-tusen.em.yaml` | 1 373 | 1 418 | typed |
| `src/Emlang.Generators/CodeGen/SpecModel.cs` | 217 | deleted | the reader of the steps |
| `src/Emlang.Generators/CodeGen/TestModel.cs` | 122 | deleted | the reader of the tests |
| `src/Emlang.Generators/CodeGen/Lifecycle.cs` | 227 | deleted | the hand-rolled lifecycle check and its `#error` texts |
| `src/Emlang.Generators/CodeGen/CSharp.cs` | new | 46 | names and the type table: what an `EmType` is in C# |
| `src/Emlang.Generators/CodeGen/GuardedModel.cs` | new | 27 | the one decision model with a phase enum, and its `EmLifecycle` |
| `src/Emlang.Generators/CodeGen/SpecReading.cs` | new | 112 | parse once, lint, model; findings with their line |
| `src/Emlang.Generators/CodeGen/LintConfig.cs` | new | 44 | the ignored rules of `.emlang.yaml` |
| `src/Emlang.Generators/CodeGen/TestsEmitter.cs` | 371 | 403 | on the library's tests and types |
| `src/Emlang.Generators/CodeGen/DeciderEmitter.cs` | 112 | 111 | on `EmLifecycle.Row` and `Entered`; no `#error` |
| `src/Emlang.Generators/CodeGen/SurfaceEmitter.cs` | 42 | 41 | on `EmElement.Fields` |
| `src/Emlang.Generators/CodeGen/EmitTarget.cs` | 28 | 28 | two names |
| `src/Emlang.Generators/EmlangRecordsGenerator.cs` | 67 | 131 | the pipeline takes `.emlang.yaml`; findings become diagnostics |
| `src/Emlang.Generators/EmlangTestsGenerator.cs` | 26 | 25 | same reading as the records generator |
| `src/Emlang.Generators/Emlang.Generators.csproj` | 38 | 48 | `Emlang` 0.9.2 shipped in the analyzer |
| `src/Emlang.Generators.Tests/SpecModelTests.cs` | 62 | deleted | pinned the old reader |
| `src/Emlang.Generators.Tests/TestModelTests.cs` | 84 | deleted | pinned the old reader |
| `src/Emlang.Generators.Tests/LifecycleTests.cs` | 337 | deleted | pinned the old reader and the old check |
| `src/Emlang.Generators.Tests/CSharpTests.cs` | new | 88 | the type table, one row a rule; the one-reader test |
| `src/Emlang.Generators.Tests/SpecReadingTests.cs` | new | 228 | the three specs lint clean; each break is a finding on its line |
| `src/Emlang.Generators.Tests/GeneratorTests.cs` | new | 179 | the two generators run the way the compiler runs them |
| `src/Emlang.Generators.Tests/SpecTestsCensusTests.cs` | new | 73 | 173 scenarios by shape, as the library classifies them |
| `src/Emlang.Generators.Tests/TypesConformanceTests.cs` | new | 306 | `types:` against the hand-written C# (decision 11) |
| `src/Emlang.Generators.Tests/LifecycleSpec.cs` | new | 123 | the small fixture, typed, with a decision test per command |
| `src/Emlang.Generators.Tests/LifecycleEmitterTests.cs` | 339 | 340 | on the library's lifecycle |
| `src/Emlang.Generators.Tests/LifecycleFactsTests.cs` | 115 | 110 | |
| `src/Emlang.Generators.Tests/TestsEmitterTests.cs` | 113 | 157 | value rules by `EmType` |
| `src/Emlang.Generators.Tests/SurfaceComparer.cs`, `SurfaceComparerTests.cs`, `SurfaceEmitterTests.cs`, `DeciderEmitterTests.cs`, `Fixture.cs` | 113, 140, 60, 62, 27 | 121, 141, 72, 62, 66 | |
| `src/Emlang.Generators.Tests/Emlang.Generators.Tests.csproj` | 39 | 58 | `Emlang` instead of `YamlDotNet`; the three Domain projects; linked sources |
| the six `*.Domain.csproj` and `*.Domain.Tests.csproj` | | +2 each | `.emlang.yaml` as an `AdditionalFiles` item |
| `src/MerEllerMindre.Web/MerEllerMindre.Web.csproj` | 26 | 26 | `Xmlang` 0.9.1 to 0.9.2 (section 6) |
| `.emlang.yaml` | 8 | 11 | comment only: the build reads it too |
| `docs/adr/025-one-reader-typed-specs.md` | new | | the decision record |
| `docs/adr/022-declared-lifecycle-generated-guards.md` | 163 | 170 | a note: superseded in part by 025 |
| `docs/adr/README.md` | 32 | 33 | the row of 025 |
| `specs/CLAUDE.md` | 443 | 455 | "Prop type vocabulary" replaced by "Types"; five stale sentences |
| `CLAUDE.md` | 183 | 191 | the Tools section |
| this file | new | | |

**The generator**: 1 216 lines of C# in 10 files before, 972 in 11 after (1 254 and 1 020 with
the project file). Deleted: the three readers, 566 lines. Its tests: 1 507 lines of C# in 12
files before, 2 121 in 15 after.

## 2. How the library is shipped, and what a lint error looks like

### Shipped inside the analyzer
As YamlDotNet was. `Emlang.Generators.csproj`:

```xml
<PackageReference Include="Emlang" Version="0.9.2" GeneratePathProperty="true" PrivateAssets="all" />
<PackageReference Include="YamlDotNet" Version="16.3.0" GeneratePathProperty="true" PrivateAssets="all" />
...
<Target Name="GetDependencyTargetPaths">
  <ItemGroup>
    <TargetPathWithTargetPlatformMoniker Include="$(PKGEmlang)\lib\netstandard2.0\Emlang.dll" IncludeRuntimeDependency="false" />
    <TargetPathWithTargetPlatformMoniker Include="$(PKGYamlDotNet)\lib\netstandard2.0\YamlDotNet.dll" IncludeRuntimeDependency="false" />
  </ItemGroup>
</Target>
```

Every path returned from `GetTargetPath` becomes an `Analyzer` item of the consuming project,
so the compiler loads `Emlang.dll` and `YamlDotNet.dll` beside the generator. YamlDotNet has to
stay a direct reference: a path property exists for a direct `PackageReference` only. The
library is `netstandard2.0`, which the analyzer needs; it loaded in the compiler on the first
try (E2 had not been able to check that).

### One reading
`SpecReading.Of(yaml, ignoredRules)`: `EmAst.Parse` once, `Linter.Lint` on that tree,
`EmSpec.Of` on the same tree. The emitters take the `EmSpec`. Findings are reported with
`Diagnostic.Create` at `Location.Create(specPath, ...)`, so the build output and the editor
point into the spec file.

| Id | Severity | What |
| --- | --- | --- |
| `EM0001` | error | not an emlang document; nothing is emitted |
| `EM0002` | error | a lint finding of error severity: `<rule>: <message>` |
| `EM0003` | warning | a lint finding of warning severity |
| `EM0004` | error | valid emlang this generator has no convention for (a second decision model; a model without a `phase` prop) |

### The four deliberate breaks, verbatim
`dotnet build MerEllerMindre.slnx -m:1 -nologo -v:q`, one break at a time, each reverted (the
three specs lint OK again and `.emlang.yaml` compared equal afterwards). The trailing
`[...csproj]` of each line is cut. Logs: `out/k4/breaks/`.

**1. A prop typed with a name `types:` does not declare** (`lots: Lott[]` on `AuctionOpened`). 2 errors:

```text
C:\code\GitHub\kvissig-work2\specs\blindbudet.em.yaml(183,11): error EM0002: em-type-unknown: prop 'lots' of event 'AuctionOpened' names the type 'Lott', which `types:` does not declare
```

and one `CS0246` from `Events.g.cs`, which names the type the spec named.

**2. A scenario value outside a range that is a law** (`bonusPoints: -20`, declared `int (-10..0)` on an event). 1 error:

```text
C:\code\GitHub\kvissig-work2\specs\mer-eller-mindre.em.yaml(947,102): error EM0002: em-test-value-type: test "all directions in reveals the answer and deals the bonus": prop 'bonusPoints' of event 'DirectionScored' is `int (-10..0)`, and `-20` is outside the range (-10..0), which is a law on an event, a state or a view
```

**3. A command with no `during:`** (`SubmitSolution`). 1 error, on the line of the command:

```text
C:\code\GitHub\kvissig-work2\specs\tank-till-tusen.em.yaml(457,9): error EM0002: em-lifecycle-missing: command 'SubmitSolution' of 'Game' has no `during:`; every command of a model with phases says in which positions it is taken
```

**4. A YAML syntax error** (`- c: OpenAuction: [`). 40 errors: this one, then 24 `CS0246` and 15
`CS0759` from the hand-written code, whose generated types and partial declarations are gone:

```text
C:\code\GitHub\kvissig-work2\specs\blindbudet.em.yaml(169,23): error EM0001: yaml parse error: While scanning a plain scalar value, found invalid mapping.
```

Three more, because they show a decision:

**A scenario prop the element does not declare** (`startedBy: martinId`). 1 error:

```text
C:\code\GitHub\kvissig-work2\specs\blindbudet.em.yaml(340,62): error EM0002: em-test-prop-undeclared: test "auction can be started": prop 'startedBy' is not declared on event 'AuctionStarted' (gameId, hostPlayerId, firstLotIndex, startedAt)
```

**`.emlang.yaml` ignoring nothing.** 25 errors (8 + 10 + 7), all of this form: the warnings the
configuration hides, turned into errors by the Domain projects' `TreatWarningsAsErrors`:

```text
C:\code\GitHub\kvissig-work2\specs\blindbudet.em.yaml(214,9): error EM0003: em-view-prop-untraced: view 'Roster' prop 'gameId' is asserted in no projection test
```

**A record that differs from the hand-written C#** (a field `revealedAt` added to `LotRound` in
the spec only). The build is green, the spec lints, and one test fails:

```text
TypesConformanceTests.Every_record_of_types_is_the_hand_written_record_field_for_field(prefix: "Auction")
Expected members.Select(m => m.Spelled) to be equal to {"Lot Lot", ..., "bool Resolved", "DateTimeOffset? RevealedAt"} because the fields of LotRound, in the order written, but {"Lot Lot", ..., "bool Resolved"} contains 1 item(s) less.
```

### Warnings: the decision
A lint warning is a compiler warning (`EM0003`), minus the rules `.emlang.yaml` ignores. The
generator is given that file: it is an `AdditionalFiles` item of the six projects, and
`LintConfig` reads `lint: ignore:` from it. So the build says what `em lint` says, from one
list. In the three Domain projects a warning that is not ignored stops the build
(`TreatWarningsAsErrors`); `WarningsNotAsErrors` with `EM0003` is the way to keep one as a
warning. Today no warning is reported: the one rule that fires (25 times) is the one ignored.

## 3. The specs

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen | Sum |
| --- | ---: | ---: | ---: | ---: |
| Lines before | 1 251 | 1 652 | 1 373 | 4 276 |
| Lines after | 1 279 | 1 706 | 1 418 | 4 403 |
| Added / removed (`git diff --numstat`) | 80 / 52 | 131 / 77 | 97 / 52 | 308 / 181 |
| Errors of the 0.9.2 linter before | 11 | 24 | 17 | 52 |
| Errors after | 0 | 0 | 0 | 0 |
| Enums declared | 1 | 2 | 3 | 6 |
| Records declared | 7 | 9 | 8 | 24 |
| Record fields | 25 | 40 | 29 | 94 |
| Props in `steps` (before) | 85 | 111 | 85 | 281 |
| Props in `steps` (after) | 88 | 114 | 87 | 289 |
| Annotations that were free text | 2 | 13 | 5 | 20 |
| Names of types that existed only in comments | 8 | 10 | 11 | 29 |
| Props in `steps` with a range | 14 | 21 | 14 | 49 |
| of which on a command (a domain) | 3 | 4 | 3 | 10 |
| of which on an event, a view or the state (a law) | 11 | 17 | 11 | 39 |
| Record fields with a range | 8 | 9 | 10 | 27 |
| State props added | 3 | 3 | 2 | 8 |
| Defaults on the state | 1 | 1 | 1 | 3 |
| Defaults on record fields | 6 | 8 | 6 | 20 |
| Maps (record fields, state side only) | 2 | 4 | 3 | 9 |
| Lines with a shape comment `# {` before / after | 8 / 0 | 8 / 0 | 7 / 0 | 23 / 0 |
| The `XRound = {` comment block | 8 lines, gone | 9, gone | 8, gone | |
| Tests (unchanged) | 54 | 62 | 57 | 173 |

Enums: `AuctionPhase`; `GamePhase`, `Direction`; `TankPhase`, `Difficulty`, `Operator`.
Records: `Player`, `Lot`, `ScoreboardEntry`, `PackRow`, `PlayerProfit`, `OutstandingBid`,
`LotRound`; `Player`, `ScoreboardEntry`, `PackRow`, `Question`, `PlayerDirectionResult`,
`PlayerScore`, `OutstandingDirection`, `OutstandingDifference`, `QuestionRound`; `Player`,
`ScoreboardEntry`, `Step`, `Solution`, `Puzzle`, `PlayerResult`, `OutstandingSolution`,
`PuzzleRound`. That is the proposal's 22 records plus the two `PackRow`, and its one missing
enum plus the five that were notes.

The 20-line "Prop types (these annotations ARE the intended C# types ...)" header of each
spec became a vocabulary of the same length that says what a type is and what a range means.
The comments about fixtures and the `DERIVED` blocks stay: the first are about the test
projects, the second are what step 4 will declare under `derived:`.

No scenario was changed. No invariant and no `derived:` is declared.

### Where the ranges are, and where they are not
- **On command props, a domain**: `roundCount: int (4..21)`, the index a command names
  (`int (0..)`), a bid and a raw guess (`decimal (0..)`).
- **On event props, laws**: the same indexes; `NextXStarted` carries `int (1..)` (the round
  after the current one is never the first); `amount`, `guessedDifference`, `pricePaid`
  `decimal (0..)`; `profit: int (0..100)`; BlindBudet's `totalScore: int (0..)`;
  `bonusPoints: int (-10..0)`; `roundScore: int (-10..100)` in the two lowest-wins games; the
  three `byte (0..100)`; `reachedValue: int (1..)?`.
- **On the state and its records**: `currentXIndex: int (-1..) = -1`; the maps
  (`map<Guid, decimal (0..)>`, `map<Guid, int (0..100)>`, ...); `Puzzle.numbers: int (1..)[]`,
  `target: int (1..)`; the indexes inside a `Solution`.
- **Not on the index props of views.** A projection of a lobby shows the current index, which
  is -1 there. Nothing in the documents or the code bounds them.
- **Not on `Lot.trueWorth`**, and, after measuring, **not on the card values** (section 4).

### The twelve drifts of the proposal's 1.2

| # | Drift | Closed by | Who was right |
| ---: | --- | --- | --- |
| 1 | BlindBudet state: 7 props in the document, 10 in the code | `packId`, `finalScoreboard`, `winnerIds` added to `s: Game` | the code (`Evolve` folds all three) |
| 2 | Mer eller Mindre state: 7 against 10 | `questionPackId`, `finalScoreboard`, `winnerIds` added | the code |
| 3 | Tänk Till Tusen state: 7 against 9 | `finalScoreboard`, `winnerIds` added | the code |
| 4 | The current index starts at -1; the document did not say | `int (-1..) = -1`, three times | the code; the document was silent |
| 5 | `OutstandingSolution.deadline: DateTimeOffset` in a comment | `deadline: DateTimeOffset?` in `types:` | the code, and the document's own prose two lines above the comment |
| 6 | `Question`: 7 fields in the comment, 8 in the code | `source: string? = none` | the code |
| 7 | `packs: AuctionPack[]` / `QuestionPack[]`: a view row in the document, the pack itself in the code | the row is `PackRow { packId, name, lotCount / questionCount }` | the document's shape was right for the view and its name was the code's name for another thing. The web shell already has the row (`AuctionPackVm`, `PackVm`) |
| 8 | `players: Player[]` beside `lots: IReadOnlyList<LotRound>` | `LotRound[]`, `QuestionRound[]`, `PuzzleRound[]` | neither on the facts: the document spelled one type constructor two ways, one of them C# |
| 9 | `QuestionPack { packId: Guid, ... }` in `specs/CLAUDE.md` | the section is replaced | the spec and the code (a slug, `string`); the cheat-sheet was wrong |
| 10 | `InvoiceRow`: one name, two shapes | not this repository: `lob-ap.em.yaml` in xmlang, closed by E2 (two records) | |
| 11 | `dueDate: DateOnly` on a draft | xmlang, closed by E2 (`DateOnly?`) | |
| 12 | `SkippedInvoice` defined nowhere | xmlang, closed by E2 | |

Nine are this repository's. In none of them was the document right against the code.

**They are now held closed by a test, not by my reading.** `TypesConformanceTests` (23 cases)
compares, by the generator's own naming and type rules: every enum case for case (with
`NotCreated` first on the phase enum); every record field for field, in order, with its
defaults and its kind (positional unless a default is `[]` or `{}`: the proposal's rule R3
holds for all 22 records that have a C# type); the state element prop for prop; what
`Initial` holds against the written default or the zero of the type; every view against the
record of its projection (`v: Lot card` is `LotCardView`, returned by `Projections.LotCard`);
and that a `PackRow` is read off `AuctionPack` / `QuestionPack`. It passed on its first run,
and it fails when a record is changed on one side only (section 2, last break).

## 4. What typing found

### In the 173 scenarios: nothing
No `em-test-value-type`, no `em-test-prop-undeclared`. Measured, not inferred from silence:

- Both rules fire when a scenario is broken on purpose (section 2, breaks 2 and 5), and the
  generator's tests pin both.
- A script (`out/k4/convert/ranges_in_tests.py`) lists every number a scenario gives or pins
  on a prop that carries a range: **446 numbers** (145, 170, 131). **438 inside** their range.
  **8 outside, all 8 on a command prop, and all 8 scenarios expect a rejection**:

| Scenario | Value | Declared | Expects |
| --- | --- | --- | --- |
| BB "cannot bid before the auction has started" | `lotIndex: -1` | `int (0..)` | `AuctionNotStarted` |
| BB "negative bid rejected" | `amount: -5` | `decimal (0..)` | `BidNegative` |
| MEM "cannot open lobby with too few questions" | `roundCount: 3` | `int (4..21)` | `RoundCountOutOfRange` |
| MEM "cannot open lobby with too many questions" | `roundCount: 22` | `int (4..21)` | `RoundCountOutOfRange` |
| MEM "negative difference rejected" | `guessedDifference: -5` | `decimal (0..)` | `DifferenceOutOfRange` |
| TTT "cannot open with too few puzzles" | `roundCount: 3` | `int (4..21)` | `RoundCountOutOfRange` |
| TTT "cannot open with too many puzzles" | `roundCount: 22` | `int (4..21)` | `RoundCountOutOfRange` |
| TTT "cannot submit before the game has started" | `roundIndex: -1` | `int (0..)` | `GameNotStarted` |

  That table is ruling 1 seen in the documents: a range on a command is a domain, and a
  scenario may show a value outside it being refused. Had a range meant a law everywhere,
  these 8 would have been 8 false findings.

Why nothing: the scenarios have been compiled as C# since ADR 017. A value of the wrong type
was a compile error and a prop an element did not declare was a failing generated test, so the
C# compiler had been the type checker of the test values all along. What nobody compiled was
the declarations in comments.

### In the data: one range that had to be taken back
The scoring text of Mer eller Mindre (`correctDifference = round(|A - B| / max(A, B) * 100)`)
is a number from 0 to 100 only when no card value is negative, and K2 proposed to settle the
remaining overflow throw with "a card value above zero". So I declared
`valueA: decimal (0..)` and `valueB: decimal (0..)` on `Question`, a law (the record is held
by `LobbyOpened`). The linter was content: the test cards are fixtures, by name. Then I
checked the catalog the law is about: 7 packs, **3 955 cards, 1 with a negative value**:

```text
familj.csv: "Är isen i en ishockeyrink kallare eller varmare än vattnet i en tävlingsbassäng?"  −6 | 27 | °C
```

13 cards hold a zero, none holds two. The largest magnitude is 480 000 000.

A law that shipped data breaks is a wrong spec, so the range is taken back and the vocabulary
comment of the spec says what is assumed and not declared. For that card, reading
`DecideRevealDirection` and `DecideScoreDifference` (not run): the direction is `mindre`,
`mx` is 27, `|A - B|` is 33, and `NormalizeDifference(33, 27)` saturates at 100. The correct
difference is 100 and every guess of 27 or more is exact. Whether the card goes (the question
asks "colder or warmer", an interval scale) or the formula learns about values below zero is
the owner's call; I changed neither the card nor the code.

### What the ranges now state about the two throws that remain
- **The empty deck** (X-MEM6): nothing. The type grammar has ranges on numbers and none on the
  length of a list, so "a deck has at least one card" is an invariant (`count(questions) > 0`
  during `started`) or a rejection at open, and neither is declared (step 4).
  `currentQuestionIndex: int (-1..)` says the index is never below -1 and nothing about its
  upper side.
- **The overflow** (X-MEM7, `decimal.MaxValue` and -1): nothing either, after the finding
  above. The non-negativity that would exclude it (`|A - B| <= max(A, B)`) is false of one
  card. A two-sided bound on the magnitude would exclude it and be true of all 3 955 cards,
  and no document or code states one, so I did not invent it. The decider trusts its context
  here, as before.

No guard was added for either.

## 5. The equality contract

Emitted with `-p:EmitCompilerGeneratedFiles=true` before the first edit (`out/gen-before/`),
after the generator and the specs were changed (`out/gen-after/`), and again at the end
(`out/gen-final/`, `out/gen-final2/`), and compared with `cmp`. The Tests builds re-emit the
four files of their Domain reference, so each run holds 27 files, 15 distinct.

| Generated file | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | --- | --- | --- |
| `Commands.g.cs` | identical (16 lines) | identical (18) | identical (16) |
| `Events.g.cs` | identical (17) | identical (20) | identical (17) |
| `Errors.g.cs` | identical (26) | identical (31) | identical (27) |
| `Decider.g.cs` | identical (120) | identical (148) | identical (120) |
| `SpecTests.g.cs` | identical (1 622) | identical (1 843) | identical (1 690) |

**15 of 15 byte-identical (5 731 lines), on the first build. No intended difference, no
unintended one.** No prop changed its C# type: a range and a default change nothing about the
C# type, and the three `IReadOnlyList<XRound>` were state props, which are not generated.

## 6. The web project

One edit:

- `src/MerEllerMindre.Web/MerEllerMindre.Web.csproj`: `<PackageReference Include="Xmlang" Version="0.9.1" />` becomes `Version="0.9.2"`.

`Xm/XmCatalog.cs` and every other file of the project are untouched. `EmParser.Parse`,
`EmParser.Merge`, `XmLinter.Lint` and `Rejections` compile and behave as before against the
typed specs; the 71 web tests pass. A spec that is not an emlang document now throws
`FormatException` out of the `XmCatalog` constructor, which is the fail-fast start the class
already documents.

For the lead: `local-nuget/` of the real repository needs the four 0.9.2 packages, and the
comment in `NuGet.config` still speaks of 0.5.0 and 0.6.1 (not edited).

## 7. Tests, CodeHealth, lint, matrix, probes

### Tests (`dotnet test MerEllerMindre.slnx -m:1`)

| Project | Before | After |
| --- | ---: | ---: |
| Blindbudet.Domain.Tests | 81 | 81 |
| MerEllerMindre.Domain.Tests | 143 | 143 |
| TankTillTusen.Domain.Tests | 106 | 106 |
| MerEllerMindre.Web.Tests | 71 | 71 |
| Emlang.Generators.Tests | 148 | 195 |
| **Total** | **549** | **596 passed, 0 failed, 0 skipped** |

The solution builds with 0 warnings and 0 errors.

**Generator tests removed deliberately (71), because they pinned the old readers:**
- `SpecModelTests.cs` (11): the annotation theory with the old notes (`Direction (mer|mindre)`
  is `Direction`, `byte (0-100)` is `byte`); stream prefix and line tracking; the props-richest
  rule. The last two are the library's now and tested there.
- `TestModelTests.cs` (4): step structure, the Tank census, `minted` and `null` as raw text,
  no inline map. Three of the four return as `SpecTestsCensusTests`, on the library's tree.
- `LifecycleTests.cs` (48): the keys as written (7), `EnumCases` on a note (4), the phase prop
  carrying a note (1), the matrix of the fixture (11), the 22 ways the keys fail to add up
  with their exact old wording, and 3 more. The rules and their wording are the linter's.
- `LifecycleEmitterTests` (7): the three `#error` tests, "a sound lifecycle emits no error",
  and "the lifecycle of a game adds up" (3), which is now "the spec of a game reads and lints
  clean under the repository configuration".
- `LifecycleFactsTests` (1): "keys that do not add up get no fact". The emitter no longer
  judges; the build stops on the finding.

**Changed deliberately:** `Scalar_materializes_by_the_declared_type` takes an annotation the
library parses, not a C# type name and an `isEnum` flag. `SurfaceComparerTests`' fixture gives
a state where it gave `given: []`. `LifecycleSpec.Auction` declares its phase enum in `types:`
and has one decision test per command (the library puts a command in the model its tests
give; a command of no model has no row).

**Added (118):** `CSharpTests` 27, `SpecReadingTests` 27, `TypesConformanceTests` 23,
`TestsEmitterTests` +17, `GeneratorTests` 9, `SpecTestsCensusTests` 7, `LifecycleEmitterTests`
+7, `SurfaceEmitterTests` +1. No test is skipped and no assertion was weakened.

### CodeHealth
`CLAUDE_PROJECT_DIR=<copy> bash .claude/hooks/codehealth.sh --changed < /dev/null`: exit 0,
green. Said plainly: the gate's scope is the Domain and Web projects, and I changed no C#
there, so what it scored is the files the earlier builders of this run changed. The generator
is outside its scope. Scored with `cs review` for information, its files are at 9.41 to 10.0
(`CSharp.cs` 9.41; `EmlangRecordsGenerator.cs`, `SpecReading.cs` and `LintConfig.cs` 9.68;
`TestsEmitter.cs`, `DeciderEmitter.cs`, `SurfaceEmitter.cs` and `GuardedModel.cs` 10.0). The
deleted readers scored 9.09 (`SpecModel.cs`), 9.38 (`Lifecycle.cs`) and 9.68 (`TestModel.cs`),
and `TestsEmitter.cs` was at 9.68 before.

### Lint (`out/tools/em lint`, 0.9.2, with `.emlang.yaml`)

```text
specs/blindbudet.em.yaml: OK (no issues found)
specs/mer-eller-mindre.em.yaml: OK (no issues found)
specs/tank-till-tusen.em.yaml: OK (no issues found)
```

Before: 11, 24 and 17 errors. With an empty ignore list: 0 errors and 8, 10 and 7 warnings,
all `em-view-prop-untraced`, the same 25 the 0.9.1 linter gave before types.

### Matrix (`out/tools/em matrix`)

```text
Game                                                                       (blindbudet)
  command      | absent              | lobby                 | started                   | ended
  -------------+---------------------+-----------------------+---------------------------+------------------------
  OpenAuction  | taken (1)           | AuctionAlreadyExists  | AuctionAlreadyExists      | AuctionAlreadyExists
  JoinAuction  | AuctionNotFound (1) | taken (1)             | AuctionAlreadyStarted (1) | AuctionAlreadyEnded
  StartAuction | AuctionNotFound (1) | taken (1)             | AuctionAlreadyStarted (1) | AuctionAlreadyEnded (1)
  PlaceBid     | AuctionNotFound (1) | AuctionNotStarted (1) | taken (1)                 | AuctionAlreadyEnded (1)
  RevealLot    | AuctionNotFound     | AuctionNotStarted     | taken (6)                 | AuctionAlreadyEnded
  AskNextLot   | AuctionNotFound     | AuctionNotStarted     | taken (1)                 | AuctionAlreadyEnded
  EndAuction   | AuctionNotFound     | AuctionNotStarted     | taken (2)                 | AuctionAlreadyEnded
  7 commands x 4 positions = 28 cells: 7 taken, 21 refused, 0 not declared; 15 have a scenario, 13 have none

Game                                                                       (mer-eller-mindre)
  command          | absent           | lobby              | started                | ended
  -----------------+------------------+--------------------+------------------------+---------------------
  OpenLobby        | taken (1)        | GameAlreadyExists  | GameAlreadyExists      | GameAlreadyExists
  JoinGame         | GameNotFound (1) | taken (1)          | GameAlreadyStarted (1) | GameAlreadyEnded
  StartGame        | GameNotFound (1) | taken (1)          | GameAlreadyStarted (1) | GameAlreadyEnded (1)
  SubmitDirection  | GameNotFound (1) | GameNotStarted (1) | taken (1)              | GameAlreadyEnded (1)
  SubmitDifference | GameNotFound     | GameNotStarted     | taken (1)              | GameAlreadyEnded
  RevealDirection  | GameNotFound     | GameNotStarted     | taken (1)              | GameAlreadyEnded
  ScoreDifference  | GameNotFound     | GameNotStarted     | taken (3)              | GameAlreadyEnded
  AskNextQuestion  | GameNotFound     | GameNotStarted     | taken (1)              | GameAlreadyEnded
  EndGame          | GameNotFound     | GameNotStarted     | taken (2)              | GameAlreadyEnded
  9 commands x 4 positions = 36 cells: 9 taken, 27 refused, 0 not declared; 17 have a scenario, 19 have none

Game                                                                       (tank-till-tusen)
  command        | absent           | lobby              | started                | ended
  ---------------+------------------+--------------------+------------------------+---------------------
  OpenLobby      | taken (1)        | GameAlreadyExists  | GameAlreadyExists      | GameAlreadyExists
  JoinGame       | GameNotFound (1) | taken (1)          | GameAlreadyStarted (1) | GameAlreadyEnded
  StartGame      | GameNotFound (1) | taken (1)          | GameAlreadyStarted (1) | GameAlreadyEnded (1)
  SubmitSolution | GameNotFound (1) | GameNotStarted (1) | taken (2)              | GameAlreadyEnded (1)
  ScoreRound     | GameNotFound     | GameNotStarted     | taken (6)              | GameAlreadyEnded
  AskNextPuzzle  | GameNotFound     | GameNotStarted     | taken (1)              | GameAlreadyEnded
  EndGame        | GameNotFound     | GameNotStarted     | taken (2)              | GameAlreadyEnded
  7 commands x 4 positions = 28 cells: 7 taken, 21 refused, 0 not declared; 15 have a scenario, 13 have none
```

The refused cells (21, 27, 21) are the 69 generated lifecycle facts, as before. The same rows
are pinned from the library's `EmLifecycle.Row` in `LifecycleEmitterTests`.

### xm lint (`out/tools/xm lint`, 0.9.2, on the three xm documents, which I did not touch)
0 errors, 4 warnings, 3 info each: the same seven findings the 0.9.1 `xm` gives on the pair
as it was. The only difference in the output is that 0.9.2 prints `Värd` where 0.9.1 printed
`V�rd` on this console.

### Probes
`dotnet run prototypes/lean/edge-cases/edge.cs`, `fuzz.cs`, `predicted.cs`, before and after,
compared with `cmp`: identical (15 lines, 1 line, 36 lines). `fuzz.cs`: "10000 histories of up
to 40 commands: 49173 accepted, 350827 rejected, 10000 histories with nothing to report".

## 8. Decisions the design did not settle

1. **Diagnostics on the spec's line, not `#error` in generated text.** Four ids, `EM0001` to
   `EM0004`. The rule and the message are the linter's, verbatim, after the id.
2. **The sources are still emitted when the spec has lint errors** (not for `EM0001`). The
   output then holds the finding and at most the one C# error it implies, not the 39 of a
   missing surface.
3. **Warnings and the configuration**: section 2.
4. **Both generators report**: a tests project built alone says the same about its spec. In a
   normal build the Domain project stops first, so nothing is printed twice.
5. **`LintConfig` is a second reader of `.emlang.yaml`**, 44 lines copied in substance from
   the CLI, because the library has none (section 9, item 2). It is the one file of the
   generator that names a YAML reader, and a test holds that.
6. **`EM0004`**: one decision model per spec, and a `phase` prop on it. The dialect allows
   both a second model and a model without phases; the emitters have no convention for either
   and would emit an unguarded or a wrong decider.
7. **A bare word on a numeric or boolean prop is a fixture**, as the dialect says. The old
   emitter wrote it raw into C#. No spec has such a value; the rule is pinned.
8. **An optional value is cast to its nullable type** (`(Direction?)Direction.Mer`,
   `(Solution?)null`), the rule that existed for `int?` only.
9. **An inline mapping in a test is still refused by the emitter**, as one failing generated
   test, although the library now checks one against its record. Rows are fixtures by name.
10. **The shape of a test is the library's `EmTest.Kind()`.** A test without `when:` whose
    `given:` is not all events is `Other` and becomes one failing test; the old emitter looked
    at `then:` only.
11. **`TypesConformanceTests`**, not asked for: a `types:` section that nothing compares with
    the hand-written records is a claim, the same reason the brief gives for declaring no
    invariant yet. It lives in `Emlang.Generators.Tests`, which therefore references the three
    Domain projects, and it goes when step 2b generates the records.
12. **Where the ranges are** (section 3), and `PackRow` as the name of the catalog row (the
    proposal's choice).
13. **RS2008** (release tracking for analyzer diagnostics) is switched off in the generator's
    project: it is never released.
14. **ADR 022** carries a note that 025 supersedes its `#error` and its phase note; nothing
    else in it was edited. `.emlang.yaml` says in its comment that the build reads it.
15. **Rules R3 to R6 are not implemented as emission**, only R1, R2 and the type table: the
    records are not generated yet. R3 is implemented once, as the expectation of the
    conformance test.

## 9. Where DESIGN.md, the proposal or the library turned out wrong or unworkable

For the library (its builder is gone), exactly:

1. **"A document that does not parse throws `FormatException` with the line" is not true of a
   YAML syntax error.** The message is `yaml parse error: While scanning a plain scalar value,
   found invalid mapping.`, with no position; the CLI prints it that way too. The position is
   on the wrapped `YamlException` (`InnerException.Start`), which is where `SpecReading` takes
   it, naming `YamlDotNet.Core.YamlException`. Change: throw one exception type of the library
   that carries `Line` and `Column` for every refusal (`EmSyntaxException : FormatException`),
   and put the position in the message.
2. **The reader of `.emlang.yaml` is in `Emlang.Cli/Program.cs`** (`LoadConfig`), so a second
   consumer of the linter has to copy it. Change: `Emlang.Linting.LintConfig.Parse(text)` in
   the library, used by the CLI; then `LintConfig.cs` here is deleted.
3. **`EmSpec.Of` throws for a lifecycle key on the wrong element, and `Linter.Lint` reports the
   same thing as a finding.** One fact on two channels: a consumer has to lint first and catch
   afterwards (E2 notes "the model has no findings channel"). Change: never throw from
   `EmSpec.Of` on a document `EmAst.Parse` accepted.
4. **Two types are called `EmElement`**: `Emlang.EmElement` (the model) and
   `Emlang.Linting.EmElement` (the syntax). Inside any `Emlang.*` namespace the bare name is
   the model's, whatever the `using`s say, so a generator needs an alias for the other. Change:
   rename the syntax node.
5. **A misspelled type name at its only use is two findings**: `em-type-unknown` on the prop
   and `em-type-unused` on the declaration (seen with `LotRound`). E2 kept `EmUnknownType` "so
   that one missing declaration is one finding". Change: no `em-type-unused` while the
   document has an `em-type-unknown`.
6. **Identity props are found by suffix.** "Ends in `Id` or `Ids`" was harmless on a state
   element with 7 props. Typed in full, `packId`, `questionPackId` and `winnerIds` are tags of
   the model by that rule, and an event that carried only `winnerIds` would satisfy
   `em-fold-untagged-event` (read off the dialect text, not tried). Change: say which props
   identify.
7. **The dialect text lags DESIGN's amendment 2**: "What a generator derives" still says an
   event with no `enters:` "is left to the body". The application pins its phase.
8. **`em fmt` sorts the props of an element** (E2's open point). I did not run it on the
   specs: it would reorder constructor parameters and break the equality contract.

For the proposal and the design:

9. **"A card value above zero" (K2, section 9) and the range it implies are false of the
   catalog** (section 4). The proposal's 1.5 lists four ranges that "need nothing else"; all
   four held. The fifth, which the design asked step 2a to settle the overflow with, did not.
10. **A range cannot say that a list is not empty**, so the empty deck is not settled by 2a,
    as the brief hoped it might be.
11. **The proposal's counts**: "22 record definitions and 1 enum" is 24 and 6 as declared (it
    counts the catalog row as a rename and the five noted enums as existing). Its claim that
    R3 reproduces the kind of every hand-written record is now a passing test.
12. **Nothing in DESIGN says what a build does with a lint warning**, and the brief asked.
    The answer here makes a CLI's configuration file a build input, which no text foresaw.

## 10. What I could not do, or did not

- **Records and the state are not generated** (step 2b), and no invariant, `derived:` or
  random-history test exists: not mine.
- **The two throws remain** (section 4), and the card with -6 is untouched.
- **`LintConfig` duplicates the CLI's reader**, and the `.emlang.yaml` item is written six
  times, once a project.
- **An unreadable spec cascades**: one `EM0001` and 39 errors of the compiler after it. I
  found no way to emit less without emitting something false.
- **Not checked**: the generators' incremental caching in an editor (the pipeline value is a
  record struct of strings and an `EmitTarget`, which compare by value); CI (`ci.yml` was not
  run, and it needs the 0.9.2 packages in `local-nuget/`); anything in a browser.
- **`em fmt`** was not run on the specs (item 8 above).
- **Stale text I left**: the header comments of the three specs that say "emlang has no
  `state` element"; the comment in `NuGet.config`; `docs/adr/016` to `018`, which describe the
  old readers and are history. `specs/CLAUDE.md` still calls `fmt` not ported.
- **The copy was not merged back**: the lead does that. The web project is being edited
  elsewhere; my one edit there is the version number.

## 11. For the article

Replacing three readers and retyping 281 props changed not one byte of 5 731 generated lines,
and that was the cheap part: the emitters had always been separate from the readers, so the
contract held on the first build. Typing found nothing wrong in any of the 173 scenarios,
because they had been compiled as C# for months and the C# compiler had been their type
checker all along; what it found was in the places nobody compiled, the comments, where a
state had three props fewer than the code and an index started at a value the document never
mentioned. What a reader would not expect about making a generator read through the linter is
that the generator gets shorter and stricter at once: 227 lines of its own lifecycle rules
went, and it gained errors it never had, a value outside a law, a prop a test pins and no
element declares, without a line written for them. The other thing is where the build ends
up: the configuration file of a command-line tool became a build input, and a lint warning
became something `TreatWarningsAsErrors` has an opinion on. And the one range I was told the
domain justified, that a card value is never negative, passed the linter and every test and
was false of one card in 3 955: the linter checks the document against itself, and the law
was about a catalog it has never seen.
