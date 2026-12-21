# E2. Types and invariants on the language side: one reader, typed props, predicates

2026-12-20, from 19:40. Repository `C:\code\GitHub\xmlang`. Nothing committed, pushed, packed or versioned; no global tool touched. The owner's four uncommitted files (`BOARD.md`, `rfcs/0001-evidence/design-first-PROTOCOL.md`, `rfcs/emlang-evidence/PLAN.md`, `rfcs/xmlang-0002-frontend-architecture.md`) have the md5 they had before my first edit. Nothing under `rfcs/` was edited except `lob-ap.em.yaml` (`lob-ap.xm.yaml` needed no change).

`dotnet test -m:1` for the whole repository: **554 passed, 0 failed, 0 skipped** (Emlang.Tests 464, Xmlang.Tests 90). Before: 194 (107 and 87). `dotnet build xmlang.slnx` and the sample: 0 warnings, 0 errors (warnings are errors in this repository), for `netstandard2.0` and `net10.0`.

## 1. What changed, file by file

Lines are `wc -l`; "before" is the working tree as step 1 left it at 19:40.

| File | Before | After | What |
| --- | ---: | ---: | --- |
| `src/emlang/Emlang/Linting/EmAst.cs` | 545 | 648 | The one reader. Root `types:`; `derived:` and `invariants:` beside `props:`; every prop and every value keeps line and column (`EmProp`, `EmValue`: scalar with `IsQuoted` and `IsNull`, list, mapping); tests and slices keep their line. `EmElementType.Kind()`, `EmTest.Kind()` |
| `src/emlang/Emlang/EmParser.cs` | 447 | 278 | No YAML in it any more. `EmSpec.Of(EmSubDoc)` builds the model from the parsed tree and from the linter's analyses; `EmParser.Parse` is `EmSpec.Of(EmAst.Parse(text))` |
| `src/emlang/Emlang/EmTypes.cs` | new | 605 | The type model (`EmType` and its seven records, `EmRange`, `EmLiteral`, `EmField`, `EmEnum`, `EmRecord`, `EmTypes`, `EmSignature`) and the parser of the type grammar (`EmTypeSyntax`) |
| `src/emlang/Emlang/EmInvariants.cs` | new | 44 | `EmDerived`, `EmInvariant`, `EmHolds`, `EmDecisionModel` |
| `src/emlang/Emlang/EmLifecycle.cs` | 61 | 80 | `Row(command)`, `IsTaken`, `Entered(event)`, `Phases()`: the matrix as data |
| `src/emlang/Emlang/Predicates/Predicate.cs` | new | 354 | The tree (9 predicate records, 8 term records), `PredicateWalk`, `PredicateText` (the printer) |
| `src/emlang/Emlang/Predicates/PredicateParser.cs` | new | 505 | Lexer and recursive-descent parser of the predicate grammar; the refusals it can see |
| `src/emlang/Emlang/Predicates/PredicateChecker.cs` | new | 508 | `PredicateScope`, the type checker, the refusals that need types |
| `src/emlang/Emlang/Linting/Types.cs` | new | 561 | `TypeAnalysis` (the seven type rules), `Resolution` (everything concluded from one document, computed once), `Finding` |
| `src/emlang/Emlang/Linting/Invariants.cs` | new | 230 | `InvariantAnalysis` (the five invariant rules, `during:` on an invariant) |
| `src/emlang/Emlang/Linting/Lifecycle.cs` | 802 | 814 | Reads the phase enum from `types:`; nothing else changed |
| `src/emlang/Emlang/Linting/Linter.cs` | 355 | 369 | 12 severities added; the three analyses reported through one call |
| `src/emlang/Emlang/Linting/EmFormatter.cs` | 140 | 233 | Writes `types:`, `derived:`, `invariants:`; values as YAML that reads back (see 7.2) |
| `src/emlang/Emlang/Linting/EmMatrix.cs` | 105 | 105 | One line: uses the shared analysis |
| `src/emlang/Emlang.Cli/Program.cs` | 374 | 386 | `em parse` prints types and the two keys |
| `src/xmlang/Xmlang/XmLinter.cs` | 399 | 393 | `$values` labels and "is this a list" are answered by the type, not by reading a note |
| `emlang-dialect.md` | 231 | 539 | Sections "A document", "Types", "Invariants"; 12 rows in the lint table; the rest brought in line |
| `xmlang-spec.md`, `README.md` | 430, 120 | 430, 120 | One sentence each (where phase values come from; what `Emlang` is) |
| `rfcs/0001-evidence/lob-ap.em.yaml` | 1 599 | 1 704 | +170, -65 (section 4) |
| `src/samples/RequestSample/Specs/time-off.em.yaml` | 224 | 239 | `types:`, 3 optionals, 2 state props the code had and the spec lacked, 2 invariants |
| `src/samples/RequestSample/RequestSample.csproj` | 18 | 20 | `ProjectReference` to `src/xmlang/Xmlang` instead of the NuGet package `Xmlang 0.6.0` |
| `src/samples/RequestSample/Web/Program.cs`, `Domain/State.cs` | 62, 29 | 67, 57 | Reads both specs through the library and prints what it read; the two invariants as hand-written predicates; endpoints for assign and reject (the sample could not leave `pending` before) |
| `src/samples/RequestSample/README.md` | 148 | 143 | Rewritten: says what is there (two specs, a hand-written decider, five endpoints) and what is not (no generator, no approval tests, no Razor interpreter, all of which it claimed) |
| `tests/Emlang.Tests/TypesTests.cs` | new | 584 | |
| `tests/Emlang.Tests/PredicateTests.cs` | new | 370 | |
| `tests/Emlang.Tests/InvariantTests.cs` | new | 308 | |
| `tests/Emlang.Tests/CorpusTests.cs` | new | 313 | The corpus fixtures, and one walk to C# and one to Lean |
| `tests/Emlang.Tests/FrontEndTests.cs` | new | 317 | The library as a generator's front end |
| `tests/Emlang.Tests/fixtures/corpus-*.em.yaml` | new | 106, 96, 91 | Every state predicate of the corpus, per game |
| `tests/Emlang.Tests/DialectExampleTests.cs` | 70 | 231 | 4 test methods to 15 |
| `tests/Emlang.Tests/FormatterTests.cs`, `LifecycleTests.cs`, `LintingTests.cs` | 244, 845, 399 | 364, 871, 403 | |
| `tests/Xmlang.Tests/DocumentsTests.cs`, `EmParserTests.cs`, `Fixtures.cs`, `XmLinterV06Tests.cs` | 75, 321, 49, 310 | 150, 348, 54, 315 | |
| `tests/Xmlang.Tests/Snapshots/ApprovalTests.EmSpecShape.verified.txt` | 361 | 644 | The one snapshot that changed |

