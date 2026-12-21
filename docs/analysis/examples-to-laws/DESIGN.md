# em and xm: from examples to laws. Design decisions

Normative for everyone building in this run (started 2026-12-20). Greenfield: no backward
compatibility, no versions kept alive, no migration shims, no NuGet ceremony. The only user of
the languages is their author. Where this file and an RFC in the xmlang repository disagree,
this file wins; the RFCs are history.

Where a builder has to settle something this file leaves open, they settle it, write it down in
their results, and say why. They do not stop to ask.

## The principle

**Examples say what can happen. Declarations say what must never happen.**

A scenario shows that something exists and what it looks like. It cannot say "never in any
other phase" or "always between 0 and 100" without listing everything. em so far has only
examples: a language with tests and no type system. The evidence (see `../lean-for-xm-em.md`):
a body that passes all 54 tests of the accounts-payable model can pay a voided invoice, and
every counterexample sits in a command-by-phase cell that no scenario looks at.

The run adds declarations in this order, each standing on its own:

1. The lifecycle (this file, below): which command is taken in which phase, and which phase an
   event leads to. Guards and phase folding are generated.
2. Typed props, and the state record generated from the state element.
3. A generated test of random histories for every model: totality and lifecycle.
4. Invariants: named, with a predicate in the spec, checked by the test of step 3.
5. A Lean bench: a generated skeleton, a body and proofs written against it, and a generated
   comparison that ties the C# body to the Lean one.

Steps 2 to 5 get their own sections in this file when they are designed.

## Step 1: the lifecycle is declared

### Positions

A decision model is, at any point of its history, in exactly one **position**:

