# K9. The records and the state are generated from `types:` (step 2b); the generator on Emlang 0.9.3

2026-12-21. Working copy `C:\code\GitHub\kvissig-work`. Nothing committed, nothing written
outside the copy. Every number below was measured in the copy; where something was read off
code or a file and not run, it says so. Logs and dumps: `out/k9/`.

**Part A in one paragraph.** The enums and records of `types:`, the state record and the
view records are generated from the spec into `obj/` (`Types.g.cs`, `State.g.cs`,
`Views.g.cs`; 275 lines for the three games) by one emitter of 171 lines. 54 hand-written
declarations are gone (6 enums, 22 records, the stored half of 3 states, 23 views): the nine
hand-written files that held them went from 1 539 lines to 1 035. `TypesConformanceTests` (306
lines, 23 cases of reflection) is deleted; what it held that generation does not make
impossible is a text test of 13 cases. The public surface of the three Domain assemblies is
what it was, but for three differences listed in section 4. The web project, its tests, the
tools and the probes compile and run unchanged.

**Part B in one paragraph.** The generator and its tests are on `Emlang 0.9.3`. The four
breaking changes cost 4 renamed lines, one deleted file of 44 lines, one deleted `catch` and
one changed test expectation; the first build after the edits compiled. All 27 generated
files of the six consuming projects are byte-identical before and after the bump (10 881
lines). `EM0001` to `EM0004` appear on the line of the spec. No project resolves a 0.9.2
package any more.

**Tests.** `dotnet test MerEllerMindre.slnx -m:1`: 943 before, **972 passed, 0 failed, 0
skipped** after part A. The final run, on the tree after part B, with the five other seeds:
section 7.

## 1. Files changed

Lines are `wc -l`. "Before" is the snapshot taken before the first edit (`out/k9/before.tar`).
36 files differ from it, this one not counted: 4 new, 2 deleted, 30 changed.

| File | Before | After | What |
| --- | ---: | ---: | --- |
| `src/Emlang.Generators/CodeGen/TypesEmitter.cs` | new | 171 | A: the emitter (enums, records, the state, views) |
| `src/Emlang.Generators/EmlangRecordsGenerator.cs` | 131 | 138 | A: three more sources a Domain project. B: two names |
| `src/Emlang.Generators/CodeGen/SpecReading.cs` | 112 | 145 | A: `EM0004` for a default on `phase`; a crash of the library is `EM0001`. B: `EmSyntaxException`, no second `catch`, the ignored rules through the library |
| `src/Emlang.Generators/CodeGen/LintConfig.cs` | 44 | deleted | B: the library reads its linter's configuration |
| `src/Emlang.Generators/CodeGen/HistoryDraws.cs` | 253 | 254 | A: builds a record by `TypesEmitter.IsPositional`, not by its own half of the rule |
| `src/Emlang.Generators/CodeGen/TestsEmitter.cs` | 403 | 402 | A: `Quote` is internal. B: `EmNode`, the alias is gone |
| `src/Emlang.Generators/CodeGen/HistoriesEmitter.cs` | 261 | 261 | B: one emitted comment no longer names a library version |
| `src/Emlang.Generators/Emlang.Generators.csproj` | 48 | 48 | B: `Emlang` 0.9.3 |
| `src/Blindbudet.Domain/State.cs` | 110 | 49 | A: `partial record AuctionState`: 9 derived members |
| `src/Blindbudet.Domain/Projections.cs` | 138 | 73 | A: the static class `Projections`: 7 projections |
| `src/Blindbudet.Domain/Lots.cs` | 193 | 186 | A: `AuctionPack` (+ `Row`), the CSV parser |
| `src/MerEllerMindre.Domain/State.cs` | 138 | 56 | A: `partial record GameState`: 10 derived members |
| `src/MerEllerMindre.Domain/Projections.cs` | 202 | 105 | A: 9 projections |
| `src/MerEllerMindre.Domain/Questions.cs` | 234 | 216 | A: `QuestionPack` (+ `Row`), the CSV parser |
| `src/TankTillTusen.Domain/State.cs` | 134 | 75 | A: `partial record TankState`: 13 derived members |
| `src/TankTillTusen.Domain/Projections.cs` | 137 | 71 | A: 7 projections |
| `src/TankTillTusen.Domain/Puzzles.cs` | 253 | 204 | A: `SolutionValidator`, `Solver`, `PuzzleGenerator` |
| `src/Emlang.Generators.Tests/TypesConformanceTests.cs` | 306 | deleted | A: section 5 |
| `src/Emlang.Generators.Tests/TypesEmitterTests.cs` | new | 451 | A: the emitted text, construct by construct (36 cases) |
| `src/Emlang.Generators.Tests/HandWrittenPartsTests.cs` | new | 169 | A: what generation does not make impossible (13 cases) |
| `src/Emlang.Generators.Tests/SpecReadingTests.cs` | 228 | 280 | A: +2 cases. B: the YAML error with its exact line and column |
| `src/Emlang.Generators.Tests/GeneratorTests.cs` | 189 | 204 | A: seven files a Domain project, +1 case |
| `src/Emlang.Generators.Tests/CSharpTests.cs` | 88 | 87 | B: no file of the generator names a YAML reader |
| `src/Emlang.Generators.Tests/Fixture.cs` | 66 | 71 | A: the hand-written sources of a Domain project, as text |
| `src/Emlang.Generators.Tests/HistoriesEmitterTests.cs` | 438 | 438 | B: a comment |
| `src/Emlang.Generators.Tests/Emlang.Generators.Tests.csproj` | 58 | 58 | A: the three Domain `ProjectReference`s are gone, the Domain sources are linked as text, the linked folders are emptied before a build. B: `Emlang` 0.9.3 |
| `specs/*.em.yaml` (3) | 1 390, 1 802, 1 542 | +2 each | A: two comment lines in the header |
| `specs/CLAUDE.md` | 587 | 617 | "Types": what is generated and what stays; the xm tool; `em fmt` is ported |
| `CLAUDE.md` | 217 | 246 | "Domain Structure", "Workflow", the generator and xm bullets |
| `docs/adr/030-records-and-state-generated-from-types.md` | new | 118 | A: the decision record |
| `docs/adr/025-one-reader-typed-specs.md` | 161 | 184 | A: a note that 030 supersedes one paragraph. B: an amendment (the generator on 0.9.3) |
| `docs/adr/README.md`, `docs/adr/027-...md` | 38, 225 | 39, 225 | the row of 030; one sentence about the generator's version |
| `NuGet.config` | 10 | 11 | B: the comment named 0.5.0 and 0.6.1 |

