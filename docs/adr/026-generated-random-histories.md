---
status: Accepted
type: architecture
created: 2026-12-21
---

# ADR 026: A test of random histories is generated for every model, from what the spec declares

## Context
The specs say two kinds of thing since ADR 022 and ADR 025. Scenarios say what can happen:
175 of them, each one state and one command. Declarations say what must never happen: which
command is taken in which position, which phase an event leads to, which type and range a prop
has. The scenarios were compiled into tests long ago (ADR 017). The declarations were checked
by the linter against the document, and by nothing against the code, except the lifecycle,
whose guards are generated.

Two probes had shown what that leaves open. A hand-written generator of histories for
BlindBudet (`prototypes/lean/s6-differential/`) found what no scenario found, and cost 130
lines of command policy "written from knowledge of the bodies"; one planted error survived
10,000 of its histories because the policy never sent the input that shows it. A uniform
random probe (`prototypes/lean/edge-cases/fuzz.cs`) needs no knowledge and is refused seven
times in eight, so its histories stay in the lobby.

A document that declares its lifecycle and its types holds what the hand-written policy knew.

## Decision

### 1. What is generated
`Emlang.Generators` emits, into every project with `EmlangEmit=tests`, a second file beside
`SpecTests.g.cs`: `Histories.g.cs`. It has three parts.

- **The seam's generated half** (`HistorySeam`, a partial class): one method per command that
  draws its props, one optional hook per command prop, and the required `Context`.
- **The model's tables and typed glue** (`Histories`, an xUnit class): one row per command,
  the positions an event enters, every range that is a law, how a command and the state are
  written down.
- **The harness**: the policy, the assertions, the tally and the report. It is the same text
  for the three games (a test holds that), and knows a model only through the tables above it.

Everything in the first two parts is read off the document:

| The test needs to know | It reads |
| --- | --- |
| Which commands exist, and where each is taken | the lifecycle's matrix: `during:`, `otherwise:`, `absent:` |
| Whose a command is, and when a processor's command is in turn | the initiator of its slice (`a:` or `auto:`) and, for `auto:`, the events the slice lists before the command |
| What a command may emit, and what it may answer | the `e:` steps after it and the `x:` steps of its slice |
| Where an event leads, and which command leaves a position | `enters:` |
| How to draw a prop | its type and range, and its name matched against the typed state element |
| Which ranges are laws | a range on an event prop, a state prop, or a field of a record one of them holds, reached through records, lists, maps and optionals |
| How to print a command and compare two states | the types |

### 2. The policy
A history starts in the empty state and takes at most 150 decisions. Each decision:

- 80%: a command **in turn**: taken in the current position, and a person's, or a processor's
  whose trigger event the last accepted decision emitted. Weight 3; weight 1 if it leaves the
  position.
- 10%: a command **out of position**.
- 10%: a processor's command **out of turn**.

In a position where no command is taken the history takes three more decisions and ends. The
policy uses no knowledge of a body: it asks the decider and checks the answer. A prop is drawn
by the first rule that applies (the table is the doc comment of `HistoryDraws`): the seam's
value; `expectedX` against the state's `x`; a prop the state has by name and type (the state's,
or a stranger); an id a record of the state holds under that name (one of them, a stranger, or
a stale one); `xIndex` against `currentXIndex` (the current one, or an edge around it and
around the length of every list of the state); a number by its range and its edges; a decimal
built on a decimal the state holds; a name the state holds, a pool of six, an edge; an enum
uniformly; a record field by field.

The history's sources are its own: one random source seeded from (seed, history number), ids
from a counter (each one new; as first built, 1 time in 100 an id handed out before: see the
amendment on the id source), a clock that moves between decisions. Nothing reads the wall
clock, `Guid.NewGuid` or the hash of a string.

### 3. What is asserted
After every decision:

| | Assertion | About |
| --- | --- | --- |
| A1 | `Decide` returns: it never throws | the body |
| A2 | Outside a command's `during:` the answer is the lifecycle's rejection and nothing else | the generator (the guard is generated). Kept, and not counted as evidence about a body |
| A3 | Inside it, a refusal is one of the slice's own `x:` steps, never a lifecycle rejection | the body |
| A4 | An accepted decision emits at least one event, and only events its slice lists | the body |
| A5 | `Evolve` folds every emitted event without throwing | the body |
| A6 | After an event the phase is one its `enters:` lists, or unchanged if it lists none | the generator in these three games (no event enters a list) |
| A7 | Every range that is a law holds on every emitted event, and on the state after the decision | the body |
| A8 | The history's events, folded again from the empty state, give the state it ended in | the body's `Evolve` |