- `absent`: its query has matched no event (the dialect's empty state).
- If its state element has a `phase` prop: one value of that enum (`lobby`, `started`, ...).
- If its state element has no `phase` prop: `present`.

`absent` and `present` are reserved words and cannot be phase values.

### Four keys

Each is a sibling of `props:` on the element it belongs to, in `steps` only (never in a test).

| Key | On | Value | Meaning |
| --- | --- | --- | --- |
| `absent:` | the state element | one rejection name | What a command answers when the model is absent and the command is not taken there |
| `during:` | a command | one position, or a list of positions | The positions in which the command is taken. Everywhere else it is refused before its body runs |
| `otherwise:` | a command | one rejection name | What the command answers in a position where it is not taken, other than `absent` |
| `enters:` | an event | one phase, or a list of phases | The phase the model is in after the event. A list means "one of these, the body says which". No `enters`: the phase stays as it is |

```yaml
slices:
  Open Auction:
    steps:
      - a: host /Auction catalog
      - c: OpenAuction
        props: { hostName: string, packId: string }
        during: absent
        otherwise: AuctionAlreadyExists
      - x: AuctionPackNotFound
      - e: Game / AuctionOpened
        props: { gameId: Guid, hostPlayerId: Guid }
        enters: lobby
  Start Auction:
    steps:
      - a: host /Auction lobby
      - c: StartAuction
        props: { gameId: Guid }
        during: lobby
        otherwise: AuctionAlreadyStarted
      - x: NotEnoughPlayers
      - e: Game / AuctionStarted
        props: { gameId: Guid, hostPlayerId: Guid, firstLotIndex: int }
        enters: started
  Place On Hold:
    steps:
      - c: HoldInvoice
        during: [submitted, approved]
        otherwise: InvoiceNotHoldable
      - e: Invoice / InvoiceHeld
        enters: onHold
  Release Hold:
    steps:
      - c: ReleaseHold
        during: onHold
        otherwise: InvoiceNotOnHold
      - e: Invoice / HoldReleased
        enters: [submitted, approved]     # back to where it was held from; the body picks
  Decision Model:
    steps:
      - s: Game
        absent: AuctionNotFound
        props:
          phase: AuctionPhase (lobby|started|ended)
```

### Rules

1. **Which model.** A command belongs to the decision model its decision tests give (the
   dialect's rule: a decision test gives exactly one state). All decision tests of one command
   MUST give the same state name. An event belongs to the model of the command of its slice.
2. **`during` is required** on every command whose model has a `phase` prop. On a command of a
   phase-less model it is optional and defaults to `present`.
3. **`otherwise` is required** unless `during` lists every position of the model other than
   `absent`.
4. **`absent:` is required** on a state element if any command of that model is not taken in
   `absent`.
5. **Closed world.** A command is taken in exactly the positions its `during` lists. Nothing
   else is implied by scenarios, by rejections listed in the slice, or by comments.
6. **Lifecycle rejections mean the lifecycle refused.** The rejection a command names in
   `otherwise:`, and the one its model names in `absent:`, are returned by the generated guard
   and by nothing else: a body MUST NOT return them, and a scenario MUST NOT expect them in a
   position where the command is taken.
7. **Declared by naming.** A rejection named in `absent:` or `otherwise:` is declared by that.
   Listing it as an `x:` step in a slice is allowed and adds nothing.
8. **Scenarios stay examples.** Existing scenarios of refused positions may stay; they must agree
   with the declaration. New refused cells need no scenario.

### What is generated from it (the application's generator)

For a model with state type `S`, phase enum `P` and the sentinel `P.NotCreated` for `absent`:

- **Guards.** In the generated `Decide`, each command is dispatched on the position first:
  taken positions call the hand-written body; `absent` returns the model's `absent:` rejection;
  every other position returns the command's `otherwise:` rejection. The order is fixed: absent,
  then phase, then the body. The dispatch lists every enum member; no default arm.
- **Phase folding.** In the generated `Evolve`, an event with a single `enters:` value is folded
  by the hand-written body and then given that phase. An event with a list, or with none, is
  left to the body.
- **Vocabulary.** Rejections declared by naming are part of the generated rejection union.
- The hand-written bodies lose every guard on `absent` and on the phase, and every phase
  assignment the generator now makes.

### What the linter checks

| Rule | Severity | Meaning |
| --- | --- | --- |
| `em-lifecycle-missing` | error | A command of a model with phases has no `during`; or `otherwise` is missing where rule 3 needs it; or `absent:` is missing where rule 4 needs it |
| `em-lifecycle-unknown` | error | `during` or `enters` names a position the model does not have; `absent:` or `otherwise:` is not a single name; a lifecycle key sits on the wrong kind of element or inside a test |
| `em-lifecycle-model` | error | The decision tests of one command give different state names, or a command with a lifecycle key has no decision test to say which model it is of |
| `em-scenario-contradicts-lifecycle` | error | A success scenario in a position outside `during`; a scenario in a refused position whose `then` is not exactly the declared rejection; a scenario in a taken position whose `then` is the command's lifecycle rejection |
| `em-during-uncovered` | error | A position in a command's `during` with no success scenario (replaces `em-phase-transition-uncovered`, which is retired: the cells it counted are now closed by declaration) |
| `em-fold-contradicts-lifecycle` | error | Walking a fold test's events through `enters` gives one definite phase, and the `then` state pins another |
| `em-fold-unproducible` | error | A fold test's event list cannot be produced: some event's command is not taken in the position the history has reached (the first one must be taken in `absent`) |
| `em-phase-unreachable` | error | A phase no walk from `absent` reaches, following taken commands and the `enters` of their events |
| `em-phase-no-way-out` | warning | A phase in which some command is taken, and from which no terminal phase (one where no command is taken) can be reached |

`em-state-phase-without-fold` and the other existing rules stay unless a rule above makes one
redundant; a builder who removes one says so.

A new command, `em matrix <file>`, prints the command-by-position matrix of each model: taken
(with the number of success scenarios), or the rejection that answers there. It is the picture
the retired warning used to imply.

### Amendments after the first build (2026-12-20, evening)

The two builders of step 1 reported back. Four things change.

1. **`otherwise:` may be a mapping from position to rejection.** One name per command cannot
   tell too early from too late: every command that is `during: started` answered
   `AuctionNotStarted` in `ended` as well, and written as a row of the matrix that says an ended
   auction "has not started". So `otherwise:` is one rejection name, or a mapping whose keys are
   the positions (other than `absent`) where the command is not taken; with a mapping every such
   position is a key. `otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }`.
2. **An event with no `enters:` cannot move the phase, by construction.** The generated
   `Evolve` pins the phase of such an event to the phase before it. For an event that enters a
   list, the generated test of step 3 asserts the phase after is one of the list.
3. **A command taken in `absent` must have an event with `enters:`**, or the phase the model
   starts in is not declared (`em-lifecycle-missing`). Added by the language builder.
4. **Rule 6 has no enforcer in the languages**: the linter cannot see C# and the generator
   cannot see into a body. It is held by a generated or textual test in the application: no
   body constructs a lifecycle rejection, reads the phase to refuse, or assigns it.

One thing is as the design said and needs a note: a C# switch expression that lists every
member of an enum still warns about unnamed values (CS8524). The generated guards suppress that
warning; an unnamed value is a programming error and the switch throws.

### Amendment after the proof (2026-12-21)

The Lean model of one game was brought in step with the declared lifecycle
(`prototypes/lean/s7-laws-in-lean/`). Proving "the phase never goes backward" for arbitrary
bodies showed that `during`, `enters` and the pinned phase do not suffice: a body taken in
`started` that may return any event of the model can emit the opening event. One more fact is
needed, and the linter's walks already assume it.

5. **The slice is the type of the body.** A decide body may return only the rejections listed
   as `x:` steps of its slice, and only the events that follow its command in the slice. The
   generated skeleton says so in the body's return type (a union per slice for its rejections
   and one for its events), and the generated guard widens them. Rule 6 then holds by type and
   the test that reads the bodies as text goes away. Until the skeleton does this, the
   generated test of random histories asserts it (assertions A3 and A4 of ADR 026: a body
   answers only the `x:` steps of its slice, and an accepted command emits only events of its
   slice). An assertion finds a violation on the histories it draws; the type excludes it.

   Built the same day (ADR 029), with one correction to the sentence above: one flat union
   per command, not two. `private union PlaceBidDecision(Ok<PlaceBidEvent[]>, <the x: steps>)`,
   because C# does not chain two implicit conversions. The generated `Widen` takes it to the
   model's result case by case. Consequence for rule 7: an `x:` step that names a lifecycle
   rejection would become a case of the body's type, so the dialect should refuse it (open,
   language side).