For the lead, copying back: two files are DELETED (`TypesConformanceTests.cs`,
`CodeGen/LintConfig.cs`); the three specs differ by two comment lines each.

**The emitter**: `TypesEmitter.cs`, 171 lines (68 of them the three entry points and the
rules, the rest the text of an enum, a record, a state and a literal). **The generator**:
2 976 lines of C# in 20 files before, 3 187 in 21 after part A, 3 143 in 20 after part B. Its
tests: 2 991 lines in 18 files before, 3 376 in 19 after.

**The nine hand-written files: 1 539 lines before, 1 035 after (504 fewer).**

| File | Before | After | Removed | What the file still holds |
| --- | ---: | ---: | ---: | --- |
| BB `State.cs` | 110 | 49 | 61 | The other part of `AuctionState`: `PendingBidPlayerIds`, `AllBidsIn`, `InDeck`, `IsCurrent`, `IsPlayer`, `IsResolved`, `CurrentLotResolved`, `HasNextLot`, `TotalScore` |
| BB `Projections.cs` | 138 | 73 | 65 | `Roster`, `LotCard`, `BidProgress`, `OutstandingBids`, `RoundScores`, `AuctionProgress`, `Scoreboard`, the private `RunningTotal` |
| BB `Lots.cs` | 193 | 186 | 7 | `AuctionPack` with `LotCount` and `Row`; `AuctionPackCsvParser` |
| MEM `State.cs` | 138 | 56 | 82 | The other part of `GameState`: `PendingDirectionPlayerIds`, `AllDirectionsIn`, `DirectionRevealed`, `PendingDifferencePlayerIds`, `AllDifferencesIn`, `InDeck`, `IsCurrent`, `CurrentQuestionScored`, `HasNextQuestion`, `TotalScore` |
| MEM `Projections.cs` | 202 | 105 | 97 | 9 projections and `RunningTotal` |
| MEM `Questions.cs` | 234 | 216 | 18 | `QuestionPack` with `QuestionCount` and `Row`; `QuestionPackCsvParser` |
| TTT `State.cs` | 134 | 75 | 59 | The other part of `TankState`: `PendingPlayerIds`, `AllSolutionsIn`, `Deadline`, `DeadlinePassed`, `ReadyToScore`, `InDeck`, `IsCurrent`, `IsPlayer`, `IsScored`, `CurrentRoundScored`, `HasNextPuzzle`, `TotalScore`, `SolutionReplays` |
| TTT `Projections.cs` | 137 | 71 | 66 | 7 projections and `RunningTotal` |
| TTT `Puzzles.cs` | 253 | 204 | 49 | `SolutionValidator`, `Solver`, `PuzzleGenerator` |

Only the three states have a hand-written part. Every other generated record is `partial`
and nobody has written its other half.