The library went from 2 459 lines in 8 files to 5 338 in 15.

## 2. One reader

**Decision: `EmSpec` stands on top of `EmAst`; the two are not merged.** `EmAst` is syntax (what is written, where), `EmSpec` is the model (what it means). They answer different questions: the formatter and the test emitter need the tree with its positions and its values as written; xm and the decider emitter need the declared element, the resolved lifecycle, the checked predicate. Merging them would put "the occurrence with the most props" and "line 412, column 9" in one type.

What makes it one reader and not two:

- **One file names YamlDotNet**: `Linting/EmAst.cs`. A test reads the sources and fails if a second one does.
- **One analysis per document.** `Resolution.Of(subDoc)` computes types, lifecycle and invariants once per parsed document (a `ConditionalWeakTable` keyed by the document). `Linter.Lint` reports its findings; `EmSpec.Of` is its data. So the lifecycle xm resolves against is the lifecycle the lint rules ran on, by construction. The test that held two readings equal (`Both_readers_of_the_lifecycle_keys_read_the_same`) is gone; in its place one that the model is the linter's reading, and one that the same text gives the same model.
- `EmParser.cs` lost 169 lines and every YAML node.

Consequences for step 1's behaviour (meaning of keys and rules unchanged):

- The model now refuses what the linter's parser refuses. An unknown key in a slice (`notes:`) used to be passed over by `EmParser`; it is a `FormatException` with the line. A document without `slices:` used to throw `KeyNotFoundException`; an unknown root key is a `FormatException`, and a document with only `types:` is an empty model.
- A text with several YAML documents used to give the model of the first one, silently. It gives the merge.
- `EmSpec.Of` still throws on a lifecycle key on the wrong element or inside a test, with the old message: the model has no findings channel.

**Fit for a generator.** `netstandard2.0` and `net10.0`, the only dependency is YamlDotNet 16.3.0 (asserted from the csproj). No file, no console, no clock, no environment, no randomness anywhere in the library (asserted from the sources, 11 forbidden names). Collections come out in document order; no dictionary is enumerated for output except `EmSpec.Phases`, which xm already had.

### The public API a generator codes against

