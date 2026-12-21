---
status: Accepted
type: architecture
created: 2026-12-21
---

# ADR 030: The records and the state are generated from `types:` and the state element

## Context
ADR 025 typed the three specs: a root `types:` section (6 enums, 24 records), a typed state
element with defaults, typed props on every view. The C# those declarations describe stayed
hand-written (`State.cs`, the records of `Projections.cs`, `Questions.cs`, `Lots.cs`,
`Puzzles.cs`), and a test held the two texts to each other: `TypesConformanceTests`, 23 cases
of reflection over the three Domain assemblies. One fact, written twice, with a test in
between. The test was honest and it was the wrong shape: it could only say that the two
texts had drifted, after they had. Before the specs were typed nothing said even that, and
nine places had drifted (a state with three props fewer than the code, an index that started
at a value the document never mentioned).

The run's principle is that a declaration says what must never happen. A declaration that is
also written by hand in another language says it twice.

## Decision

### 1. What is generated
Three more files per Domain project, emitted into the compilation beside the commands and
events (obj only, never on disk in `src/`), by `TypesEmitter` (171 lines):

| File | Holds | From |
| --- | --- | --- |
| `Types.g.cs` | every enum and every record of `types:` | the root `types:` section |
| `State.g.cs` | the state record: its props, what each starts at, `Initial` | the `s:` element |
| `Views.g.cs` | one record per view that has props | the `v:` elements |

The rules. Each is a convention of this application and none of the document: what a type
becomes in C# is the generator's to say (DESIGN, steps 2 to 4).

| Rule | Statement |
| --- | --- |
| names and types | As for commands and events (`CSharp.cs`): camelCase is PascalCase, `T[]` is `IReadOnlyList<T>`, `map<K, T>` is `IReadOnlyDictionary<K, T>`, a range changes nothing |
| enum | The cases in the order written. The enum that types the state's `phase` gets `NotCreated` first, for the `absent` position; no other enum gets a sentinel |
| record kind | **Positional** when every default is a C# constant (`none`, a number, a truth value, a string, an enum case) and the defaulted fields come last: the fields are the parameters, in the order written. Otherwise **nominal**: init-only properties, `required` where the field has no default, the default as the initializer. C# decides this: `[]` and `{}` cannot be the default of a parameter, and a parameter with a default cannot stand before one without |
| state | Nominal, nothing required. A prop starts at its written default, or at the zero of its type (`""`, 0, false, none, `[]`, `{}`), and `phase` at the sentinel. `public static <Prefix>State Initial => new();` |
| view | `v: Lot card` is `LotCardView`, `Todo / Outstanding bids` is `OutstandingBidsView`: the name of the projection method plus `View`. A view without props holds nothing and gets no record |
| partial | Every generated record is `partial` |

The rule for the kind of a record reproduces, for all 24 records and the three states, the
kind their author had chosen by hand: 21 positional, 3 nominal (`LotRound`, `QuestionRound`,
`PuzzleRound`). The generated history test builds a record by the same rule
(`TypesEmitter.IsPositional`): it had a copy of half of it.

### 2. What stays hand-written, and why

| Hand-written | Where | Why a declaration cannot say it |
| --- | --- | --- |
| The derived members of the state (9, 10 and 13 of them) | `State.cs`: `partial record AuctionState { ... }` | They are functions. `derived:` declares the name and the signature of the ones an invariant reads; the body is C# |
| The projections | `Projections.cs` | How a view is read off the state is a function too |
| `AuctionPack`, `QuestionPack` and their CSV parsers | `Lots.cs`, `Questions.cs` | Reference data of the context, on no element of the document. The card they are made of (`Lot`, `Question`) is generated |
| `SolutionValidator`, `Solver`, `PuzzleGenerator` | `Puzzles.cs` | Functions over the generated `Puzzle`, `Solution`, `Step`, `Operator`, `Difficulty` |
| The bodies, the context record, the `Result` union, the constants | `Decider.Impl.cs` | As before |

Nothing else is left in the nine files: they went from 1 539 lines to 1 035.

### 3. The partial is a door, and one test stands in it
`partial` is what lets a derived member be written beside the generated props. The same door
lets a stored member in: an init-only property or a field written by hand in the other part
would be state the spec does not declare, and the compiler has no objection.
`HandWrittenPartsTests` reads the hand-written sources of the three Domain projects and fails
for a field, an auto-property or an initialized property in the other part of a generated
record: that part computes and stores nothing. It also holds that a projection returns the
generated record of its view, and that every `derived:` prop has its member.

That is everything of `TypesConformanceTests` that generation does not make impossible. The
rest of it is gone, and with it the reference from the generator's tests to the three Domain
assemblies.