6. **"Exercised" is followed inward** (ADR 028). A quantifier needs an element that exercises
   its body; an implication needs its premise true and its conclusion exercised; a conjunction
   needs both sides. Each member of a `holds:` list is counted on its own. So
   `(a implies b) and (not a implies c)` is exercised by no state and is written as two
   members. A lint rule should say so before the test does (open, language side).

### Not in step 1

Guards on data ("is the bidder a player", "is there a next lot"), the order of the body's own
guards, and what an event does to the rest of the state stay hand-written. Steps 3 and 4 are
aimed at them.

## Steps 2 to 4: types, random histories, invariants

Decided 2026-12-20 from `proposals/types-and-invariants.md`, which is the detailed text to build
from (grammars, tables, the corpus of 67 properties, the six record rules, the policy of the
history generator). Where this section and the proposal differ, this section wins.

### Order

1b. One reader. The generator stops walking the YAML itself and reads documents through the
    `Emlang` library, the same code the linter runs. Types, predicates and the lifecycle are
    parsed once.
1c. The deciders guard their own gates. A command that names an index outside the deck, "next"
    when the current round is not finished or none follows, "end" while rounds remain, and a
    bid or an answer from someone who is not a player are refused by the decider, spec first.
    The decision of the morning of 2026-12-20 to leave these to the web shell is withdrawn: a
    generated test knows the decider and not the shell.