```
EmParser.Parse(string yaml) : EmSpec                 // throws FormatException with the line
EmAst.Parse(string yaml) : EmDocument                // the same tree, when the syntax is wanted too
EmSpec.Of(EmDocument | EmSubDoc) : EmSpec            // no second parse
Linter.Lint(EmDocument, ignore?) : LintIssue[]       // Rule, Message, Line, Column, Severity; every #error a generator wants

EmSpec
  Elements : EmElement[]          declared elements in document order; the props-richest occurrence
                                  declares; rejections declared by naming come last
    EmElement(Kind 'c'|'e'|'x'|'v'|'s', Lane, Name, Fields) { Line, Column }
    EmField(Name, Annotation) { Type : EmType?, Default : EmLiteral?, IsParam, Line, Column }
  FindCommand / FindEvent / FindRejection / FindView / FindState
  Types : EmTypes                 Enums : EmEnum(Name, Cases, Line, Column)
                                  Records : EmRecord(Name, Fields : EmField[], Line, Column)
                                  Enum(name), Record(name), Resolve(name), CasesOf(type), RecordOf(type)
  Slices : string[]   Chains : EmSliceChain(Slice, Steps)   Initiators : EmInitiator(Slice, Role, Origin, IsAutomation)
  Scenarios : EmScenario(Slice, Command, State, Phase, Success)
  Lifecycles : EmLifecycle[]      Lifecycle(model), LifecycleOf(command), During(command)
    EmLifecycle(Model, Positions, Absent, Commands, Events)
      Phases()                    positions without absent and present
      Row(command)                (position, rejection | null where taken) for every position: a guard
      Answer(command, position), IsTaken(command, position), Entered(event), Find(command)
    EmCommandLifecycle(Command, During, Otherwise, OtherwiseIn) . Refusal(position)
    EmEventLifecycle(Event, Enters)
  Models : EmDecisionModel[]      Model(name)
    EmDecisionModel(Name, PhaseEnum, Derived, Invariants)
    EmDerived(Name, Signature : EmSignature(Parameters : EmType[], Result : EmType), Line, Column)
    EmInvariant(Sentence, Holds, During, Line, Column) . PositionsIn(lifecycle), Reads(), ReadsDerived()
    EmHolds(Text, Predicate, Line, Column)           Predicate is the CHECKED tree
  ScopeOf(model) : PredicateScope                    to check a predicate the document does not hold
  Tests() : EmSpecTest(Slice, Test)                  Sources() : EmSubDoc[]

Syntax (namespace Emlang.Linting), for the tests emitter
  EmSubDoc(Slices) { Types }      EmSlice(Name, Elements, Tests) { Line }
  EmTest(Name, Given, When, Then) { Line } . Kind() : Decision | Fold | Projection | Other
  EmElement(Type, Name, Swimlane, Props, Line, Column) { Lifecycle, Derived, Invariants } ; Type.Kind() : char
  EmProp(Key, Value, Line, Column) . Text
  EmValue = EmScalarValue(Text, IsQuoted, IsNull) | EmListValue(Items) | EmMapValue(Entries), each with Line, Column

Types (namespace Emlang)
  EmType = EmScalarType(Scalar, Range?) | EmEnumType(Name) | EmRecordType(Name) | EmUnknownType(Name)
         | EmOptionalType(Of) | EmListType(Of) | EmMapType(Key, Value)          ToString() = the em spelling
  EmScalar { Bool, Int, Byte, Decimal, String, Guid, DateTimeOffset, DateOnly }
  EmRange(Min?, Max?) . Contains(value) ; EmRange.IsLawOn(kind)                  false on 'c'
  EmLiteral = EmNumberLiteral(Value, IsInteger) | EmBoolLiteral | EmStringLiteral | EmEnumLiteral(Case)
            | EmNoneLiteral | EmEmptyListLiteral | EmEmptyMapLiteral
  EmTypeSyntax.ParseProp / ParseSignature / Scalars / ReservedWords

Predicates (namespace Emlang.Predicates)
  Predicate = ImpliesPredicate(Premise, Conclusion) | OrPredicate | AndPredicate | NotPredicate(Operand)
            | QuantifiedPredicate(Quantifier, Binder, In, Where?, Body) { Over : List | Optional | Map }
            | ComparePredicate(Left, Operator, Right) | MemberPredicate(Item, In, Negated) { Over }
            | IsPredicate(Subject, Set | None | Empty) | TermPredicate(Term)
  Binder    = ElementBinder(Name, Index?) | EntryBinder(Key?, Value?)
  Term      = LiteralTerm | EnumCaseTerm(Enum, Case) | NameTerm(Name, Kind : Prop | Derived | Variable | Root)
            | CallTerm(Name, Arguments) { On } | FieldTerm(Of, Field) | CountTerm(Of) { Over }
            | CountWhereTerm(Variable, In, Where) | GroupTerm(Predicate)          every Term has Type : EmType
  PredicateParser.Parse(text, out issue), PredicateChecker.Check(tree, scope, out issues)
  PredicateWalk.Terms / Props / Derived ; PredicateText.Of(tree)
```

### What the application's generator computes, and where it is now

| Generator (`SpecModel`, `TestModel`, `Lifecycle`) | Library |
| --- | --- |
| `SpecElement`, props-richest rule, lane rule, rejections declared by naming | `EmSpec.Elements`, same order |
| `SpecProp.Name` PascalCased, `SpecProp.Type` as a C# type | **Not offered.** `EmField.Name` is the name as written and `Type` is data. What a name and a type become in C# is rules R1 to R6 of the proposal: a convention of the application |
| `SpecProp.Cases` | `spec.Types.CasesOf(field.Type)` |
| `SpecLifecycle` (the four keys as written) | Resolved: `EmLifecycle`. As written: `EmElement.Lifecycle` on the syntax element |
| `LifecycleModel.PhaseEnum`, `Phases`, `Commands` (a row per command), `Enters` | `EmDecisionModel.PhaseEnum`, `Phases()`, `Row(command)`, `Entered(event)` |
| `LifecycleModel.Errors` | `Linter.Lint`: every finding with an error severity (the rule ids start `em-lifecycle-`) |
| `SpecTest`, `TestStep`, `TestProp`, `ScalarValue` / `ListValue` / `MapValue` | `spec.Tests()`: `EmTest`, the syntax `EmElement`, `EmProp`, `EmValue`. A mapping is no longer opaque |
| The three test shapes (decide, fold, projection), in `TestsEmitter` | `EmTest.Kind()`, the linter's own reading |
| The sentinel `NotCreated`, `Fixtures.*`, method names from test names, `EmitTarget` | **Not offered**: the application's conventions |