**What is generated in their place** (`-p:EmitCompilerGeneratedFiles=true`):

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen | Sum |
| --- | ---: | ---: | ---: | ---: |
| `Types.g.cs` | 37 | 48 | 54 | 139 |
| `State.g.cs` | 23 | 23 | 22 | 68 |
| `Views.g.cs` | 22 | 26 | 20 | 68 |
| Sum | 82 | 97 | 96 | 275 |
| Enums | 1 | 2 | 3 | 6 |
| Records of `types:` | 7 | 9 | 8 | 24 |
| of which nominal | 1 | 1 | 1 | 3 |
| View records | 8 | 10 | 7 | 25 |

## 2. The table of A1: every enum and record, generated or hand-written

**Everything `types:` declares is generated, and so is everything an `s:` or a `v:` element
declares.** No declaration is left hand-written.

| Spec | Declared | C# | Decision | Was hand-written in |
| --- | --- | --- | --- | --- |
| BB | `AuctionPhase` | enum, `NotCreated` first | generated | `State.cs` |
| BB | `Player`, `ScoreboardEntry` | positional | generated | `State.cs` |
| BB | `Lot` | positional | generated; the parser that builds it stays | `Lots.cs` |
| BB | `PackRow` | positional | generated | **nowhere** (finding 1) |
| BB | `PlayerProfit`, `OutstandingBid` | positional | generated | `Projections.cs` |
| BB | `LotRound` | nominal (`= {}`, `= []`) | generated | `State.cs` |
| BB | `s: Game` | `AuctionState`, nominal, `Initial` | generated; 9 derived members hand-written | `State.cs` |
| BB | 8 views with props | `PackCatalogView` (new), `RosterView`, `LotCardView`, `BidProgressView`, `OutstandingBidsView`, `RoundScoresView`, `AuctionProgressView`, `ScoreboardView` | generated | `Projections.cs` (7 of them) |
| MEM | `GamePhase`, `Direction` | enums | generated | `State.cs` |
| MEM | `Player`, `ScoreboardEntry`, `PlayerScore` | positional | generated | `State.cs` |
| MEM | `PackRow` | positional | generated | **nowhere** |
| MEM | `Question` | positional, `string? Source = null` last | generated; the parser stays | `Questions.cs` |
| MEM | `PlayerDirectionResult`, `OutstandingDirection`, `OutstandingDifference` | positional | generated | `Projections.cs` |
| MEM | `QuestionRound` | nominal | generated | `State.cs` |
| MEM | `s: Game` | `GameState` | generated; 10 derived members hand-written | `State.cs` |
| MEM | 10 views with props | `PackCatalogView` (new) and 9 more | generated | `Projections.cs` (9) |
| TTT | `TankPhase` | enum, `NotCreated` first | generated | `State.cs` |
| TTT | `Difficulty`, `Operator` | enums | generated | `Puzzles.cs` |
| TTT | `Player`, `ScoreboardEntry` | positional | generated | `State.cs` |
| TTT | `Step`, `Solution`, `Puzzle` | positional | generated | `Puzzles.cs` |
| TTT | `PlayerResult`, `OutstandingSolution` | positional, the optional passed like any field | generated | `Projections.cs` |
| TTT | `PuzzleRound` | nominal | generated | `State.cs` |
| TTT | `s: Game` | `TankState` | generated; 13 derived members hand-written | `State.cs` |
| TTT | 7 views with props | `RosterView`, `PuzzleView`, `SolutionProgressView`, `OutstandingSolutionsView`, `RoundScoresView`, `GameProgressView`, `ScoreboardView` | generated | `Projections.cs` (7) |
| TTT | `v: Difficulty catalog` (no props) | no record | nothing to hold | nowhere |

**Hand-written, and why** (what a declaration cannot say):

| What | Why |
| --- | --- |
| 32 derived members of the three states (9, 10, 13) | Functions. `derived:` names the 4 an invariant reads (`totalScore` three times, `solutionReplays`); the other 28 are on no key of the document, only in its comments |
| 23 projections | How a view is read off the state |
| `AuctionPack`, `QuestionPack`, their parsers, `Row` | Reference data of the context, on no element of the document |
| `SolutionValidator`, `Solver`, `PuzzleGenerator`, `QuestionChecks`, `QuestionSelection` | Functions |
| The bodies, the context records, the three `Result` unions, the constants | As before this step |

**The rules of the emitter** (ADR 030 has them as a table): names and types as for commands
and events; an enum is its cases, the phase enum with `NotCreated` first; a record is
positional when every default is a C# constant and the defaulted fields come last, nominal
otherwise (`required` where there is no default); the state is nominal, nothing required,
every prop at its written default or at the zero of its type, the phase at the sentinel,
`Initial`; a view with props is `<ProjectionMethod>View`; every record is `partial`.

## 3. Findings of A1

