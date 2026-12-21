---
status: Accepted
type: architecture
created: 2026-12-20
---

# ADR 025: One reader. The generator consumes the Emlang library, the specs are typed, and a spec that does not lint does not build

## Context
An em document was read by four pieces of code. Two were in the language's library: the
line-aware parser of the linter (`EmAst`) and the parser of the model that xm resolves against
(`EmParser`). Two were in this repository's generator: `SpecModel` walked the YAML of the
slice steps, and `TestModel` walked it again for the `tests:` sections. Beside them stood a
second judge: `Lifecycle.cs` re-implemented the rules of the declared lifecycle (ADR 022) to
stop the build with `#error`, while the linter's nine lifecycle rules said the same things in
other words.

Four readers agree only as long as someone keeps them agreeing. What had drifted by
2026-12-20:

- The generator still read `exception:` and `err:`, which the dialect had dropped, and passed
  over any key it did not know.
- A YAML null in a test reached the emitter as the text `null`. That happened to be what C#
  wants.
- The mapping form of `otherwise:` had to be implemented twice in one hour, in the library and
  in `Lifecycle.cs` (`results/K2-gates-names-labels.md`, section 9).
- "The annotations ARE the intended C# types" was the convention, and nothing held it.
  `SpecModel.MapType` cut an annotation at its first parenthesis and handed the rest to the C#
  compiler. So a prop could be typed `IReadOnlyList<LotRound>` (C#, not em), `byte (0-100)` (a
  note nobody read) or `Direction (mer|mindre)` (an enum declared six times in one file). Read
  by the typed grammar, the three specs had 52 errors: 20 annotations that were free text, 29
  names of records that existed only in comments, 3 phase enums written as a note.
- Document and code had drifted in twelve places
  (`docs/analysis/examples-to-laws/proposals/types-and-invariants.md`, 1.2). One of them had
  mattered: the state's current index starts at -1, the document did not say so, and a bid in
  the lobby indexed the deck with it.

The library has since become one reader with a model on top
(`results/E2-types-invariants-language.md`): `EmSpec` is built from the tree the linter
reads, by the analyses the linter runs. `DESIGN.md` orders the application to follow (step
1b) and to type its specs (step 2a).

## Decision

### 1. The generator has no reader
`SpecModel.cs`, `TestModel.cs` and `Lifecycle.cs` are deleted. `src/Emlang.Generators`
references the NuGet package `Emlang` and codes against its model: `EmSpec.Elements` with
their typed `EmField`s for the records, `EmLifecycle.Row` and `Entered` for the guards and the
phase folding, `EmSpec.Tests()` with the syntax tree of each test and `EmTest.Kind()` for its
shape. One text is parsed once (`SpecReading.Of`).

The package ships inside the analyzer the way YamlDotNet did: a `PackageReference` with
`GeneratePathProperty` and `PrivateAssets="all"`, and its `lib/netstandard2.0/Emlang.dll`
returned from `GetTargetPath`, so that it becomes an `Analyzer` item of every consuming
project. YamlDotNet stays, as Emlang's one dependency.

### 2. What stays in the generator is what is the application's
- names: `CSharp.PascalCase`, method names from test names, `Projections.X` from a view name;
- what a type becomes in C# (`CSharp.Type`): a scalar is the C# type of the same meaning
  whatever its range, an enum or a record is its name, `T[]` is `IReadOnlyList<T>`,
  `map<K, T>` is `IReadOnlyDictionary<K, T>`;
- how a test value is written: a literal by its declared type, every other bare word a
  `Fixtures.*` reference, `minted` a presence check;
- the `NotCreated` sentinel for `absent`, and `EmitTarget`.

Two limits of this application's emitters are errors of their own, never a decider emitted
wrongly: one decision model per spec, and a `phase` prop on it.

### 3. The specs are typed
Each spec has a root `types:` section (every enum, the phase enum included; every record that
lived in a comment). Every prop is one annotation of the closed grammar. The state element
carries the props and the defaults the code had and the document lacked. A number that is
bounded says so with a range: on a command prop the domain the business expects, on an event,
state or view prop a law. The generator reads the type and never a note; there is no note
left to read.

### 4. A spec that does not lint does not build
The generator runs the library's linter on the text it emits from and reports every finding
as a compiler diagnostic **on the line of the spec file**:

| Id | Severity | What |
| --- | --- | --- |
| `EM0001` | error | The text is not an emlang document (a YAML syntax error, a key the dialect does not know). Nothing is emitted |
| `EM0002` | error | A finding of error severity of the linter: `<rule>: <message>` |
| `EM0003` | warning | A finding of warning severity of the linter |
| `EM0004` | error | Valid emlang that this generator has no convention for |

