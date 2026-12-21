# Authoring the emlang spec (`mer-eller-mindre.em.yaml`)

This folder holds the **Event-Modeling spec** for one round ("omgång") of
*Mer eller Mindre*. `mer-eller-mindre.em.yaml` is the single source of truth that the C#
domain maps to 1:1. It is written in **emlang YAML**, decider dialect (`s:` state element,
`a:`/`auto:` initiators, declared lifecycle) — not the old custom `.em` DSL. The sister
specs `blindbudet.em.yaml` and `tank-till-tusen.em.yaml` follow the same conventions.

The board this spec transcribes is `specs/MEM-omgång.png`.

## Running the tools

`em` is the .NET emlang CLI (same repo as the codegen, github.com/MartinRL/xmlang):

```bash
dotnet tool install -g Emlang.Cli
```

From the repo root:

```bash
em lint specs/mer-eller-mindre.em.yaml       # must print: OK (no issues found)
em parse specs/mer-eller-mindre.em.yaml      # inspect parsed structure
em matrix specs/mer-eller-mindre.em.yaml     # every command against every position: taken, or the rejection
```

`em` reads `.emlang.yaml` from the repo root (it ignores `em-view-prop-untraced`), and so does
the build: the generator runs the same linter with the same ignored rules, and **a spec that
does not lint does not build** (ADR 025). A lint error is the compiler error `EM0002` on the
line of the spec.

`xm` is the CLI of the Experience Model beside each spec (`Xmlang.Cli` 0.9.5,
`dotnet tool install -g Xmlang.Cli`):

```bash
xm lint specs/mer-eller-mindre.xm.yaml       # 0 errors
xm resolve specs/mer-eller-mindre.xm.yaml    # per viewer and position: her surface, the commands she is shown and may send
```

In an xm document a persona's `roles:` is a list (the host holds `[host, Player]`) and
`role:` is an error (`xm-unknown-key`). `xm resolve` prints what the package's resolver
(`XmResolver`) answers; the web shell asks the same resolver at run time which commands a
viewer is shown and may send (ADR 027).

