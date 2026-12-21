# K10. The application on language version 0.9.4, then 0.9.5; the host sends "next" and "end"; the round results are for everyone

2026-12-21. Working copy `C:\code\GitHub\kvissig-work`. Nothing committed, nothing written
outside the copy (but for the NuGet cache, section 0). Every number below was measured in the
copy; where something was read off a file and not run, it says so. Logs, scripts and the dumps
of generated files: `out/k10/`. STATUS: **complete**.

**In one paragraph.** The generator and its tests are on `Emlang`, the web project on `Xmlang`,
first 0.9.4 (tasks 0 to 6) and at the end 0.9.5 (tasks 7 and 8). The 17 points of the language
builder's list are worked through: 13 done, 4 needed nothing, and 2 of them were wrong as
written. After the move 21 of the 27 generated files were byte-identical to the reference,
the three `SpecTests.g.cs` among them: the generator's own reading of a scenario value and the
library's had agreed on every value of 177 scenarios, and the generator's is deleted. A
derived prop is now declared by the generator, and one without a body is CS8795. The seam of
the random histories has a hook for a second decider. Then two rulings of the owner: the host
sends "next" and "end" in the Event Models too (ADR 031), and the round results are for
everyone. `xm lint` went from 2 warnings per document to none; the one exception in
`Experience.cs` is deleted; a viewer who is nobody is drawn what the resolver resolves at all
26 moments of a game, with nothing pinned. **What did not close: the conformance test still
says 51 rows agree and 6 are pinned**, the same six rows, by a smaller difference that is the
owner's to settle (section 7.4). `dotnet test MerEllerMindre.slnx -m:1`: 972 before,
**995 passed, 0 failed, 0 skipped** at the end.

## 0. Read this before copying files back

- **Copy the 55 changed files and the 2 new ones of section 1. Nothing is to be deleted**: no
  file was removed, everything that went is inside a file.
- **`BOARD.md` is not mine.** It was modified in the copy before my first edit (`git status`
  at the start said so) and I did not touch it.
- **The real repository needs the 0.9.5 packages in `local-nuget/`** (`Emlang.0.9.5.nupkg`,
  `Xmlang.0.9.5.nupkg`; the two `.Cli` packages for the tools). My restores put
  `emlang/0.9.4`, `emlang/0.9.5`, `xmlang/0.9.4` and `xmlang/0.9.5` into the global cache
  (`~/.nuget/packages`): a later repack of 0.9.5 with other content is NOT picked up until
  those folders are deleted.
- **The older packages can go** (section 12): no project file and no `project.assets.json`
  names 0.9.3 or 0.9.4. I did not delete them.
- The `em` and `xm` on PATH are 0.9.2: reinstall them from the 0.9.5 `.Cli` packages. Every
  lint and resolve below was run with `out/tools/em.exe` and `out/tools/xm.exe` (0.9.4 until
  the lead replaced them, 0.9.5 for the final run; `out/tools/em version` says 0.9.5).
- Line endings are kept: `CLAUDE.md`, `docs/adr/README.md` and `NuGet.config` are CRLF, the
  rest LF.
- Not touched: `DESIGN.md`, `REPORT.md`, `proposals/`, the other files of `results/`,
  `prototypes/` (the two probes were run), `local-nuget/`, and the three `HistorySeam.cs`
  (`git diff` on them is empty).
- The file name still says 0.9.4, as the brief named it; the end state is 0.9.5.

## 1. Files changed

`git diff --numstat` against the committed state the copy was made from; lines by `wc -l`.