### 4. What replaces "the two texts agree"
A hand-written declaration of a name the spec declares does not compile: a second enum is
CS0101, a record that is not `partial` is CS0260, a `partial` one with parameters of its own
is CS8863, a member of the same name in the other part is CS0102. The emitted text is pinned
construct by construct in `TypesEmitterTests`, and compiled there by the real compiler, for
the three games and for a document that holds what they do not.

### 5. Two things the build now says
- `EM0004` for a default on the `phase` prop. The linter takes `phase: AuctionPhase = lobby`;
  the empty state is the model in `absent`, which is no value of the phase enum, and the
  generated state starts at the sentinel. Two different starts would be written.
- `EM0001` for a document the library fails on with anything but its own refusal. Found here:
  Emlang 0.9.3 throws a `NullReferenceException` on an enum case that is the default
  of a record field in `types:` (`colour: Colour = red`). A generator that dies says CS8785
  and nothing about the spec; now it is one error with what was thrown.

## Consequences
- **The public surface of the three Domain assemblies is what it was**, dumped by reflection
  before and after (200 types, 3 009 lines) and compared. Three differences, all listed in
  `docs/analysis/examples-to-laws/results/K9-records-from-types.md`: the declaration order of
  the members of the three state records (the hand-written part now comes first, which is
  visible in `ToString()` and nowhere else); `PackRow` and `PackCatalogView` exist in two
  Domain assemblies (the spec declared them, the Domain never held them); `AuctionPack.Row`
  and `QuestionPack.Row`.
- **The web project, its tests, the tools and the probes compile and run unchanged.**
- **A record's documentation is the comment above it in the spec.** The XML doc comments of
  the hand-written records are gone: a YAML comment is not in the parsed model, so it cannot
  be carried to C#.
- **"Go to definition" on `Player` lands in `obj/`.** The declaration to edit is in the spec.
- **A type added to a spec is a C# type at the next build**, in the Domain project only. The
  tests projects see it through their reference, as before.

## Not decided here
- **The web shell has its own catalog row** (`AuctionPackVm`, `PackVm`), built from the pack.
  The generated `PackRow` is the spec's, and `AuctionPack.Row` builds it; whether the shell
  takes it is a change to the web project, which this step leaves as it is.
- **`derived:` declares a signature and nothing generated uses it as a declaration.** A
  generated `partial` method would make a missing body CS8795, like a missing decide body.
  It needs parameter names, which a signature (`Guid -> int`) does not carry. Today a derived
  prop is held by name: the generated predicate that reads it does not compile without it.
- **A view prop marked `(@param)`** is a field of the generated record like any other. No
  spec has one.

## Amendment (2026-12-21, later): a derived prop is declared by the generator

"Not decided here" left one thing held by name only: `derived:` declared a signature, and
nothing generated used it as a declaration, because a signature (`Guid -> int`) carried no
parameter names. Since Emlang 0.9.4 a signature may name them, each after its type
(`totalScore: Guid playerId -> int`), and the three specs name every parameter. Results:
`docs/analysis/examples-to-laws/results/K10-application-on-0.9.4.md`.

- **The generated state declares the member**, after `Initial`: a partial method for a
  derived prop that takes arguments (`public partial int TotalScore(Guid playerId);`), a
  get-only partial property for one that takes none (a predicate reads it as a property). Its
  body is the implementing part, hand-written in `State.cs` with the same word:
  `public partial int TotalScore(Guid playerId) => ...`. One keyword a derived prop is all
  that changed in the three hand-written files (four members: one, one and two).
- **What the compiler now says.** A derived prop without a body: CS8795 on the generated
  declaration (CS9248 for a property), the error a missing decide body gives (ADR 018). A
  body that names a parameter otherwise than the spec: CS8826, an error in the Domain
  projects. A `partial` body the spec does not declare: CS0759. A body of the declared name
  that is not `partial`: CS0111.
- **The names are required here.** The dialect still takes `Guid -> int`; this generator
  answers it with `EM0004` on the line of the derived prop, because a member cannot be
  declared without them.
- **The public surface is unchanged.** `partial` is not in metadata. The reflection dump of
  K9 (`out/k9/surface.cs`: every exported type of the three Domain assemblies, in metadata
  order, 3 075 lines) is identical before and after, the order of the members included.
- **The test that looked for a name looks for the pair.** `HandWrittenPartsTests` held that
  the text of `State.cs` contained the PascalCase name of every derived prop. It now holds
  that the `partial` members of the hand-written state are exactly the derived props of the
  spec, and `TypesEmitterTests` compiles the generated state with and without its
  hand-written part.
- **Section 5 is history in both halves.** A default on the `phase` prop is the linter's
  finding now (`em-type-default`, `EM0002`), and the library reads an enum case as the
  default of a record field (ADR 025, amendment).