**No hand-written record had an extra member, a different default, a different order or an
optional parameter the spec did not say.** K4's conformance test had forced all of that into
the spec already (`Question.source`, the three `= -1`, the eight state props). The first
build with the declarations generated and the hand-written ones deleted compiled, the web
project included. What the step did find:

1. **`PackRow` is declared in two specs and no Domain held it.** K4 named it for the row of
   the Pack catalog view; the web shell has its own (`AuctionPackVm`, `PackVm`). "Every record
   of `types:`" makes it a type of the Domain, and `v: Pack catalog` (it has a prop) makes
   `PackCatalogView` one. Done: both are generated; `AuctionPack.Row` and `QuestionPack.Row`
   build the row with named arguments, so that a field the pack cannot supply is a compile
   error (it was an assertion of the conformance test). The web shell is untouched and still
   builds its own row: the lead's or the owner's to change.
2. **The library crashes on an enum case as the default of a record field.**
   `colour: Colour = red` in a record of `types:` is a `NullReferenceException` in
   `TypeAnalysis.ValueOf` (`Linting/Types.cs:317`, called from `ReadFields`): `em lint` dies
   with a stack trace, in 0.9.2 and in 0.9.3, whether the enum is declared before or after
   the record. The same default on a state prop reads fine; `Colour? = none` on a record field
   too. No game spec has one; I met it writing the emitter's test document. Done: the
   generator reports anything the library throws that is not its own refusal as `EM0001` with
   what was thrown (a dead generator says CS8785 and a hundred errors about missing types); a
   test pins the crash and says what to delete the day it is fixed; the emitter's `Enum.Case`
   default is tested on fields built by hand. Not done: the library.
   Repro: `types:` with `Colour: red | blue` and `R: { a: string }` plus the block-style field
   `b: Colour = red`, one view `rs: R[]`; `em lint`.
3. **The linter takes a default on the `phase` prop** (`phase: AuctionPhase = started`: `OK`).
   The empty state is `absent`, which is no value of the enum, and the generated state starts
   at the sentinel; a written default would be a second, different start. Done: `EM0004`, on
   the line of the prop. It belongs in the linter (`em-type-default`).
4. **A partial record's members are ordered by file, and generated files come last.** The
   props of a state used to be declared before its derived members; now the hand-written part
   comes first. Reflection sees the order, and so does `ToString()`: `AuctionState {
   CurrentLotResolved = False, HasNextLot = False, GameId = ... }` where it began with
   `GameId`. Nothing reads either (searched: no `ToString()` of a state in `src`, no
   serializer of one; the history test has its own printer). Accepted and listed.
5. **The history test had its own copy of half the record rule** (`HistoryDraws.Record`:
   nominal when a default is `[]` or `{}`). A record whose default does not come last would
   have been built by position and declared nominal. Done: it asks `TypesEmitter.IsPositional`.
6. **`partial` is a door.** A derived member needs it; a hand-written init-only property in
   the same part would be state the spec does not declare, and nothing of the compiler
   objects. That is the one half of the conformance test generation does not replace.
   Done: `HandWrittenPartsTests` (section 5).
7. **Generating a view's record does not make its projection return it.** Also held by
   `HandWrittenPartsTests`: a public method of `Projections` per view the state is projected
   into, returning that view's record, and no other public method.
8. **The XML doc comments of the records are gone.** A YAML comment is not in the parsed
   model. The specs carry a comment above every type (K4); the C# has none.