Differences the next builder will meet:

1. The generator's readers accept `exception:` and `err:`; the dialect dropped them and the library refuses them.
2. The generator builds a matrix row for every `c:` element. The library puts a command in the model its decision tests give (DESIGN rule 1); a command without a decision test is in no lifecycle. In the three game specs every command has one.
3. `otherwise:` as a mapping is supported (`Refusal(position)`); the generator's `Lifecycle.One` is not.
4. A YAML null in a test is `IsNull` (the generator had the text `"null"`); a quoted scalar is `IsQuoted`.
5. `EmTest.When` is a list; the generator took the first.
6. A document that does not parse is a `FormatException` (with the line), not a crash to catch generically.

## 3. The two grammars as implemented, and the lint rules

### 3.1 Types

As the proposal's 1.3, plus one production:

```
prop      ::= type [ "=" literal ] [ "(@param)" ]
type      ::= simple | simple "?" | simple "[]" | "map<" key "," simple ">"
simple    ::= scalar [ range ] | Name
scalar    ::= "bool" | "int" | "byte" | "decimal" | "string" | "Guid" | "DateTimeOffset" | "DateOnly"
range     ::= "(" [ number ] ".." [ number ] ")"
key       ::= "Guid" | "string" | "int" | Name
literal   ::= number | "true" | "false" | quoted-string | enum-case | "none" | "[]" | "{}"
number    ::= [ "-" ] digits [ "." digits ]
types     ::= { Name ":" ( enum | record ) }      enum ::= case { "|" case }      record ::= { field ":" prop }
signature ::= type | type { "," type } "->" type
```

Where it differs from the proposal, and why:

| Difference | Why |
| --- | --- |
| `(@param)` is in the grammar, as the one suffix | The dialect has the note (projection arguments) and the proposal's grammar forgot it. "No free text after a type" would have made it malformed |
| The parser accepts a range on any scalar; the linter refuses it on a non-number | The proposal puts that under `em-type-default`, so it has to parse first |
| A map key that is a record is refused by the parser; a range on a key too | "A Name here must be an enum" is decidable when the name is read |
| Nothing is "declared twice" | A YAML mapping cannot hold a key twice: YamlDotNet answers `yaml parse error: Duplicate key A` before any rule runs. The proposal's half of `em-type-unknown` cannot occur |
| A refusal says where the thing goes | `GamePhase (lobby|started)`, `byte (0-100)`, `IReadOnlyList<X>`, `X[][]`, `int? (0..9)`, trailing prose, `= null` each get their own sentence (18 cases in `TypesTests`) |
| Reserved words | A case or a field may not be `true`, `false`, `none` or a reserved word of the predicate language: it could not be written in a default or a predicate |

What is checked in tests (`em-test-value-type`), exactly:

- Checked: `null` only on an optional; a number on a number, whole on `int` and `byte`, fitting `int` and `byte`, and inside the range **where the range is a law** (not on a command prop); `true`/`false` on `bool`; on an enum only a case (an enum prop has no fixtures: the generator always emits `Enum.Case`); `yyyy-MM-dd` on `DateOnly`; a date and time with its offset on `DateTimeOffset`; a Guid literal on `Guid`; a sequence on a list item by item; a mapping on a record field by field and on a map entry by entry; a quoted scalar is a string and never a fixture name.
- Not checked: a bare word that is an identifier and no literal, on any type but `string` and an enum. It names a fixture; whether the fixture exists, its type and its value are C#. On a `string` everything is a value.
- A prop the element does not declare: `em-test-prop-undeclared`. An element no step declares: nothing.

### 3.2 Predicates

Exactly the proposal's EBNF (2.3). Implementation notes that are not in it:

| Point | As implemented |
| --- | --- |
| A chain `a <= b < c` | Parsed to `And(Compare(a, <=, b), Compare(b, <, c))`; there is no chain node. What is wrong with `b` is reported once |
| `( predicate )` standing alone | Is that predicate; `GroupTerm` is left only where it is compared (`(a == b) == true`) |
| `enum-case` in `literal` | Cannot be told from a name by the parser. It is a `NameTerm` until the checker makes it an `EnumCaseTerm`, typed by the other side of its comparison, by the collection of its `in`, or by the parameter it is passed for (the last two are additions) |
| A quantifier inside a `where` | In parentheses, also in `count(x in t where ...)`, where the closing parenthesis would have sufficed. One rule |
| `count(x in t where w)` | Lists only. The proposal types `count(t)` and is silent on this form |
| `f()` | Refused for a derived prop without parameters: one spelling |
| A call | At the head of a path only, as the EBNF says. `x.f(...)` is told so |
| Binders | A binder may not hide a prop, a derived prop or an outer binder. `_` only in a map binder |
| Reserved | `all any in where is not and or implies count true false`; contextual: `at set none empty` |
| Numbers | `-` directly before a digit is a sign unless a term stands before it: `x -1` is arithmetic and refused |