```text
specs\blindbudet.em.yaml(183,11): error EM0002: em-type-unknown: prop 'lots' of event 'AuctionOpened' names the type 'Lott', which `types:` does not declare
specs\mer-eller-mindre.em.yaml(947,102): error EM0002: em-test-value-type: test "all directions in reveals the answer and deals the bonus": prop 'bonusPoints' of event 'DirectionScored' is `int (-10..0)`, and `-20` is outside the range (-10..0), which is a law on an event, a state or a view
specs\tank-till-tusen.em.yaml(457,9): error EM0002: em-lifecycle-missing: command 'SubmitSolution' of 'Game' has no `during:`; every command of a model with phases says in which positions it is taken
specs\blindbudet.em.yaml(169,23): error EM0001: yaml parse error: While scanning a plain scalar value, found invalid mapping.
```

The hand-rolled `#error` lines are gone and the generated text carries none. For `EM0002` to
`EM0004` the sources are still emitted: the build output then holds the finding, not the
errors that every missing generated type would cause.

### 5. Warnings follow the linter's own configuration
`.emlang.yaml` is an `AdditionalFiles` item of the six projects, beside the spec. The rules it
ignores are ignored by the build exactly as by `em lint` (today one: `em-view-prop-untraced`).
A warning that is not ignored is a compiler warning. The three Domain projects have
`TreatWarningsAsErrors`, so there it stops the build like any C# warning;
`WarningsNotAsErrors` with `EM0003` is the standard way to keep one as a warning. Reading that
file is the one place where the generator names a YAML reader (`LintConfig`, a copy of the
reader in the CLI).

### 6. Until the records are generated, a test holds `types:` and the C# to each other
> Superseded by ADR 030 (2026-12-21): the records and the state are generated, and
> `TypesConformanceTests` is gone. What it held that generation does not make impossible is
> `HandWrittenPartsTests`. The paragraph below is how it stood.

The records and the state are still written by hand (generating them is step 2b). A
declaration that nothing checks would be a claim, so `TypesConformanceTests` compares, by the
generator's own rules for names and types: every enum case for case, every record field for
field with its defaults and its kind (positional or nominal), the state element with what
`Initial` holds, and every view with the record of its projection. It goes the day 2b lands.

## Consequences
- **The generated text did not change.** The 15 generated files of the six projects
  (Commands, Events, Errors and Decider per Domain; SpecTests per Tests project; 5 795 lines)
  are byte-identical before and after. That was the contract: the reader was replaced under an
  emitter that stayed.
- **The generator shrank and lost its rules.** 1 216 lines of C# in 10 files became 972 in 11.
  The three readers went (566 lines: `SpecModel.cs` 217, `TestModel.cs` 122, `Lifecycle.cs`
  227). `CSharp.cs`, `GuardedModel.cs`, `SpecReading.cs` and `LintConfig.cs` came (229 lines).
  Its tests went from 148 to 195: the 71 that pinned the old readers' parsing and the wording
  of the old lifecycle check went with the code they tested (the library tests its own reader
  and rules), and 118 came for what is the application's: the diagnostics as the compiler
  reports them, the type and value rules, the census of the 173 scenarios as the library
  classifies them, and the conformance of `types:` with the hand-written records.
- **What typing found in the 173 scenarios: nothing.** No value of the wrong type, no prop an
  element does not declare, no number outside a law. 446 numbers stand on props that carry a
  range; the 8 that fall outside one are all on command props, and each of those 8 scenarios
  expects a rejection, which is what a range on a command means. The scenarios had been
  compiled as C# since ADR 017, so the C# compiler had been their type checker all along.
- **What was wrong was the declarations.** Nine of the proposal's twelve drifts are this
  repository's (the other three are the language's testbed). In six the code was right and
  the document silent or wrong (8 missing state props, 3 missing defaults, a missing record
  field, an optional typed as always present); in one the document used the code's name for
  another shape (the catalog row, now `PackRow`); in one it spelled one type constructor two
  ways (`Player[]` beside `IReadOnlyList<LotRound>`); in one the cheat-sheet contradicted both
  (`packId: Guid`). The document was never right against the code. The three specs now declare
  6 enums and 24 records with 94 fields; 49 props in steps and 27 record fields carry a range.
- **One range was declared and taken back, and that is the finding about the data.** The
  scoring formula of Mer eller Mindre reads as a 0 to 100 number only when no card value is
  negative, so `valueA: decimal (0..)` was written as a law. The catalog contradicts it: one
  card of 3 955 holds -6 (degrees Celsius, `familj.csv`), and by the formula its difference
  saturates at 100. A law that shipped data breaks is a wrong spec, so the card values carry
  no range and the spec says what is assumed and not declared. The card is the owner's call.
- **Three declarations per game now say what only the code knew.** `currentLotIndex: int (-1..) = -1`
  and its two sisters; `packId`, `finalScoreboard` and `winnerIds` on the state (8 props in
  all); `source: string? = none` on `Question`; `deadline: DateTimeOffset?` on a todo row.