9. **Two instructions had been false for a while.** `CLAUDE.md` "Workflow" step 4 ("Implement
   GWT from `?TestName?` blocks") since ADR 017; `specs/CLAUDE.md` "`fmt` is not ported"
   since the .NET CLI got `fmt`. Both rewritten.

## 4. The equality contract

`out/k9/surface.cs` dumps, by reflection and in metadata order, every exported type of the
three Domain assemblies with its base types, attributes, constructors (parameters in order,
with defaults), properties (accessors, `required`, nullability), methods and enum members,
and what `Initial` prints. Before: 200 types, 3 009 lines. After: 204 types, 3 075 lines.
`diff` of the two (`out/k9/surface.diff`, 97 lines) is exactly this:

| # | Difference | Lines | Why |
| ---: | --- | ---: | --- |
| 1 | `record Blindbudet.Domain.PackRow`, `record MerEllerMindre.Domain.PackRow` | +32 | Finding 1: the spec declares the type |
| 2 | `record Blindbudet.Domain.PackCatalogView`, `record MerEllerMindre.Domain.PackCatalogView` | +32 | Finding 1: the view has a prop |
| 3 | `AuctionPack.Row`, `QuestionPack.Row` | +2 | Finding 1: the row is read off the pack at compile time |
| 4 | In each state its two computed properties (`CurrentLotResolved`, `HasNextLot`; `CurrentQuestionScored`, `HasNextQuestion`; `CurrentRoundScored`, `HasNextPuzzle`) stand before the props, and `Initial.ToString()` prints them first | 3 x (2 lines moved, 1 changed) | Finding 4 |

Nothing else: no type gone, no member gone, no parameter, default, nullability, accessor,
`required` or base type changed. `partial` is not in metadata. The 21 positional records keep
their constructor, `Deconstruct` and `init` properties; the 3 nominal ones keep `required` on
the one member that had it; the 3 states have nothing `required` and the same `Initial`.

**Outside the three Domain projects nothing had to change.** `src/MerEllerMindre.Web`, its
262 tests, `tools/pack.cs` and the three probes compile and run as they were (section 7).
The one project that changed beside the generator is the generator's test project, which lost
its references to the Domain assemblies.

## 5. `TypesConformanceTests`: what it held, and what became of each assertion

8 test methods, 23 cases, 306 lines, by reflection over the three Domain assemblies.

| Method (cases) | Held | Now |
| --- | --- | --- |
| `Every_enum_of_types_is_the_hand_written_enum_case_for_case` (3) | cases, order, `NotCreated` first on the phase enum | Impossible to break: the enum is generated. The rule is pinned as text |
| `Every_record_of_types_is_the_hand_written_record_field_for_field` (3) | fields, order, types, defaults, kind | Impossible, with one half left: that the record holds NOTHING ELSE. `HandWrittenPartsTests.The_hand_written_part_of_a_generated_record_stores_nothing` |
| `A_pack_row_is_read_off_the_pack` (2) | the Domain has no `PackRow`; every field of the row is a member of the pack | The first half is reversed (finding 1). The second is a compile error now: `AuctionPack.Row`, `QuestionPack.Row` |
| `The_state_element_is_the_hand_written_state_prop_for_prop` (3) | props, order, types, nothing `required` | Impossible, with the same half left as for records: the same test |
| `The_empty_state_holds_the_written_default_or_the_zero_of_each_prop` (3) | what `Initial` holds | Generated by rule. The rule is pinned as text for a state prop of every type, and compiled |
| `The_current_index_starts_at_minus_one_in_the_document_as_in_the_code` (3) | the document says `= -1` | **Kept, smaller**: `TypesEmitterTests.The_current_index_of_each_game_starts_at_minus_one` pins the generated line. It guards the document, which generation cannot |
| `Every_view_is_the_hand_written_record_of_its_projection_prop_for_prop` (3) | the view record; `Projections.X` returns it | The record: impossible. The return type: **kept, stronger**: `HandWrittenPartsTests.Every_projection_returns_the_generated_record_of_its_view` (the old assertion was `GetMethod(...)?.ReturnType`, silent for a missing method) |
| `A_web_only_view_has_no_projection_in_the_domain` (3) | no record for the catalog views | Reversed for `Pack catalog` (finding 1); `Difficulty catalog` has no props and gets none, pinned |

Kept as a smaller test: 13 cases in `HandWrittenPartsTests` (stores nothing 3, projections 3,
the state has its hand-written part 3, every `derived:` prop has its member 3, the reading
itself 1) and 3 in `TypesEmitterTests` (the index). They read the hand-written sources as
text (Roslyn syntax, no compilation), which is why the generator's tests no longer reference
a Domain assembly.

What replaces "the two texts agree" is the compiler: a hand-written enum of a declared name is
CS0101, a record that is not `partial` is CS0260, a `partial` one with parameters is CS8863,
a member of a declared name in the other part is CS0102 (6 cases of `TypesEmitterTests`
compile exactly that and expect the error).

## 6. Part B: the generator on Emlang 0.9.3

**The breaking changes met, and what each cost.**

| Change in 0.9.3 | Where it hit | Cost |
| --- | --- | --- |
| The syntax node `Emlang.Linting.EmElement` is `EmNode` | `TestsEmitter.cs`: the alias `using Step = Emlang.Linting.EmElement;` and three parameters | 1 line deleted, 3 renamed. No test named the type |
| `EmSpec.Of` never throws on a document `EmAst.Parse` accepted | `SpecReading`: the second `try`/`catch` around `EmSpec.Of` | 9 lines deleted. No test relied on the exception: the three that give a misplaced or unknown key expect the refusal of `EmAst.Parse` or the linter's finding, as before |
| `EmSyntaxException : FormatException` with `Line` and `Column`, for a YAML error too | `SpecReading.Unreadable`: it asked the wrapped `YamlDotNet.Core.YamlException` for the position, and read "at line N" out of a message with a regex | Both gone (11 lines, one `using`). One test expectation changed: the message is now `yaml parse error at line 176, column 23: ...`, and the test pins the exact line and column where it allowed a range of three lines |
| `LintConfig.Parse` lives in the library | `CodeGen/LintConfig.cs` | The file is deleted (44 lines). `SpecReading.IgnoredRules` (12 lines) keeps the generator's rule around it: no configuration, or one that cannot be read, ignores nothing. Six call sites renamed. The one-reader test went from "one file names a YAML reader" to "no file does" |
| `em fmt` keeps prop order | nothing | The cheat-sheet says it; `em fmt` was not run on the specs |
| No `em-type-unused` beside an `em-type-unknown`; the additive API | nothing | |

The first build after the edits: 0 errors. Not one emitter changed.

**Byte identity.** `rm -rf src/*/obj/Debug/net11.0/generated`, then `dotnet build
MerEllerMindre.slnx -m:1 --no-incremental -p:EmitCompilerGeneratedFiles=true`, once on the
tree after part A (`out/k9/gen-before-bump/`) and once after the bump
(`out/k9/gen-after-bump/`). `diff -r`: no difference. **27 of 27 files, 10 881 lines**: seven
per Domain project (`Commands`, `Events`, `Errors`, `Decider`, `Types`, `State`, `Views`),
two per tests project (`SpecTests`, `Histories`). One thing was moved out of the way first,
and it belongs to part A's side of the comparison: `Histories.g.cs` carried the comment
"(Emlang 0.9.2 parses `invariants:` and `derived:` only)"; it says "(it has ...)" now, so that
no generated text names a library version.

**The four compiler errors**, each on a scratch edit of `specs/blindbudet.em.yaml` (or of
`.emlang.yaml`), `dotnet build src/Blindbudet.Domain -m:1`, then restored and compared byte for
byte with `cmp` (logs: `out/k9/breaks/`). The trailing `[...csproj]` is cut.

```text
EM0001  - c: OpenAuction: [                                   55 errors (this one, 39 CS0246, 15 CS0759: nothing is generated)
C:\code\GitHub\kvissig-work\specs\blindbudet.em.yaml(176,23): error EM0001: yaml parse error at line 176, column 23: While scanning a plain scalar value, found invalid mapping.

EM0002  lots: Lott[]                                          2 errors (this one, and the CS0246 of the name the spec named)
C:\code\GitHub\kvissig-work\specs\blindbudet.em.yaml(191,11): error EM0002: em-type-unknown: prop 'lots' of event 'AuctionOpened' names the type 'Lott', which `types:` does not declare

EM0003  .emlang.yaml ignoring nothing                         8 errors (warnings, and the Domain projects treat warnings as errors)
C:\code\GitHub\kvissig-work\specs\blindbudet.em.yaml(149,7): error EM0003: em-view-prop-untraced: view 'Pack catalog' prop 'packs' is asserted in no projection test

EM0004  phase: AuctionPhase = lobby                           1 error
C:\code\GitHub\kvissig-work\specs\blindbudet.em.yaml(1204,11): error EM0004: the `phase` prop has the default `lobby`: the empty state is the model in `absent`, which is no value of the phase enum, and the generated state starts at the sentinel of that position
```

The YAML error now stands on the line and column of the fault itself, from the library; with
0.9.2 the position came from the YAML reader's exception and the message had none.

**Can the 0.9.2 packages go? Yes, all four.** Read off files, not tried by removing them (I
do not touch `local-nuget/`):

- No project file names 0.9.2: the generator and its tests take `Emlang 0.9.3`, the web
  project `Xmlang 0.9.3`.
- No `obj/project.assets.json` of the ten projects names `Emlang/0.9.2` or `Xmlang/0.9.2`
  after the restore of the bump; four name 0.9.3 (the generator, its tests, the web project,
  its tests).
- `Xmlang.0.9.3.nupkg` depends on `Emlang 0.9.3` (its nuspec), so the web project's restore
  needs no 0.9.2 either.
- `Emlang.Cli.0.9.2` and `Xmlang.Cli.0.9.2` are tools; nothing in the repository installs
  them (the two workflows under `.github/` name neither a tool nor a version). The `em` and
  `xm` on PATH are installs of 0.9.2 and do not need their package to run; they should be
  reinstalled from the 0.9.3 packages, since `xm` 0.9.2 refuses the three xm documents.

What still says "0.9.2" in the repository is history: one sentence of `docs/adr/028` (the
version in which a key appeared), `BOARD.md`, `docs/analysis/` and `prototypes/`. No source,
project, configuration or instruction file does (searched after the bump).

## 7. Tests, lint, code health, the probes

`dotnet test MerEllerMindre.slnx -m:1`:

| Project | Before | After part A | Final (after part B) |
| --- | ---: | ---: | ---: |
| Blindbudet.Domain.Tests | 86 | 86 | 86 |
| MerEllerMindre.Domain.Tests | 156 | 156 | 156 |
| TankTillTusen.Domain.Tests | 115 | 115 | 115 |
| MerEllerMindre.Web.Tests | 262 | 262 | 262 |
| Emlang.Generators.Tests | 324 | 353 | 353 |
| **Total** | **943** | **972** | **972 passed, 0 failed, 0 skipped** |

Generator tests: 23 removed (`TypesConformanceTests`), 52 added (`TypesEmitterTests` 36,
`HandWrittenPartsTests` 13, `SpecReadingTests` 2, `GeneratorTests` 1). Part B renamed one
test and changed one expectation; it added and removed none. No test is skipped and no
assertion was weakened: the one changed expectation is stricter than it was.

The final run built with 0 warnings and 0 errors.

- **Five other seeds of the day** (`EM_TODAY=20261222` to `20261226`, the whole suite each
  time, on the binaries of the final run): 972 of 972 five times, 0 failed, 0 skipped.
- **Lint** (`out/tools/em lint`, 0.9.3): `OK (no issues found)` three times. `out/tools/xm
  lint` on the three xm documents: 0 errors, 2 warnings, 1 info each, as before.
- **Code health**: `CLAUDE_PROJECT_DIR=<copy> bash .claude/hooks/codehealth.sh --changed <
  /dev/null`: exit 0, after part A and after part B. The nine changed files in its scope: the
  three `Projections.cs` 10.0; `State.cs` 10.0, 10.0 and 9.68 (TTT); `Lots.cs` 9.66,
  `Questions.cs` 9.66, `Puzzles.cs` 9.53. For information, outside the gate: `TypesEmitter.cs`
  9.68, `SpecReading.cs` 9.68.
- **Architecture**: `bash .claude/hooks/arch-fitness.sh < /dev/null`: exit 0, twice. It runs in
  a copy: the tests find the repository root from their own file.
- **The surface** was dumped again on the final tree: the same 97 lines of difference as
  after part A (`cmp` of the two diffs).
- **Probes**, compared with `cmp` against their output before the first edit: identical, after
  part A and on the final tree. `fuzz.cs`: "10000 histories of up to 40 commands: 49173
  accepted, 350827 rejected, 10000 histories with nothing to report". `predicted.cs` (36
  lines): no row observes a throw; its last line is "X-TTT9 | Tänk Till Tusen SubmitSolution
  on round 0 of a game opened on a set with no puzzles | predicted: not mentioned | observed:
  not reachable: OpenLobby rejected: PuzzleSetEmpty". `edge.cs` (15 lines) and the report of
  `tools/pack.cs`: identical too.