| File | Before | After | In, out |
| --- | ---: | ---: | --- |
| `NuGet.config` | 11 | 11 | +1 -1 |
| `src/Emlang.Generators/Emlang.Generators.csproj` | 48 | 48 | +1 -1 |
| `src/Emlang.Generators.Tests/Emlang.Generators.Tests.csproj` | 58 | 58 | +1 -1 |
| `src/MerEllerMindre.Web/MerEllerMindre.Web.csproj` | 26 | 26 | +1 -1 |
| `src/Emlang.Generators/CodeGen/TestsEmitter.cs` | 402 | 427 | +115 -90 |
| `src/Emlang.Generators/CodeGen/SpecReading.cs` | 145 | 171 | +38 -12 |
| `src/Emlang.Generators/CodeGen/TypesEmitter.cs` | 171 | 199 | +30 -2 |
| `src/Emlang.Generators/CodeGen/HistoryDraws.cs` | 254 | 286 | +33 -1 |
| `src/Emlang.Generators/CodeGen/HistoryHarness.cs` | 835 | 842 | +9 -2 |
| `src/Emlang.Generators/CodeGen/DeciderEmitter.cs` | 182 | 189 | +11 -4 |
| `src/Emlang.Generators/CodeGen/GuardedModel.cs` | 27 | 32 | +7 -2 |
| `src/Emlang.Generators/CodeGen/HistoryInvariants.cs` | 101 | 100 | +5 -6 |
| `src/Emlang.Generators/CodeGen/HistoryModel.cs` | 87 | 86 | +1 -2 |
| `src/Emlang.Generators/CodeGen/HistoriesEmitter.cs` | 261 | 262 | +1 -0 |
| `src/Emlang.Generators.Tests/SpecReadingTests.cs` | 280 | 361 | +108 -27 |
| `src/Emlang.Generators.Tests/TypesEmitterTests.cs` | 451 | 520 | +103 -34 |
| `src/Emlang.Generators.Tests/TestsEmitterTests.cs` | 157 | 229 | +75 -3 |
| `src/Emlang.Generators.Tests/HistoriesEmitterTests.cs` | 438 | 474 | +42 -6 |
| `src/Emlang.Generators.Tests/LifecycleEmitterTests.cs` | 334 | 358 | +30 -6 |
| `src/Emlang.Generators.Tests/HandWrittenPartsTests.cs` | 169 | 186 | +22 -5 |
| `src/Emlang.Generators.Tests/PredicateEmitterTests.cs` | 269 | 272 | +9 -6 |
| `src/Emlang.Generators.Tests/SpecTestsCensusTests.cs` | 73 | 73 | +5 -5 |
| `src/Emlang.Generators.Tests/LifecycleSpec.cs` | 123 | 122 | +2 -3 |
| `src/Emlang.Generators.Tests/GeneratorTests.cs` | 204 | 204 | +1 -1 |
| `specs/blindbudet.em.yaml` | 1 392 | 1 347 | +14 -59 |
| `specs/mer-eller-mindre.em.yaml` | 1 804 | 1 752 | +15 -67 |
| `specs/tank-till-tusen.em.yaml` | 1 544 | 1 497 | +14 -61 |
| `specs/blindbudet.xm.yaml` | 284 | 282 | +5 -7 |
| `specs/mer-eller-mindre.xm.yaml` | 327 | 326 | +6 -7 |
| `specs/tank-till-tusen.xm.yaml` | 282 | 280 | +5 -7 |
| `src/Blindbudet.Domain/State.cs` | 49 | 49 | +1 -1 |
| `src/MerEllerMindre.Domain/State.cs` | 56 | 56 | +1 -1 |
| `src/TankTillTusen.Domain/State.cs` | 75 | 75 | +2 -2 |
| `src/Blindbudet.Domain/Decider.Impl.cs` | 333 | 333 | +2 -2 |
| `src/MerEllerMindre.Domain/Decider.Impl.cs` | 585 | 585 | +2 -2 |
| `src/TankTillTusen.Domain/Decider.Impl.cs` | 321 | 321 | +2 -2 |
| `src/Blindbudet.Domain/Projections.cs` | 73 | 65 | +0 -8 |
| `src/MerEllerMindre.Domain/Projections.cs` | 105 | 97 | +0 -8 |
| `src/TankTillTusen.Domain/Projections.cs` | 71 | 63 | +0 -8 |
| `src/MerEllerMindre.Web/Xm/Experience.cs` | 239 | 225 | +23 -37 |
| `src/MerEllerMindre.Web/Presentation/AuctionSurfaces.cs` | 355 | 355 | +2 -2 (comments) |
| `src/MerEllerMindre.Web/Presentation/GameSurfaces.cs` | 465 | 465 | +3 -3 (comments) |
| `src/MerEllerMindre.Web/Presentation/TankSurfaces.cs` | 389 | 389 | +2 -2 (comments) |
| `src/MerEllerMindre.Web.Tests/ViewerWhoIsNobodyTests.cs` | 275 | 324 | +85 -36 |
| `src/MerEllerMindre.Web.Tests/XmConformanceTests.cs` | 271 | 300 | +52 -23 |
| `src/MerEllerMindre.Web.Tests/WhoMaySendTests.cs` | 422 | 419 | +11 -14 |
| `src/MerEllerMindre.Web.Tests/AlreadyInTheGameTests.cs` | 154 | 155 | +4 -3 |
| `CLAUDE.md` | 246 | 251 | +12 -7 |
| `specs/CLAUDE.md` | 617 | 636 | +48 -29 |
| `docs/adr/024-confirm-disabled-senders.md` | 145 | 159 | +14 -0 (amendment) |
| `docs/adr/025-one-reader-typed-specs.md` | 184 | 224 | +40 -0 (amendment) |
| `docs/adr/026-generated-random-histories.md` | 181 | 206 | +25 -0 (amendment) |
| `docs/adr/027-resolver-in-the-application.md` | 225 | 296 | +71 -0 (two amendments) |
| `docs/adr/030-records-and-state-generated-from-types.md` | 118 | 152 | +34 -0 (amendment) |
| `docs/adr/README.md` | 39 | 40 | +1 -0 (the row of 031) |
| `docs/adr/031-the-host-sends-next-and-end.md` | new | 113 | |
| this file | new | | |

55 changed, 2 new, 0 deleted. All tracked changes together: 1 153 lines in, 619 out
(`BOARD.md`, not mine, is 6 of the lines in).

## 2. The 17 points of "For the application builder"