Over the 400 histories of the fixed seed, coverage is an assertion and not a statistic:

| | Assertion |
| --- | --- |
| C1 | Every taken cell of the matrix was accepted at least once |
| C2 | Every refused cell was sent at least once |
| C3 | Every rejection the document declares was answered at least once |
| C4 | Every range law saw at least one value |

Two hooks are built in and empty: a list of invariants (a predicate on the state after every
accepted decision, with a count of the states that exercised it) and a list of decision laws (a
predicate over the state before, the command, the events and the state after). One that
nothing exercised fails the run like a broken one. A spec that declares an invariant today
gets a failing test that says nothing checks it yet.

### 4. The seam
One hand-written partial per game, `HistorySeam.cs`: the context (the id source, the clock, the
random source are the history's) and the reference data a game can be opened on; in Tänk Till
Tusen also a draw of a solution that replays, because a `Solution` drawn field by field is
refused almost always. 22, 22 and 26 lines of code.

One rule: **a hook may add values the types cannot know; it may not remove values the types
allow.** And the reference data decides what the test can see, so it holds what the types
allow and no catalog has: a lot worth 0, a card value below zero, the widest decimal, tal
whose product does not fit an int, a pack with no round. Each seam says which of its edges the
live catalog has.

### 5. Seeds and budget
- The **fixed seed** (1) is the gate: 400 histories, the same on every machine. C1 to C4 are
  asserted on these only.
- The **seed of the day** (`yyyyMMdd`, UTC): 100 histories in every run. A failure on it is a
  defect that reproduces for everyone all day and by its two numbers for ever. It moves to a
  nightly run the first time it fails a build for a change that did not cause it
  (`examples-to-laws/DESIGN.md`, ruling 8).
- About a second a game. Nothing asserts elapsed time.
- `EM_SEED` and `EM_HISTORY` replay one history, printed whole. `EM_HISTORIES` sets the number
  of histories of the fixed seed. `EM_TODAY` sets the seed of the day.

### 6. A failure
Failures are grouped by kind (the assertion, what happened, the command, the position). The
run reports every kind and then fails. For each kind: in how many histories, and the shortest
one seen, printed as commands with their values and without its refused decisions, with the
line that replays it:

```text
1. A1 Decide threw ArgumentOutOfRangeException: SubmitDirection in started
   in 10 of 400 histories
   Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')
   the shortest is history 19, 4 decisions (the refused ones left out)
     OpenLobby(hostName: "🦊 Räven", questionPackId: "empty", roundCount: 17)      ok: LobbyOpened
     JoinGame(joinCode: #3, playerName: "Martin")                                  ok: PlayerJoined
     StartGame(gameId: #1)                                                         ok: GameStarted
     SubmitDirection(gameId: #1, playerId: #2, direction: Mer)                     FAILED: Decide threw ArgumentOutOfRangeException
   replay: EM_SEED=1 EM_HISTORY=19 dotnet test --filter "FullyQualifiedName~Histories"
```

`#n` is the n-th id the history minted.

### 7. What a red run means, and what must not be done about it
A red run is a finding about a body or about the spec. It is fixed there, spec first: a
refusal by name with a scenario, or a declared range corrected.

- **Do not teach the seam not to send what breaks.** A hook that clamps an index or drops a
  stranger is the hand-written policy coming back, with its blind cell.
- **Do not turn an assertion into a warning, skip the test, or lower a count** because the
  first failure is inconvenient. An empty cell, an unanswered rejection and a law without a
  value are failures by design.
- **If the finding is the owner's to decide** (what a card with a value below zero should
  score), do not decide it: leave the behaviour, pin it in a hand-written test that names the
  open question, and report it. The seam keeps the data.

## Consequences
- **The first run** (prediction registered before it, `examples-to-laws/results/K5-prediction.md`):
  BlindBudet green; Mer eller Mindre threw in four cells (a game opened on a pack with no
  card; two card values further apart than a decimal holds, at scoring and already at open);
  Tänk Till Tusen threw in one (two players with one id) and broke one range law (a reached
  value of 0 and of -196608, from a product computed in 32 bits). Four defects, each fixed
  with its entry in `specs/bugs.md`. None was reachable through the site with the live
  catalog; each is a case the document's types allow.