Typing is the proposal's table. A prop whose annotation is malformed is declared and untyped: a predicate that reads it is not blamed a second time.

**Refused (2.8), each with its reason** (`em-invariant-refused`): indexing and lookup `x[...]`; `+ - * / %`; `sum max min avg round floor ceil abs ...` called as functions; an optional compared with a value; `null`; `let`; `before`, `after`, `command`, `events` (the roots of a law, said to be that); `previous old once since ever always ...`; `now today context user ...`. Recognised and redirected, as `em-invariant-malformed`: `&&`, `||`, `!`, `=`, `=>`, `->`, `<>`, `:`, single quotes, `forall`, `exists`, `if ... then`, `is not`.

**The four-root hook.** `PredicateScope` takes named roots; `NameKind.Root` resolves them; `CallTerm.On` is a receiver the invariant grammar never writes. A test checks `count(events.LiabilityReversed) == 1 and (all e in events.LiabilityReversed, e.amount == before.totalAmount and e.amount > 0) and command.expectedVersion == before.version` in a scope with four roots, with the checker unchanged. Laws need a `laws:` key, `+`/`-`, and calls after a dot. None is built.

**Designed for two emitters.** `CorpusTests` holds a C# emitter and a Lean emitter over the checked tree, about 70 lines each. From `all l in lots, all (p, _) in l.bids, any q in players, q.playerId == p` they give `s.Lots.All(l => l.Bids.All(kv => s.Players.Any(q => q.PlayerId == kv.Key)))` and `∀ l ∈ s.lots, ∀ kv ∈ l.bids, ∃ q ∈ s.players, q.playerId = kv.1`: the proposal's 2.5 text for row 13, expression for expression. They are sketches in a test, not a product.

### 3.3 Twelve new rules (35 in all), one message each

| Rule | Severity | Example, as printed |
| --- | --- | --- |
| `em-type-malformed` | error | ``prop 'phase' of state 'Game': `GamePhase (lobby|started)` declares an enum inline: declare it once in the root `types:` section (`GamePhase: lobby | started`) and name it here (`GamePhase`)`` |
| `em-type-unknown` | error | ``prop 'scores' of view 'Roster' names the type 'Score', which `types:` does not declare`` |
| `em-type-default` | error | ``prop 'current' of state 'Game': the default `none` is not a value of `int`: `none` is the empty optional, and `int` always has a value`` |
| `em-type-map-on-wire` | error | ``prop 'deck' of event 'Dealt' reaches a map through record 'Deck', whose field 'rounds' reaches a map through record 'Round' (field 'bids': `map<Guid, decimal>`): a map belongs to the folded state, and an event stays flat (a list of records that carry the key)`` |
| `em-type-unused` | warning | `type 'Orphan' is declared and no prop reaches it` |
| `em-test-value-type` | error | ``test "a lobby of three rounds": prop 'roundCount' of event 'LobbyOpened' is `int (4..21)`, and `3` is outside the range (4..21), which is a law on an event, a state or a view`` |
| `em-test-prop-undeclared` | error | `test "pinned": prop 'q' is not declared on view 'Card' (p, players, direction)` |
| `em-invariant-malformed` | error | ``invariant "the current lot is in the deck" of 'Game': `&&` is written `and` (at `&& currentLotIndex < count(l...`)`` |
| `em-invariant-type` | error | `invariant "the current lot is in the deck" of 'Game': 'currentLotIndx' is no prop of 'Game', no derived prop and no bound name` |
| `em-invariant-refused` | error | ``invariant "the current lot is in the deck" of 'Game': `lots[...]`: indexing and lookup are not in the predicate language: `x[i]` and `m[k]` are partial, and the first thing they do is throw on the states an invariant exists to catch (the index outside the list, the key that is not there). Enter the collection with a quantifier: `all l at i in lots where i == currentLotIndex, ...`, `all (k, v) in m where k == p, ...` (at `[currentLotIndex].resolved`)`` |
| `em-invariant-only-phase` | warning | ``invariant "the current lot is in the deck" of 'Game' reads no prop but `phase`: it is a statement about the lifecycle and belongs in `during:` and `enters:` `` |
| `em-derived-unused` | warning | `derived prop 'totalScore' of 'Game' is read by no invariant: the declaration exists for the predicates` |
| `em-lifecycle-unknown` (extended) | error | `` `during:` of invariant "the current lot is in the deck" of 'Game' names 'absent': an invariant is never checked while the model is absent`` |

`em-test-prop-undeclared` and `em-invariant-refused` are mine (7.1). The step 1 message for an unreadable `phase` prop changed its wording, because the enum is now read from `types:`.

### 3.4 The dialect text and the test that holds it

`emlang-dialect.md`: 231 to 539 lines. New: "A document", "Types" (grammar, `types:`, defaults and the empty state, ranges, values in tests), "Invariants" (the keys, the grammar, the forms, typing, meaning and when it is checked, what is refused and why). `DialectExampleTests` went from 4 test methods to 15: every yaml block parses and holds to the type and invariant rules; the lint table is exactly the linter's 35 rules; the scalars of the type grammar, its literals and its reserved words are the parser's; the words and symbols of the predicate grammar are the parser's; each of the 15 predicates the text shows as a form types on the text's own example model; each of the 8 it shows as refused is refused with a reason of more than 80 characters; each alternative it offers instead is in the language. Two of my own sentences failed that last test on the first run: I had offered `all (k, v) in l.bids ...` with `l` bound nowhere.