## 8. Decisions the design did not settle

1. **Three files**, `Types.g.cs`, `State.g.cs`, `Views.g.cs`, named after what a person used
   to keep in `State.cs` and `Projections.cs`. Enums stand before records in `Types.g.cs`:
   the library gives two lists, and how a document interleaved them is not in the model.
2. **View records are generated**, for every view that has props, the two catalogs included.
   It made the projection code shorter and changed no line of a projection.
3. **`PackRow` is generated, and the pack says its row** (`Row`, hand-written, named
   arguments), instead of keeping a reflection test that the row can be read off the pack.
4. **The record rule is the proposal's R3 in full**: a default that does not come last makes
   a record nominal too. K4's test and K5's history test had implemented the `[]`/`{}` half.
5. **A written default is written** (`= null`, `= false`), also where C# would give the same
   value; a zero that is not written in the spec is emitted only where C# would start at null
   (a string, a list, a map).
6. **The phase starts at the sentinel**, and a default on it is `EM0004`.
7. **What the library throws that is not its refusal is `EM0001`**, not a crashed generator.
8. **Derived members are not declared by the generator.** A generated `partial` method would
   make a missing body CS8795; it needs parameter names that a signature (`Guid -> int`) does
   not carry, and a differing name is a warning the Domain projects treat as an error. A
   derived prop stays held by name: the generated predicate that reads it does not compile
   without it, and `HandWrittenPartsTests` looks for the member.