2a. Types: the closed grammar, a root `types:` section, defaults, ranges, the lint rules; the
    documents converted; the generator reading types.
3.  Random histories, generated for every model.
4.  Invariants.
2b. Records and the state generated from `types:` and the state element. Last, because nothing
    in steps 3 and 4 reads a generated record: it removes a duplication and finds no defect.

### Rulings on the proposal's twelve questions

| # | Question | Ruling |
| ---: | --- | --- |
| 1 | Ranges in the type grammar, with two meanings (a domain on a command prop, a law on an event or state prop) | Yes |
| 2 | Keep `byte` as a scalar | Yes, for now |
| 3 | `types:` at the root, the phase enum included | Yes. The inline note `AuctionPhase (lobby|started|ended)` of step 1 becomes `phase: AuctionPhase`, with the enum in `types:`, when 2a lands |
| 4 | Invariants: a key on the state element, or a ninth element kind | The key: `invariants:` beside `props:`, each named by its sentence, with `holds:` and an optional `during:`; hand-written functions declared under `derived:` |
| 5 | The quantifier separator | A comma |
| 6 | Do the deciders guard their own gates, before step 3 | Yes: step 1c |
| 7 | Must an accepted decision emit at least one event | Yes |
| 8 | The seed of the day | In every run, beside the fixed seeds. Moved to a nightly run the first time it fails a build for a change that did not cause it |
| 9 | Where the shared grammar code lives | In the `Emlang` library; the generator consumes it: step 1b |
| 10 | The order | As above |
| 11 | A command that names another game | The shell's to refuse, said once in the dialect |
| 12 | Should the accounts-payable state remember who wrote and who approved | Outside this run. Recorded for the owner as the testbed's most useful finding |

### Three corrections the proposal made to the lead

- **The reason for "the predicate in the spec" was stated too strongly.** A derived prop is
  written by the author of the body, and 4 of the 34 predicates in the corpus read one. The
  independence that is real is between the document and whoever writes the body from it. The
  generated report counts the invariants that stand on a derived prop.
- **"A command is accepted only in a position of its `during`" tests the generator, not the
  body.** It stays as an assertion and is not counted as evidence about a body.
- **An invariant must have been exercised.** One that was never non-trivially true in a run
  fails the run, with the same standing as a broken one.

### Refused, and why

Indexing and lookup (partial: they throw on the states an invariant exists to catch), aggregates
and arithmetic (that is the body written a second time, with its own rounding), temporal
operators (the honest fix is that the state remembers what the rule needs). Decision laws, a
predicate over `before`, `command`, `events` and `after`, wait until invariants are in use; the
harness of step 3 is built with that hook from the first day.

## xm: rulings, roles and a resolver

Decided 2026-12-20 from `proposals/xm-decisions.md`, which is the detailed text to build from.
Where this section and the proposal differ, this section wins.

1. **The seventeen points** are ruled as the proposal's section 2 says, including its
   specification text. D16 (the unidentified viewer) is the least sure and takes the proposal's
   narrower fallback if the main ruling proves awkward to implement.
2. **Several roles.** `roles:` is a list and the only spelling; `role:` is gone, and an unknown
   key is an error (`xm-unknown-key`). The host persona of the three games holds
   `[host, player]`.
3. **Lint rules** as the proposal's section 6: `xm-cell-empty`, `xm-field-untiered`,
   `xm-journey-step-unperformable`, `xm-command-composed-elsewhere`, `xm-persona-waits`;
   `xm-phase-uncovered` is removed.
4. **A resolver in the package**, as section 5: a pure function of the Event Model, the
   Experience Model, a viewer, a position and the last advancing slice. It uses the declared
   lifecycle of step 1 for positions, enablement and destination.