- **A new prop, enum case or record is spec first, and the build says when it is not.** A
  name `types:` does not declare, a value outside a law, a prop a test pins and the element
  does not declare, a command with no `during:`: each is one `EM0002` on its line.
- **Costs.** The analyzer loads two more assemblies into the compiler (Emlang, YamlDotNet), and
  the version of the language is pinned in two project files (the generator, its tests) and
  must move with the `em` CLI. `LintConfig` duplicates the CLI's reader of `.emlang.yaml`
  until the library offers one. A text that is no emlang document gives one `EM0001` and then
  the compiler's own errors for every generated type the hand-written code names
  (39 of them for a syntax error in the BlindBudet spec: 24 CS0246 and 15 CS0759): the
  `EM0001` line is the true one.
- **Until step 2b** the records are declared in the spec and written in C#. The conformance
  test holds them together; it does not remove the duplication.

## Amendment (2026-12-21): the generator on Emlang 0.9.3

The library took four of the changes that step asked of it (K4, section 9), and
the generator moved to it. All 27 generated files of the six consuming projects are
byte-identical before and after (10 881 lines).

- `CodeGen/LintConfig.cs` is gone: the library reads the configuration of its own linter
  (`Emlang.Linting.LintConfig.Parse`), the reader the `em` CLI uses. **No file of the
  generator names a YAML reader any more**, and the test that allowed one file to says so.
- A text that is no emlang document is an `EmSyntaxException` with its line and column, for a
  YAML syntax error as for a refusal of the dialect. The generator no longer asks the YAML
  reader where an error stands, and no longer reads a line number out of a message.
- `EmSpec.Of` does not throw on a document `EmAst.Parse` accepted: the second `catch` of
  `SpecReading` is gone. A misplaced lifecycle key is the linter's finding and nothing else.
- The syntax node is `Emlang.Linting.EmNode`; the alias the tests emitter needed to tell it
  from the model's `EmElement` is gone.
- What the library throws that is none of this is a defect of the library, and one error of
  the build (`EM0001`, with what was thrown) instead of a dead generator: ADR 030, section 5.

## Amendment (2026-12-21, later): the generator on Emlang 0.9.4

The library took what five builders had asked of it the day before (X2, "The language
follow-ups", in the xmlang repository), and the generator moved to it. Results:
`docs/analysis/examples-to-laws/results/K10-application-on-0.9.4.md`.

- **A value of a scenario has one reader.** `TestsEmitter` read every test value a second
  time (`Value`, `Scalar`, `Literal`, `IsMinted`, `ListLiteral`: its own rules for what is a
  number, a truth value, a case, a fixture). It now asks the library (`EmSpec.Read`, the
  function the linter's `em-test-value-type` is) and only writes the reading down as C#
  (`TestsEmitter.Render`). The three `SpecTests.g.cs` are byte-identical before and after: on
  every value of every scenario of the three games the two readings had agreed. Three
  readings came with it that the emitter had no C# for: a Guid, a day and an instant written
  out in a scenario, each of which used to become the name of a fixture.
- **A cell of the matrix is taken, refused or undeclared** (`EmAnswer`). A null used to mean
  "taken" and, unseen, also "nothing is declared here": the guard would have called the body
  there. An undeclared cell is the linter's `em-lifecycle-missing`; where the configuration
  ignores that rule the generator says `EM0004`, and the arm it emits throws.
- **Two things the generator said in the linter's place are the linter's now**: a default on
  the `phase` prop (`em-type-default`, so `EM0002`; the generator's own `EM0004` for it is
  gone), and an invariant no state can exercise (`em-invariant-never-exercised`, a warning,
  so `EM0003` and an error in the Domain projects, where a run of the histories used to fail
  on C5).
- **A lifecycle rejection listed as an `x:` step is an error**
  (`em-lifecycle-rejection-as-step`): the decision type of a body (ADR 029) cannot hold a
  case its body can never return, and the generator need not guard against one.
- **The library reads an enum case as the default of a record field.** The test that pinned
  its crash is gone. The wrapper that turns anything the library throws into one `EM0001`
  stays, and is tested with a reading that throws (`SpecReading.Guarded`).
- **`EmHolds.Text` is one line**: the generator's own folding of a predicate written over
  several lines (`HistoryInvariants.OneLine`) is gone.
- **`EM0004` has two new cases**: the undeclared cell above, and a derived prop that takes
  arguments and does not name them (ADR 030, amendment).
- 21 of the 27 generated files are byte-identical before and after. The six that differ are
  the three `State.g.cs` and the three `Histories.g.cs`, each by the lines the amendments of
  ADR 030 and ADR 026 add on purpose.
- The same evening the packages moved once more, to 0.9.5, which differs from 0.9.4 in one
  rule of the xm resolver (ADR 027, last amendment). For the generator the two are one
  library: the 27 generated files are byte-identical under both.