9. **Commands and events are not made `partial`.** R6 ("every generated record is partial")
   is read as: the records of `types:`, the state and the views. Nobody needs the other half
   of a command, and changing `Commands.g.cs` would have changed 9 generated files for nothing.
10. **The doc comments are dropped**, not kept on a hand-written other half (the proposal
    offered both): a second declaration written only to carry a comment is a hand-written
    declaration again.
11. **A view prop marked `(@param)`** is a field of the record like any other. No spec has one.
12. **The remaining test reads sources as text**, in the generator's test project, with the
    Domain sources linked as content. Linked content is copied by timestamp and never
    removed, so a deleted source lingers in `bin/` (here: `LintConfig.cs`, which the
    one-reader test would then find): the test project empties the linked folders before a
    build (`ForgetLinkedSources`).
13. **Part B has no ADR of its own**: an amendment to ADR 025, whose decision it completes.
14. **The five other seeds were run with `--no-build`** on the binaries of the final run: the
    seed is read when a test runs.

## 9. Where DESIGN.md, the proposal, the library or the earlier builders' work turned out wrong or unworkable

For the library (its repository belongs to another builder), exactly:

1. **An enum case as the default of a record field crashes `TypeAnalysis`** (finding 2).
   Change: resolve the enums of `types:` before the fields of its records are read, and never
   let `ValueOf` meet a type it cannot look up.