`em fmt <file>` formats (`-w` in place; it keeps the props of an element in the order
written, which is the order of the generated record's parameters). `diagram` is not ported
yet: for that the Go reference CLI (`emlang`, `~/go/bin`) still works:

```bash
emlang diagram specs/mer-eller-mindre.em.yaml -o specs/mer-eller-mindre-event-model.html   # visual review
```

## YAML cheat-sheet

The specs are in the emlang **decider dialect**. Root is `types:` (the enums and records, see
"Types" below) and `slices:`. Each slice is either:

- **direct form** — a list of step elements (no tests):

  ```yaml
  slices:
    Quiz Catalog:
      - v: Pack catalog
  ```

- **extended form** — `steps:` + `tests:`:

  ```yaml
  slices:
    Join Game:
      steps:
        - a: Player /Join form
        - c: JoinGame
          props: { joinCode: Guid, playerName: string }
          during: lobby
          otherwise: GameAlreadyStarted
        - x: NameAlreadyTaken
        - e: Game / PlayerJoined
          props: { gameId: Guid, playerId: Guid, playerName: string }
      tests:
        player can join lobby:
          given:
            - s: Game
              props: { phase: lobby, players: [hostMartin] }
          when:
            - c: JoinGame
              props: { playerName: Nils }
          then:
            - e: Game / PlayerJoined
              props: { playerName: Nils }
  ```

### Element type keys (exactly one per element, plus optional `props`)

| Type       | Key     | Notes |
|------------|---------|-------|
| Actor      | `a:`    | Initiator: a role + the screen the command is issued from |
| Automation | `auto:` | Initiator: a gear (`⚙️ System / Reveal lot`) |
| Command    | `c:`    | |
| Event      | `e:`    | Carries the stream (`Game / LobbyOpened`) |
| Rejection  | `x:`    | A business refusal a hand-written body returns |
| View       | `v:`    | Read model |
| State      | `s:`    | The decision model (`s: Game`); its `phase` prop is typed by the phase enum of `types:` |

### Tests

- **decision test**: `given` exactly one `s:` (no props = the empty state), `when` one
  command, `then` events or one rejection.
- **fold test**: `given` events, `then` one `s:` (in `👀 Decision Model`).
- **projection test**: `given` events, `then` one view.

### Lifecycle keys (ADR 022)

Examples say what can happen; these keys say what must never happen. Each is a sibling of
`props:`, in `steps` only (never in a test). A model is in one **position**: `absent` (the
empty state) or one of its phases.

| Key          | On                | Value                          | Meaning |
|--------------|-------------------|--------------------------------|---------|
| `during:`    | a command         | a position, or a list          | Where the command is taken. Everywhere else it is refused before its body runs. Required on every command |
| `otherwise:` | a command         | one rejection name, or a mapping from phase to rejection name | What it answers in a phase where it is not taken. One name answers in all of them. A mapping names each, and its keys are exactly the phases the command is refused in |
| `enters:`    | an event          | a phase, or a list             | The phase after the event. A list: the body picks. None: the phase stays, and the generated `Evolve` pins it |
| `absent:`    | the state element | one rejection name             | What a command answers on the empty state when it is not taken there |

The mapping is for a command that can come too early and too late. One name cannot tell the
two apart: `during: started` with `otherwise: GameNotStarted` answers "not started" on an
ended game as well.

```yaml
- c: SubmitDirection
  during: started
  otherwise: { lobby: GameNotStarted, ended: GameAlreadyEnded }
- c: JoinGame
  during: lobby
  otherwise: { started: GameAlreadyStarted, ended: GameAlreadyEnded }
- c: OpenLobby
  during: absent
  otherwise: GameAlreadyExists      # one name: it exists, in every phase
```

`absent` is never a key (the model's `absent:` answers there), and neither is a position the
command is taken in. A refused phase the mapping leaves out, or a key that is no phase, is a
finding of the linter, and so an error of the build on that line of the spec (ADR 025).

- The generator emits the guards (absent, then phase, then the body) and the phase
  assignments. `Decider.Impl.cs` holds no guard on the phase or the empty state, no
  `Phase = ...`, and never returns a lifecycle rejection. A body that assigned the phase in
  the fold of an event without `enters:` would be overruled: the generated `Evolve` gives the
  state the phase it had before.
- **The slice is the type of a body (ADR 029).** `Decide<Command>` returns
  `<Command>Decision`, a generated union: the `x:` steps of the command's slice, or `Ok` of
  the events that follow the command there (`<Command>Event`). Write `return new
  NotCurrentLot();` and `return new Ok<PlaceBidEvent[]>([new BidPlaced(...)])`. A lifecycle
  rejection, and a rejection or an event of another slice, is no case of that type: returning
  one is CS0029. A new `x:` or `e:` step in a slice is a new case from the next build on. A
  helper shared by two slices returns a bool, never a rejection.
- A rejection named in `absent:` / `otherwise:` is declared by that, and by nothing else:
  listed as an `x:` step of its command's slice it is an error of the linter
  (`em-lifecycle-rejection-as-step`). The `x:` steps of a slice are exactly the rejections
  its body returns. (xm labels a rejection that is declared by naming like one that is an
  `x:` step.)
- A refused position needs no scenario. An existing one must agree with the declaration.
- A new phase goes in the phase enum of `types:` and nowhere else: the C# enum is generated
  from it (ADR 030), with `NotCreated` first for the `absent` position.

### Gates and the copy of a rejection (ADR 023)

The deciders guard their own gates. What the web shell checks before it sends a command, the
body checks again and answers with a rejection of its own, because a test generated from
this document knows the decider and not the shell.

| Gate | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
|------|------------|------------------|-----------------|
| The sender is a player | `PlayerNotInAuction` | `PlayerNotInGame` | `PlayerNotInGame` |
| A command that names a round names the one being played (this covers an index outside the deck) | `NotCurrentLot` | `NotCurrentQuestion` | `NotCurrentRound` |
| "Next" follows a finished round | `LotNotResolved` | `QuestionNotScored` | `RoundNotScored` |
| "Next" needs a round to follow | `NoNextLot` | `NoNextQuestion` | `NoNextPuzzle` |
| "End" needs every round finished | `LotsRemain` | `QuestionsRemain` | `RoundsRemain` |

- **Order of the gates in a body**: who sends it, then which round it names, then the rest in
  the order the body already had. For the round: a round of the deck that is already finished
  answers its existing rejection first (`LotAlreadyResolved`, `DirectionAlreadyRevealed`,
  `QuestionAlreadyScored`, `RoundAlreadyScored`), so a late command for an earlier round
  learns that it was late; every other round than the current one answers `NotCurrent...`.
  The comment above each slice lists its gates in answer order, and one scenario per game pins
  "finished answers before not-current".
- **A new gate is spec first**: an `x:` step on the slice, at least one scenario, then the
  body. An accepted decision emits at least one event; a body never answers `Ok` with none.
- **A command that names another game** (a `gameId` or `joinCode` that is not this stream's)
  is the shell's to refuse: the shell routes a command to its stream, and no decider guards
  on it.
- **The copy of a rejection is a label**, not C#: `labels: sv:` of the game's xm document has
  one entry per rejection, keyed by its exact name, string form only
  (`NotEnoughPlayers: Det behövs minst 2 spelare.`). The endpoints answer a refused command
  with `Rejections.Copy(xm, rejection)`. A new rejection needs its label before the site
  starts: `XmCatalog` refuses to load a document with a declared rejection and no label, and
  `RejectionLabelTests` says so first.

### Random histories (ADR 026)

Every Tests project gets, beside the scenarios, a generated test of random histories of the
decision model (`Histories.g.cs`). It reads only what this document declares, so what is
written here is now checked on states no scenario shows:

| Written here | Held to it |
|--------------|------------|
| `a:` / `auto:` and the events before an `auto:` | who sends a command and when a processor's command is in turn (the policy, not an assertion) |
| the `x:` steps of a slice | a body answers ONLY these: they are the cases of its return type (ADR 029), so anything else does not compile. A3 still asserts it, about the generator |
| the `e:` steps after a command | an accepted decision emits at least one event (A4), and only these (its return type) |
| `during:` / `otherwise:` / `absent:` | every taken cell is accepted at least once, every refused cell is sent (C1, C2) |
| every rejection, however declared | it is answered at least once (C3): one nothing can reach is dead text or a missing case |
| a range on an event, on the state, or on a record one of them holds | a LAW: checked on every emitted event and on the state after every decision (A7), and it must have seen a value (C4) |
| a range on a command prop | the DOMAIN: values are drawn inside it and at its edges, and the body refuses what it must |

- **Replay a failing history** with the two numbers its report prints:
  `EM_SEED=<seed> EM_HISTORY=<n> dotnet test src/<Game>.Domain.Tests --filter "FullyQualifiedName~Histories" --logger "console;verbosity=detailed"`.
  The whole history is printed, the refused decisions too, and the state it ended in.
- **A red run is a finding.** Fix the body or the spec, spec first: a refusal by name with a
  scenario, or a range corrected. Do not teach the seam (`HistorySeam.cs`) not to send what
  breaks: a hook may add values the types cannot know, it may not remove values they allow.
- **The seam's packs are test data nobody lints.** They hold what the types allow, which is
  more than the catalog holds (a worth of 0, a value below zero, the widest decimal, a pack
  with no round). A new record of reference data gets its edges there.
- **An id the context mints is new.** The id source of a history is a counter and never hands
  out an id twice: the deciders trust their context for fresh ids (ADR 023, amendment), and
  the invariant `player ids are unique` stands on it. An id that is not new still arrives in
  a COMMAND (one the state holds, a stranger's, a stale one), and a gate refuses it.
- A new command needs nothing hand-written for the histories unless one of its props cannot be
  drawn well from its type: then one `Draw<Command><Prop>` hook in the seam.
- **A second decider, a recorder or a differential test** stands in the seam's optional
  `Decided` hook: `static partial void Decided(HistoryRun run, <State> before, <Command>
  command, <Context> context, Result<<Event>[]> result, ref string? difference)`. It is told
  every decision the decider returned from; a `difference` it sets fails the history, which
  is printed whole with its replay numbers (assertion S). The three seams do not write it,
  and then the call is compiled away.

### Invariants (ADR 028)

A scenario shows a state that can happen. An invariant says what holds of EVERY state an
accepted decision leaves behind. It is written on the state element, beside `props:`, and the
generator turns each one into a C# predicate that the random histories check after every
accepted decision.

```yaml
- s: Game
  absent: AuctionNotFound
  props:
    currentLotIndex: int (-1..) = -1
    lots: LotRound[]
  derived:
    totalScore: Guid playerId -> int
  invariants:
    every bidder is a player:
      holds: all l in lots, all (p, _) in l.bids, any q in players, q.playerId == p
    once an auction has started, the current lot is a lot of the deck:
      during: [started, ended]
      holds: 0 <= currentLotIndex < count(lots)
    a player who bid exactly the worth wins and scores exactly ten:
      holds:
        - all l in lots where l.resolved, all (p, b) in l.bids where b == l.lot.trueWorth, p in l.winnerIds
        - all l in lots where l.resolved, all (p, b) in l.bids where b == l.lot.trueWorth, all (q, v) in l.profits where q == p, v == 10
```

| Key | On | Value | Meaning |
|-----|----|-------|---------|
| `invariants:` | the state element, in `steps` | a mapping from a sentence to an invariant | The sentence is the name: it is the line of a failure report and the C# method. Write it as the business would say it |
| `holds:` | an invariant | one predicate, or a list | A list is a conjunction whose members are checked, counted and reported one by one: `"sentence" (2 of 3)` |
| `during:` | an invariant | a phase, or a list (never `absent`) | The positions it speaks of. None: every phase. It is checked on the state AFTER a decision, so the phase is the one the decision led to |
| `derived:` | the state element | a mapping from a name to `T`, or `T1 name1, ..., Tn nameN -> T` | A function of the state a predicate may read. The generator declares it in the state record as a partial member, PascalCase (`totalScore: Guid playerId -> int` is `public partial int TotalScore(Guid playerId);`, one without parameters a get-only property), and its body is hand-written in `State.cs` as the implementing part: a missing body is CS8795. The parameters are named, as the body names them (the dialect also takes `Guid -> int`; this application's generator answers that with `EM0004`). Declare one only for a predicate that reads it (`em-derived-unused`) |

The predicate language (the dialect's, closed; `em lint` checks it against the types):

```text
predicate   ::= disjunction [ "implies" predicate ]
disjunction ::= conjunction { "or" conjunction }
conjunction ::= unit { "and" unit }
unit        ::= "not" unit | quantifier | comparison
quantifier  ::= ( "all" | "any" ) binder "in" term [ "where" predicate ] "," predicate
binder      ::= name [ "at" name ]        an element of a list or of an optional; "at" binds its position
              | "(" name "," name ")"     the key and the value of a map entry; "_" ignores one
comparison  ::= term { relop term }       a <= b < c is a conjunction; no relop: the term is a bool
              | term [ "not" ] "in" term  an element of a list, a key of a map
              | term "is" ( "set" | "none" | "empty" )
relop       ::= "==" | "!=" | "<" | "<=" | ">" | ">="
term        ::= literal | path | "count" "(" term ")" | "count" "(" name "in" term "where" predicate ")"
              | "(" predicate ")"
path        ::= name [ "(" term { "," term } ")" ] { "." name }
```

- A quantifier's body runs to the end of the predicate, or to the parenthesis it stands in.
- **An optional is a list of none or one**: `all w in l.trueWorth, w == l.lot.trueWorth`
  enters it. There is no null, and an optional is never compared with a value.
- A predicate is a plain YAML scalar: no quotes around it, and it may run over several lines.
- **What it becomes** (`PredicateEmitter`): `all x in xs where w, p` is
  `xs.Where(x => w).All(x => p)`; `x at i` goes through `Select((x, i) => (x, i))`; a map
  entry is `kv.Key` / `kv.Value`; an optional is entered by a pattern
  (`o is not { } v || p`); `implies` is `!a || b`; `in` is `Contains` / `ContainsKey`.

**An invariant must have been exercised.** A run of the fixed seed fails for an invariant
that was true only for want of anything to speak about, with the same standing as a broken
one (C5). A state exercises a predicate when:

| Form | Is exercised by a state in which |
|------|-----------------------------------|
| `all x in xs [where w], p` | some `x` of `xs` (after `w`) exercises `p` |
| `a implies b` | `a` holds and `b` is exercised |
| `a and b` | both are |
| anything else (`any`, a comparison, `or`, `not`, `in`, `is`) | it is checked |

So `(a implies b) and (not a implies c)` is exercised by no state. Write the two halves as
two members of a `holds:` list: each then has its own count, and each is held to having been
exercised. The same goes for "resolved implies X, and unresolved implies Y". The linter says
so before a run does (`em-invariant-never-exercised`, a warning: `EM0003`, and an error in
the Domain projects).

**What cannot be said, on purpose** (`em-invariant-refused` gives the reason on the line):

| Wanted | Why not | Instead |
|--------|---------|---------|
| `lots[currentLotIndex].resolved`, `l.profits[p] == 0` | indexing and lookup throw on the very states an invariant exists to catch | `all l at i in lots where i == currentLotIndex, ...`; `all (q, v) in l.profits where q == p, v == 0` |
| `sum`, `max`, `+`, `*`, `round` | the body written a second time, with its own rounding | a scenario on the number; or a `derived:` prop, which has one hand-written body |
| `before`, `after`, "has ever", the command, the events | an invariant reads one state | make the state remember it, or leave it to a scenario. The dialect has no decision laws yet |
| a string that contains, starts with, is blank | not in the language | nothing |
| two records compared with `==` | `==` is for scalars and enums | compare their fields |
| which rejection answers first | not a property of a state | a scenario pins the pair |

- **A red invariant is a finding**: the body is wrong, or the sentence is. Fix it spec first.
  A sentence that is red only because of what the test deals and no context ever does is NOT
  declared while the remedy is the owner's call: it is left as a comment where it would stand,
  with the evidence, and it is not the seam's to hide. The one case so far was two players
  with one id. The owner ruled that an id the context mints is new (ADR 023, amendment), the
  id source of the histories stopped repeating, and `player ids are unique` is declared in
  the three specs.
- **An invariant may state what the model assumes of its context.** `player ids are unique`
  holds by the context's contract (an id it mints is new) and by a join that mints its id
  there, not by a guard. It is still worth its line: a body that reuses an id breaks it by
  name.
- **Replay** as any failing history. The report gives the sentence, the predicate as written,
  the decision that broke it and the whole state after it.
- **Where to look in a normal run**: the test output lists every invariant with the number
  of states it was checked on and how many of them exercised it.

## Swimlane / naming conventions (locked decisions)

Two user roles + System. Events live on the `Game` stream; views are bare.

- **Initiators (`a:` actor, `auto:` automation; "trigger" below) carry the role +
  originating screen**: a command is issued *from*
  a screen, which is itself a read model. Name the trigger after that screen:
  `host / Quiz catalog`, `Player / Question`, `host / Game lobby`, `host / Round results`. The
  one exception is a plain UI entry point with no backing read model — the
  `Player / Join form` (you type a join code before any game state exists for you).
  `System / ...` triggers name the policy.
- **`⚙️ System / ...` triggers carry a gear-emoji prefix.** Rationale: in canonical
  Event Modeling a processor is drawn as a **gear icon in the initiator lane** — it sits
  where a human's UI wireframe would sit, above the command it fires (see the hotel
  example's "Checkout Processor" / "Payment Processor" gears). emlang has no cog element
  and renders a trigger as `Role → swimlane` + `Name → box`, so prefixing the System
  trigger's role (`⚙️ System`) puts the gear in the **initiator lane** — the faithful
  analog of that gear icon, NOT a slice-name marker. It parses as plain UTF-8 (lint does
  not validate name content) and renders on the `⚙️ System` swimlane label. Apply it
  CONSISTENTLY to every System processor (Mer eller Mindre has two, `⚙️ System / Reveal direction`
  and `⚙️ System / Score difference`; BlindBudet one, `⚙️ System / Reveal lot`; Tänk Till Tusen one,
  `⚙️ System / Score round`)
  — never a subset, or the swimlane labels disagree. The System processors share ONE
  `System` initiator lane (distinguished by box name), a simplification of the canonical
  per-processor gear.
  Human-role triggers carry a head/face emoji on the SAME initiator-lane principle, one
  per swimlane so every lane is emoji-tagged (not just System): `🧑‍🏫 host /` (the
  quiz leader) and `🧑‍🎓 Player /` (the contestant). Apply each CONSISTENTLY to all of
  that role's triggers (`🧑‍🏫 host / Quiz catalog`, `🧑‍🏫 host / Game lobby`, `🧑‍🏫 host / Round results`;
  `🧑‍🎓 Player / Join form`, `🧑‍🎓 Player / Question`) — same parse-as-UTF-8, renders on the
  swimlane label.
- **Commands are bare**: `OpenLobby`, `SubmitDirection`.
- **Events carry the stream**: `Game / LobbyOpened`.
- **Rejections are bare**: `NotEnoughPlayers` as an `x:` step; a lifecycle rejection
  (`GameNotFound`, `GameNotStarted`) only as the value of `absent:` / `otherwise:`.
- **Screen views are bare data nouns** (`Roster`, `Round scores`); **Todo views carry a
  lane**: `Todo / Outstanding directions`; **the decider's state is the `s:` element**:
  `s: Game` (emlang decider dialect, see below).

### Slice-name emoji prefix (slice TYPE marker)

Every slice key carries an emoji prefix so the spec reads as colour-coded columns at a
glance. Unlike `⚙️` (which marks the System *trigger*, an initiator gear), these mark
the **slice's type** — one of three buckets, applied to ALL slices (never a subset):

| Prefix | Slice type      | Meaning                                  | Slices |
|--------|-----------------|------------------------------------------|--------|
| `✍️`   | state-change    | writes the stream (command/processor)    | Open Lobby, Join Game, Start Game, Submit Direction, Submit Difference, Reveal Direction, Score Difference, Ask Next Question, End Game (the last two are the host's: ADR 031) |
| `👀`   | state view      | reads/shows state (screens + decider State) | Quiz Catalog, Game Lobby, Question, Waiting For Others, Direction Results, Round Results, Final Standings, Decision Model |
| `📋`   | todo            | a `Todo /` read-model the gears gate on  | Outstanding Directions, Outstanding Differences |

`✍️` (write) / `👀` (read) are a deliberate read/write duality; `📋` is the todo subset
of read-models. A processor slice is `✍️` (it writes) AND still carries `⚙️` on its
System trigger — the two emoji are orthogonal (slice type vs initiator gear). Prefixes
parse as plain UTF-8 (lint ignores name content) and render on the slice heading.

### Automations (processor pattern)

emlang has **no dedicated cog/gear element**. An automation is the Event-Modeling
**processor pattern** (cf. the official "Invoice generation" example):

```
event(s) → Todo read-model → System trigger (the gear) → command → event(s) → Screen
```

Consequences for this spec:

- **"All directions/differences in" is a read-model condition, not an event.** It is the
  `allDirectionsIn` flag on `Todo / Outstanding directions` (gates `System / Reveal
  direction`) / the `allDifferencesIn` flag on `Todo / Outstanding differences` (gates
  `System / Score difference`). The player count is known, so there is no
  `AllGuessesSubmitted` event.
- **`DirectionScored` and `DifferenceScored` are per-player** — one event per `playerId`.
  A single `RevealDirection` emits one `QuestionDirectionRevealed` plus N `DirectionScored`;
  a single `ScoreDifference` emits one `QuestionDifferenceRevealed` plus N `DifferenceScored`.
- The two System slices of Mer eller Mindre (`Reveal direction`, `Score difference`) each
  read a `Todo /` read-model before their trigger. BlindBudet has one processor
  (`Reveal lot`) and Tänk Till Tusen one (`Score round`).
- **Next and end are the host's, not a processor's** (ADR 031): the pacing of a game is her
  social decision, and the product always had her press a button. `Ask next question` and
  `End game` (and their sisters in the other two specs) are initiated by `host / Round
  results`, and their events carry `hostPlayerId`, as every event of an actor-initiated
  slice carries its actor (`em-actor-identity`). The two exclude each other by the gates of
  their bodies (`NoNextQuestion`, `QuestionsRemain`): no read model stands between them, and
  the `Todo / Game progress` the two gears once gated on is gone.

### Views (read models)

Human screens are **bare data nouns** (named for the DATA the view carries, never the
surface that shows it — surfaces live in the xm spec); processor-facing projections
carry a lane:

- bare noun — screens players & the host actually see (`Roster`, `Round scores`).
- `Todo / ...` — read-models a `System /` processor consumes; never shown to a human.
- `s: Game` — the decider's decision model (a state element, not a view). Every decision
  test gives exactly one `s: Game` (no props = the empty state; `given: []` is gone), and
  every pinned phase / emitted event type is produced by a fold test in `👀 Decision Model`
  (`em lint` errors otherwise: `em-given-not-one-state`, `em-then-outside-query`,
  `em-state-phase-without-fold`). Initiators are `a:` (actor) / `auto:` (automation).

> **NOTE**: emlang parses + lints lane prefixes fine, but the diagram renders views by
> their bare name without a per-view lane label (only triggers and events get a
> visible swimlane label). The Todo/State prefix still documents intent and maps to code.

| View (screen, bare noun) | Shown when                                  |
|--------------------------|---------------------------------------------|
| `Pack catalog`           | host browses packs (kviss) to start a game  |
| `Roster`                 | After open-lobby / join, waiting to start   |
| `Question card`          | A question is presented (Q0 or next)        |
| `Guess progress`         | Player submitted, others still pending      |
| `Direction reveal`       | Stage 1 closed: direction revealed + bonus  |
| `Round scores`           | Question scored, per-player round + total   |
| `Scoreboard`             | Game ended, scoreboard + winner             |

| View (Todo lane)                 | Consumed by                                    |
|----------------------------------|------------------------------------------------|
| `Todo / Outstanding directions`  | `System / Reveal direction` (allDirectionsIn)  |
| `Todo / Outstanding differences` | `System / Score difference` (allDifferencesIn) |

`Question card` derives its card text/items from the chosen **question pack**
by index; those are not carried on events.

Roles:

- `host /` — exactly one (Martin, id0): `OpenLobby`, `StartGame`, and from her round results
  `AskNextQuestion` and `EndGame`: she advances and ends the game (ADR 031).
- `Player /` — one or more (Nils id1, Sven id2): `JoinGame`, `SubmitDirection`,
  `SubmitDifference`. **The host also plays** — Martin guesses through the same
  `Player /` slices (host ⊃ Player).
- `System /` — processors named by action: `System / Reveal direction` and
  `System / Score difference`. The two reveals fire by themselves, once every player has
  answered; going on to the next question and ending the game do not: those are the host's.

### Event vocabulary

`LobbyOpened → PlayerJoined → GameStarted → DirectionSubmitted →
QuestionDirectionRevealed → DirectionScored(×players) → DifferenceSubmitted →
QuestionDifferenceRevealed → DifferenceScored(×players) → NextQuestionStarted → … →
GameEnded` — the twåstegsraket: stage 1 (direction) reveal + bonus, then stage 2
(difference) reveal + score.

- `QuestionDirectionRevealed {questionIndex, correctDirection}` — stage-1 reveal, once.
- `DirectionScored {…, playerId, guessedDirection, directionCorrect, bonusPoints}` —
  **per-player** stage-1 bonus (−10 | 0), one per player.
- `QuestionDifferenceRevealed {questionIndex, correctDifference}` — stage-2 reveal, once;
  after it the host goes on (`Ask next question`) or ends the game (`End game`).
- `DifferenceScored {…, playerId, …, roundScore, totalScore}` — **per-player** stage-2
  score, one per player; `roundScore = differencePoints + stage-1 bonus`.
- No `AllGuessesSubmitted` event (it is a `Todo / Outstanding ...` condition).

Granularity: **behavior-based slices** (one `JoinGame`, one `SubmitDirection`), not
per-player. Concrete players (Martin id0, Nils id1, Sven id2) appear as test props /
per-player test cases, keeping the model generic to N players.

### Types

A prop in `steps` is **typed**: one annotation of a closed grammar, checked by `em lint` and
therefore by the build (ADR 025). A prop in a test is a value. Enums and records are declared
once, in the root `types:` section, the phase enum included. Nothing follows a type: prose
goes in a YAML comment.

```text
prop    ::= type [ "=" literal ] [ "(@param)" ]
type    ::= simple | simple "?" | simple "[]" | "map<" key "," simple ">"
simple  ::= scalar [ range ] | Name
scalar  ::= "bool" | "int" | "byte" | "decimal" | "string" | "Guid" | "DateTimeOffset" | "DateOnly"
range   ::= "(" [ number ] ".." [ number ] ")"        inclusive; an end may be left open
key     ::= "Guid" | "string" | "int" | Name          a Name here is an enum
literal ::= number | "true" | "false" | quoted-string | enum-case | "none" | "[]" | "{}"

types   ::= { Name ":" ( enum | record ) }
enum    ::= case { "|" case }                         lobby | started | ended
record  ::= { field ":" prop }                        a YAML mapping, in field order
```

```yaml
types:
  GamePhase: lobby | started | ended
  Direction: mer | mindre
  Player: { playerId: Guid, name: string, isHost: bool }
  QuestionRound:
    card: Question
    directions: map<Guid, Direction> = {}
    correctDifference: byte (0..100)? = none
    scored: bool = false

slices:
  Decision Model:
    steps:
      - s: Game
        absent: GameNotFound
        props:
          phase: GamePhase
          currentQuestionIndex: int (-1..) = -1
          questions: QuestionRound[]
```

- **Four shapes, one level deep**: `T`, `T?`, `T[]`, `map<K, T>`. A list of lists is written
  by naming a record.
- **A range means two things by where it stands.** On a command prop it is the DOMAIN the
  business expects: a value outside it can arrive, the body refuses it, and a scenario may
  show exactly that (`roundCount: 3` answers `RoundCountOutOfRange`). On an event, state or
  view prop, or on a field of a record they hold, it is a LAW: no accepted decision emits or
  folds a value outside it, and a scenario that pins one is `em-test-value-type`.
- **Defaults** (`= literal`) stand on a state prop or a record field. A state prop without
  one takes the zero of its type (`""`, `0`, `false`, `none`, `[]`, `{}`), so only a start
  that is not zero is written (`= -1`). A record field without one must be given.
- **A map lives in the folded state only** (`em-type-map-on-wire`): commands, events and
  views stay flat, with an explicit `playerId`.
- **YAML**: write a type that holds `[`, `{` or `,`, or ends in `?`, in block style, one prop
  a line. A flow mapping (`props: { gameId: Guid }`) is for scalars and names.
- **In a test** a `string` prop takes any text; a number, `true`/`false`, an enum case and
  `null` are checked against the type; every other bare word names a fixture of the test
  project's `Fixtures.cs` (`hostPlayerId: martinId`, `lots: [lot0Fresh]`). A prop the element
  does not declare is `em-test-prop-undeclared`. A Guid, a day (`2026-09-01`) and an instant
  with its offset (`2026-09-01T09:00:00Z`) may also be written out, and `minted` in a `then`
  pins that a value is there. What a value IS has one reader, the library's (`EmValues.Read`):
  `em lint` and the generated tests take a scenario the same way.
- **What a type becomes in C# is the generator's convention, not the document's**
  (`src/Emlang.Generators/CodeGen/CSharp.cs`): a scalar is the C# type of the same name
  whatever its range, `T[]` is `IReadOnlyList<T>`, `map<K, T>` is `IReadOnlyDictionary<K, T>`,
  a camelCase prop or enum case is the PascalCase member, and the phase enum gets `NotCreated`
  first, for the `absent` position.
- **The records and the state are generated** from `types:`, the state element and the views
  (ADR 030; `Types.g.cs`, `State.g.cs`, `Views.g.cs`, in obj/ and never on disk). An enum is
  its cases. A record is POSITIONAL, its fields the parameters in the order written, unless
  a default is `[]` or `{}` or does not come last; then it is NOMINAL (init-only properties,
  `required` where there is no default). The state is nominal, starts at its defaults (the
  phase at `NotCreated`) and has `Initial`. `v: Lot card` with props is the record
  `LotCardView`; a view without props gets none. Change the spec and the C# has changed.
- **Never hand-write a declaration the spec makes**: it does not compile (CS0101, CS0260,
  CS0102). What stays hand-written is what a declaration cannot say, in the other part of
  the `partial`: the derived members of the state (`State.cs` is
  `partial record GameState { ... }`, the body of every `derived:` prop among them), the
  projections (`Projections.cs`), the packs and their parsers, the validator and the puzzle
  generator. That part computes and stores nothing: `HandWrittenPartsTests` fails for an
  auto-property or a field in it, and for a projection that does not return the generated
  record of its view.
- **A default on the `phase` prop is an error of the linter** (`em-type-default`, so
  `EM0002`): the empty state is `absent`, and the generated state starts at the sentinel.
- An enum case may be the default of a record field (`colour: Colour = red` in `types:`) as
  of a state prop: it is `Colour.Red` in the generated record.
- The vocabulary of each game (which prop has which type, and why) is the comment above its
  `types:` section.

## SV ↔ EN glossary

| Svenska (board)        | English (spec/code) |
|------------------------|---------------------|
| omgång (spelomgång)    | Game (session)      |
| värd (UI) / host (kod) | host                |
| spelare                | Player              |
| kviss / frågepaket     | QuestionPack        |
| fråga (frågekort)      | Question (card)     |
| sak (det som jämförs)  | item (itemA/itemB)  |
| enhet                  | unit                |
| gissning               | Guess               |
| riktning (mer/mindre)  | direction           |
| differens / skillnad   | difference          |
| poäng                  | score               |
| resultat               | Round scores        |
| slutställning          | Scoreboard          |
| vinnare                | winner              |

**QuestionPack**: a deck of designated question-cards (one card per question, e.g.
"0-100"). Choosing to play MEM = choosing a pack from the `Quiz catalog`. The
`questionPackId` on `LobbyOpened` *is* the catalog selection — there is no separate
`quizId`. The catalog is reference data, not on the `Game` stream.

**Question** (frågekort) compares two things (`itemA`, `itemB`), each with a hidden raw
`decimal` value (`valueA`, `valueB`) and a shared `unit`. `questionText` is a complete,
natural Swedish sentence the author writes (full control of the grammar; convention:
**Mer = `itemA` has the larger value**). `differencePrompt` is the per-card wording for
the raw-difference guess (e.g. "Hur många miljoner invånare skiljer det?") — the player
answers it in the card's unit. The card carries NO precomputed answer — `RevealDirection`
derives the direction (stage 1) and `ScoreDifference` the normalized difference (stage 2)
from the raw values at reveal.

**File-based CSV catalog**: the catalog is domain reference data stored as plain CSV files
on disk — one pack = one `*.csv`, edited by the author in Excel / Google Sheets (no DB, no
embedded resource). The packs live in the **Domain project**
(`src/MerEllerMindre.Domain/data/packs`) and are copied to output (so the Web shell and
tests find them beside the assembly). The **filename slug is the `packId`/`questionPackId`**
(`mer-eller-mindre.csv` → `mer-eller-mindre`; de-slugged → display name "Mer eller
mindre"). Files use the **Swedish Excel dialect** (`;` separator, `,` decimal, sv-SE) with
**Swedish column headers** mapped to the English domain fields via the SV↔EN glossary:

| CSV header (sv) | Domain field |
|-----------------|--------------|
| `fråga`         | `questionText` |
| `sakA` / `sakB` | `itemA` / `itemB` |
| `värdeA` / `värdeB` | `valueA` / `valueB` (decimal) |
| `enhet`         | `unit` |
| `differensfråga`| `differencePrompt` |

## Iterative workflow

1. **Spec first** — edit `mer-eller-mindre.em.yaml`.
2. **Lint** after every change until `OK (no issues found)`.
3. **Diagram** and compare against `MEM-omgång.png`.
4. Then write what a declaration cannot say: the bodies in `Decider.Impl.cs`, a derived
   member, a projection. The records, the state and the tests are generated from the spec.

When a board detail is ambiguous, pick the simplest board-faithful option and leave
a `# ASSUMPTION:` comment in the YAML.