5. **In the application:** the conformance test over the 57 situations, read from the rendered
   fragment; commands (role, confirm, enablement) taken from the resolver at run time. Surface
   selection stays hand-written and pinned by that test.
6. **Enforced where it is sent, not only where it is drawn.** Today `PostStart` and `PostNext`
   execute for any caller. An endpoint MUST refuse a command the resolver does not render
   enabled to the viewer. The role clause is otherwise a rule about buttons.
7. **`confirm`.** Implemented with the platform's own confirmation on the form, the copy from
   the `$confirm` label, for the three start commands. The six `confirm: true` on next and end
   are deleted from the documents: they were never judgments of the product, and implementing
   them would put a dialog on every round.
8. **Next and end stay automations for now.** The Event Model says a processor sends them and
   the product has the host press a button. Changing that changes the product (a disabled
   button on the last round, a way to end early), so it is the owner's call. Until he makes it,
   the six situations are pinned in the conformance test as the documented difference.
9. **The texts** are corrected as section 7 of the proposal lists, among them the README's
   claim of an interpreter and the sentence that the Event Model alone determines the default
   experience. The sentence that survives: given a viewer, a position and a history, the default
   experience is a pure function of the Event Model, and the package contains that function.

## Conventions for builders

- English in code, comments, specs and docs. No em dash in Swedish copy; never the word that CLAUDE.md forbids.
- No `sorry`, no skipped test, no weakened assertion to get green. A failing test is reported.
- Nothing is committed and nothing is pushed. Nothing is packed or versioned unless the brief
  says so.
- Measure before and after: lines removed and added, rules, scenarios, findings. The run is
  written up as an article; a number with its unit and where it came from is worth more than an
  adjective.
- Keep a `RESULTS.md` of what you did, what you decided, what surprised you, and what you could
  not do, and deliver the same text as your final message.

## The owner's rulings

Decisions that were the owner's to make, in the order he made them. Each closes a question a
builder had pinned with a test and left open.

1. **The spec follows the product: the host sends "next" and "end"** (2026-12-21). The three
   Event Models gave the two commands to a processor while the product has the host press a
   button. Pacing is the host's social decision, so the initiator of those six slices is the
   host, and only the host. Rejected: the product follows the spec (auto-advance or a timer),
   and a new language notion of a processor's command delegated to a role. Consequence: the
   two lint warnings per experience document, the six pinned rows of the conformance test and
   the two-line exception in the web shell all go (ADR 031).
   Built the same day, with one correction: the warnings and the exception went, the six
   pinned rows did not. The resolver now renders the host both commands, each with its state
   guards, and the specification draws a guard-refused command disabled with its reason. The
   product draws one button and hides the other. One button or two is a new call for the
   owner.
2. **The round results are for everyone** (2026-12-21). A viewer who has the link to a
   started game and is no member of it keeps what the application draws her today: the round's
   card while a round is open, the round results when it is scored, the standings at the end.
   The surface of the round results loses its `for:` line in the three experience documents.
   Rejected: following the resolver as the documents stood (she would see less than today),
   and "nobody watches a started game". A proper spectator board for the room is a feature of
   its own, on the board, not part of this ruling. Open consequence, being measured: with
   "next" as the host's act (ruling 1), the selection rule for a viewer without a persona must
   still move her to the new round's card.
3. **The deciders trust their context for fresh ids, and the specs say so** (2026-12-21). An id
   the context mints is new: that is the whole contract of an id generator. The generated
   history test no longer hands out an old id one time in a hundred, because a repeated id is
   outside that contract and not an input the types allow. "Player ids are unique" is declared
   as an invariant in the three specs. Rejected: a rejection per game for a join whose minted
   id already exists (a guard against what does not happen, with copy nobody will read), and
   leaving the sentence unsaid. In a proof the freshness of ids is a stated hypothesis.
   Built the same day: the id source of the generated histories is a counter, the sentence is
   declared in the three specs, and a join that reuses an id breaks it by name in every history.