2. **`em-type-default` takes a default on the `phase` prop** (finding 3). Change: refuse it;
   the dialect already says a model in `absent` has no phase.
3. **The syntax of a derived prop carries no parameter names** (`totalScore: Guid -> int`), so
   no generator can declare the member it names. If the owner wants a missing derived body to
   be a compile error like a missing decide body, the signature needs names
   (`totalScore: (playerId: Guid) -> int`).

For the design and the proposal:

4. **DESIGN: "2b ... removes a duplication and finds no defect."** True of the three games.
   Of the toolchain it found three: the crash (1), the default on `phase` (2), and the half
   rule copied into the history test (finding 5).
5. **The proposal's sizes (1.7)**: "`State.cs` goes from 95, 129 and 111 lines to roughly 30,
   45 and 45". Measured: from 110, 138 and 134 to 49, 56 and 75. The files had grown between
   the proposal and this step (the gates of ADR 023 and the invariants added derived members:
   21 then, 32 now), and a derived member with its comment is 3 to 6 lines.
6. **The proposal on views**: "could be generated by the same emitter; nothing here depends
   on it". It could, and something does follow from it that the proposal does not say: the
   record being generated does not tie the projection to it (finding 7).
7. **The proposal on doc comments**: "lost, or kept on the partial half". Keeping them means
   writing the declaration by hand again; they are lost.

For the earlier builders' work:

8. **K4's `Every_view_...` test was silent for a missing projection** (`?.ReturnType`). No
   projection was missing; the replacement is not silent.
9. **K4's and K5's rule for the kind of a record was half of R3** (finding 5).
10. **K4 left `CodeGen/LintConfig.cs` "until the library offers that reader"**, and the
    one-reader test allowed one file to name YamlDotNet. Both are closed by part B.
11. **`specs/CLAUDE.md` and `CLAUDE.md`** described xm as before 0.9.3 and a workflow with a
    step that had not existed since ADR 017 (finding 9).

## 10. What I could not do, or did not

- **The library is not fixed** (items 1 to 3 of section 9). The crash is pinned by a test
  that fails the day it is fixed, with what to delete then.
- **The web shell does not use the generated `PackRow` and `PackCatalogView`.** It was to
  compile unchanged, and it does. `AuctionPackVm` and `PackVm` (which has `IsNew`, a fact of
  the shell) are still built from the pack by the endpoints.
- **Derived members are not declared from `derived:`** (decision 8).
- **The 0.9.2 packages were not removed to prove they can be**: read off the project files,
  the assets files and a nuspec (section 6).
- **Not checked**: CI (`ci.yml` was not run); an editor (what "go to definition" on a
  generated record does, the generators' incremental caching); anything in a browser.
- **`em fmt` was not run on the specs.** It keeps the order of props now, which is the order
  of the generated parameters, so it would be safe; it would still touch three files another
  builder may be editing.
- **Stale text I left**: the header comment of the three specs that says "emlang has no
  `state` element" (K4 left it too); the `DERIVED` comment block inside each state element,
  which restates the hand-written members in the document; `specs/tasks.md` and
  `specs/tank-till-tusen-tasks.md` (historical checklists that name `State.cs` contents).
- **The copy was not merged back**: the lead does that. The three specs changed by two
  comment lines each.

## 11. For the article

The step that generates every record of three games changed 504 hand-written lines and not
one behaviour, and its first build compiled: the equality had been earned one step earlier,
by a conformance test whose only reward was to be deleted. What surprised me is what
generation does not make impossible. A generated record has to be `partial` so that a derived
member can sit beside it, and the same door admits a hand-written property the spec never
declared, so "do the two texts agree" did not disappear, it shrank to "does the hand-written
half store anything", thirteen cases instead of twenty-three and no reflection. The one
defect of the step was not in the games but in the toolchain, and the examples had hidden it:
the first enum case ever written as the default of a record field, in the emitter's own test
document, crashes the linter, because no spec had needed one. And the surface of the three
assemblies changed in a place nobody declared: a record prints its members in file order, and
generated files come last. What a person still writes in the three Domain projects is 2 345
lines in thirteen files and no declaration at all: the bodies of decide and evolve, 32 derived
members, 23 projections, two CSV parsers, a validator, a solver and a puzzle generator.