| # | Point | Result | Cost |
| ---: | --- | --- | --- |
| 1 | `EmLifecycle.Answer` returns `EmAnswer` | **done** | `DeciderEmitter` +11 -4, `GuardedModel` +7 -2, `HistoryModel` +1 -2; three places in `LifecycleEmitterTests`. `Undeclared` is `EM0004` (`SpecReading.Undeclared`), asked only of a document the linter passed, since the linter says the same first; the arm the emitter writes for such a cell throws. 2 new tests |
| 2 | `em-lifecycle-rejection-as-step` | **done, and one thing the list did not name** | Nothing in the generator (it never guarded). But the generator's own fixture `LifecycleSpec` held exactly that shape, on purpose ("allowed, adds nothing"): one step removed, its summary and two expectations turned. 1 new test pins the `EM0002` with the linter's sentence |
| 3 | `em-invariant-never-exercised` | **done; the list was wrong here** | The three specs are clean. `PredicateEmitterTests.cs:225` did NOT "still work": its helper lints the document it builds, and the test was the one red test after the bump. It now names the finding it expects, so it pins that the linter says statically what the emitted `Exercised` text says. 1 new test: `EM0003` on the spec |
| 4 | A default on `phase` is the linter's | **done** | The generator's own `EM0004`: 10 lines out of `SpecReading`. Its test turned: `EM0002`, `em-type-default: prop 'phase' of state 'Game' has the default \`lobby\`: while the model is absent its \`phase\` has no value ...` |
| 5 | An enum default on a record field no longer throws | **done** | The test that pinned the crash is deleted (30 lines), and with it the test that built such fields by hand (17 lines): the emitter's test document holds `colour: Colour = red` and `lining: Colour? = grön` now. 1 new test: K9's reproduction reads. The `EM0001` wrapper stays, and is tested with a reading that throws (`SpecReading.Guarded`) |
| 6 | `EmHolds.Text` is one line | **done** | `HistoryInvariants.OneLine` deleted (4 lines). The test with a predicate over two YAML lines passes unchanged |
| 7 | Two sentences with one name are a lint error | **done** | `Unique` kept; its comment says the one case left (member 1 of "a b" and the sentence "a b 1") |
| 8 | `EmSignature.Names` | **used** | Section 5.1 |
| 9 | One reader of scenario values | **done** | `TestsEmitter`: 10 members of its own reading out (80 lines: `Minted`, `IsMinted`, `Value`, `Written`, `Scalar`, `Literal`, `IsNumber`, `ListLiteral`, `Declaring`, `Declared`); in: `Read` (asks `EmSpec.Read`, `Declaring`, `FieldsOf`) and `Render`, one `switch` over `EmReading`. With the three renderings it had none for (a Guid, a day, an instant written out) the file is 25 lines longer, not shorter. The three `SpecTests.g.cs` are byte-identical |
| 10 | Additive API | **nothing to change** | `EmSpec.Declaring`, `FieldsOf` and `Read` are used by point 9; the rest is not needed here |
| 11 | `XmResolved.Current` is the surface | **done** | 13 places in four test files; none left in `Experience.cs` after point 12. See section 10, item 4, for a trap in the list's wording |
| 12 | Delete the lookup by name | **done** | `Experience.RoutedTo`: 5 lines to 1 (`Seen(at).Routed?.Command`). `ViewerWhoIsNobodyTests` reads `Current` and `Routed` directly |
| 13 | Delete the second enablement table | **done, but not as worded: the list was wrong here** | The table (a dictionary and the loop that filled it for every command by every position) is gone. The `PerInstance` branch could not go with it: section 10, item 1 |
| 14 | A viewer without a persona is not advanced by a person's act | **nothing to change on 0.9.4; reversed by 0.9.5** | No test asserted `Advances` or a last slice for her. The rule itself surfaced in tasks 7 and 8 (section 8) |
| 15 | `xm-self-without-for` | **nothing to change** | No test pins an info count; `XmCatalog` fails on errors only. `Riktningsavslöjande` left as it is |
| 16 | Ask about the catalog with no persona | **nothing to change** | The application always did (`Experience.Nowhere`) |
| 17 | `xm resolve` prints `routed` | **nothing to change** | Nothing in the repository quoted the old output |

## 3. Deleted because the library now does it

| File | What went | Lines |
| --- | --- | --- |
| `Xm/Experience.cs` | the second enablement table (field, fill loop, lookup); the lookup of a routed form by the name in `Current` | code lines (neither blank nor comment): 119 before, 112 after tasks 0 to 6 |
| `Xm/Experience.cs` (task 7) | `Draws`, the documented difference, with the set of processors it needed | 13 lines; code lines 112 to **107**; the file 239 to 225 |
| `CodeGen/TestsEmitter.cs` | its own reading of a scenario value | 80 lines (the diff of the file is +115 -90: the renderings came in) |
| `CodeGen/SpecReading.cs` | its own `EM0004` for a default on `phase` | 10 |
| `CodeGen/HistoryInvariants.cs` | `OneLine` | 4 |
| `CodeGen/HistoryModel.cs` | a dictionary built to read a row the library now returns whole | 2 |
| `SpecReadingTests.cs` | the test that pinned the library's crash on an enum default | 30 |
| `TypesEmitterTests.cs` | the test that built enum-defaulted fields by hand because no document could hold one | 17 |
| `HandWrittenPartsTests.cs` | the search for a derived prop's name in the text of `State.cs` (the compiler holds the pair now; the test says where the bodies are) | 11, replaced |
| `LifecycleSpec.cs` | the lifecycle rejection listed as an `x:` step | 1 |

The code did not get shorter overall: the generator's ten files went from 2 465 lines to
2 594. What it lost is a second opinion in three places (what a value is, what a cell of the
matrix is, which command is refused where), and what it gained is the two additions of task 4.

## 4. Byte identity of what is generated

Reference: `out/k10/gen-before/` (task 0). After tasks 0 to 6: `out/k10/gen-after/`, written
the same way (`generated` folders removed, `dotnet build MerEllerMindre.slnx -m:1
--no-incremental -p:EmitCompilerGeneratedFiles=true`), compared with `cmp`.

**21 of 27 files are byte-identical** (10 881 lines before, 10 987 after). The six that differ,
each by lines task 4 adds on purpose:

| File | Difference | Why |
| --- | --- | --- |
| `Blindbudet.Domain/State.g.cs` | +5 | a blank line, three comment lines, `public partial int TotalScore(Guid playerId);` (section 5.1) |
| `MerEllerMindre.Domain/State.g.cs` | +5 | the same |
| `TankTillTusen.Domain/State.g.cs` | +6 | the same, and `public partial bool SolutionReplays(int i, Guid playerId);` |
| the three `Histories.g.cs` | +32 -2 each | the declaration of `Decided` with its summary and the forwarder `Second` (22 lines), one line in the summary of the test class (assertion S), the call, `?? Differs(second)` on the two returns (the 2 changed lines), and `Differs` (6 lines) (section 5.2). The same text in the three games but for the four type names |

