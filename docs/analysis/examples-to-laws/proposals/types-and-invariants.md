---
title: "Typed props, invariants, decision laws and the generated random-history test"
description: "Proposal for steps 2 to 4 of the examples-to-laws run: a closed type grammar, a predicate language sized by a corpus of 67 properties, a shape for decision laws, and the derivation of a random-history test from the lifecycle, the initiators and the typed props."
created: 2026-12-20
status: proposal, for the lead to decide from
language: en
---

# Typed props, invariants, decision laws and the generated random-history test

Proposal for steps 2 to 4 of `../DESIGN.md`. A read-only study: nothing was built and nothing was
run. Every statement about code comes from reading the file named beside it; every "red today"
is a prediction from reading a body, not an observation. Where I disagree with `DESIGN.md` or with
the brief, section 7 says so with the evidence.

## 0. The recommendation in one table

| Question | Recommendation |
| --- | --- |
| 1. Typed props | A closed grammar: 8 scalars, an optional numeric range, four shapes over a simple type (`T`, `T?`, `T[]`, `map<K, T>`), named records and enums in a root `types:` section, defaults written `= literal`. A range on a command prop is the expected domain; on an event or state prop it is a law. The state record and every record it holds can be generated in all three games with six rules, and the rest of the hand-written code compiles unchanged. The spec lacks 8 state props, 3 defaults, and the definitions of 22 records and 1 enum. |
| 2. Invariants | `invariants:` on the state element, each named by its sentence, with `holds:` (a predicate) and an optional `during:`. Hand-written functions are declared under `derived:`. The language has quantifiers over lists, maps and optionals, comparisons, `count`, membership; no arithmetic, no indexing, no lookup. Of the 34 corpus rows that are predicates over the state, 32 are written in it in full, 1 in half, 1 only through a derived prop. |
| 3. Decision laws | The lead's shape (a scenario with variables) says 3 of the 13 rows as it stands and 6 with a clause over the variables. One predicate over `before`, `command`, `events`, `after` says 9, and it is the invariant language with four roots; the scenario form is sugar for it. Wait until invariants are in use, but give the step 3 harness the four-root hook from the start. |
| 4. Random histories | The policy is derived from three things the document already declares: the lifecycle (`during`, `enters`), the initiators (a processor's command is in turn after the events its slice lists before `auto:`), and the typed props matched to the state by name. One required hand-written method per game (the context), optional per-prop draws. 500 histories of at most 150 decisions per model, about one second; a fixed seed plus the seed of the day. |

Build order I recommend: types (2a), random histories (3), invariants (4), generated records (2b).
Sizes in section 5.

---

## 1. Typed props (step 2)

### 1.1 Inventory

Counted by a script over every `props:` mapping of a step (tests excluded) in the four documents:
**541 annotated props, 59 distinct annotation texts.** By element kind: events 231, views 160,
commands 112, state elements 38.

| Class | Distinct | Uses | The annotations |
| --- | ---: | ---: | --- |
| Scalar | 7 | 426 | `Guid` 179, `int` 84, `string` 76, `DateTimeOffset` 40, `DateOnly` 21, `decimal` 20, `bool` 6 |
| Scalar with a range written as a note | 2 | 6 | `byte (0-100)` 4, `int (4-21)` 2 |
| Optional scalar | 4 | 9 | `string?` 4, `DateOnly?` 2, `Guid?` 2, `int?` 1 |
| List of scalar | 2 | 21 | `Guid[]` 20, `int[]` 1 |
| Enum with its cases in a note | 7 | 14 | `Direction (mer\|mindre)` 6, `Difficulty (familj\|klassisk\|svår)` 2, `SupplierStatus (active\|inactive)` 2, the four phase enums 1 each |
| Enum by bare name | 2 | 4 | `InvoicePhase` 3, `SupplierStatus` 1 |
| Optional enum, list of enum | 3 | 3 | `InvoicePhase?`, `SupplierStatus?`, `InvoicePhase[]` |
| Named record | 2 | 5 | `Solution` 4, `OutstandingCounts` 1 |
| Optional record | 1 | 1 | `BulkResult?` |
| List of named record | 26 | 49 | `InvoiceRow[]` 8, `InvoiceLine[]` 6, `Player[]` 6, `ScoreboardEntry[]` 6, `ApprovalRow[]` 2, and 21 used once |
| A C# generic spelled out | 3 | 3 | `IReadOnlyList<LotRound>`, `IReadOnlyList<QuestionRound>`, `IReadOnlyList<PuzzleRound>` |
| **Total** | **59** | **541** | |

What the script cannot see, because it is in comments:

| In comments only | Where | Count |
| --- | --- | ---: |
| A record's shape beside a prop (`Player[]   # { playerId: Guid, name: string, isHost: bool }`) | all four | 8 + 10 + 8 + 14 lines |
| A record's shape as a block (`# LotRound = { ... }`, `# QuestionRound = {`, `# PuzzleRound = {`) | the three games' state elements | 3 blocks, 8 or 9 lines each |
| Maps (`IReadOnlyDictionary<Guid, decimal>`, `<Guid, int>`, `<Guid, Direction>`, `<Guid, Solution>`) | the same blocks and the headers | 3 + 5 + 4 mentions |
| Optionals of the held records (`decimal?`, `Direction?`, `byte?`, `DateTimeOffset?`, `Solution?`) | the same blocks | 6 fields |
| An enum (`Operator   enum Add\|Sub\|Mul\|Div`) and two records (`Step`, `Solution`) | header of `tank-till-tusen.em.yaml:88-92` | 3 |
| Derived members (`# DERIVED (computed, NOT stored ...)`) | the three state elements | 5 + 8 + 8 names |
| Defaults | nowhere | 0 |

So the type vocabulary in use is small and regular: every one of the 59 annotations, and every
shape in a comment, is one of **four shapes over a scalar, an enum or a named record**. No list of
lists, no optional list, no map on a command, an event or a view.

### 1.2 What free text has let drift

Found while going field by field against the C#. Each is a place where "the annotations ARE the
intended C# types" is not true today.

| # | Document says | Code says | Where |
| ---: | --- | --- | --- |
| 1 | BlindBudet state: 7 props | `AuctionState` stores 10: also `PackId`, `FinalScoreboard`, `WinnerIds` | `blindbudet.em.yaml` `s: Game`; `src/Blindbudet.Domain/State.cs:58-70` |
| 2 | Mer eller Mindre state: 7 props | `GameState` stores 10: also `QuestionPackId`, `FinalScoreboard`, `WinnerIds` | `State.cs:79-91` |
| 3 | Tänk Till Tusen state: 7 props | `TankState` stores 9: also `FinalScoreboard`, `WinnerIds` | `State.cs:57-68` |
| 4 | `currentLotIndex: int` (and the two sisters) | `= -1` in the empty state. The crash BB8 (a bid in the lobby) was `Lots[-1]`: the value that mattered was the one the document does not carry | `State.cs:64`; `prototypes/lean/edge-cases/RESULTS.md` |
| 5 | `OutstandingSolution = { ..., deadline: DateTimeOffset }` | `DateTimeOffset? Deadline`; the prose two lines up says "deadline is null before the round starts" | `tank-till-tusen.em.yaml:557`; `Projections.cs` |
| 6 | `Question = { questionText, itemA, itemB, valueA, valueB, unit, differencePrompt }`, 7 fields | 8: `string? Source = null` | `mer-eller-mindre.em.yaml:181`; `Questions.cs` |
| 7 | `packs: AuctionPack[]   # { packId, name, lotCount: int }` | `AuctionPack(PackId, Name, IReadOnlyList<Lot> Lots)` with a derived `LotCount`: one name, a view row in the document and the pack itself in the code. Same for `QuestionPack` | `Lots.cs`; `Questions.cs` |
| 8 | `players: Player[]` and, two lines below on the same element, `lots: IReadOnlyList<LotRound>` | the same C# type constructor | the three state elements |
| 9 | `QuestionPack { packId: Guid, ... }` | `string` (a slug) | `specs/CLAUDE.md`, "Complex element types" |
| 10 | `InvoiceRow[]   # { invoiceId, invoiceNumber, amount, phase, dueDate }` and `InvoiceRow[]   # { invoiceId, invoiceNumber, supplierName, totalAmount, currency, dueDate, phase, createdBy, updatedAt }` | one name, two shapes, no field types | `lob-ap.em.yaml:278` and `:1170` |
| 11 | `dueDate: DateOnly` on the Invoice state | the Lean body had to choose `Option Date` ("CHOSEN: optional"): a draft has none | `s5-lob-lean-first/S5/Vocabulary.lean:414` |
| 12 | `SkippedInvoice[]` inside `BulkResult` | defined nowhere | `lob-ap.em.yaml:733` |

The Lean spike met rows 1 and 8 on its own: `S2/BlindBudet/Spec.lean` lists as its only departures
from the YAML that `packId`, `finalScoreboard` and `winnerIds` are added and that `lots` is
respelled `LotRound[]`.

### 1.3 The grammar

A prop's value in `steps` is one string in this grammar and nothing else. No free text after it;
prose goes in a YAML comment.

```
prop      ::= type [ "=" literal ]
type      ::= simple                          exactly one value
            | simple "?"                      none, or one value
            | simple "[]"                     an ordered list
            | "map<" key "," simple ">"       keyed; one entry per key; keeps insertion order
simple    ::= scalar [ range ] | Name
scalar    ::= "bool" | "int" | "byte" | "decimal" | "string"
            | "Guid" | "DateTimeOffset" | "DateOnly"
range     ::= "(" [ number ] ".." [ number ] ")"     int, byte, decimal only; inclusive; an end may be left open
key       ::= "Guid" | "string" | "int" | Name       a Name here must be an enum
literal   ::= number | "true" | "false" | quoted-string | enum-case | "none" | "[]" | "{}"
Name      ::= a PascalCase identifier declared in the root `types:` section
```

Four shapes, one level deep. A list of lists or a map of lists is written by naming a record. This
is exactly what the four documents use (1.1); it is a rule, not a gap.

The root section:

```
types     ::= { Name ":" ( enum | record ) }
enum      ::= case { "|" case }               a YAML scalar:    mer | mindre
record    ::= { field ":" prop }              a YAML mapping, in field order
```

| em | C# (what the hand-written code uses today) | Zero value | Lean (the spikes' choices) |
| --- | --- | --- | --- |
| `bool` | `bool` | `false` | `Bool` |
| `int` | `int` | `0` | `Int` (unbounded; C# wraps) |
| `byte` | `byte` | `0` | `Int`, with `0 ≤ x ≤ 255` in the generated well-formedness predicate |
| `decimal` | `decimal` | `0` | `Int`, a count of one common unit (S2; sound for order, equality and ratios by `winnerProfit_unit`) |
| `string` | `string` | `""` | `String` |
| `Guid` | `Guid` | `Guid.Empty` | `structure Guid where val : Nat` |
| `DateTimeOffset` | `DateTimeOffset` | `default` | `structure DateTimeOffset where ticks : Int` |
| `DateOnly` | `DateOnly` | `default` | `structure DateOnly where days : Int` |
| `T?` | `T?` | `null` | `Option T` |
| `T[]` | `IReadOnlyList<T>` | `[]` | `List T` |
| `map<K, T>` | `IReadOnlyDictionary<K, T>` | `new Dictionary<K, T>()` | `List (K × T)` in insertion order, with `Nodup` keys in the well-formedness predicate (S2's `bids_nodup`) |
| an enum | `enum`, cases PascalCased in order | its first case | `inductive ... deriving DecidableEq, Repr` |
| a record | `record` (1.6 says which kind) | none: it must be given | `structure`, defaults as `:=` |
| a range | no change to the C# type | | no change to the Lean type; one conjunct of the generated well-formedness predicate (S2 wrote these by hand as `LotRound.WF` and `Event.OK`) |

Checked against the code: every stored member of the three `State.cs`, the records of `Lots.cs`,
`Questions.cs`, `Puzzles.cs` and the view records of the three `Projections.cs` has a C# type in the
second column. `byte` is in the list only because the code uses it (`CorrectDifference`,
`GuessedDifferenceNormalized`, `DifferencePoints` and the return type of `NormalizeDifference`).
With ranges typed, `int (0..100)` says more; dropping `byte` is a later cleanup that touches the
hand-written code, so it is not in this proposal.

YAML notes for whoever converts the documents (both follow from YAML's plain-scalar rules):

- A type holding `[`, `{` or `,` cannot sit unquoted in a flow mapping. Records with a list or a
  map field are written in block style; `em fmt` should do it.
- No type and no default begins with a character YAML reserves, so in block style nothing needs
  quotes: `bids: map<Guid, decimal (0..)> = {}` is a plain scalar.

### 1.4 Where record and enum definitions live: a root `types:` section

| Argument | Evidence |
| --- | --- |
| A definition used by several elements has no single element to live on | `Player` is read by the Roster view and the state; `ScoreboardEntry` by an event, a view and the state; `Solution` by a command, two events, a view and two records; `Lot` by an event and by `LotRound` |
| The dialect says document order carries no meaning (rule 5) | "On the element that introduces it" needs a notion of first, which the dialect has just refused |
| Several homes already cost a rule | `SpecModel.cs:43-47`: "the props-richest occurrence defines the surface", because elements reappear bare |
| Today's duplication | `Direction (mer\|mindre)` six times; `# { playerId: Guid, name: string, isHost: bool }` two or three times per game; the two `InvoiceRow` shapes of 1.2 row 10 |
| One pass for the generator and the Lean emitter | S2's `Vocabulary.lean` is 110 hand-written lines; 7 of its 9 structures are these records |
| Against: the slices read as a story, and a glossary at the top interrupts it | It replaces the glossary the three headers already are ("Prop types (these annotations ARE the intended C# types ...)", about 20 comment lines each) |

So: `types:` is a sibling of `slices:` at the root. Enums go there too, the phase enum included,
so that an enum is written one way (section 7, D2: the example in `DESIGN.md` keeps the inline note).

BlindBudet, complete:

```yaml
types:
  AuctionPhase: lobby | started | ended
  Player: { playerId: Guid, name: string, isHost: bool }
  Lot: { description: string, trueWorth: decimal, unit: string }
  ScoreboardEntry: { playerId: Guid, playerName: string, totalScore: int }
  PackRow: { packId: string, name: string, lotCount: int }      # was "AuctionPack" on the view: 1.2 row 7
  PlayerProfit: { playerId: Guid, profit: int (0..100), totalScore: int }
  OutstandingBid:
    lotIndex: int
    pendingPlayerIds: Guid[]
    allBidsIn: bool
  LotRound:
    lot: Lot
    bids: map<Guid, decimal (0..)> = {}
    trueWorth: decimal? = none
    winnerIds: Guid[] = []
    pricePaid: decimal? = none
    profits: map<Guid, int (0..100)> = {}
    resolved: bool = false

slices:
  # ...
  👀 Decision Model:
    steps:
      - s: Game
        absent: AuctionNotFound
        props:
          gameId: Guid
          joinCode: Guid
          packId: string
          phase: AuctionPhase
          hostPlayerId: Guid
          players: Player[]
          currentLotIndex: int = -1
          lots: LotRound[]
          finalScoreboard: ScoreboardEntry[]
          winnerIds: Guid[]
```

19 lines of `types:` replace 8 shape comments, the 8-line `LotRound = {` block and the 20-line
"Prop types" header.

### 1.5 Defaults and ranges

**Defaults.** `= literal` after the type. Two rules:

- On a **record field**, no default means the field must be given. Nothing is implied: an optional
  field with no default has to be passed (`PlayerResult.reachedValue: int?` is positional in the
  code and has no default).
- On a **state element**, a prop with no written default takes the zero value of its type (the
  third column above). The dialect already requires the empty state to exist ("a state with no
  props is the empty state"); this rule says what it holds. Only a non-zero start is written:
  `currentLotIndex: int = -1`. A state prop of a record type must be optional or have a default.

**Ranges.** A range means two different things, by where it stands, and the difference is the
principle of the run in small:

| Stands on | Means | Used by |
| --- | --- | --- |
| a command prop (`roundCount: int (4..21)`) | the domain the business expects. Commands are untrusted input: a value outside it can arrive, and the body answers with a rejection | the random-history test draws inside it most of the time and at `lo-1`, `lo`, `hi`, `hi+1` on purpose (section 4) |
| an event prop, a state prop, or a field of a record they hold (`profit: int (0..100)`) | a law: no accepted decision emits or folds a value outside it | the random-history test asserts it after every decision; the Lean skeleton gets it as a conjunct of `WF` |

Ranges are the cheapest declarations of what must never happen. Three rows of the corpus in
section 2 and half of a fourth need nothing else: a profit within 0..100, no negative bid, a round
score within -10..100, no negative guess (rows 20, 21, 36, 39).

### 1.6 What the grammar maps to in C#: six rules

| Rule | Statement |
| --- | --- |
| R1 names | A prop or field `camelCase` is the member `PascalCase` (today's rule). An enum case likewise (`svår` is `Svår`). A view `Lot card` is the record `LotCardView`; `Todo / Outstanding bids` is `OutstandingBidsView` (today's `ProjectionMethod` rule plus `View`). The state is `<Prefix>State` (today's `EmitTarget.StateType`). |
| R2 phase sentinel | The enum that types a state's `phase` gets `NotCreated` as its first member. `DESIGN.md` step 1 already assumes it. No other enum gets one. |
| R3 record kind | A record is **positional** when every default it has is a C# constant (`none`, a number, a bool, a string, an enum case) and the defaulted fields come last. Otherwise it is **nominal**: init-only properties. C# forces the second half: `[]` and `{}` cannot be parameter defaults. |
| R4 nominal fields | In a nominal record a field with no default is `required`; a field with a default gets it as its initializer. |
| R5 the state | The state element is a nominal record; every prop gets its written default or the zero of its type, so none is `required`; `public static <Prefix>State Initial => new();` is generated. |
| R6 partial | Every generated record is `partial`. Derived members are hand-written in the other half. |

R3 looks clever and is not: it reproduces, for every record in the three games, the kind the author
chose by hand.

| Record | Defaults in the spec | R3 gives | Code today |
| --- | --- | --- | --- |
| `Player`, `Lot`, `ScoreboardEntry`, `PlayerProfit`, `OutstandingBid`, `PlayerScore`, `PlayerDirectionResult`, `OutstandingDirection`, `OutstandingDifference`, `Step`, `Solution`, `Puzzle` | none | positional | positional |
| `PlayerResult` (`reachedValue: int?`), `OutstandingSolution` (`deadline: DateTimeOffset?`) | none | positional, the optional passed like any other | positional |
| `Question` (`source: string? = none`, last) | one constant, trailing | positional with `string? Source = null` | exactly that |
| `LotRound`, `QuestionRound`, `PuzzleRound` | `= {}` and `= []` | nominal; `lot`, `card`, `puzzle` are `required` | nominal; `required Lot Lot`, `required Question Card`, `required Puzzle Puzzle` |
| `AuctionState`, `GameState`, `TankState` | R5 | nominal, nothing `required`, `Initial` | exactly that |

### 1.7 The acid test: can the state record and what it holds be generated?

Yes, in all three games, such that `Decider.Impl.cs`, `Projections.cs`, the parsers, the test
fixtures and the web shell compile unchanged. Field by field.

**BlindBudet** (`src/Blindbudet.Domain/State.cs`, 95 lines)

| C# today | In the document today | Generated as | By | Verdict |
| --- | --- | --- | --- | --- |
| `enum AuctionPhase { NotCreated, Lobby, Started, Ended }` | `AuctionPhase (lobby\|started\|ended)` | the same | R1, R2 | verbatim |
| `record Player(Guid PlayerId, string Name, bool IsHost)` | comment, 2 places | the same | R3 | verbatim once in `types:` |
| `record ScoreboardEntry(Guid PlayerId, string PlayerName, int TotalScore)` | comment, 2 places | the same | R3 | verbatim once in `types:` |
| `LotRound.Lot` : `required Lot` | comment block | `public required Lot Lot { get; init; }` | R4 | verbatim |
| `LotRound.Bids` : `IReadOnlyDictionary<Guid, decimal> = new Dictionary<Guid, decimal>()` | comment block | the same | R4, `= {}` | verbatim |
| `LotRound.TrueWorth`, `.PricePaid` : `decimal?` | comment block | the same | R4, `= none` | verbatim |
| `LotRound.WinnerIds` : `IReadOnlyList<Guid> = []` | comment block | the same | R4, `= []` | verbatim |
| `LotRound.Profits` : `IReadOnlyDictionary<Guid, int> = ...` | comment block | the same | R4 | verbatim |
| `LotRound.Resolved` : `bool` | comment block | the same | R4, `= false` | verbatim |
| `AuctionState.GameId`, `.JoinCode`, `.HostPlayerId` : `Guid` | declared | the same | R5 | verbatim |
| `AuctionState.PackId` : `string = ""` | **missing** | the same | R5 | needs the prop |
| `AuctionState.Phase` : `AuctionPhase = AuctionPhase.NotCreated` | declared | the same | R2, R5 | verbatim |
| `AuctionState.Players` : `IReadOnlyList<Player> = []` | declared | the same | R5 | verbatim |
| `AuctionState.CurrentLotIndex` : `int = -1` | type declared, **default missing** | the same | `= -1` | needs the default |
| `AuctionState.Lots` : `IReadOnlyList<LotRound> = []` | declared, spelled as C# | the same | R5 | respell `LotRound[]` |
| `AuctionState.FinalScoreboard`, `.WinnerIds` | **missing** | the same | R5 | needs the props |
| `static AuctionState Initial => new()` | implied by the dialect | the same | R5 | generated |
| `PendingBidPlayerIds(int)`, `AllBidsIn(int)`, `CurrentLotResolved`, `HasNextLot`, `TotalScore(Guid)` | a comment headed "DERIVED" | not generated | R6 | **stay hand-written**, in `partial record AuctionState` |

**Mer eller Mindre** (`State.cs`, 129 lines)

| C# today | In the document today | Verdict |
| --- | --- | --- |
| `enum Direction { Mer, Mindre }`, `enum GamePhase { NotCreated, ... }` | inline notes | verbatim (R1, R2) |
| `Player`, `ScoreboardEntry`, `PlayerScore` | comments | verbatim once in `types:` |
| `QuestionRound`: `required Question Card`; `Directions` (`map<Guid, Direction>`); `CorrectDirection` (`Direction?`); `DirectionScores` (`map<Guid, int>`); `Differences` (`map<Guid, decimal>`); `CorrectDifference` (`byte?`); `RoundScores` (`map<Guid, int>`); `Scored` | comment block, with these types | verbatim (R3, R4) |
| `Question(..., string? Source = null)` in `Questions.cs` | 7 of 8 fields | needs `source: string? = none`; then verbatim (R3) |
| `GameState.GameId`, `.JoinCode`, `.Phase`, `.HostPlayerId`, `.Players`, `.Questions` | declared | verbatim (R5) |
| `GameState.QuestionPackId = ""`, `.FinalScoreboard`, `.WinnerIds` | **missing** | need the props |
| `GameState.CurrentQuestionIndex = -1` | **default missing** | needs the default |
| `PendingDirectionPlayerIds(int)`, `AllDirectionsIn(int)`, `DirectionRevealed(int)`, `PendingDifferencePlayerIds(int)`, `AllDifferencesIn(int)`, `CurrentQuestionScored`, `HasNextQuestion`, `TotalScore(Guid)` | "DERIVED" comment | **stay hand-written** |

**Tänk Till Tusen** (`State.cs`, 111 lines)

| C# today | In the document today | Verdict |
| --- | --- | --- |
| `enum TankPhase`, `enum Difficulty { Familj, Klassisk, Svår }` | inline notes | verbatim |
| `enum Operator { Add, Sub, Mul, Div }` | header comment only | needs `Operator: add \| sub \| mul \| div` |
| `Step(int LeftIndex, Operator Op, int RightIndex)`, `Solution(IReadOnlyList<Step> Steps, int AnswerIndex)`, `Puzzle(IReadOnlyList<int> Numbers, int Target, Solution SampleSolution)` | header comment | verbatim once in `types:` |
| `PuzzleRound`: `required Puzzle Puzzle`; `StartedAt` (`DateTimeOffset?`); `Solutions` (`map<Guid, Solution>`); `SampleSolution` (`Solution?`); `ReachedValues`, `RoundScores` (`map<Guid, int>`); `Scored` | comment block | verbatim |
| `TankState.GameId`, `.JoinCode`, `.Phase`, `.HostPlayerId`, `.Players`, `.Rounds` | declared | verbatim |
| `TankState.FinalScoreboard`, `.WinnerIds` | **missing** | need the props |
| `TankState.CurrentRoundIndex = -1` | **default missing** | needs the default |
| `PendingPlayerIds(int)`, `AllSolutionsIn(int)`, `Deadline(int)`, `DeadlinePassed(int, DateTimeOffset)`, `ReadyToScore(int, DateTimeOffset)`, `CurrentRoundScored`, `HasNextPuzzle`, `TotalScore(Guid)` | "DERIVED" comment | **stay hand-written** |

**"Compiles unchanged", checked at the construction sites** (grep over `src`):
`new LotRound { Lot = l }` (`Blindbudet.Domain/Decider.Impl.cs:31`), `new QuestionRound { Card = q }`
(MEM `:44`, and `MerEllerMindre.Web.Tests/GameSurfacesLogoTests.cs:16,47`), `new PuzzleRound { Puzzle = p }`
(TTT `:44`), `new AuctionState { Phase = ..., HostPlayerId = ... }`
(`MerEllerMindre.Web.Tests/AuctionEndpointsTests.cs:279`), `X.Initial` in the three deciders, the three
application services and `SamplingTests.cs`, the `Round(...)` builders of the three `Fixtures.cs`
(object initializers naming every member), and positional `new Player(id, name, IsHost: true)`. All
of them compile against the records R3 to R5 produce. The one hand edit is in the file being
replaced: `public record AuctionState { ... }` becomes `public partial record AuctionState` holding
the derived members only.

**What cannot be generated**

| Stays hand-written | Why | Lines, roughly |
| --- | --- | --- |
| The 21 derived members (5 + 8 + 8) | They are functions. The spec can declare their names and types (`derived:`, section 2.6), not their bodies | 20 to 35 per game |
| `AuctionPack`, `QuestionPack` and their parsers; `SolutionValidator`, `Solver`, `PuzzleGenerator` | Reference data and helpers of the context, on no element of the document | unchanged |
| The context record and the `Result` union | Per game, by design | unchanged |
| The XML doc comments on the records | YAML comments are not in the parsed model | lost, or kept on the partial half |
| Constants (`MiniAuctionSize`, `CountdownSeconds`, `GraceSeconds`, `MinRoundCount`) | Not in the document (the round-count bounds would be, as the range `int (4..21)`) | unchanged |

`State.cs` goes from 95, 129 and 111 lines to roughly 30, 45 and 45. The view records of the three
`Projections.cs` (8, 10 and 8 records) are positional with the document's props in the document's
order and could be generated by the same emitter; nothing here depends on it.

**What the spec lacks today to do it**

1. A `types:` section: 22 record definitions (6 + 8 + 8) that exist only in comments, and the enum `Operator`.
2. 8 state props (1.2 rows 1 to 3) and 3 defaults (`= -1`).
3. One record field (`Question.source`) and one corrected field type (`OutstandingSolution.deadline`).
4. Two renamed view rows (`PackRow` for the view's `AuctionPack` and `QuestionPack`).
5. The inline notes replaced: 14 enum notes by names, `byte (0-100)` and `int (4-21)` by ranges, 3 `IReadOnlyList<X>` by `X[]`.

For `lob-ap.em.yaml`: 14 record names, of which 5 have every field typed today, 4 some, 4 none, and
1 is never defined; one name has two shapes (1.2 rows 10 and 12).

### 1.8 Lean

The mapping is the fourth column of the table in 1.3. Two things the spikes settled that the
generator should keep:

- **The absent position is `none`.** S2 and S5 both type the state's phase as `Option Phase` with
  `none` for the empty state, where the C# has the sentinel. The generator maps the two; a predicate
  or a `during:` never names the sentinel.
- **Ranges and map keys are a predicate, not a subtype.** S2 found that `omega` does not look
  through an abbreviation and wrote the bounds as `LotRound.WF` (`bids_nonneg`, `bids_nodup`,
  `profits_range`) and `Event.OK`. Those are what the ranges and the `map` type of 1.4 generate.

### 1.9 Lint rules for types

| Rule | Severity | Meaning |
| --- | --- | --- |
| `em-type-malformed` | error | A prop annotation in `steps` or a field in `types:` does not parse in the grammar of 1.3 |
| `em-type-unknown` | error | A `Name` that `types:` does not declare, or a name declared twice |
| `em-type-default` | error | A default that is not a value of the type; a range on a non-numeric type or with `lo > hi`; a state prop of a record type with no default and no `?` |
| `em-type-map-on-wire` | error | A `map<>` reachable from a command, an event or a view. Maps belong to the folded state (the documents' own rule: "wire events stay flat with an explicit playerId") |
| `em-type-unused` | warning | A declared type no prop reaches |
| `em-test-value-type` | error | In a test, a literal (a number, `true`, an enum case, `null`) that is not a value of the declared type. A bare word that is no literal stays a fixture name. Today this surfaces as a C# compile error in the generated tests |

---

## 2. Invariants (step 4)

### 2.1 The corpus

Every property someone wanted to state, from the sources of the brief: S2 section 5 with
`Properties.lean`, `Totality.lean` and `Counterexamples.lean`; S5 sections 4 to 7 with
`DEFINITION.md` and `Invariants.lean`; R1 section 4; `edge-cases/RESULTS.md` and `fuzz.cs`; S6
section 6. Models: G = all three games, BB, MEM, TTT, AP = the Invoice model of `lob-ap`.

Kinds: the brief's four, and three more that the corpus forced.

| Kind | Meaning |
| --- | --- |
| **a** | Follows from the declared lifecycle with no predicate; the note names the fact |
| **b** | A predicate over the state's props. `b→t` marks one that a range type of 1.5 already says |
| **c** | A law about one decision: relates the command and the state before to the events and the state after |
| **d** | Needs the history, or more state than the model keeps; the note says what the state would have to remember |
| **0** | Needs no declaration at all: the generated test of section 4 asserts it for every model |
| **t** | Holds by a type of step 2 |
| **x** | Not about a decision model: a law of a helper function, of reference data, or of another model |

"Today" is my reading of the bodies as they stand on 2026-12-20: nothing was run.

| # | In plain words | Model | Source | Kind | Note |
| ---: | --- | --- | --- | --- | --- |
| 1 | `decide` never throws, for any command in any reachable state | G | R1.1; BB1, BB4, BB8, MEM2; `throws_iff` | 0 | Totality assertion. Today false: an index from the command (BB4) |
| 2 | Start is accepted in the lobby and nowhere else | G | BB7, BB9; R1.2 | a | `during: lobby` on the start command |
| 3 | The phase never goes backward | G | `fuzz.cs`; R1.2 | a | The `enters` edges of the three games form no cycle; `em matrix` shows it |
| 4 | A bid, guess or solution is taken only while the game runs | G | BB8; R1.19 | a | `during: started` |
| 5a | Nobody joins after the start | G | R1.5 | a | `during: lobby` on the join command |
| 5b | The roster does not change after the start | G | R1.5 | c | A frame law: no accepted decision in `started` or `ended` changes `players`. Which event writes which prop is not declared |
| 6 | Ending a game that does not exist is refused, not thrown | G | BB1, MEM2 | a | `absent:` on the state element; the guard runs before the body |
| 7 | Names in the roster are unique | G | R1.5 | b | |
| 8 | There is exactly one host, and it is `hostPlayerId` | G | R1.5 | b | |
| 9 | Player ids are unique | G | R1.5; `a_repeating_guid_source_...` | b | Holds only if the context mints distinct ids: a fact about the seam of section 4 |
| 10 | While the game runs, the current index is inside the deck | G | S2 6 (refuted); BB6; `fuzz.cs` | b | Red today in all three: `AskNext*` has no guard |
| 11 | Everything before the current index is finished | G | S2 P7 | b | Red today in all three: `AskNext*` does not look at the current round |
| 12 | Nothing is held for a round after the current one | G | S2 P7; R1.19 | b | Red today in BB and TTT (the index comes from the command); holds in MEM (it comes from the state) |
| 13 | Whoever holds a bid, a guess or a solution is a player | G | S2 6 (refuted); BB2, BB3; R1.6; `fuzz.cs` | b | Red today in BB and TTT; holds in MEM (`PlayerNotInGame`) |
| 14 | A finished round holds an entry for every player | G | S2 | b | |
| 15 | A game that has ended has finished every round | G | R1.2 | b | Red today in all three: `End*` has no guard; the gate is in the web shell |
| 16 | The winners are exactly the players at the best total, and there is one | G | R1.4 | b | Through the derived `totalScore` |
| 17 | The total reported on a score event is the player's total after it is folded | G | R1.3 | c | Reads the events and the state after |
| 18 | A reveal scores every player exactly once | G | `revealLot_ok` | c | Counts events |
| 19 | The final scoreboard lists every player once, with their total | G | R1.4 | b | Through `totalScore` |
| 20 | A scored profit is within 0..100 | BB | S2 1; R1.7 | b→t | `profits: map<Guid, int (0..100)>` |
| 21 | No bid in the state is negative | BB | S2 6; `bids_never_negative` | b→t | `bids: map<Guid, decimal (0..)>` |
| 22 | A lot holds one bid per player | BB | S2 6 (`bids_nodup`) | t | The `map` type |
| 23 | A player who bid over the worth is not among the winners | BB | S2 2 | b | |
| 24 | A player who bid over the worth scores 0 | BB | S2 2b | b | On the folded profits |
| 25 | Every winner placed the price paid; the price paid is not an overbid; no valid bid is higher | BB | S2 3a | b | |
| 26 | If every bid is an overbid there is no winner and the price paid is 0 | BB | S2 3b | b | |
| 27 | If there is no winner, every bid is an overbid | BB | S2 3c (refuted) | b | Red today through row 13 (`stranger_outbids_the_room`) |
| 28 | A player who bid exactly the worth wins and scores exactly 10 | BB | S2 4 | b | Red today through row 13 |
| 29 | A total is never negative (and at most 100 per lot) | BB | S2 5 | b | The upper bound needs multiplication: left out, see 2.4 |
| 30 | A winner scores more than nothing | BB | BB5; R1.8 | b | False by design (996 of 1000 scores 0). Recorded so that nobody states it |
| 31 | A resolved lot shows its worth, and it is the card's worth | BB | S2 | b | |
| 32 | A mini pack is sampled to min(7, pool) lots, each from the pool, none twice | BB | R1.9; `sampleLots_spec` | c | Needs the context (the pack). Not expressible; stays `SamplingTests.cs` |
| 33 | The score does not depend on the unit amounts are counted in | BB | `winnerProfit_unit` | x | A law of a pure function |
| 34 | A command naming another game is not accepted | BB | S6 section 4 (4,567 accepted); `join_ignores_the_join_code` | c | Compares a command prop with the state before. Or a decision that routing is the shell's |
| 35 | A direction bonus is -10 or 0 | MEM | R1.10 | b | |
| 36 | A round score is within -10..100 | MEM | R1.10 | b→t | |
| 37 | The revealed direction is "mer" exactly when A is at least B (a tie is "mer") | MEM | R1.13 | b | |
| 38 | Nobody has guessed a difference before the direction is revealed | MEM | spec prose | b | |
| 39 | A scored question shows its difference; no stored guess is negative | MEM | R1.10, R1.11 | b | The second half is `b→t` |
| 40 | Scoring never throws, whatever the guess | MEM | R1.11; MEM1, MEM4, MEM6 | 0 | Totality, and it needs `decimal.MaxValue` among the drawn amounts |
| 41 | Points are the distance between the normalized guess and the answer; the round score is points plus bonus | MEM | R1.10 | c | Arithmetic on the events |
| 42 | A balanced pick is `count` distinct cards from the pool | MEM | R1.14 | c | Needs the context. Stays `QuestionSelectionTests.cs` |
| 43 | Both card values are positive | MEM | R1.12 | x | A constraint on reference data: `tools/pack.cs` |
| 44 | A round score is -10 or within 1..100 | TTT | R1.15 | b | |
| 45 | A player who submitted nothing scores exactly 100 | TTT | R1.15 | b | |
| 46 | Every stored solution replays to a value on its puzzle | TTT | R1.17 ("an unproved invariant") | b | Needs a function: the derived `solutionReplays` |
| 47 | Every round up to the current one has a start time; later rounds have none | TTT | spec prose | b | |
| 48 | No solution is accepted after the deadline and its grace | TTT | spec prose | d | The state would have to keep each solution's `submittedAt`; then it is a predicate with time arithmetic |
| 49 | The validator is sound; the generator terminates | TTT | R1.16, R1.18 | x | Helpers |
| 50 | Whoever approves an invoice did not draft it (I1) | AP | S5 I1 | c | `InvoiceApproved.approvedBy` against `createdBy` before. As "has ever": d, the state would keep the approvers |
| 51 | Nobody who drafted, edited or submitted an invoice has approved it (I1b) | AP | S5 I1b (refuted for both bodies) | d | The state would have to remember `writers: Guid[]`. A finding about the spec |
| 52 | An invoice that stands approved has an approval behind it, by another, on its present total, within the limit (I2) | AP | S5 I2 | d | The state would have to remember `approvedBy` and `approvedTotal`; the limit is in the context |
| 53 | Outside draft and discarded the total is positive (I3) | AP | S5 I3 | b | |
| 54 | Voided and discarded are final (I4) | AP | S5 I4 | a | No command lists them in `during`: both are terminal |
| 55 | A hold remembers submitted or approved; outside a hold nothing is remembered (I5) | AP | S5 I5 | b | |
| 56 | An invoice is paid only after it was approved and scheduled (I6) | AP | S5 I6 | a | `during: approved` on scheduling, `during: scheduled` on the run; the order is a fact of the graph (approved dominates scheduled dominates paid) |
| 57 | A compensation carries the invoice's own total, which is positive (I7) | AP | S5 I7 | c | The lead's example. Where it may be taken is kind a |
| 58 | A run pays an invoice its total (I8) | AP | S5 I8 (refuted for both) | c | Needs the `Todo` view the decision was given. A finding about the spec |
| 59 | The creator of an invoice is whoever drafted it | AP | S5 body E1 | c | A fold law: the state after against the event |
| 60 | An invoice can leave draft | AP | S5 body E0 | 0 | Coverage assertion: every taken cell is accepted at least once |
| 61 | Every accepted decision counts the version up by one, and is taken on the expected version | AP | S5 C3, C4 | c | |
| 62 | Every phase is reachable; from each a terminal one is; the terminal ones are voided and discarded | AP | S5 section 7 | a | `em-phase-unreachable`, `em-phase-no-way-out` |
| 63a | The phase is checked before the name (and before any other data guard) | G, AP | S6 M06; S5 C2 | a | Step 1 fixes the order: absent, phase, body |
| 63b | Among the data guards, this one answers first | G, AP | S5 C2 (14 commands unpinned) | c | About which rejection answers. Not expressible; scenarios pin the pairs that matter |
| 64 | A paid invoice has a payment run on record | AP | `B1_paid_has_run` | b | |
| 65 | A supplier with open invoices cannot be deactivated | AP | spec prose | x | Another model's state |

### 2.2 Counts

| Kind | Rows | Count |
| --- | --- | ---: |
| a, by the lifecycle | 2, 3, 4, 5a, 6, 54, 56, 62, 63a | 9 |
| b, a predicate over the state | 7 to 16, 19, 20, 21, 23 to 31, 35 to 39, 44 to 47, 53, 55, 64 | 34 |
| c, a law about one decision | 5b, 17, 18, 32, 34, 41, 42, 50, 57, 58, 59, 61, 63b | 13 |
| d, needs the history | 48, 51, 52 | 3 |
| 0, asserted with no declaration | 1, 40, 60 | 3 |
| t, by a type | 22 | 1 |
| x, outside the model | 33, 43, 49, 65 | 4 |
| **Total** | | **67** |

By model: G 20, BB 15, MEM 9, TTT 6, AP 17 (rows 63a and 63b counted with AP). Of the 34
predicates, 3 are also said in full by a range (20, 21, 36) and 1 in half (39); 4 read a derived
prop (16, 19, 29, 46); 7 are predicted red on the first run (10, 11, 12, 13, 15, 27, 28).

Three things the table says before any language is designed:

- Step 1 already closes 9 rows, and the generated test closes 3 more with no declaration.
- Half the corpus (34 of 67) is a predicate over the state. That is the step worth a language.
- The three rows of kind d are all about who did what, two of them in the accounts-payable model.
  They are findings about what the state should remember, not about what a language should say.

### 2.3 The predicate language

Sized by the 34 rows and by nothing else.

```
predicate   ::= disjunction [ "implies" predicate ]
disjunction ::= conjunction { "or" conjunction }
conjunction ::= unit { "and" unit }
unit        ::= "not" unit | quantifier | comparison
quantifier  ::= ( "all" | "any" ) binder "in" term [ "where" predicate ] "," predicate
binder      ::= name [ "at" name ]            an element of a list or of an optional; "at" binds its position
              | "(" name "," name ")"         the key and the value of a map entry; "_" ignores one
comparison  ::= term { relop term }           no relop: the term must be a bool; a <= b < c is a conjunction
              | term [ "not" ] "in" term
              | term "is" ( "set" | "none" | "empty" )
relop       ::= "==" | "!=" | "<" | "<=" | ">" | ">="
term        ::= literal | path
              | "count" "(" term ")"
              | "count" "(" name "in" term "where" predicate ")"
              | "(" predicate ")"
path        ::= name [ "(" [ term { "," term } ] ")" ] { "." name }
literal     ::= integer | decimal-number | "true" | "false" | quoted-string | enum-case
```

A quantifier's body runs to the end of the predicate, or to the closing parenthesis it is in. A
quantifier inside a `where` is written in parentheses. The separator is a comma, as in Lean's
`∀ x ∈ xs, p`, and not a colon: a colon followed by a space ends a YAML plain scalar, and every
predicate would need quotes. As designed, a predicate is a plain YAML scalar.

**Typing**, against the typed props of section 1. The environment starts with the state's props and
its derived props; a binder adds a name.

| Form | Rule |
| --- | --- |
| `p` | A state prop, a derived prop without parameters, or a bound name, with its declared type |
| `f(t1, ..., tn)` | A derived prop with parameters; the argument types must be the declared ones |
| `x.f` | `x` is a record with a field `f` |
| `all x in t, ...` | `t : T[]` gives `x : T`; `t : T?` gives `x : T` (an optional is a list of none or one); `x at i` only on a list, `i : int` |
| `all (k, v) in t, ...` | `t : map<K, T>` gives `k : K`, `v : T` |
| `a relop b` | Both sides of one type. `==` and `!=` on scalars and enums. The four orders on `int`, `byte`, `decimal` (mixed freely, widened), `DateTimeOffset`, `DateOnly` |
| `a in t` | `t : T[]` and `a : T`; or `t : map<K, T>` and `a : K` (is a key) |
| `t is set`, `t is none` | `t : T?` |
| `t is empty` | `t` is a list or a map |
| `count(t)` | `t` is a list or a map; the result is `int` |
| an enum case | Typed by the other side of its comparison: `phase == started` |
| a bare `term` as a predicate | Must be `bool` |

What is not there, on purpose: no `m[k]`, no `xs[i]`, no comparison of an optional with a value, no
arithmetic, no function but the declared derived props. Every form above is defined on every state.

**Semantics.** A predicate denotes a total function from a state to a bool. Quantifiers range over
finite collections: `all` over nothing is true, `any` over nothing is false. There is no null: an
optional is entered through a quantifier or asked `is set`. There is no failure, with one
exception that is not the language's: a derived prop is hand-written C# and can throw
(`CurrentLotResolved` indexes `Lots[-1]` in the lobby). A throw while evaluating an invariant fails
the test under the name of the derived prop.

**When an invariant is checked.** After every accepted decision of the random-history test, on the
state with all of the decision's events folded (not between two events of one decision: after
`LotRevealed` and before its `RoundScored` the state is in between by design), and on the result of
every fold test. Never in the `absent` position. With `during:`, only in the listed positions. Not on
the given states of decision tests: they are partial by rule ("a GWT case asserts only the props its
`decide` actually reads") and many cannot be reached (the fixture `lot0Scored` has profits and no
bids), so checking there would report the fixtures.

### 2.4 Every row of kind b, written

In BlindBudet's vocabulary for the G rows; the sisters differ in names only, except where noted.
"d:" gives the `during:` of the element.

| # | `holds:` |
| ---: | --- |
| 7 | `all p in players, count(q in players where q.name == p.name) == 1` |
| 8 | `count(p in players where p.isHost) == 1 and all p in players where p.isHost, p.playerId == hostPlayerId` |
| 9 | `all p in players, count(q in players where q.playerId == p.playerId) == 1` |
| 10 | d: `started`. `0 <= currentLotIndex < count(lots)` |
| 11 | `all l at i in lots where i < currentLotIndex, l.resolved` |
| 12 | `all l at i in lots where i > currentLotIndex, l.bids is empty`. MEM: `q.directions is empty and q.differences is empty`. TTT: `r.solutions is empty` |
| 13 | `all l in lots, all (p, _) in l.bids, any q in players, q.playerId == p`. MEM: the same for `directions` and `differences`. TTT: for `solutions` |
| 14 | `all l in lots where l.resolved, all q in players, q.playerId in l.bids and q.playerId in l.profits`. TTT: `q.playerId in r.roundScores` only (a player may submit nothing) |
| 15 | d: `ended`. `all l in lots, l.resolved` |
| 16 | d: `ended`. Four conjuncts: `count(winnerIds) > 0`; `all w in winnerIds, any p in players, p.playerId == w`; `all p in players, (p.playerId in winnerIds) implies (all q in players, totalScore(p.playerId) >= totalScore(q.playerId))`; and its converse, `all p in players, (all q in players, totalScore(p.playerId) >= totalScore(q.playerId)) implies p.playerId in winnerIds`. MEM and TTT: `<=` |
| 19 | d: `ended`. `count(finalScoreboard) == count(players) and all p in players, count(e in finalScoreboard where e.playerId == p.playerId and e.totalScore == totalScore(p.playerId)) == 1` |
| 20 | `all l in lots, all (_, v) in l.profits, 0 <= v <= 100`. Or nothing: the range on `profits` |
| 21 | `all l in lots, all (_, b) in l.bids, b >= 0`. Or nothing: the range on `bids` |
| 23 | `all l in lots, all (p, b) in l.bids where b > l.lot.trueWorth, p not in l.winnerIds` |
| 24 | `all l in lots where l.resolved, all (p, b) in l.bids where b > l.lot.trueWorth, all (q, v) in l.profits where q == p, v == 0` |
| 25 | `all l in lots, all price in l.pricePaid, (all w in l.winnerIds, any (p, b) in l.bids, p == w and b == price) and (count(l.winnerIds) > 0 implies price <= l.lot.trueWorth) and (all (_, b) in l.bids where b <= l.lot.trueWorth, b <= price)` |
| 26 | `all l in lots where l.resolved, (all (_, b) in l.bids, b > l.lot.trueWorth) implies (l.winnerIds is empty and all price in l.pricePaid, price == 0)` |
| 27 | `all l in lots where l.resolved, l.winnerIds is empty implies (all (_, b) in l.bids, b > l.lot.trueWorth)` |
| 28 | `all l in lots where l.resolved, all (p, b) in l.bids where b == l.lot.trueWorth, p in l.winnerIds and (all (q, v) in l.profits where q == p, v == 10)` |
| 29 | `all p in players, totalScore(p.playerId) >= 0`. **The upper bound `<= 100 * count(lots)` is not expressible**: there is no multiplication, and I would not add it for one half-row whose purpose (the `int` sum cannot overflow) the totality assertion serves |
| 30 | `all l in lots where l.resolved, all w in l.winnerIds, all (q, v) in l.profits where q == w, v > 0`. Expressible, and false by design: not to be declared |
| 31 | `all l in lots, (l.resolved implies l.trueWorth is set) and (not l.resolved implies l.trueWorth is none) and (all w in l.trueWorth, w == l.lot.trueWorth)` |
| 35 | `all q in questions, all (_, v) in q.directionScores, v == -10 or v == 0` |
| 36 | `all q in questions, all (_, v) in q.roundScores, -10 <= v <= 100`. Or the range |
| 37 | `all q in questions, all d in q.correctDirection, (d == mer and q.card.valueA >= q.card.valueB) or (d == mindre and q.card.valueA < q.card.valueB)` |
| 38 | `all q in questions where q.correctDirection is none, q.differences is empty` |
| 39 | `all q in questions, (q.scored implies q.correctDifference is set) and (all (_, g) in q.differences, g >= 0)` |
| 44 | `all r in rounds, all (_, v) in r.roundScores, v == -10 or 1 <= v <= 100` |
| 45 | `all r in rounds where r.scored, all (p, v) in r.roundScores where p not in r.solutions, v == 100` |
| 46 | `all r at i in rounds, all (p, _) in r.solutions, solutionReplays(i, p)`. **Expressible only through a derived prop** `solutionReplays: int, Guid -> bool`, whose body calls `SolutionValidator` |
| 47 | `all r at i in rounds, (i <= currentRoundIndex implies r.startedAt is set) and (i > currentRoundIndex implies r.startedAt is none)` |
| 53 | d: `[submitted, onHold, approved, rejected, scheduled, paid, voided]`. `totalAmount > 0` |
| 55 | `(phase == onHold implies any h in heldFromPhase, h == submitted or h == approved) and (phase != onHold implies heldFromPhase is none)` |
| 64 | d: `paid`. `paymentRunId is set` |

Tally: 32 written in full (two of them reading the derived `totalScore`), 1 in half (29), 1 only
through a derived prop written for it (46). What each feature is there for: `count ... where` for
rows 7, 8, 9, 19; `at` for 11, 12, 46, 47; the map binder for 13, 20 to 28, 35, 36, 39, 44, 45; the
optional as a list for 25, 26, 31, 37, 55; `in` on a map for 14, 45; derived props for 16, 19, 29,
46. No row uses arithmetic.

### 2.5 Emission: three of them, to C# and to Lean

The C# is an expression over the generated state `s`; the Lean is a `Prop` over the generated
`State`. Both are produced from the parsed predicate by one walk each.

**Row 10, "the current lot is in the deck"** (`during: started`)

```csharp
static bool TheCurrentLotIsInTheDeck(AuctionState s) =>
    s.Phase != AuctionPhase.Started
    || (0 <= s.CurrentLotIndex && s.CurrentLotIndex < s.Lots.Count);
```
```lean
def theCurrentLotIsInTheDeck (s : State) : Prop :=
  s.phase = some .started → 0 ≤ s.currentLotIndex ∧ s.currentLotIndex < s.lots.length
```

**Row 13, "every bidder is a player"**

```csharp
static bool EveryBidderIsAPlayer(AuctionState s) =>
    s.Lots.All(l => l.Bids.All(kv => s.Players.Any(q => q.PlayerId == kv.Key)));
```
```lean
def everyBidderIsAPlayer (s : State) : Prop :=
  ∀ l ∈ s.lots, ∀ kv ∈ l.bids, ∃ q ∈ s.players, q.playerId = kv.1
```

**Row 55, "a hold remembers where it was held from"**

```csharp
static bool AHoldRemembersWhereItWasHeldFrom(InvoiceState s) =>
    (s.Phase != InvoicePhase.OnHold
        || (s.HeldFromPhase is { } h && (h == InvoicePhase.Submitted || h == InvoicePhase.Approved)))
    && (s.Phase == InvoicePhase.OnHold || s.HeldFromPhase is null);
```
```lean
def aHoldRemembersWhereItWasHeldFrom (s : Invoice) : Prop :=
  (s.phase = some .onHold → ∃ h ∈ s.heldFromPhase, h = .submitted ∨ h = .approved) ∧
  (s.phase ≠ some .onHold → s.heldFromPhase = none)
```

The last is S5's hand-written `HoldRemembers` (`S5/Invariants.lean`), connective for connective.

| Form | C# | Lean |
| --- | --- | --- |
| `all x in xs, p` | `xs.All(x => p)` | `∀ x ∈ xs, p` |
| `... where w, p` | `xs.Where(x => w).All(x => p)` | `∀ x ∈ xs, w → p` (for `any`: `∃ x ∈ xs, w ∧ p`) |
| `x at i` | `xs.Select((x, i) => (x, i)).All(t => p)` | `∀ xi ∈ xs.zipIdx, p` |
| `(k, v) in m` | `m.All(kv => p)` with `kv.Key`, `kv.Value` | `∀ kv ∈ m, p` with `kv.1`, `kv.2` |
| `all v in o, p` and `any v in o, p` on an optional | `o is not { } v \|\| p` and `o is { } v && p` | `∀ v ∈ o, p` and `∃ v ∈ o, p` (membership in an `Option`) |
| `a in xs`, `k in m` | `xs.Contains(a)`, `m.ContainsKey(k)` | `a ∈ xs`, `k ∈ m.map Prod.fst` |
| `is set`, `is none`, `is empty` | `is not null`, `is null`, `.Count == 0` | `.isSome`, `= none`, `= []` |
| `count(xs)`, `count(x in xs where w)` | `xs.Count`, `xs.Count(x => w)` | `xs.length`, `(xs.filter fun x => decide w).length` |
| `a implies b` | `!a \|\| b` | `a → b` |
| `f(a)`, `p` | `s.F(a)`, `s.P` | `f s a`, `s.p` |
| `during: [x, y]` | `(s.Phase != X && s.Phase != Y) \|\| ...` | `s.phase = some .x ∨ s.phase = some .y → ...` |

Every Lean `Prop` produced this way is decidable (bounded quantifiers over lists, decidable
atoms), which is what S5 needed to check a counterexample by `decide`.

### 2.6 The element: where it sits and what it looks like

On the state element, as siblings of `props:`, the way step 1 put `absent:` there:

```yaml
  👀 Decision Model:
    steps:
      - s: Game
        absent: AuctionNotFound
        props:
          # as in 1.4
        derived:
          totalScore: Guid -> int
        invariants:
          every bidder is a player:
            holds: all l in lots, all (p, _) in l.bids, any q in players, q.playerId == p
          the current lot is in the deck:
            during: started
            holds: 0 <= currentLotIndex < count(lots)
          the winners are the players with the highest total:
            during: ended
            holds:
              - count(winnerIds) > 0
              - all w in winnerIds, any p in players, p.playerId == w
              - all p in players, (p.playerId in winnerIds) implies
                (all q in players, totalScore(p.playerId) >= totalScore(q.playerId))
              - all p in players, (all q in players, totalScore(p.playerId) >= totalScore(q.playerId))
                implies p.playerId in winnerIds
```

| Key | On | Value | Meaning |
| --- | --- | --- | --- |
| `invariants:` | the state element, in `steps` only | a mapping from a sentence to an invariant | The model it speaks of is the element it sits on. The sentence is the name, in the business's words, as a test's name is: it becomes the C# method, the Lean definition and the line of the failure report |
| `holds:` | an invariant | one predicate, or a list of predicates | A list is a conjunction whose members are reported one by one |
| `during:` | an invariant | one position or a list, never `absent` | Where it must hold. Without it: in every position but `absent`. The key and its values are step 1's |
| `derived:` | the state element | a mapping from a name to `T`, or to `T1, ..., Tn -> T` | A function of the state (and of arguments) whose body is hand-written and which a predicate may read: a member of the state's partial record in C#, an obligation of the body in Lean. Parameters are positional and have types, no names. A missing C# member is a compile error in the generated code, as a missing fixture is today |

The props an invariant reads are not declared: they are the free names of its predicate, and the
linter and the failure report list them.

Why not a new element kind (`i:` with an `of:`): section 7, D4.

### 2.7 What keeps an invariant honest: lint rules and one run-time check

| Rule | Severity | Meaning |
| --- | --- | --- |
| `em-invariant-malformed` | error | `holds:` does not parse in the grammar of 2.3; an invariant without `holds:`; `invariants:` or `derived:` on anything but a state element in `steps` |
| `em-invariant-type` | error | A name that is no prop, derived prop, field or bound name; a form applied to the wrong type (2.3); a derived prop called with the wrong arguments; an enum case its comparison does not type |
| `em-lifecycle-unknown` (step 1's rule, extended) | error | `during:` on an invariant names a position the model does not have, or `absent` |
| `em-invariant-only-phase` | warning | The predicate reads no prop but `phase`: it is a statement about the lifecycle and belongs in `during` and `enters` |
| `em-derived-unused` | warning | A derived prop no predicate reads. The declaration exists for the predicates |
| (reported by the generated test, not by the linter: fixtures are C# and the linter cannot see them) | failure | The state a fold test ends in breaks an invariant |

And the check that matters most, from S6's lesson (a wrong guard order survived 10,000 histories
because no history asked): **an invariant must have been exercised.** The generated test counts,
per invariant, the states in which it was not trivially true: the position was in `during`, every
outermost `all` (after its `where`) ranged over at least one element, and the premise of an
outermost `implies` held. An invariant with a count of zero at the end of the run fails the test
as "never exercised", with the same standing as a broken one.

### 2.8 The slope: the three most tempting extensions, and why to refuse each for now

| Temptation | It would read | Why not |
| --- | --- | --- |
| **Indexing and lookup**: `lots[currentLotIndex].resolved`, `l.profits[p] == 0` | Shorter than the joins in rows 24 and 28 | Both are partial, and the first thing they do is throw on the states the invariants exist to catch: the index outside the deck is row 10, the missing key is row 13. A total language cannot have them; a partial one needs an answer for "undefined", and every answer (false, true, error) hides a different bug |
| **Aggregates and arithmetic**: `sum`, `max`, `*`, `/`, `round` | "the winning bid is the `max` of the bids at or under the worth", "the profit is `round((w - b) / w * 100)`" | That is the body, written a second time in a second language with its own rounding. S6: both wrong rounding rules passed all 40 tests; a third implementation of rounding is a third opinion, not an oracle. A function goes into a derived prop, where it has a name and one body |
| **The past**: `before`, `once`, `since`, "has ever" | Rows 48, 51 and 52 | They are kind d. The honest fix is in the model: the state remembers what the rule needs (`approvedBy`, `writers`), and then the rule is a plain predicate and `decide` can enforce it too. A temporal operator would let the invariant say what the decider cannot check |

Also asked for by the corpus and refused: reading the context (`now`, the acting user: rows 32, 42,
58), reading another model (row 65), named sub-predicates and `let`, and checking invariants on the
given state of a scenario (2.3).

---

## 3. Decision laws

### 3.1 Is "a scenario with variables" the right shape?

For part of the corpus. The 13 rows of kind c, by what each needs:

| Family | Rows | A scenario with variables (bind in `given` or `when`, equal in `then`) | With a clause over the variables | One predicate over four roots |
| --- | --- | :---: | :---: | :---: |
| Carry: a value of the state or the command arrives unchanged in an event or in the state after | 34, 57, 59 | yes | yes | yes |
| Carry, with a comparison or arithmetic | 50 (`!=`), 61 (`+ 1`) | no | yes | yes |
| Frame: something does not change, for every command | 5b | no | yes, if a law may have no `when` | yes |
| Every event of a kind, or how many of them | 17, 18, 41 | no | no | yes |
| Which rejection answers first | 63b | no | no | no |
| Needs the context or a view | 32, 42, 58 | no | no | no |
| **Rows said** | | **3** | **6** | **9** |

The shape that says nine is smaller than a scenario with variables and is already designed: **one
predicate, in the language of section 2, over four roots.**

| Root | Is |
| --- | --- |
| `before` | The state the decision read |
| `command` | The command, with its props |
| `events` | What was emitted; `events.RoundScored` is the list of the events of that type |
| `after` | The state with the events folded |

plus `+` and `-` on numbers, which the invariants did not need and two laws do. A law holds when,
for every reachable state and every command of its slice that is **accepted** there, the predicate
is true. It says nothing about whether the command is accepted: that is the business of the
lifecycle and of the guards, and a law that also demanded acceptance would have to restate every
data guard.

An invariant is then the special case: a law that reads only `after`, for every command.

### 3.2 The rows of kind c, written

A law sits in the slice of its command, beside `tests:`. The slice has one command (the dialect's
rule), so no `when:` is needed. A law about every command of a model sits on the state element.

```yaml
  ✍️ Void Invoice:
    steps: [ ... ]
    tests: { ... }
    laws:
      voiding reverses exactly the liability that was booked:            # row 57
        ensure:
          - count(events.LiabilityReversed) == 1
          - all e in events.LiabilityReversed,
            e.amount == before.totalAmount and e.amount > 0 and e.currency == before.currency

  ✍️ Reverse Payment:
    laws:
      a reversal carries the total and names the run that paid:          # row 57
        ensure: all e in events.PaymentReversed, e.amount == before.totalAmount and e.amount > 0
                and (any r in before.paymentRunId, r == e.paymentRunId)

  ✍️ Approve Invoice:
    laws:
      nobody approves an invoice they created:                           # row 50
        ensure: all e in events.InvoiceApproved, e.approvedBy != before.createdBy
      an approval is taken on the version the approver saw:              # row 61, second half
        ensure: command.expectedVersion == before.version

  ✍️ Draft Invoice:
    laws:
      the creator is whoever drafted:                                    # row 59
        ensure: all e in events.InvoiceDrafted, after.createdBy == e.draftedBy

  ✍️ Reveal Lot:
    laws:
      a reported total is the total after the reveal:                    # row 17
        ensure: all e in events.RoundScored, e.totalScore == after.totalScore(e.playerId)
      everyone is scored once:                                           # row 18
        ensure: all p in before.players,
                count(e in events.RoundScored where e.playerId == p.playerId) == 1

  ✍️ Start Auction:
    laws:
      a command for another auction is not taken:                        # row 34
        ensure: command.gameId == before.gameId

  ✍️ Score Difference:
    laws:
      the round score is the points plus the direction bonus:            # row 41
        ensure: all e in events.DifferenceScored,
                all q at i in before.questions where i == command.questionIndex,
                all (p, bonus) in q.directionScores where p == e.playerId,
                e.roundScore == e.differencePoints + bonus

  👀 Decision Model:
    steps:
      - s: Game
        laws:
          the roster is closed once the game runs:                       # row 5b
            during: [started, ended]
            ensure: count(after.players) == count(before.players)
      - s: Invoice
        laws:
          every accepted decision counts the version up by one:          # row 61, first half
            ensure: after.version == before.version + 1
```

Not expressible, and I would leave them so: 32, 42 and 58 (they need the context or a view the
decision was given), and 63b (it is about a rejection).

**The lead's form, as sugar.** "For every approved invoice with total T, voiding it gives a
liability reversal of T" can be written the way a test is written:

```yaml
      voiding reverses exactly the liability that was booked:
        given: [ { s: Invoice, props: { totalAmount: $T, currency: $C } } ]
        then:  [ { e: Ledger / LiabilityReversed, props: { amount: $T, currency: $C } } ]
```

and read as: a `$name` in `given` or `when` binds, in `then` it must be equal, and a `then` event
is emitted exactly once. That is `count(events.LiabilityReversed) == 1 and all e in
events.LiabilityReversed, e.amount == before.totalAmount and e.currency == before.currency`. It is a
good reading form for the carry family and nothing more. If it is added, it is added as a rewrite
into `ensure:` and not as a second checker.

### 3.3 How a law is checked, and how it is stated in Lean

**By random histories.** The harness of section 4 holds, at every decision, the state before, the
command, the events and the state after. For each accepted decision it evaluates the laws of that
command's slice and the model-wide laws whose `during:` holds the position before. The exercised
count of 2.7 applies unchanged: a law whose command was never accepted, or whose outermost `all`
never had an event to range over, fails as "never exercised".

**In Lean.** The shape S2 and S5 proved by hand:

```lean
theorem voiding_reverses_exactly_the_liability_that_was_booked
    {s : Invoice} (hr : Reachable s) {c : VoidInvoice} {ctx : Context} {es : List Event}
    (hd : decide s (.VoidInvoice c) ctx = .ok es) :
    (es.filterMap Event.liabilityReversed?).length = 1 ∧
    ∀ e ∈ es.filterMap Event.liabilityReversed?,
      e.amount = s.totalAmount ∧ 0 < e.amount ∧ e.currency = s.currency
```

It is S5's `CompensationsCarryTheTotal` with `d.before` named `s` (`S5/Invariants.lean`,
`compensationOk`); S2's `reveal_event_score` has the same three hypotheses.

### 3.4 Should it wait?

Yes, as the lead's instinct says, for four reasons from the corpus:

1. Where the fold stores a value, the law is already an invariant: rows 24 and 28 are "what the
   reveal scored", read off the folded profits. Invariants should be used first, to see how many
   laws are left.
2. Three of thirteen need the context. Laws will raise the question of whether the context is
   specified, and that is a larger decision than laws.
3. Laws need arithmetic, which invites the second temptation of 2.8 into the events.
4. Nothing is lost by waiting **if** the step 3 harness calls its checks with
   `(before, command, events, after)` from the first day and step 4's emitter takes a root. Then
   laws are a `laws:` key and a second entry point of the same parser, not a second harness.

---

## 4. The generated random-history test (step 3)

### 4.1 What is derived, and from what

`RandomHistories.g.cs`, emitted into the tests project beside `SpecTests.g.cs`, one class per
decision model. Everything below comes from the document as it will stand after steps 1 and 2a:

| The generator needs to know | It reads |
| --- | --- |
| Which commands exist, of which model | The slices; step 1's rule 1 |
| Where a command is taken | `during:` |
| Whether a command is one a person sends or one a processor sends, and after what | The initiator of its slice: `a:` or `auto:`; and for `auto:`, the events listed before it in the slice. All 12 automation slices of the four documents list them: `Reveal Lot` lists `BidPlaced`; `Next Lot` and `End Auction` list `LotRevealed`; `Execute Payment Run` lists `PaymentScheduled` |
| Which events a command may emit | The `e:` steps after it in its slice |
| Which command leaves the position | An event of its slice with an `enters:` that is not the current position |
| How to draw a value of a prop | Its type (section 1), and its name matched against the typed state |

### 4.2 The policy

A history starts in the empty state and takes at most 150 decisions. Each decision draws a command,
then draws its props.

**Drawing the command**

| Share | Draw | Among |
| ---: | --- | --- |
| 80% | **in turn** | Commands whose `during` holds the current position and which are either a person's (`a:`), or a processor's (`auto:`) whose trigger event was emitted by the last accepted decision. Weight 3; weight 1 if the command leaves the position |
| 10% | **out of position** | Commands whose `during` does not hold the current position |
| 10% | **out of turn** | Processor commands whose `during` holds the position and whose trigger event was not the last thing to happen |

In a position where nothing is in turn (a terminal phase), three more decisions are drawn from the
other two rows and the history ends. A rejected decision is a decision like any other: it is
asserted, counted, and the next one is drawn.

The first row is the whole of the "state awareness", and it uses no knowledge of the bodies: the
decider is asked, and its answer is checked. What it needs from the bodies is that they guard
their own gates. Where a gate lives only in the shell (`End*` and `AskNext*` today), the test sends
the command in turn as soon as the trigger event has happened, and the body accepts it. Section 7,
D6.

**Drawing a prop** `p: T` of the command, given the state `s`. The first rule that applies:

| # | When | Draw |
| ---: | --- | --- |
| 1 | The seam sets a value for this command and prop (4.5) | That value |
| 2 | `p` is `expectedX` and the state has a prop `x` of type `T` | 90% `s.x`; 10% `s.x - 1` or `s.x + 1` |
| 3 | The state has a prop named `p` of type `T` (`gameId`, `joinCode`, `invoiceId`) | 92% `s.p`; 8% a stranger |
| 4 | `T` is `Guid` and a record reachable from the state has a field named `p` (`playerId` in `players`) | 85% one of the values in the state; 10% a stranger; 5% the id the last accepted command carried. `Guid[]`: 0 to 3 of them, 10% empty, 10% with a stranger among them |
| 5 | `T` is `Guid`, otherwise | One of three fixed ids per prop name |
| 6 | `p` is `xIndex` and the state has `currentXIndex` | 75% the current index; 25% one of: -1, 0, current - 1, current + 1, `n` and `n + 1` for the length `n` of each list in the state, `int.MinValue`, `int.MaxValue` |
| 7 | `T` is numeric with a range `(lo..hi)` | 75% inside; 25% one of: `lo - 1`, `lo`, `hi`, `hi + 1`, 0, -1, the type's least and greatest |
| 8 | `T` is `int` or `byte`, otherwise | 75% within 0..10; 25% one of -1, the least, the greatest |
| 9 | `T` is `decimal` | 60% built on a decimal `w` found in the state (`w`, `w - 1`, `w + 1`, `w / 2`, `2w + 5`, `w + 0.5`, a random share of `w`); 20% within 0..1000 with two decimals; 20% one of 0, -1, -0.01, 0.01, 10^15, `decimal.MaxValue`, `decimal.MinValue` |
| 10 | `T` is `string` and the state holds a field `f` of a record `R` such that `p` is `r` followed by `F` (`playerName` and `Player.name`), or a prop named `p` | 30% a value from the state (a taken name, in any position); 60% from a fixed pool of six, two of them not ASCII; 10% one of `""`, `" "`, 300 characters |
| 11 | `T` is `string`, otherwise | 80% the pool; 20% the three edges |
| 12 | An enum, a `bool` | Uniform |
| 13 | `DateTimeOffset`, `DateOnly` | 90% the history's clock moved by -1 day, 0, +1 day or +30 days; 10% the least or the greatest |
| 14 | A record; a list of records | Field by field by these rules; 0 to 3 elements, 10% empty |

Rule 9's `decimal.MaxValue` is what finds MEM1 and MEM6; its fractions are what S6 never sent
("a fractional amount is never sent, though 17 of the 175 lots of the live pack have a fractional
worth"). Rule 10's taken name "in any position" is the cell S6's hand-written policy missed (M06).
Rule 6's `n` and `n + 1` find BB4.

**The history's own sources**, in a small generated helper (`HistoryRun`): one `Random` seeded from
the pair (seed, history number); ids minted from a counter, so a history replays byte for byte, and
with 1 chance in 100 an id already minted (S6's "repeated-id", which is how its mutation M12 was
caught); a clock that moves 1 second per decision, 2 minutes with 1 chance in 10, and not at all
with 1 chance in 20.

### 4.3 What it asserts after every decision, with no invariant declared

| # | Assertion | Does it test the body? |
| ---: | --- | --- |
| A1 | `Decide` returns: no exception of any kind | Yes. BB4, MEM1, MEM6 and every index from a command |
| A2 | In a position outside the command's `during`, the answer is the model's `absent:` rejection (position `absent`) or the command's `otherwise:` rejection, and nothing else | No: the guard is generated. It tests the generator |
| A3 | In a position inside `during`, the answer is not the command's own `otherwise:` rejection, nor the model's `absent:` one | Yes: `DESIGN.md` rule 6, "a body MUST NOT return them" |
| A4 | An accepted decision emits at least one event, and only events of the types its slice lists after the command | Yes. The run-time twin of `em-then-outside-query` |
| A5 | `Evolve` folds each emitted event, in order, without throwing | Yes |
| A6 | After an event with `enters:`, the phase is one of the listed ones; after an event without, the phase is what it was | Yes for a list and for none; for a single value the folding is generated |
| A7 | Every prop of an emitted event, and every prop of the state after, that has a range is inside it | Yes. Rows 20, 21, 36 of the corpus |
| A8 | At the end of a history: folding all its events from the empty state gives, field by field, the state the history ended in | Yes: an `Evolve` that mutates a shared dictionary, or depends on anything but its arguments. Needs a comparison generated from the types |

And at the end of the run, over all histories of the fixed seed:

| # | Assertion |
| ---: | --- |
| C1 | Every cell of every command's `during` was accepted at least once. This is the assertion S5's body E0 fails (a body in which no invoice ever leaves draft passes all 54 tests), and the one S6 asked for: "the coverage table ... should fail the run when a command-by-phase cell is empty; today it only prints" |
| C2 | Every refused cell was tried at least once |
| C3 | Reported, not asserted in the first cut: every rejection of the document was seen at least once; the share of histories that reach each position; the share that end in a terminal one; decisions and accepted decisions per history |

Step 4, and laws later, each add one line to this list: every invariant holds on the state after
and was exercised; every law of the command holds and was exercised.

### 4.4 How a failure is reported

Failures are grouped by kind: the assertion, the command, the position, and the exception type or
the invariant's sentence. One group, one entry; the run reports every group and then fails. For each
group the entry is the **shortest history seen**: the one with the fewest accepted decisions before
the failing one, printed with its rejected decisions left out (a rejected decision changes nothing,
so the history without them fails the same way).

```
RandomHistories [Auction], seed 20261220: 2 kinds of failure in 400 histories (41,870 decisions)

1. A1 Decide threw ArgumentOutOfRangeException: RevealLot in started
   412 histories; shortest is history 17, 5 decisions
     OpenAuction(hostName: "Martin", packId: "duo")                     ok: AuctionOpened
     JoinAuction(joinCode: #2, playerName: "Åsa")                       ok: PlayerJoined
     StartAuction(gameId: #1)                                           ok: AuctionStarted
     PlaceBid(gameId: #1, playerId: #3, lotIndex: 0, amount: 99)        ok: BidPlaced
     RevealLot(gameId: #1, lotIndex: 3)                                 THREW
   replay: EM_SEED=20261220 EM_HISTORY=17 dotnet test --filter RandomHistories

2. invariant "every bidder is a player" broken after PlaceBid in started
   38 histories; shortest is history 44, 4 decisions
   ...
```

(The numbers in this sample are invented; the layout is the proposal.) `#n` is the n-th id the
history minted. `EM_SEED` and `EM_HISTORY` replay one history; the same numbers give the same
history on any machine, because nothing in a history reads the wall clock, `Guid.NewGuid` or the
hash of a string. No shrinking beyond this in the first cut: `fuzz.cs` found its thirteen kinds at
steps 2 to 29 of the first histories that showed them, and the shortest of several hundred is
usually near the minimal one. Removing accepted steps and replaying is the next refinement; it
needs ids by reference, which the `#n` form is.

### 4.5 What cannot be derived: the seam

| Cannot be derived | Why | Where it goes |
| --- | --- | --- |
| The context: its type and how to build it | Each game hand-writes it: `AuctionContext(NewGuid, Now, FindPack, NextRandom)`, `TankContext(NewGuid, Now, GeneratePuzzles)` | The one required method |
| The reference data behind it (packs, puzzles), and its edges (a worth of 0, a negative one, a fraction, 28 digits) | On no element of the document | Inside that method; hand-picked, like S6's seven packs |
| A value that is valid only by meaning: TTT's `Solution` (it must replay on the current puzzle) | Drawn field by field it is rejected almost always, and no round is ever won | An optional draw |
| A value that names something outside the model: `packId` (the catalog), `supplierId` (another model) | The pool is not in the state | An optional draw |
| What a decision is given beside the state: a `Todo` view (`ExecutePaymentRun`), the acting user and her limit (accounts payable) | They are the context | The required method |
| When the shell would really send a processor's command (the `Todo` gate) | It is a field of a view, named in a comment | Nowhere: 4.2 uses the trigger event, and the body's own guard does the rest |
| Several instances of a model at once | One history, one instance; "another game" is a stranger id | Not in the first cut |

The seam, per game, in the tests project. The generated half declares it; the hand-written half is
all there is to write:

```csharp
// generated
public static partial class HistorySeam
{
    public static partial AuctionContext Context(HistoryRun run);     // required: a compile error if missing
    static partial void DrawOpenAuctionPackId(HistoryRun run, AuctionState state, ref string? value);
    static partial void DrawPlaceBidAmount(HistoryRun run, AuctionState state, ref decimal? value);
    // ... one optional hook per command prop; an unimplemented partial void compiles away
}

// hand-written: Blindbudet.Domain.Tests/HistorySeam.cs, all of it
public static partial class HistorySeam
{
    static readonly AuctionPack[] Packs =
    [
        Pack("duo", 100, 1000), Pack("trio", 200, 0, 7.5m), Pack("odd", 1, -5, 0.24m, 1000000007),
        Pack("mini-ten", 10, 20, 30, 40, 50, 60, 70, 80, 90, 100),
    ];

    public static partial AuctionContext Context(HistoryRun run) => new(
        NewGuid: run.NextId, Now: run.Now,
        FindPack: slug => Packs.FirstOrDefault(p => p.PackId == slug), NextRandom: run.Next);

    static partial void DrawOpenAuctionPackId(HistoryRun run, AuctionState state, ref string? value) =>
        value = run.Chance(90) ? run.Pick(Packs).PackId : "no-such-pack";

    static AuctionPack Pack(string slug, params decimal[] worths) =>
        new(slug, slug, [.. worths.Select((w, i) => new Lot($"{slug}#{i}", w, "kr"))]);
}
```

About 15 lines for BlindBudet and for Mer eller Mindre. About 25 for Tänk Till Tusen, whose extra
hook draws a solution from `Solver.Reachable(puzzle.Numbers)` seven times in ten and lets rule 14
draw the rest.

One rule for the seam, so that it does not become the hand-written policy again: **a hook may add
values the types cannot know; it may not remove values the types allow.** A hook that clamps an
index or filters out a stranger is the policy coming back.

### 4.6 Against the 130 hand-written lines of `Program.cs`

`prototypes/lean/s6-differential/runner/Program.cs`, the lines that are policy (the rest writes
JSON and counts coverage):

| Lines | What they are | In the derived test |
| --- | --- | --- |
| 36-44 | Seven packs with chosen worths | **Stays**, in the seam |
| 45 | Six names | Rule 10's pool |
| 46-50 | The list of twelve out-of-place kinds | Gone: see the next table |
| 52-63 | The context, recording what it hands out | The required method (4 lines) and `HistoryRun` |
| 74-99 | `InDeck`, `Worth`, `AnyPlayer`, `Bidder` (prefer a player who has not bid), `Amount` (around the worth and the bids) | Rules 4 and 9. `Bidder`'s preference was knowledge of the body; a rejected draw replaces it |
| 101-110 | `InPlace`: join up to a target, start, bid until all are in, reveal, next or end | The first row of 4.2: `during`, the trigger events, the weights. **This is the piece that was "written from knowledge of the bodies"** |
| 112-167 | `OutOfPlace`, one case per kind | Gone |

| S6's kind | Derived from |
| --- | --- |
| wrong-phase, repeated-start | `during` (the out-of-position row) |
| stranger-bid, foreign-id | Rules 3 and 4, the stranger |
| bad-lot-index, late-bid | Rule 6 |
| negative-amount, over-high-amount | Rule 9 |
| double-bid | Rule 4: an id from the state is often one that has bid |
| taken-name | Rule 10 |
| unknown-pack | The seam's one hook |
| repeated-id | `HistoryRun.NextId` |

About 120 of the 130 lines are replaced; about 10 remain as the seam. What is lost is aim: S6 reached
`ended` in 9,998 of 10,000 histories and played 9,017 to the end with every lot resolved. A
prediction for the derived policy, to be measured by whoever builds it: `ended` reached in more
than 90% of histories; played to the end in more than 60% once `End*` and `AskNext*` guard their
gates, and in fewer than 20% while they do not.

### 4.7 Fast enough for every `dotnet test`, and not flaky

| | Number | Source |
| --- | ---: | --- |
| Cost of a decision, drawn, decided and folded | about 8 microseconds | S6 section 7: 317,626 decisions in 0.8 s of choosing and 1.6 s of `Decide` and `Evolve`, on a machine under load |
| Histories per model per run | 400 with the fixed seed, 100 with the seed of the day | |
| Decisions per history | at most 150 | S6's cap; 3 of its 10,000 histories hit it |
| Decisions per model per run | at most 75,000 | |
| Budget per model, invariants included | about 1 second | 0.6 s of decisions; the rest for predicates that are linear or quadratic in a state of a few lots and players |
| The three games together | about 3 seconds, beside 335 tests | |
| A deep run, on request | `EM_HISTORIES=10000` | S6's scale: 2.4 s per model without invariants |

Not flaky, by construction:

- **The fixed seed is the gate.** It is a constant in the generated file; the same commit gives the
  same 400 histories everywhere. C1 and C2 are asserted on these only.
- **The second seed is the date** (`yyyyMMdd`, UTC), not the time: a failure reproduces for
  everyone all day, and the report prints the seed. It explores: over a year it adds 36,500
  histories per model that no one chose.
- **A failure on the seed of the day is a defect, not noise.** It stays reproducible by seed and
  history number forever, and is fixed like any other. If the lead would rather have a gate that
  never moves, the second seed goes to a nightly run; I would keep it in.
- Nothing asserts elapsed time.

### 4.8 What the first run will show (registered before anything is built)

From reading the three `Decider.Impl.cs` as they stand after the fixes of 2026-12-20, with step 1's
guards assumed in place and no invariant declared:

| Predicted failure | Assertion | Why |
| --- | --- | --- |
| BlindBudet: `PlaceBid` and `RevealLot` throw on a lot index outside the deck | A1 | `state.Lots[command.LotIndex]` (`:181`) and `AllBidsIn(command.LotIndex)` (`:194`); BB4, "unchanged on purpose" |
| Mer eller Mindre: `RevealDirection` and `ScoreDifference` throw on a question index outside the deck | A1 | `AllDirectionsIn(command.QuestionIndex)` (`:210`), `AllDifferencesIn(command.QuestionIndex)` (`:282`) |
| Mer eller Mindre: `SubmitDirection` and `SubmitDifference` throw after `AskNextQuestion` has run past the last question | A1 | `state.Questions[state.CurrentQuestionIndex]` (`:200`, `:253`), and `AskNextQuestion` has no guard (`:323`) |
| Tänk Till Tusen: `SubmitSolution` and `ScoreRound` throw on a round index outside the set | A1 | `state.Rounds[command.RoundIndex]` (`:171`, `:196`) |
| Nothing else from A1 to A8 | | The lifecycle closes the rest |

And once the invariants of 2.4 are declared: rows 10, 11 and 15 red in all three games, 12 and 13
red in BlindBudet and Tänk Till Tusen, 27 and 28 red in BlindBudet. Seven invariants, fifteen
failures. If the first run shows something else, that is a finding about this proposal.

---

## 5. A first cut, in build order

The smallest version of each step that is worth building. Sizes are estimates from the size of what
exists (the generator is 794 lines, the linter with its parser 1,200), not measurements.

| Order | Step | The smallest version worth building | Needs | Touches | Rough size |
| ---: | --- | --- | --- | --- | --- |
| 1 | **2a, types** | The grammar of 1.3; the root `types:`; defaults; ranges; the six lint rules of 1.9; the four documents converted; the generator reading types instead of stripping notes, with its output for commands, events and rejections unchanged (the existing comparer round trip proves it) | Step 1 landed (it edits the same parser files) | xmlang: a new `EmTypes.cs` (about 180), `EmAst.cs` and `EmParser.cs` (+80), `Linter.cs` (+130), tests (+220). kvissig: `SpecModel.cs` (-45, +90), `TestsEmitter.cs` (about 40 changed), generator tests (+80). The four documents: +19 to +45 lines of `types:` each, -25 to -45 lines of comments each | About 800 lines of code and tests; 4 documents |
| 2 | **3, random histories** | The policy of 4.2; assertions A1 to A7, C1, C2; the report of 4.4 with C3's numbers; replay by `EM_SEED` and `EM_HISTORY`. A8 later | 2a (the types of command props and of the state); step 1 (`during`, `enters`, generated guards) | kvissig: a new `HistoriesEmitter.cs` (about 400), the `HistoryRun` helper as emitted text (about 150), `EmlangTestsGenerator.cs` (+5), emitter tests (+150), three `HistorySeam.cs` (15, 15, 25). And the bodies: the guards that 4.8 predicts are missing, with their rejections and scenarios | About 800 lines, plus the fixes |
| 3 | **4, invariants** | The grammar and the checker of 2.3; C# emission; `derived:`, `invariants:`, `during:`; the exercised count; the five lint rules of 2.7. Lean emission waits for step 5 | 2a (the typed state, with the 8 props it lacks today); 3 (the harness) | xmlang: a new `EmPredicate.cs` (parser and checker, about 380), `Linter.cs` (+100), tests (+300). kvissig: a new `PredicateEmitter.cs` (about 130), `HistoriesEmitter.cs` (+70), tests (+120). The three game documents: 19, 15 and 15 invariants, 1 to 6 lines each | About 1,100 lines; about 50 invariants |
| 4 | **2b, records** | An emitter for `types:` and the state element by R1 to R6; the three `State.cs` reduced to their derived members. The view records are optional | 2a | kvissig: a new `RecordsEmitter.cs` (about 140), tests (+120); `State.cs` three times (about -65, -85, -65); the record declarations in `Lots.cs`, `Questions.cs`, `Puzzles.cs` (about -25) | About 260 added, 240 removed |

Why records last: nothing in steps 3 and 4 reads a generated record. Both read the hand-written
records through the names R1 gives, and both need only that the document's types be complete and
checked, which is 2a. Generating the records removes a duplication; it finds no defect. See D1.

Invariants per game, from 2.4: BlindBudet 19 (the eleven G rows that are predicates, and rows 23
to 29 and 31), Mer eller Mindre 15 (the eleven, and 35, 37, 38, 39), Tänk Till Tusen 15 (the
eleven, and 44 to 47). Rows 20, 21 and 36 are ranges and cost one token each.

---

## 6. Risks

| # | Where it is most likely to go wrong | The early sign | What I would do |
| ---: | --- | --- | --- |
| 1 | **One grammar, two readers, two repositories.** The linter is in the xmlang repository; the generator is here and reads the YAML by itself (`SpecModel.cs` 131 lines, `TestModel.cs` 122). Types, predicates and the lifecycle would each be parsed twice | A document that lints clean and does not generate, or the reverse | Decide the sharing once, for all three. The `Emlang` library already targets `netstandard2.0` (its csproj: `netstandard2.0;net10.0`), which is what an analyzer needs, and step 1 is being added to it now (`EmLifecycle.cs`, `Linting/Lifecycle.cs` and `Linting/EmMatrix.cs` are untracked in that checkout). Either the generator compiles those sources, or a file of about 60 type expressions and 60 predicates with their expected parse is checked by both |
| 2 | **Steps 3 and 4 arrive red** (4.8: four kinds of throw, then seven invariants), and the quick way to green is to teach the generator not to send what breaks | The first seam hook that removes a value (4.5's rule) | Fix the bodies; D6 |
| 3 | **Shallow histories.** While `End*` and `AskNext*` accept at any time, most histories end after a round or skip rounds | C3's numbers: fewer than 20% of histories played to the end | D6 again. Until it is decided, read every "holds" beside its exercised count |
| 4 | **An invariant, a law or a cell that nothing exercises** | An exercised count of zero; an empty taken cell | Already failures by design (2.7, C1). Do not downgrade them to warnings when the first one is inconvenient |
| 5 | **The predicate language grows** | The first request for `sum` or for `xs[i]`; the first derived prop that one invariant reads and whose body is one line of arithmetic | The table of 2.8 is the answer to give. Count the derived props in the report |
| 6 | **Derived props carry the body's errors into the oracle** (D3) | An invariant that reads a derived prop and never fails when the body is mutated | Prefer a stored prop to a derived one in a predicate where both exist; later, pin the parameterless ones in fold tests |
| 7 | **R3 flips a record's kind** when someone adds a `= []` default to a positional record, and every construction site breaks | Compile errors at `new X(...)` after a one-token edit of the document | Accept it: the compiler says where. `em lint` can print each record's kind as information |
| 8 | **YAML plain scalars**: a type with `[` in a flow mapping; a predicate written with a colon and a space | A YAML error at the first conversion | The messages of `em-type-malformed` and `em-invariant-malformed` name the trap; `em fmt` writes block style |
| 9 | **The seed of the day** fails a build for a change that did not cause it | The first time it happens | It is a real defect at an unfair moment. If it annoys once, move that seed to a nightly run |
| 10 | **The seam's reference data decides what can be seen**: a worth of 0, a fraction, 28 digits | No kind of failure ever involves a value from a pack | Review the seam's packs like test data; nothing can lint it |
| 11 | **Step 5 inherits `decimal` as `Int`**: the fractions the seam should send (0.24, 7.5) do not carry over to a Lean body without S2's unit argument | The first difference between the C# and the Lean on a fractional worth | Note it now; solve it in step 5 |

---

## 7. Disagreements

**D1. The order inside step 2: types first, records last.** `DESIGN.md` lists step 2 as "typed
props, and the state record generated from the state element", before the random histories. I would
split it. The grammar, the `types:` section and the converted documents are what steps 3 and 4
stand on. The generated record is not: both later steps compile against the hand-written records by
name. Evidence: the field-by-field tables of 1.7 show the generated record would be identical to
the hand-written one, so no test can tell the difference; and the drift list of 1.2 is closed by
writing the types down and linting them, before any record is emitted. Records last still pays (the
duplication the red team called "dual specification" goes), but it is a cleanup, not a foundation.

**D2. The phase enum should move to `types:`.** The example in `DESIGN.md` writes
`phase: AuctionPhase (lobby|started|ended)` on the state element. With a `types:` section that is
the one enum still defined inline, and the only place where a parenthesized note keeps a meaning.
`phase: AuctionPhase`, with `AuctionPhase: lobby | started | ended` beside the other types, costs
step 1 the reading of a name instead of a note. Step 1 is being built now, so this is cheapest to
decide today.

**D3. "Predicate in the spec": the decision is right, the reason is stated too strongly.** "An
oracle written by the author of the body is no oracle" is the argument, and the design does not
fully deliver it: a derived prop is hand-written by the author of the body, and 4 of the 34
predicates read one. Evidence: S6's mutation M08 (the total summed over all lots, not only resolved
ones) changes `totalScore`, the function rows 16, 19 and 29 are stated in; S6 believed it
unobservable on reachable states, and these three invariants would not see it either. The predicate
is independent in its logic and not in its vocabulary. I would say that in the article, count the
invariants that stand on a derived prop in every report, and keep the rule of 2.8 that a function
never moves into the language. The independence that is real is between the document and whoever
writes the body from it, which in this repository is often an agent: that is a better reason than
the one given.

**D4. A key on the state element, not a ninth element kind.** The decision in principle says "a
first-class named element". I propose `invariants:` as a sibling of `props:` on `s:`. It is
first-class in everything that produces something: a name in the business's words, a generated
method, a Lean definition, a line in the report, lint rules of its own. What it is not is a box in
a slice. Evidence: the dialect gives an element nothing to say which model it belongs to (a
swimlane "names no stream, no consistency boundary and no owner"; "document order carries no
meaning"), so a new kind needs a new key (`of:`) on every invariant; step 1 put the model's own
declaration (`absent:`) on the state element and nobody missed a kind; and a ninth kind is a row in
the kind tables of four readers (`EmAst`, `EmParser`, `SpecModel`, `TestModel`), the formatter and
the diagram. If the lead wants the box, the alternative is `- i: <sentence>` with a required
`of: <state name>`, in the Decision Model slice, with the same `holds:` and `during:`.

**D5. The shape of a law.** Section 3.1: the lead's sketch says 3 of 13 rows, 6 with a clause; a
predicate over four roots says 9 and needs no new machinery. I agree with waiting.

**D6. The decision of 2026-12-20 to leave some defects "unchanged on purpose, none reachable
through the web shell" cannot stand beside step 3.** Evidence: every failure 4.8 predicts is on
that list or of its kind (BB4, the index from the command; BB6, next past the last lot; BB2 and
BB3, the stranger's bid, as invariant 13). A generated test knows the decider and not the shell.
Either the decider guards its own gates, or the test is told what the shell never sends, and that
second option is S6's hand-written policy with S6's missed cell. I recommend the first: per game an
index outside the deck is refused, `AskNext*` is refused when the current round is not finished or
there is no next one, `End*` is refused while rounds remain. That is about three guards and two
rejections per game, and it is also what makes the histories deep (4.6). It should be decided
before step 3 is built, because it sets what "green" means on its first day.

**D7. One of the brief's assertions tests the generator, not the body.** "A command is accepted
only in a position of its `during`" (A2) is true by construction once the guard is generated. Keep
it, since it is cheap and catches a generator that drifts from the linter, but do not count it in
the article as evidence about a body. The assertions that test bodies are A1, A3 to A8 and C1.

**D8. "The share of in-place commands against out-of-place ones" is a three-way split, and values
are drawn separately.** The documents say who sends a command and after what, so "in place" has two
ways to fail: the wrong position, and a processor's command out of turn. And edge values belong to
the prop, not to the kind of decision: S6 tied the two together (one out-of-place kind fixed both
the command and its odd value), which is exactly how a taken name was never sent outside the lobby.

---

## 8. Decisions I am asking the lead for

| # | Decision | My answer |
| ---: | --- | --- |
| 1 | Ranges in the type grammar, with the two meanings of 1.5? | Yes |
| 2 | Keep `byte` as a scalar for now? | Yes; drop it when the code is touched anyway |
| 3 | `types:` at the root, the phase enum included (D2)? | Yes |
| 4 | Invariants as a key on the state element, or as an element kind (D4)? | The key |
| 5 | The quantifier separator: a comma (plain YAML) or a colon (quoted YAML)? | The comma |
| 6 | Do the deciders guard their own gates (D6), and before step 3? | Yes, before |
| 7 | Must an accepted decision emit at least one event (A4)? I assumed yes; `DESIGN.md` does not say | Yes |
| 8 | The seed of the day in every `dotnet test`, or nightly? | In every run |
| 9 | Where the shared grammar code lives (risk 1)? | In the `Emlang` library, compiled into the generator |
| 10 | Order: 2a, 3, 4, 2b (D1)? | Yes |
| 11 | Row 34: is a command that names another game the decider's to refuse, or the shell's? | The shell's, said once in the dialect; then no law is needed |
| 12 | Rows 51 and 52 (accounts payable): should the Invoice state remember who wrote and who approved? | Outside this run; it is the testbed's most useful finding |