## 4. lob-ap

`rfcs/0001-evidence/lob-ap.em.yaml`: 1 599 to 1 704 lines (+170, -65). 78 tests, 260 props in steps. Before, with the new linter: 37 errors (33 `em-type-unknown`, 3 `em-type-malformed`, 1 `em-lifecycle-unknown`). After: **0 errors**, 38 warnings (`em-view-prop-untraced`, older than this run). `lob-ap.xm.yaml` lints clean against it, unchanged.

- A `types:` section of 70 lines: 2 enums, 15 records.
- 32 props in steps and 13 record fields carry a range (`version: int (0..)`, `expectedVersion`, `paymentTermsDays`, `totalAmount: decimal (0..)`, `vatRate: decimal (0..100)`, the counts).
- 14 shape comments beside a prop are gone; the 8-line glossary of "intended C# types" in the header became 13 lines on what typed means.
- 3 invariants (11 lines) with a 13-line comment on what is not there.

**What the typing found wrong in the document.** None of it was a test value: the 78 tests gave no `em-test-value-type` and no `em-test-prop-undeclared`. What was loose was the declarations:

| # | Found | Decided (marked `# DECISION:` in the file) |
| ---: | --- | --- |
| 1 | `InvoiceRow`: one name, two shapes (9 fields in the invoice list, 5 on the supplier's open invoices) | Two records: `InvoiceRow`, `OpenInvoiceRow` |
| 2 | `SkippedInvoice`: named inside `BulkResult`, defined nowhere | `{ invoiceId: Guid, rejection: string }`: an invoice is skipped by one rejection of `ApproveInvoice` |
| 3 | 8 of the 14 record names had field names in a comment and no or partial field types | Typed from the props of the same name on events and state |
| 4 | `dueDate: DateOnly` on two commands, two events, a view and the state, while `SubmitInvoice` answers `InvoiceIncomplete` for a "missing due date" | `DateOnly?` in those 6 places. The Lean spike (S5) had to make the same choice by hand |
| 5 | `comment: string  # OPTIONAL on approve` | `string?`, 3 places: a comment said what a type can say |
| 6 | `SupplierStatus (active|inactive)` twice, `SupplierStatus` bare twice, one enum four ways | Declared once |
| 7 | A record written `{ ..., dueDate: DateOnly? }` in flow style | YamlDotNet reads it; PyYAML refuses it (`expected ',' or '}', but got '?'`). The three records with an optional last field are in block style; the dialect text says so. Found only because a counting script used another YAML reader |

**Invariants declared on `Invoice`** (the corpus rows of kind b that belong to it: 53, 55, 64):

| Sentence | `during:` | `holds:` |
| --- | --- | --- |
| outside draft and discarded the total is positive | `[submitted, onHold, approved, rejected, scheduled, paid, voided]` | `totalAmount > 0` |
| a hold remembers where it was held from, and nothing else does | (every position) | `phase == onHold implies any h in heldFromPhase, h == submitted or h == approved` and `phase != onHold implies heldFromPhase is none` |
| a paid invoice has a payment run on record | `paid` | `paymentRunId is set` |

**On `Supplier`: none.** Its one corpus row (65, "a supplier with open invoices cannot be deactivated") is about one decision and reads another model's state through the context.

**What the language cannot say, and why** (the other 14 AP rows of the corpus):

| Rows | Why not a predicate over the state |
| --- | --- |
| 54, 56, 62, 63a | Nothing to say: they follow from the declared lifecycle (voided and discarded are final; paid only after approved and scheduled; every phase reachable; the phase checked first) |
| 60 | Nothing to declare: the generated test asserts that every taken cell is accepted at least once |
| 50, 57, 58, 59, 61 | A law about one decision: it relates the command or the events to the state (nobody approves an invoice they created; a compensation carries the total; a run pays the total; the creator is whoever drafted; the version counts up by one). The four-root shape; not built |
| 63b | About which rejection answers first: not a predicate at all |
| 51, 52 | The past. The state does not remember who wrote and who approved, nor on which total (DESIGN ruling 12: outside this run) |
| 65 | Another model's state |

## 5. Before-numbers on the three game specs

`C:\code\GitHub\kvissig.se\specs\*.em.yaml`, read-only, as they stood at 20:13 (the files were being edited by another builder during the run; they had the lifecycle and no `types:`). The linter built from source, `lint.ignore: []`. The installed `em` 0.9.1 on the same files: 0 errors; 8, 10 and 7 warnings (`em-view-prop-untraced`).

| | blindbudet | mer-eller-mindre | tank-till-tusen | Sum |
| --- | ---: | ---: | ---: | ---: |
| Lines | 1 251 | 1 652 | 1 373 | 4 276 |
| Tests | 54 | 62 | 57 | 173 |
| Props in `steps` | 85 | 111 | 85 | 281 |
| `em-type-malformed` (an annotation that is free text) | 2 | 13 | 5 | **20** |
| of which an inline enum note | 1 | 7 | 3 | 11 |
| of which a range written `(0-100)` or `(4-21)` | 0 | 5 | 1 | 6 |
| of which `IReadOnlyList<X>` | 1 | 1 | 1 | 3 |
| `em-type-unknown` (a prop that names a record defined only in a comment) | 8 | 10 | 11 | **29** |
| distinct such names | 6 | 8 | 6 | 20 |
| lines with a shape comment `# {` | 9 | 10 | 7 | 26 |
| `em-lifecycle-unknown` (the phase enum is an inline note, so the positions are unreadable) | 1 | 1 | 1 | 3 |
| `em-view-prop-untraced` (warning, older) | 8 | 10 | 7 | 25 |
| **Errors** | **11** | **24** | **17** | **52** |

So 20 of 281 annotations (7%) were free text, and 29 more name a type that exists only in a comment. While the phase enum is unreadable the lifecycle rules do not run for the model and no test value on a malformed prop is judged, so these counts hide what comes after.

To see what comes after, I ran the mechanical part of the conversion on scratch copies (a 20-line script over the whole text, comments included: 13 enum notes replaced by names and 5 enums declared, 8 ranges rewritten, 5 generics respelled): **only `em-type-unknown` remains** (9, 11, 12), no lifecycle finding returns, and no test value is wrong. What the next builder faces is writing the 22 record definitions and the one enum the proposal counts, and the 8 state props and 3 defaults it lists; the linter will then check the values of 173 tests against them for the first time.

`tests/Emlang.Tests/fixtures/corpus-*.em.yaml` hold the `types:` section and the state element of each game as the proposal gives them, with all 49 invariants (19, 15, 15; 24, 21 and 20 predicates) written and linting clean. They are fixtures of the language, not the specs, but the blocks can be lifted.

## 6. Tests and snapshots

| | Before | After |
| --- | ---: | ---: |
| Emlang.Tests | 107 | 464 (171 test methods) |
| Xmlang.Tests | 87 | 90 (82 test methods) |
| Total | 194 | **554 passed, 0 failed, 0 skipped** |

- **Snapshots: 1 changed, 0 added.** `ApprovalTests.EmSpecShape.verified.txt`, 361 to 644 lines: every field gained `Type`, `Line` and `Column`, every element `Line` and `Column`, and the model `Types` and `Models`. Read before it was accepted. The other 11 are byte for byte as they were.
- **Fixtures changed deliberately: 8 documents.** The phase enum moved to a `types:` section in `LintingTests.Clean`, three documents of `LifecycleTests`, `EmParserTests.Lifecycle`, `Xmlang.Tests/Fixtures.Em` and `XmLinterV06Tests.Em` (the last two also declare the records they named); one formatter document. In `Clean` the section stands last, so the line numbers the lifecycle tests pin did not move.
- **Assertions changed deliberately:** the theory on an unreadable `phase` became four facts (reserved name; not an enum; enum not declared; the old inline note, with its message); two `(@param)` cases use a range instead of an enum note; two `EmField` equalities now compare the type; "a document without `slices:` throws `KeyNotFoundException`" became "an unknown root key is refused" and "a document of only types is a model"; "an unknown slice key is passed over" became "is refused".
- `ring.em.yaml` and `backwards.em.yaml` are untouched and give the findings they gave.
- No test skipped, no assertion weakened. Most of the 360 new test cases pin an exact message. The ones that failed on their first run failed for my arithmetic (line numbers, counts of predicates), not for the behaviour, with two exceptions that were defects and are fixed: a chain reported an unknown middle term twice, and the printer wrote `(not all x in xs, p) and q` for `not (all x in xs, p) and q`. A third defect was found while writing the tests: `let t = ...` was answered as "`=` is not a comparison", because the lexer stopped before the parser could see `let`.

## 7. Decisions, and where the design was wrong

### 7.1 Decisions the design did not settle

1. **One reader by layering** (section 2), with the analyses computed once per document.
2. **`(@param)` kept**, as the one suffix of the type grammar.
3. **Two rules beyond the proposal's lists.** `em-test-prop-undeclared`: a prop with no declaration has no type, and saying so under `em-test-value-type` would misname it. `em-invariant-refused`: a refusal is not a syntax error and not a type error; with its own id the first `sum(...)` gets the reason, and the refusals can be counted, which the proposal's risk 5 asks to watch.
4. **A default on a command, an event or a view** is `em-type-default`. The proposal defines a default on a record field and on a state prop only.
5. **A range on a view prop is a law**, like one on an event. The proposal names events and state.
6. **Range hygiene under `em-type-default`**: no end at all, non-whole ends on `int`, ends outside `byte`.
7. **Test values**: date and Guid literals are checked; an enum prop takes no fixture; an inline mapping is checked against the record instead of being refused (the generator refuses maps today; that is its choice).
8. **Which occurrence declares a test's element**: the richest one in the same swimlane, else the richest. Two views may share a name across swimlanes.
9. **Zero values**: an enum starts at its first case; a model's `phase` has no value while it is absent. A state prop of a record type must be `T?` (no literal is a record).
10. **Predicate details** of 3.2: lists only in `count ... where`, no `f()`, binders hide nothing, enum cases also typed by `in` and by a parameter.
11. **`em-invariant-only-phase` also fires on a predicate that reads nothing** (`1 <= 2`).
12. **`derived:` and `invariants:` on several occurrences of one state merge**; a name twice is an error. A derived prop may not have the name of a prop.
13. **`during: present`** is accepted on an invariant of a model without phases.
14. **`em-type-unused` counts a type reached only through a derived prop's signature as reached.**
15. **`em fmt`** (7.2).
16. **Sample**: two state props (`approvedAt`, `rejectedAt`) that `State.cs` had and the spec lacked were added to the spec, and three props the code had as nullable were typed `T?`. The same drift, in small, that the proposal's 1.2 lists for the games.

### 7.2 Where DESIGN.md, the proposal or step 1 turned out wrong or unworkable

- **`em fmt` changed the meaning of test values, and typing made it visible.** Ported from the Go reference, it wrote a list as `[a b]`, a null as `<nil>` and an empty string as nothing. Read back, those are a one-item list, the string `<nil>` and a null. Step 1's report said the formatted lob-ap "lints the same (checked)"; with typed props it would have given an `em-test-value-type` for every list in a test. `em fmt` now writes YAML that reads back as the same value; a test formats lob-ap and time-off and compares rules, types, lifecycles and invariants before and after.
- **`em fmt` still sorts the props of every element**, as the reference does. For a command or an event the application generates a positional record in spec order, so formatting a spec reorders constructor parameters. I did not change it (it is older than step 1 and the application's fixtures may depend on the order); record fields in `types:` are not sorted. It should be decided.
- **Proposal 1.9, "a name declared twice"**: cannot occur (3.1).
- **Proposal 1.3, YAML notes**: incomplete. `T?` before `}` in a flow mapping is refused by PyYAML (finding 7 of section 4).
- **Proposal 1.3**: no `(@param)`.
- **Proposal 2.3, `enum-case` as a literal**: not parseable as such; it is a resolution, not a token.
- **Proposal 3.2**, `after.totalScore(e.playerId)`: outside the path grammar of 2.3, which allows a call at the head only. The tree has the receiver slot; the grammar of laws will have to add it.
- **Proposal 2.7** folds refusals into "malformed": split, decision 3.
- **The proposal's counts held.** 19, 15 and 15 invariants; all 34 state predicates of 2.4 parse and type as written once the names are the game's; 4 read a derived prop. The prediction that no row needs arithmetic held.
- **Step 1, two notions of "the declaring occurrence" remain.** `Linter`'s fold and view rules key an element by kind and name; `EmSpec` and the type rules also by swimlane. They differ only for two views with one name in two swimlanes, which no document has. Reported, not unified, because unifying changes what step 1's rules see.
- **Step 1's `EmParser` read only the first YAML document of a stream**, silently. Fixed by the merge.

## 8. What I could not do, or did not

- **The three game specs are not converted** and the application's generator still walks the YAML itself: both are the next builder's. The library has not been loaded inside a compiler; it compiles for `netstandard2.0` with warnings as errors and its tests run on `net10.0`.
- **No Lean emitter and no C# emitter**, only the two sketches in `CorpusTests`.
- **No decision laws.** The hook is there and tested; no `laws:` key, no `+`, no call after a dot.
- **The linter evaluates nothing.** Whether an invariant holds, on a fold test's result or anywhere, is the generated test's. A fixture is C#: the linter cannot say that `martin` exists or is a `Player`.
- **A finding in a predicate points at the line of its `holds:`** and quotes the text from where it stopped; it has no column inside a scalar folded over several lines.
- **Not detected**: a record that holds itself without an optional or a list between; a flow-style record with a trailing `?` (the reader does not keep the style); two sentences that would give one method name.
- **`time-off.xm.yaml`** keeps its one error (`xm-surface-without-view`), an experience judgment. The xm side (roles, resolver, the README's claim of an interpreter) is another builder's and untouched; `XmLinter` changed only where it read enum notes.
- The 38 `em-view-prop-untraced` warnings of lob-ap are untouched. CI was not run. The dialect's frontmatter still says `release: emlang-v0.5.0`.

## 9. For the article

What surprised me is that typing the testbed found nothing wrong in any of its 78 examples and seven things wrong in its declarations: one name with two shapes, a record named and defined nowhere, a due date typed as always present in a document whose own rejection says it can be missing. The examples had been right all along; it was the vocabulary they were written in that nobody had ever been made to close. A reader would not expect the type system's first victim to be a tool: the formatter had been turning every list in a test into a single string and every null into the text `<nil>`, and for as long as a prop's value was free text there was no one to notice. The predicate language is 500 lines of parser and 500 of checker, and a good part of both is refusals: the work was less in saying what a predicate may say than in answering, with a reason, the eight things someone will reach for first, and the documentation of those refusals failed its own test twice because the alternatives I offered did not type. And the sentence that the proposal predicted would need defending held without a fight: 49 invariants over three games, lists inside maps inside records, and not one of them needed arithmetic.