**Point 9, in particular: the three `SpecTests.g.cs` are byte-identical.** The emitter no
longer reads a value: it renders what `spec.Read(...)` returns. No byte moved, so on every
value of the 177 scenarios the two readings had agreed, and neither was wrong where the other
was right. Where they differ is outside the three specs, and in every case the library's is
the one to keep: a quoted `"true"` on a `bool` and `12.5` on an `int` were literals to the
emitter and are no value to the library (the linter's finding); a Guid, a day and an instant
written out were names of fixtures to the emitter; `minted` on a `string` outside a `then`
was refused by the emitter and is a text to the library.

**After tasks 7 and 8, on purpose** (`out/k10/gen-task7/`, and `out/k10/gen-final/` on 0.9.5,
identical to it): 12 of 27 identical to the reference (the three `Commands`, `Decider`,
`Errors`, `Types`); 10 846 lines. Beyond the six above: the three `Events.g.cs` (+2 -2: the
two events with `HostPlayerId`), the three `Views.g.cs` (-2: the progress view), the three
`Histories.g.cs` (+2 -2 more: `Processor: false, Triggers: []` for next and end), the three
`SpecTests.g.cs` (+3 -47, +3 -50, +3 -47: two projection scenarios gone, and three events of
fold tests built with one argument more). **0.9.4 against 0.9.5: all 27 identical.**

## 5. Task 4: two additions

### 5.1 A derived prop is declared by the generator

**The design.** A `derived:` signature names its parameters (`EmSignature.Names`), and the
generated half of the state record declares each derived prop as a C# partial member: a
partial method when it takes arguments, a get-only partial property when it takes none (which
is how a predicate reads it). The hand-written half implements it with the same word. `partial`
is not in metadata, so the public surface is what it was: the reflection dump of K9
(`out/k9/surface.cs`, every exported type of the three Domain assemblies in metadata order,
3 075 lines) is **identical** before and after, the order of the members included. The names
are required by this generator: `Guid -> int` is `EM0004`.

The three specs (four derived props):

```yaml
derived:
  totalScore: Guid playerId -> int
  solutionReplays: int i, Guid playerId -> bool     # Tänk Till Tusen only
```

The state record, generated half, before and after (`Blindbudet.Domain/State.g.cs`):

```csharp
    /// <summary>The empty state: the model in the `absent` position.</summary>
    public static AuctionState Initial => new();
}
```

```csharp
    /// <summary>The empty state: the model in the `absent` position.</summary>
    public static AuctionState Initial => new();

    // The derived props of the spec (`derived:`): functions of the state a predicate may read.
    // Declared here, each with its body hand-written in the other part of this record: a
    // derived prop without one does not compile.
    public partial int TotalScore(Guid playerId);
}
```

The hand-written half (`State.cs`), one word per derived prop:

```csharp
    public int TotalScore(Guid playerId) =>            // before
    public partial int TotalScore(Guid playerId) =>    // after
```

**The compiler errors**, each on a scratch edit of BlindBudet, `dotnet build
src/Blindbudet.Domain -m:1`, then restored and compared with `cmp`:

```text
the body is missing (written under another name)
State.g.cs(27,24): error CS8795: Partial method 'AuctionState.TotalScore(Guid)' must have an implementation part because it has accessibility modifiers.

the body names its parameter otherwise than the spec (`Guid id`)
State.cs(45,24): error CS8826: Partial method declarations 'int AuctionState.TotalScore(Guid playerId)' and 'int AuctionState.TotalScore(Guid id)' have signature differences.

the spec does not name the parameter (`totalScore: Guid -> int`)
specs\blindbudet.em.yaml(1225,11): error EM0004: derived prop 'totalScore' does not name its parameters (`Guid -> int`): the generated state record declares the member, and a member needs them. Write `T1 name1, ..., Tn nameN -> T`
State.cs(45,24): error CS0759: No defining declaration found for implementing declaration of partial method 'AuctionState.TotalScore(Guid)'
```

`TypesEmitterTests` compiles the same with the real compiler: the generated files of a game
alone lack nothing but the bodies (1, 1 and 2 times CS8795); with `State.cs` as it stands the
record is whole (BlindBudet, Mer eller Mindre); a body of the declared name without `partial`
is CS0111; a derived property without its body is CS9248.

### 5.2 A seam for a second decider

**The form.** A listener that may disagree, not a replaceable `Decide`. The generated half of
`HistorySeam` declares

```csharp
static partial void Decided(HistoryRun run, AuctionState before, AuctionCommand command,
    AuctionContext context, Result<AuctionEvent[]> result, ref string? difference);
```

and the harness calls it once per decision, after the decider has returned and before any
event is folded: the state it was asked on, the command, the context of the history (the one
the seam's own `Context` made, so a seam that must replay its answers wraps it there) and the
answer. A hook that sets `difference` fails the history as assertion S, after the decider's
own answer has been held to the declarations, with the shortest failing history and its
replay line. A hook that throws is a difference. Left unwritten, the call is compiled away.
**The three `HistorySeam.cs` are unchanged.** Why not a `Func` the harness calls in place of
`Decider.Decide`: a second decider would then stand in for the first, and every assertion of
the test would be about the stand-in.

Tests in `Emlang.Generators.Tests`: `The_seam_has_one_optional_hook_that_is_told_every_decision_and_may_differ`
(3 cases: the declaration, one call, its place between `Decide` and the first `Evolve`, the
two returns, assertion S).

**Tried**, on a scratch file beside BlindBudet's seam (a "second decider" that refuses a bid of
0), then removed:

```text
1. S the seam's second opinion differs from the decider's: PlaceBid in started
   in 213 of 400 histories
   the second decider refuses a bid of 0 with BidNegative; the decider accepted it in Started
   the shortest is history 35, 4 decisions (the refused ones left out)
     OpenAuction(hostName: "Cy", packId: "trio")                                   ok: AuctionOpened
     JoinAuction(joinCode: #3, playerName: "🦊 Räven")                             ok: PlayerJoined
     StartAuction(gameId: #1)                                                      ok: AuctionStarted
     PlaceBid(gameId: #1, playerId: #2, lotIndex: 0, amount: 0)                    FAILED: the seam's second opinion differs from the decider's
   replay: EM_SEED=1 EM_HISTORY=35 dotnet test --filter "FullyQualifiedName~Histories"
```

## 6. Test counts

`dotnet test MerEllerMindre.slnx -m:1`, all passing, none skipped, at every stage.

| Project | Before | After tasks 0 to 6 (0.9.4) | After task 7 | After task 8, final (0.9.5) |
| --- | ---: | ---: | ---: | ---: |
| Blindbudet.Domain.Tests | 86 | 86 | 84 | 84 |
| MerEllerMindre.Domain.Tests | 156 | 156 | 154 | 154 |
| TankTillTusen.Domain.Tests | 115 | 115 | 113 | 113 |
| MerEllerMindre.Web.Tests | 262 | 262 | 262 | 269 |
| Emlang.Generators.Tests | 353 | 375 | 375 | 375 |
| **Total** | **972** | **994** | **988** | **995** |

- Generator, +22: `SpecReadingTests` +5, `LifecycleEmitterTests` +1, `TestsEmitterTests` +8,
  `TypesEmitterTests` +5, `HistoriesEmitterTests` +3. Two tests deleted (the crash pin, the
  hand-built fields), each replaced by one that says what is true now.
- Domain, -2 each at task 7: the two projection scenarios of the progress read model.
- Web, +7 at task 8: the round results joined the moments of the stranger's theory (+6), and
  one test writes the table of all moments (+1).
- **No assertion was weakened.** Where an expectation changed because the library's answer
  changed: `TheJoinIsRefused` and two sisters used to ask `XmResolver.Enablement` and now read
  the resolved command of the bare form (refused, and equal to `Enablement`'s answer: one
  answer, asserted to be one); `At_a_lobby_she_is_routed_to_the_join_form` reads `Current` and
  `Routed` and no longer finds a surface by name; the six pinned rows of the conformance test
  changed their text at task 7 (section 7.4); the three round-results cases of the stranger
  went from a pinned difference to an asserted agreement at task 8.
- One existing theory was found to be satisfied by its fixture and not by its mutation
  (`The_emitter_writes_no_error_directive_for_keys_that_do_not_add_up`: the fixture has a
  lifecycle finding of its own). It now requires a finding the unmutated fixture does not have.

## 7. Task 7: the host sends "next" and "end" (ADR 031)

### 7.1 The Event Models

One slice, before and after (`specs/blindbudet.em.yaml`; the other five alike):

```yaml
  # Fires when Auction progress shows hasNextLot. Presents the next lot by index. ...
  ✍️ Next Lot:
    steps:
      - e: Game / LotRevealed
      - v: Todo / Auction progress
      - auto: ⚙️ System / Next lot
      - c: AskNextLot
        ...
      - e: Game / NextLotStarted
        props:
          gameId: Guid
          lotIndex: int (1..)
```

```yaml
  # The host goes on from the round results: the pacing of an auction is hers (docs/adr/031). ...
  ✍️ Next Lot:
    steps:
      - a: 🧑‍🏫 host /Round results
      - c: AskNextLot
        ...
      - e: Game / NextLotStarted
        props:
          gameId: Guid
          hostPlayerId: Guid              # the actor: em-actor-identity (<role>Id, role host)
          lotIndex: int (1..)
```

- **The events did not stay as they were.** With only the initiators changed `em lint` answers
  two errors a spec (`em-actor-identity`: "event 'NextLotStarted' in an actor-initiated slice
  carries no actor prop"). The six events carry `hostPlayerId`, as `AuctionStarted` and
  `GameStarted` do, and the six bodies stamp `state.HostPlayerId`, as the start's body does.
  The commands carry no sender, as the start does not. Commands, lifecycle keys, `x:` steps
  and the remaining scenarios are untouched.
- **The progress read model is removed** (`Todo / Auction progress`, `Todo / Game progress`):
  its slice with its two projection scenarios, the two view steps before the initiators
  (45, 52 and 47 lines net per spec), `Projections.AuctionProgress` / `GameProgress` (8 lines
  each) and the generated `...ProgressView`. **Why removed and not renamed:** nothing reads
  it. No processor, no surface of an xm document, and no line of the web project: the host's
  screen picks its button from `HasNext...`, a derived member of the state and the gate of
  the two bodies (`*Surfaces.Next`). Left in place the xm Defaults would owe it to every
  viewer as default surfaces (X3). After the removal `xm resolve` shows no default surface for
  any viewer in any of the three documents.
- **The initiator is `host / Round results`**, the screen named by its slice, as `host / Game
  lobby` and `Player / Lot` are. X3's fixtures write `/Round scores` (the view). The origin is
  free text to both linters; the documents' own convention decided.
- `em lint`: `OK (no issues found)` three times, before and after. Scenarios: 177 to 171.

### 7.2 The Experience Models and the linter

The inline `# see finding 3` comments are gone; "finding 3" in each header is a short RESOLVED
note, kept so that the other findings keep the numbers the code refers to. `xm lint`
(`out/tools/xm.exe`), BlindBudet in full, the other two alike:

```text
before
warning xm-command-trigger-mismatch: surface 'RundresultatVärd' composes 'AskNextLot' for Värd, and none of them holds the role of one of its actor initiators (auto system): it is rendered to nobody there
warning xm-command-trigger-mismatch: surface 'RundresultatVärd' composes 'EndAuction' for Värd, and none of them holds the role of one of its actor initiators (auto system): it is rendered to nobody there
info    xm-persona-waits: persona 'Spelare' waits in phase 'lobby' of 'Game': JoinAuction, StartAuction are taken there, and her surfaces (LobbySpelare) render her none of them
0 error(s), 2 warning(s), 1 info

after
info    xm-persona-waits: persona 'Spelare' waits in phase 'lobby' of 'Game': JoinAuction, StartAuction are taken there, and her surfaces (LobbySpelare) render her none of them
0 error(s), 0 warning(s), 1 info
```

| Document | Before | After task 7 |
| --- | --- | --- |
| BlindBudet | 0 errors, 2 warnings, 1 info | 0, 0, 1 |
| Mer eller Mindre | 0, 2, 2 | 0, 0, 2 |
| Tänk Till Tusen | 0, 2, 1 | 0, 0, 1 |

### 7.3 The web project

- `Experience.Draws` and the set of processors are deleted (13 lines): what is drawn to a
  viewer is what the resolver renders to her. `WhoMaySendTests`:
  `The_only_commands_drawn_beyond_the_resolver_are_next_and_end_to_the_host` (it held: exactly
  two, to the host) is `Nothing_is_drawn_to_a_viewer_the_resolver_does_not_render_it_to`.
- The who-may-send tables are unchanged ("--H" in `started` for next and end); the reason
  changed, from the exception to the role clause.
- **A player's and a stranger's POST of next or end, before and after: the same.** `200`, her
  own screen drawn again (`RundresultatSpelare`, no form), nothing executed, and the host's
  round results still stand. `ConfirmDisabledSendersTests.A_stranger_cannot_advance_the_game`
  and `A_player_who_is_not_the_host_cannot_advance_the_game` (6 cases) are untouched and green
  at every stage. Before, `MaySend` was false for them because `Draws` gave the commands only
  to the persona who has the surface that composes them; now because they hold no role of the
  slice's actor.

### 7.4 The conformance table: 51 and 6 is still 51 and 6

**Expected: 57 agree, the pin machinery deleted. Measured: 51 agree, 6 pinned, the same six
rows.** The role clause was half of the difference. The other half was hidden behind it:

| Row | The application draws | The resolver, before | The resolver, after |
| --- | --- | --- | --- |
| BB 11 | `RundresultatVärd` with `AskNextLot` | `RundresultatVärd` with no command | `RundresultatVärd` with `AskNextLot` (ask the decider: `LotNotResolved`, `NoNextLot`), `EndAuction` (ask the decider: `LotsRemain`) |
| BB 12 | `RundresultatVärd` with `EndAuction` | no command | the same two |
| TTT 11, 12; MEM 17, 18 | the one of next and end that would be taken | no command | both, each with its state guards |

By the xm specification a command a state guard refuses is drawn disabled with its reason,
never hidden. The product draws one button and hides the other by state alone: ADR 024 wrote
that down as "deliberately still false", and as the owner's call ("whether the host should see
two buttons on every round is a decision about the product"). The owner's ruling of today says
who sends; it does not say one button or two. So I did not change the product, did not weaken
the comparison, and kept the six rows pinned, each with its new exact text and the reason.
`The_documented_difference_is_what_the_linter_warns_about` (it held: the six rows are the two
commands a document the linter warns about) is
`Next_and_end_are_the_hosts_and_the_linter_has_nothing_to_warn_about`: no warning, both
commands are the host's role's, the resolver renders her both with state guards, and renders
them to nobody else.

**What closing it takes, tried on a scratch edit and reverted:** one line per game (`Offer`
both commands in `*Surfaces.RoundResults`). The host is then drawn "Nästa budrunda" beside a
disabled "Visa slutställning" with "Det finns budrundor kvar." beneath it (and the reverse on
the last round), and the report says **57 agree, 0 pinned**
(`out/k10/task7-draw-both-conformance.md`). The other way is a language notion for "one of
these two, the decider says which", or one command (`Advance`) where there are two.

### 7.5 The random histories

The two commands are a person's now: in turn whenever the lifecycle takes them. Fixed seed 1,
400 histories, a normal run; the three seams untouched.

| | BlindBudet before | after | Mer eller Mindre before | after | Tänk Till Tusen before | after |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Decisions | 40 965 | 48 341 | 56 301 | 58 628 | 53 460 | 53 654 |
| Accepted | 7 786 | 6 836 | 9 210 | 7 317 | 10 041 | 9 094 |
| Refused | 33 179 | 41 505 | 47 091 | 51 311 | 43 419 | 44 560 |
| Histories that reach `ended` | 287 (72 %) | 217 (54 %) | 106 (27 %) | 49 (12 %) | 107 (27 %) | 111 (28 %) |
| Stopped by the cap of 150 | 113 | 183 | 294 | 351 | 293 | 289 |
| Next: accepted / refused in `started` | 903 / 2 444 | 778 / 11 982 | 613 / 1 866 | 432 / 10 350 | 2 299 / 2 149 | 2 358 / 13 353 |
| End: accepted / refused in `started` | 287 / 1 788 | 217 / 3 941 | 106 / 1 729 | 49 / 3 494 | 107 / 2 545 | 111 / 5 208 |
| Time of the run, ms | 1 723 | 650, 832 | 1 581 | 574, 611 | 2 538 | 1 559, 1 647 |

- **Every coverage assertion holds on the fixed seed** (C1 to C5), and the five other seeds of
  the day are green (section 12).
- **A finding about the policy, not about a body.** A person's command is always in turn, so
  the host's next is now sent all through a round and refused by its gate (five times as many
  refusals), and the budget of 150 decisions runs out sooner. In Mer eller Mindre 12 % of the
  histories reach the end (27 % before), and on the seed of the day 4 of 100. C1 for `EndGame`
  there rests on 49 histories of 400: it holds, with less room than it had. The seams were not
  touched to help it.
- The times are single runs and say only that nothing got slower: the "before" column is the
  first run after a cold rebuild.

## 8. Task 8: the round results are for everyone

`for: [Spelare]` is deleted on `RundresultatSpelare` in the three xm documents: one line each,
no C#. The surface keeps its name and its copy. `xm lint`, the line that is new in each:

```text
info    xm-self-without-for: surface 'RundresultatSpelare' composes 'Round scores' with self 'playerProfits.playerId' and declares no `for:`: it tells the viewer something about herself, and it is also shown to a viewer without a persona, who has no entry of her own
```

| Document | After task 7 | After task 8 (final) |
| --- | --- | --- |
| BlindBudet | 0 errors, 0 warnings, 1 info | **0, 0, 2** |
| Mer eller Mindre | 0, 0, 2 | **0, 0, 3** |
| Tänk Till Tusen | 0, 0, 1 | **0, 0, 2** |

Expected and accepted. X3 suggests the name `Rundresultat` for a surface that is for everyone
(K8 said the same); the owner has not asked for it, and it is not renamed.

**The viewer without a persona, at every moment of a game.** Two tables, the same answers:
the library asked by the test (`ViewerWhoIsNobodyTests`, which also drives the application
over HTTP and writes `xm-nobody.md` beside the test assembly), and `out/tools/xm.exe resolve
<document> --persona none --position ... --history ...` (`out/k10/resolve-095.txt`).

| What has happened | BlindBudet | Tänk Till Tusen | Mer eller Mindre | The application draws |
| --- | --- | --- | --- | --- |
| no game in view | nothing is bound | the same | the same | the catalog |
| a lobby | the form `✍️ Join Auction`, routed there to send `JoinAuction` | `✍️ Join Game` | `✍️ Join Game` | routes her to `/join` |
| the round is open | `Budgivning` | `Pussel` | `Riktningsfråga` | the same |
| a player has answered; the host has answered | `Budgivning` | `Pussel` | `Riktningsfråga` | the same |
| the direction is revealed; a player has sized the difference | | | `Riktningsavslöjande` | the same |
| the round is scored | `RundresultatSpelare` | `RundresultatSpelare` | `RundresultatSpelare` | the same |
| the next round is open (the host pressed next) | `Budgivning` | `Pussel` | `Riktningsfråga` | the same |
| a player has answered in the next round | `Budgivning` | `Pussel` | `Riktningsfråga` | the same |
| the last round is scored | `RundresultatSpelare` | `RundresultatSpelare` | `RundresultatSpelare` | the same |
| the game has ended (the host pressed end) | `Slutställning` | `Slutställning` | `Slutställning` | the same |

**26 of 26 moments of a started or ended game agree** (8, 8 and 10), and nothing is pinned.
The three round-results cases that K8 pinned are asserted agreements
(`At_round_results_she_is_drawn_the_round_results_as_the_resolver_resolves`: she is on
`RundresultatSpelare`, a player sees what she saw, the host is on `RundresultatVärd`).

**The hour on 0.9.4, for the record.** On 0.9.4 the same table had 6 moments where the
resolver was behind: in each game "the next round is open" and "a player has answered in the
next round" resolved to `RundresultatSpelare` while the application drew the new card (after
task 7 alone: 2 moments, in Mer eller Mindre, resolved to `Riktningsavslöjande`). I pinned
them as exact pairs with the reason "selection rule of 0.9.4 for a viewer without a persona,
with next as a person's act" and reported the rule of 0.9.3 as the one that would make all
agree. The language builder measured the same on his own table (X3: 9 of 39) and withdrew the
clause; on 0.9.5 the pins are gone, not turned. The harness already recorded next and end as
the host's acts (`Next M`, `End M` in every script), which X3's item 9 asks for.