- **A new command costs nothing here** unless one of its props cannot be drawn from its type.
  A new rejection must be reachable by the policy (C3), a new range on an event must hold.
- **What it cannot see without an invariant.** A game that is stuck for ever (opened on
  nothing, in BlindBudet and Tänk Till Tusen), a bid held for someone who is not a player, a
  wrong winner, a wrong rounding: nothing throws and no range is broken. The mutation table of
  `examples-to-laws/results/K5-random-histories.md` lists them; they are the case for step 4.
- **The histories are shallower than a hand-written policy's**: a person's command is always
  in turn, so a quarter to two thirds of the histories reach the end of a game inside 150
  decisions, where the hand-written one reached it in 9,998 of 10,000.
- **It tests the generator too.** A2 and, in these games, A6 hold by construction. They stay,
  because a generator that drifts from the linter would show there first.
- **Not derived**: the context and its reference data, a value that is valid only by meaning,
  several instances of a model at once, and the views (the document does not say in which
  positions a view exists, so "every projection is total" is not a declaration).

## Amendment (2026-12-21): a seam for a second opinion

The Lean spike compared a second decider with the application's on the histories this test
plays, and had to shadow the name `Decider` in the tests' namespace to listen
(`prototypes/lean/s8-generated-bench/RESULTS.md`, section 6: "a trick with a name"). The seam
now has the hook that section asked for.

- **The hook.** The generated half of `HistorySeam` declares
  `static partial void Decided(HistoryRun run, <State> before, <Command> command, <Context> context, Result<<Event>[]> result, ref string? difference)`.
  The harness calls it once per decision, after the decider has returned and before any event
  is folded: with the state the decider was asked on, the command, the context of the history
  and the answer. The context is the one the seam's own `Context` made, so a seam that has to
  replay its answers to a second decider (ids, the clock, a draw) wraps it there.
- **It may differ.** A hook that sets `difference` fails the history as assertion S, after
  the decider's own answer has been held to the declarations, with that text, the shortest
  failing history and its replay line, like any other failure. A hook that throws is a
  difference too. A differential test is a dozen lines in a seam and needs no harness of its
  own; a recorder writes the decision down and sets nothing.
- **It costs nothing unwritten.** A partial method without a body is compiled away with its
  call. The three seams do not write it and are unchanged, byte for byte.
- **Why a listener and not a replaceable `Decide`.** The other form proposed (a static `Func`
  the harness calls in place of `Decider.Decide`) lets a second decider stand in for the
  first: every assertion of this test would then be about the stand-in and no longer about
  the application. A second opinion beside the first keeps the test what it is.

## Amendment (2026-12-21): the id source of a history never repeats

As first built, the id source of a history handed out an id it had handed out before one time
in a hundred (section 2, from the proposal's draw rules). ADR 023 says the deciders trust
their context for distinct ids, and the two were never reconciled. The owner ruled
(`examples-to-laws/DESIGN.md`, "The owner's rulings", 3; ADR 023, amendment): an id the
context mints is new, and a repeated id is not an input the types allow.

- **The change.** `HistoryRun.NextId` is the next id of a counter and nothing else:
  `public Guid NextId() => new(++_minted, 0, 0, new byte[8]);`. It draws nothing from the
  random source any more, so the histories of a seed are other histories than before the
  change: the counts of a normal run moved, and no assertion did
  (`examples-to-laws/results/K11-fresh-ids.md` has both).
- **Where it is made.** In the generated harness, for every model, and in no seam. Section 7
  stands as written. A seam taught to stop sending what breaks hides a value the types allow.
  The repeated id was a value the harness added by itself, outside the contract of the thing
  it stands in for, and it went by a ruling of the owner, with the sentence it had kept from
  being declared declared in its place.
- **What stays.** Every other edge. A command still carries an id that is not new: one the
  state holds, a stranger's, or the stale one the last accepted command carried under that
  name (rules 3 to 5 of the draws). Those are a person's input, and a gate refuses them.
- **What it buys.** "Player ids are unique" is declared in the three specs (ADR 028,
  amendment) and checked after every accepted decision. The hand-written test that pinned
  what two players with one id do is gone with the input it described.
- **Pinned.** `HistoriesEmitterTests` compiles the emitted `HistoryRun` and asks it for five
  thousand ids of a history, with other draws in between: no two alike, and none of them a
  stranger's or a fixed id.