## 9. Decisions nothing settled

1. **A derived prop is a partial member; the names are required** (`EM0004` without them).
2. **`solutionReplays: int i, Guid playerId`**: the parameter keeps the name the body had
   (`i`), because a parameter's name is public surface. `roundIndex` would read better in
   the spec and change it.
3. **The hook is a listener with a veto**, is handed the context, and reports as assertion S
   after the decider's own assertions; a hook that throws is a difference.
4. **An undeclared cell is `EM0004` only for a document the linter passed**; the linter's
   `em-lifecycle-missing` says the same first, and two errors for one cause help nobody.
5. **`SpecReading.Guarded`** is public so that the `EM0001` wrapper stays tested without a
   library defect to test it on.
6. **`Experience.Denial` reads the resolved command** on a surface she has. For a command no
   surface of hers composes it answers the empty text (the table used to give the
   lifecycle's label there). No endpoint asks that: `Denial` is asked about join and open.
7. **`TestsEmitter.Render` returns null** for what this application writes no C# for (an
   inline record or map, the pin of presence, what is no value), and the caller says why in
   one failing generated test. The two old messages for inline maps are one.
8. **`minted` outside a `then`** is still refused by the generator, by the name of the
   fixture the library reads there.
9. **No ADR for task 4**: amendments to ADR 030 (the derived member) and ADR 026 (the hook).
   ADR 031 is task 7's, as asked. Amendments also to 024 (half of its open item closed), 025
   and 027 (two).
10. **Task 7: removed, not renamed** (the progress read model); the initiator's name; the
    RESOLVED one-liner for "finding 3" (section 7.1, 7.2).
11. **Task 7: the six rows stay pinned** (section 7.4).
12. **Task 8: the round results joined the moments of the theory** (26 where there were 20),
    and a test writes the table.
13. **The five other seeds are run with `--no-build`** on the binaries of the final build.

## 10. Where the language builder's list, the library or my own brief turned out wrong or unworkable

1. **Point 13: "`Refusal` is `Rejection(item.Enablement)`" cannot be done.** With no game in
   view the join's bare form still comes back `PerInstance`. Treated as "not refused" the join
   becomes hers to send with no game in view: tried on a scratch edit,
   `With_no_game_in_view_a_viewer_may_open_one_and_send_nothing_else` fails three times
   ("Expected hers to be equal to {"OpenLobby"}, but {"OpenLobby", "JoinGame"} contains 1
   item(s) too many"). The resolver is right (`PerInstance`: "decided for the instance the
   command addresses"); the list's sentence was not. From no game in view the command
   addresses none, so `Experience` asks `XmResolver.Enablement` for the absent position, at
   load, for such a command only. **For the library:** one sentence in the summary of
   `PerInstance` saying that with no instance in view the transformer asks `Enablement` with
   `Absent`, since that is the only case left.
2. **Point 3: "`PredicateEmitterTests.cs:225` ... still works" is false.** The document that
   test builds is linted by its own helper. One red test after the bump.
3. **Point 2 names no test, and the generator's fixture held the forbidden shape.** The list
   gives lines of `LifecycleEmitterTests` for point 1 only.
4. **Point 11: "`.Current` becomes `.Current?.Name`" is a trap in an assertion.**
   `resolved.Current?.Name.Should().Be(x)` skips the whole assertion when `Current` is null.
   I wrote `(resolved.Current?.Name).Should().Be(x)`. Advice for the list, not for the library.
5. **`EmNumberReading` holds the number and not the text as written.** A target that printed
   the text now prints `Value.ToString()`: `007` would become `7` and `-0` would become `0`.
   No scenario of the three games writes such a number (no byte moved). **For the library:**
   carry the text, or say that a target prints the value.
6. **`minted` outside a `then` reads as a fixture named `minted`** (X2 knew). The generator
   refuses it by that name. **For the library:** the lint rule X2 left out would retire one arm.
7. **My brief for task 7: "commands, events ... stay as they are" could not hold**:
   `em-actor-identity`. Six events changed (section 7.1). The third message said so too.
8. **My brief for task 7: "all 57 rows agree; delete the pin machinery" did not come true**
   (section 7.4), and X3 section 7, item 7 ("the six pinned situations are the candidates")
   assumed the same. The role clause was half of it.
9. **0.9.4's clause for a viewer without a persona** (X2, change 1; point 14) was wrong for
   the product within the day. Withdrawn in 0.9.5; nothing to change back in the application.
10. **X3's `/Round scores`**: I kept `/Round results` (section 7.1). Nothing checks either.
11. **A lint rule is missing where task 7 would have gone wrong in silence**: a view no
    surface composes and no automation reads is owed to everybody by the Defaults, and
    neither linter speaks (X3 says so; I confirm from this side that I removed the view for
    another reason and would not have been told).

## 11. What I could not do

- **Close the six rows** (section 7.4): one button or two is the owner's.
- **A browser**, and CI. Everything about screens is the test host and the data attributes.
- **The Lean spikes.** `prototypes/` is not mine to touch. They are behind the specs now: the
  six events have one prop more, the progress view is gone, and `em lean` of BlindBudet no
  longer has the hash X2 recorded. The recorder of S8 can use `Decided` where it shadows the
  name `Decider`; I did not rebuild it.
- **Rename `RundresultatSpelare`**: not asked for.
- **Run a 0.9.3 resolver beside the others**: no 0.9.3 tool is installed, and I installed
  nothing. The comparison of the rules is X3's and my two measurements (0.9.4 and 0.9.5).
- **Time, to better than a factor of two**: single runs on a machine doing other work.
- **Copy the files back**: the lead does.

## 12. Final verification

All of it on the final tree, on 0.9.5 (`out/k10/verify3/`). The same list was run twice
before: after tasks 0 to 6 on 0.9.4 (`out/k10/verify1/`: 994 tests) and after tasks 7 and 8
still on 0.9.4, with the six moments pinned (`out/k10/verify2-on-0.9.4/`: 995). Green all
three times.

- **Build**: `dotnet build MerEllerMindre.slnx -m:1`: 0 warnings, 0 errors.
- **Tests**: `dotnet test MerEllerMindre.slnx -m:1`: **995 passed, 0 failed, 0 skipped** (84,
  154, 113, 269, 375).
- **Five other seeds of the day** (`EM_TODAY=20261222` to `20261226`, the whole suite each
  time, on the binaries of the final build): 995 of 995, five times.
- **`out/tools/em lint`** (`em version 0.9.5`): `OK (no issues found)` for the three specs.
- **`out/tools/xm lint`** (0.9.5): BlindBudet `0 error(s), 0 warning(s), 2 info`, Mer eller
  Mindre `0 error(s), 0 warning(s), 3 info`, Tänk Till Tusen `0 error(s), 0 warning(s), 2
  info`: the expectation of the third message. (The brief's first expectation, 2 warnings
  each and 1, 2 and 1 info, is what the tree printed after tasks 0 to 6: section 7.2,
  "before".) The infos: `xm-persona-waits` on `Spelare` in each; `xm-self-without-for` on
  `RundresultatSpelare` in each (section 8) and on `Riktningsavslöjande` in Mer eller Mindre
  (left as it is).
- **Gates**: `CLAUDE_PROJECT_DIR=<copy> bash .claude/hooks/codehealth.sh --changed < /dev/null`
  exit 0; `bash .claude/hooks/arch-fitness.sh < /dev/null` exit 0. (The second needs
  `CLAUDE_PROJECT_DIR` as well: without it the script stops at "unbound variable", exit 1,
  before it tests anything.)
- **Probes**, from the copy's root: `fuzz.cs` ends "10000 histories of up to 40 commands:
  49173 accepted, 350827 rejected, 10000 histories with nothing to report"; `predicted.cs`
  ends "X-TTT9 | Tänk Till Tusen SubmitSolution on round 0 of a game opened on a set with no
  puzzles | predicted: not mentioned | observed: not reachable: OpenLobby rejected:
  PuzzleSetEmpty", and no row observes a throw (28 rejected, 7 not reachable, 1 accepted).
  Both outputs are byte-identical to the ones K9 kept (`cmp`).
- **Versions**: no project file and no `obj/project.assets.json` names 0.9.3 or 0.9.4; three
  project files, four assets files and the comment of `NuGet.config` name 0.9.5.
  `Xmlang.0.9.5.nupkg` depends on `Emlang 0.9.5`. So the 0.9.3 and the 0.9.4 packages can be
  deleted from `local-nuget/`; I did not delete them.
- **Generated files**: the 27 written on 0.9.5 are byte-identical to the 27 written on 0.9.4
  after task 7 (`diff -r out/k10/gen-task7 out/k10/gen-final`).
- One build at a time with `-m:1`, and `dotnet build-server shutdown` after every build and
  test run.

## 13. For the article

The library's reading of a scenario value replaced the generator's own, and 10 881 generated
lines did not move by a byte: two readers had agreed on every value of 177 scenarios, and one
of them could simply be deleted, which is the cheapest kind of finding there is and the one
nobody would have believed without the `cmp`. The owner's ruling that the host presses "next"
was expected to be six lines of YAML; it was twelve lines and six bodies, because the dialect
insists that an event of a person's slice says who acted, and it made a read model dead that
no linter would have reported. It also did not close what it was meant to close: the six
pinned rows of the conformance table are still six, because behind "the model says a processor
sends it" stood a second, smaller disagreement that nobody could see while the first was in
the way, that the product hides one of two buttons where the specification says to grey it
out. And a rule the language had gained that morning for one kind of viewer lasted until the
evening: the moment a person took over an automation's job it left a spectator reading the
last round's results while the table played on, and the fix was to delete the rule.
