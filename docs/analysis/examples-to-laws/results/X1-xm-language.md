# X1. The language side of xm: rulings, roles, lint rules and a resolver

2026-12-20, 20:45 to 21:39. Repository `C:\code\GitHub\xmlang`. STATUS: **complete**. Nothing
committed, pushed, packed or versioned; no global tool touched. The owner's four uncommitted
files (`BOARD.md`, `rfcs/0001-evidence/design-first-PROTOCOL.md`, `rfcs/emlang-evidence/PLAN.md`,
`rfcs/xmlang-0002-frontend-architecture.md`) have the md5 they had before my first edit
(`1a165485`, `9af7aa8a`, `b8334c02`, `b906955d`). Under `rfcs/` only the two `lob-ap` documents
were edited. kvissig's `specs/` and `kvissig-work2` were read, never written.

`dotnet build xmlang.slnx -m:1`: 0 warnings, 0 errors (`netstandard2.0` and `net10.0`).
`dotnet test xmlang.slnx -m:1`: **633 passed, 0 failed, 0 skipped** (Emlang.Tests 469,
Xmlang.Tests 164). Before: 554 (464 and 90). The sample (`RequestSample`) builds.

The headline number, measured: of the 57 situations of the three games, the resolver differs
from what the application ships in **23** with one role per persona and in **9** with
`roles: [host, player]` on the host. The proposal predicted 23 and 9.

## 1. What changed, file by file

Lines are `wc -l`. "Before" is the working tree at 20:45.

| File | Before | After | What |
| --- | ---: | ---: | --- |
| `src/xmlang/Xmlang/XmResolver.cs` | new | 481 | The resolver (`XmResolver`, public) and `XmWorld` (internal): one pair of models and everything read off it. The linter runs on the same class |
| `src/xmlang/Xmlang/XmResolved.cs` | new | 142 | `XmPosition`, `XmSituation`, `XmResolved`, `XmResolvedSurface`, `XmResolvedView`, `XmResolvedCommand`, `XmEnablement`, `XmDestination`, `XmHistoryEvent` |
| `src/xmlang/Xmlang/XmLabels.cs` | new | 47 | D11: the lookup from a name to its label in a locale |
| `src/xmlang/Xmlang/XmConformance.cs` | new | 71 | The two statements of the Lean theorem as a check over one pair |
| `src/xmlang/Xmlang/XmReport.cs` | new | 288 | The resolved experience as text and as JSON (what `xm resolve` prints, what the snapshots pin) |
| `src/xmlang/Xmlang/XmLinter.cs` | 393 | 497 | Rewritten on `XmWorld`. 8 rules added, 1 removed, 8 changed (section 4) |
| `src/xmlang/Xmlang/XmModel.cs` | 80 | 104 | `XmPersona(Name, Roles)`; `XmSpec.Shape`, `XmSpec.Locales`; `XmViewItem.WritesPrimary` |
| `src/xmlang/Xmlang/XmParser.cs` | 161 | 361 | `roles:`; every key and every shape the specification fixes is checked and recorded, nothing is dropped; no cast can throw on a wrong shape any more |
| `src/xmlang/Xmlang.Cli/Program.cs` | 43 | 143 | `xm resolve <file> [--persona P\|none] [--position Q] [--last S \| --history ...] [--json]` |
| `src/emlang/Emlang/EmParser.cs` | 278 | 407 | What the resolver needs (section 3.4); the model no longer throws on a parsed document |
| `src/emlang/Emlang/Linting/EmAst.cs` | 648 | 679 | `EmNames.IsActorProp`, `UndecoratedRole`; `EmSyntaxException` at all 22 refusals; `ParseValue`; the syntax node is `EmNode` |
| `src/emlang/Emlang/EmSyntaxException.cs`, `Linting/LintConfig.cs` | new | 30, 35 | The coordinator's fixes 1 and 2 |
| `src/emlang/Emlang/Linting/EmFormatter.cs` | 233 | 236 | Props in the order written |
| `src/emlang/Emlang/Linting/Linter.cs`, `Types.cs`, `Lifecycle.cs` | 369, 561, 814 | 366, 565, 814 | Rule 8 through the one definition; no `em-type-unused` beside an `em-type-unknown`; `PositionOf` internal |
| `src/emlang/Emlang.Cli/Program.cs` | 386 | 365 | Reads its config through `LintConfig`; names no YAML parser |
| `xmlang-spec.md` | 430 | 489 | The rulings, the Defaults, the lint table, the changelog entry (section 2) |
| `README.md` | 120 | 127 | 13 sentences corrected |
| `emlang-dialect.md` | 539 | 539 | 2 sentences (`em fmt`; an event with no `enters:`) |
| `rfcs/0001-evidence/lob-ap.xm.yaml` | 598 | 631 | `roles:`; 29 warnings repaired (section 4.3) |
| `rfcs/0001-evidence/lob-ap.em.yaml` | 1704 | 1704 | `viewerId`, `approverId` marked `(@param)` |
| `src/samples/RequestSample/Specs/time-off.xm.yaml` | 111 | 107 | `roles:`; clean (was 1 error) |
| `src/samples/RequestSample/README.md` | 143 | 150 | The paragraph about the lint error |
| `tests/Xmlang.Tests/fixtures/toy.{em,xm}.yaml` | new | 301, 103 | The toy pair of the Lean spike, rewritten typed and with a declared lifecycle |
| `tests/Xmlang.Tests/XmResolverTests.cs` | new | 439 | 17 tests, D1 to D17 |
| `tests/Xmlang.Tests/XmConformanceTests.cs` | new | 161 | 3 theories over 7 pairs, 2 facts |
| `tests/Xmlang.Tests/XmLintRulesTests.cs` | new | 331 | 18 tests: a firing and a silent document per rule |
| `tests/Xmlang.Tests/ResolvedDocumentsTests.cs`, `EmSpecForXmTests.cs`, `Toy.cs` | new | 91, 116, 63 | 4 snapshots and 4 facts; 8 facts on the Emlang additions; the fixture loader |
| `tests/Xmlang.Tests/` seven existing files | 1,509 | 1,582 | `roles:`, the replaced rules, the two documents |
| `tests/Emlang.Tests/ConsumerFixesTests.cs`, `FormatterTests.cs` | new, 364 | 77, 409 | 4 tests; 1 new formatter test, 2 expectations turned |

Source added in `src/xmlang`: 677 lines before, 2,134 after.

## 2. The rulings as implemented

All seventeen are in `xmlang-spec.md` with the proposal's text, in the sections Personas
(D1 to D3), Phase activation (D4, D5), Defaults (D6 to D10), Labels (D11), Navigation and
enablement defaults (D12 to D16), Overview and Document structure (D17). Each has a test
named `D01_...` to `D17_...`.

| # | Implemented | Departure from the proposal's text, and why |
| --- | --- | --- |
| D1 | `XmResolver.Personas`: written, or one per actor role, named by `EmNames.UndecoratedRole` | A translator gives no persona either (below, D17) |
| D2 | `EmNames.NormalizeRole` on both sides; `XmWorld.RolesOf` | None. The toy has a role `Ägare` to hold Unicode case |
| D3 | A persona with no roles is rendered nothing and owed no bare form | None |
| D4 | `XmPosition.Absent` / `In(Model, Phase)`; `XmResolver.Positions`; `during` may name `present`, never `absent` | `xm-cell-ambiguous` had to follow: only `during`-bound surfaces can share a cell (the proposal's 3.2 listed it as unchanged) |
| D5 | A map key is the model's name exactly; a value that resolves to nothing activates nothing | None |
| D6 | `XmWorld.DefaultSurfaces(viewer)` | (1) A default surface holds its command **only** for a viewer who is owed it; a bare form that is not hers is not in her output with `Rendered = false`. D7's "withheld items stay visible" is kept for composed items, where there is something written to keep visible. (2) Consequence, not chosen: a view only an automation's slice ends in (the toy's `Shipment`) is owed to nobody when no surface composes it |
| D7 | `XmResolvedCommand.Rendered`, composed and default | None |
| D8 | `XmEnablement.Taken(StateGuards)`, `Refused(Rejection)`, `PerInstance`; `XmResolver.Enablement(em, command, position)` for a row | (1) On a `during`-less surface a command that is taken in `absent` is `Taken`, not `PerInstance`: it needs no instance. Read literally, `OpenAuction` on the catalog would be "decided per instance" of an instance that does not exist. (2) A command for which the Event Model declares no lifecycle is `Taken`: refused by nothing the model says. (3) On a surface bound to another decision model than the command's: `PerInstance`. (4) A state guard is never one of the command's own lifecycle rejections |
| D9 | `XmWorld.View` | None |
| D10 | Two lists, views then commands | None |
| D11 | `XmLabels.Of`, `Confirm`, `Empty`, `Value`, `DefaultLocale`; `XmSpec.Locales` | `Value` (the `$values` lookup) added; the locale parameter is nullable and null means the first of the document |
| D12 | `XmResolver.Entry` | "The bare form of the first command she may send" is read as a bare form she is **owed** (D6): a command a surface that applies to her composes has none |
| D13 | `XmResolver.Navigation` | None |
| D14 | `XmDestination.Stay`, `To`, `ByPhase` | Three cases the text did not reach. (1) No event of the slice enters a phase and the issuing surface is not bound to the command's model: the resulting phases are those the command is taken in. (2) Nothing composes the terminal view and the issuing surface is not active in the resulting phase: the selection default of that cell picks; "stay" on a surface that is no longer there is no answer. (3) No lifecycle declared: what is left of the rule is its `during`-less half |
| D15 | `XmResolved.Current`; `XmResolver.Advances`, `LastAdvancing`, `SliceOf` | `LastAdvancing` is new. The qualifier "and whose slice's terminal view some surface of the cell composes" needs the cell, which the application does not have; so the fold over the history is the package's |
| D16 | The main ruling, not the fallback | Two additions that close a hole the ruling opened (section 7.1): a command is rendered to a viewer without a persona only if **a person may send it at all** (an automation's command carries no actor identity either), and she has the bare form only of a command **no surface composes** |
| D17 | One YAML document per file (`xm-malformed` for a second); several model files concatenated; a slice declared twice is `xm-model-collision` | The proposal removes `t:`. The dialect, rewritten the same day, defines `t:` as a third kind of initiator, a **translator** (an outside system). So nothing is removed: `EmInitiator` gained its kind, and everywhere xm said "initiator role" it now says "actor role". A translator gives no persona, no default surface and no role |

## 3. The resolver

### 3.1 Public API (namespace `Xmlang`)

```
XmResolver
  Personas(EmSpec em, XmSpec xm) : IReadOnlyList<XmPersona>                 written, or implicit (D1)
  Positions(EmSpec em) : IReadOnlyList<XmPosition>                          Absent, then model by model
  PersonaFor(EmSpec em, XmSpec xm, IReadOnlyCollection<string> rolesActedIn) : XmPersona?
                                                                            fewest roles that hold them all; null for none acted in
  Resolve(EmSpec em, XmSpec xm, XmSituation situation) : XmResolved
  Advances(EmSpec em, XmPersona? viewer, string slice, bool viewerIsActor) : bool          D15, one event
  LastAdvancing(EmSpec em, XmSpec xm, XmPersona? viewer, XmPosition position,
                IEnumerable<XmHistoryEvent> history) : string?              D15, a history; feeds XmSituation.LastSlice
  SliceOf(EmSpec em, string @event) : string?                               the slice an event belongs to
  Entry(EmSpec em, XmSpec xm, XmPersona? viewer) : string?                  D12
  Navigation(XmSpec xm, XmPersona? viewer) : IReadOnlyList<string>          D13
  Enablement(EmSpec em, string command, XmPosition position) : XmEnablement the lifecycle's answer for one instance

XmPosition = Absent | In(string Model, string Phase)        ToString: "absent", "Game.started"
XmSituation(XmPersona? Viewer, XmPosition Position, string? LastSlice = null)
XmHistoryEvent(string Slice, bool ViewerIsActor)
XmPersona(string Name, IReadOnlyList<string> Roles)

XmResolved(IReadOnlyList<XmResolvedSurface> Surfaces, string? Current)
XmResolvedSurface(string Name, XmSurfaceKind Kind, bool Bound,
                  IReadOnlyList<XmResolvedView> Views, IReadOnlyList<XmResolvedCommand> Commands)
XmSurfaceKind { Written, Default, BareForm }
XmResolvedView(string View, string? Self, Primary, Secondary, OnDemand, Defaulted : IReadOnlyList<string>)
XmResolvedCommand(string Command, string Prominence, bool Confirm, bool Rendered,
                  XmEnablement Enablement, XmDestination Destination)
XmEnablement  = Taken(IReadOnlyList<string> StateGuards) | Refused(string? Rejection) | PerInstance
XmDestination = Stay | To(string Surface) | ByPhase(IReadOnlyDictionary<string, string> SurfaceByPhase)

XmLabels
  DefaultLocale(XmSpec xm) : string?
  Of(XmSpec xm, string? locale, string element) : string
  Of(XmSpec xm, string? locale, string element, string field) : string
  Confirm(XmSpec xm, string? locale, string command) : string
  Empty(XmSpec xm, string? locale, string element, string? field = null) : string?
  Value(XmSpec xm, string? locale, string element, string field, string value) : string

XmConformance.Violations(EmSpec em, XmSpec xm) : IReadOnlyList<string>
XmReport.Text / Json(EmSpec em, XmSpec xm, string? persona = null, XmPosition? position = null, string? lastSlice = null) : string
XmReport.ParsePosition(EmSpec em, string text) : XmPosition?
XmSpec.Shape : IReadOnlyList<XmShapeFinding(Rule, Message)>     XmSpec.Locales : IReadOnlyList<string>
```

`Surfaces` is every surface that applies to the viewer and is active in the position, the
written ones in document order and then the default ones in Event Model order. `Current` is the
selection default's pick among the bound ones; for a viewer without a persona at an instance,
the bare form she is routed to where one exists; null when nothing is bound (then she is on
`Entry` or wherever navigation took her).

### 3.2 What it decides, what it hands on, what it cannot decide

| | Who |
| --- | --- |
| Which surfaces a viewer has in a position; the tiers of every view; which commands are rendered to her; prominence; confirm; where each command leads; the surface she is on, given the last advancing slice; her entry and navigation | The resolver |
| Whether the lifecycle takes a command in the position, and the rejection that answers if not | The resolver, from `during:`, `otherwise:`, `absent:` |
| Whether a state guard holds now | **The decider.** `Taken.StateGuards` names the rejections to ask about; the transformer decides on the current state, appends nothing, and disables the command with the label of the guard that answers |
| Enablement on a `during`-less surface, for a command that needs an instance | The application, per row: `XmResolver.Enablement(em, command, positionOfTheRow)` |
| Which phase a list-valued `enters:` picked | The application: `ByPhase[phaseAfter]` |
| Which persona the viewer is; the position; the history | The application. `PersonaFor`, `LastAdvancing` and `SliceOf` turn what it has into what `Resolve` takes |
| A transition that is no event (the tap-through to `Skillnadsfråga`) | Nobody: navigation |
| Which of next and end to offer | Nothing in the models: no rejection on either |
| Required input, bulk actions, links (three rows of the Defaults) | Not computed. The specification now says so |
| Copy | `XmLabels`, a lookup |

### 3.3 `xm resolve`

`dotnet run --project src\xmlang\Xmlang.Cli -- resolve <file>` prints, per viewer (every
persona and the viewer without one), her entry and navigation, the surfaces without `during`
once, and per position the surface she is on and the surfaces bound there. Where a cell holds
several surfaces it also prints which one after which slice. With `--position` it is one
situation in full; `--json` is every situation in full; `--history "slice*;slice;..."` (a `*`
after each event the viewer herself sent) derives the last advancing slice. It ends with the
conformance check. A piece of the output for one of the game copies:

```
persona Värd (roles: host, player)
  entry: Katalog
  Game.started: on Budgivning
    after ✍️ Start Auction (her role's: it moves her when she sends it, not when a peer does): Budgivning
    after ✍️ Place Bid (her role's: it moves her when she sends it, not when a peer does): Väntan
    after ✍️ Reveal Lot (no actor: it moves everyone): RundresultatVärd
    Budgivning (written, bound)
      c PlaceBid: primary; rendered; taken, ask the decider about LotAlreadyResolved; to Väntan
conformance: never grants, never removes (3 viewers by 4 positions)
```

### 3.4 What was added to the `Emlang` library for it

| Proposal 5.4 asked for | `EmSpec` had | Added |
| --- | --- | --- |
| Models and positions, `present` included | `Lifecycles[].Positions` | nothing |
| Model of a command, where it is taken, what answers elsewhere | `LifecycleOf`, `IsTaken`, `Answer` | nothing |
| The phases a command leads to | `EmLifecycle.Events[].Enters` | `EntersOf(command)`: the `enters:` of the last event of its slice that carries one |
| Initiators in step order ("a view before an `auto:` step") | initiators kept out of `Steps` | `AutomationInputs()` |
| Whether a command carries its event's actor prop | nothing | `ActorPropsOf(command)`, `CarriesActorIdentity(command)`; `EmNames.IsActorProp` is now the one definition of rule 8, and `em-actor-identity` calls it |
| Comparable scenarios | `Slice, Command, State, Phase, Success` | `EmScenario.Rejection`, `.Position` (the lifecycle rules' own reading), `.When`, `.Given` (canonical text: keys sorted, a quoted `"5"` is no number) |
| (not asked) | `IsAutomation` | `EmInitiator.IsTranslator`, `IsActor()`; `EmSpec.ActorRoles()`; `EmNames.UndecoratedRole` |

All of it is computed from the one parse. The test that only `Linting/EmAst.cs` names the YAML
parser still passes.

## 4. The lint rules

### 4.1 Each rule, with a message it gives

| Rule | Severity | New or changed | An actual message |
| --- | --- | --- | --- |
| `xm-unknown-key` | error | new | `persona 'Ägare' carries the key 'role'; a persona's roles are a list: write `roles: [...]`` |
| `xm-malformed` | error | new, mine | `persona 'Ägare': 'roles' must be a list` |
| `xm-model-collision` | error | new, D17 named no rule | `slice '✍️ Import Payment' is declared by 2 of the model documents` |
| `xm-cell-empty` | warning | new, replaces `xm-phase-uncovered` | `persona 'Admin' has no surface in phase 'draft' of 'Invoice'; she has one in voided, discarded` |
| `xm-field-untiered` | warning | new | `surface 'InvoiceDraft': view 'Invoice details' writes a primary list and leaves holdReason, rejectionReason, voidReason, paymentDate, bankReference in no tier; they join primary` |
| `xm-journey-step-unperformable` | warning | new | `journey 'VärdensAuktion' step '✍️ Place Bid': 'PlaceBid' is sent by player, and no persona of the journey (Värd) holds that role` |
| `xm-command-composed-elsewhere` | warning | new | `persona 'Ägare' may send 'HoldOrder' by the Event Model, and every surface that composes it (Hantering, Packning, Arbetslista) excludes her by `for`: she is left its bare form` |
| `xm-persona-waits` | info | new | `persona 'Spelare' waits in phase 'lobby' of 'Game': JoinAuction, StartAuction are taken there, and her surfaces (LobbySpelare) render her none of them` |
| `xm-unknown-role` | warning | one per role; actor roles only | `persona 'Bank' role 'bank' matches no actor initiator role in the Event Model: it is the role of an automation or a translator, and no command is rendered for it` |
| `xm-command-trigger-mismatch` | warning | all personas when there is no `for:`; automations do not count | `surface 'RundresultatVärd' composes 'AskNextLot' for Värd, and none of them holds the role of one of its actor initiators (auto system): it is rendered to nobody there` |
| `xm-origin-mismatch` | warning | `for`-less surfaces are checked | `initiator '🧑‍💼 Ägare /Hantering' names surface 'Hantering', which admits no persona with role 'ägare'` |
| `xm-then-persona-mismatch` | error | only the personas who are rendered the command | `surface 'Beställning': command 'PayOrder' then 'Hantering' does not apply to Kund, to whom 'Beställning' renders the command` |
| `xm-then-restates-default` | info | asks the resolver for the default | `surface 'LobbyVärd': command 'StartAuction' then 'Budgivning' is the destination default` |
| `xm-command-phase-mismatch` | **warning** (was info) | the declared `during:` only | `surface 'Beställning' offers 'PayOrder' during 'paid', where the Event Model does not take it (during: open)` |
| `xm-confirm-habituation` | warning | at least two commands | `surface 'Beställning': more than half of its commands ask for confirmation` |
| `xm-unknown-phase` | error | `absent` refused, `present` allowed, map key exact | `surface 'Lager' during 'absent': a surface about no instance carries no `during`` |
| `xm-cell-ambiguous` | info | bound surfaces only (D4) | unchanged wording |
| `xm-phase-uncovered` | | **removed** | |

Two rules are mine beyond the proposal's list. `xm-malformed`: `roles: host` (a scalar) would
have parsed to a persona with no roles exactly as `role: host` did, and the same holds for
`for: Värd` and `during: lobby`; a scalar where a list is asked is reported and read as a list
of one. `xm-persona-waits` does not report an observer.

Each rule has a firing and a silent test (`XmLintRulesTests`, `XmLinterTests`,
`XmLinterV06Tests`, `XmConformanceTests`).

### 4.2 On the four documents and the three games, against the predictions

Game documents: scratch copies of the real tree's `specs/*.xm.yaml` (as they were at 20:51,
after another builder deleted the six `confirm: true` on next and end), against the typed
Event Models of `kvissig-work2/specs`, which lint clean (the real tree's are untyped: the
pre-edit `xm` gives 7, 7 and 9 `xm-unknown-phase` errors on them).

| Rule | BB | TTT | MEM | LOB | Predicted (6.1) | After `roles: [host, player]` | Predicted |
| --- | ---: | ---: | ---: | ---: | --- | --- | --- |
| `xm-cell-empty` | 0 | 0 | 0 | 14 | 0, 0, 0, 14 | unchanged | unchanged |
| `xm-field-untiered` | 0 | 0 | 0 | 13 items, 50 props | 13 items, 50 props | unchanged | unchanged |
| `xm-journey-step-unperformable` | 1 | 1 | 2 | 2 | 1, 1, 2, 2 | 0, 0, 0 | 0, 0, 0 |
| `xm-command-composed-elsewhere` | 0 | 0 | 0 | 0 | 0 everywhere | 0 | unchanged |
| `xm-persona-waits` | 2 | 2 | 2 | 3 | 2, 2, 2, 3 | 1, 1, 1 | 1, 1, 1 |
| `xm-unknown-key` (documents as they are) | 2 | 2 | 2 | 0 | "catches a leftover `role:`" | | |
| `xm-command-trigger-mismatch` | 2 | 2 | 2 | 0 | 6 in all | 2, 2, 2 | 6 in all |
| `xm-then-restates-default` | 3 | 3 | 3 | 0 | 9 of 9 | 3, 3, 3 | |
| `xm-unknown-role`, `xm-origin-mismatch`, `xm-then-persona-mismatch` | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

**Every prediction of the proposal's table held.** One row it did not have:
`xm-confirm-habituation` is 0 on the games, because the six confirms were deleted and the rule
now needs two commands.

Summaries of `xm lint`:

| Document | Pre-edit `xm` | New `xm`, document as it is | New `xm`, `roles:` only | Final |
| --- | --- | --- | --- | --- |
| `lob-ap.xm.yaml` | OK | 4 errors (`role:`) | 0 errors, 29 warnings, 3 info | 0, 0, 10 info |
| `time-off.xm.yaml` | 1 error, 1 warning | 2 more errors | 1 error, 6 warnings | OK |
| BlindBudet (scratch) | 7 errors (untyped em) | 2 errors, 10 warnings, 3 info | 0, 3, 5 | 0, 2, 4 with two roles |
| Tänk Till Tusen (scratch) | 7 errors | 2, 10, 3 | 0, 3, 5 | 0, 2, 4 |
| Mer eller Mindre (scratch) | 9 errors | 2, 13, 3 | 0, 4, 5 | 0, 2, 4 |

The middle column is the reason for `xm-unknown-key`: with `role:` ignored, each game document
gets 5 to 7 further warnings that are all consequences of two personas who hold nothing.

### 4.3 The two documents of this repository

`lob-ap.xm.yaml`, 29 warnings to 0:

| Findings | Repair |
| --- | --- |
| 11 `xm-field-untiered` on `Invoice details` | The props left out go to `on-demand`, where the same document already puts them on `InvoiceClosed` |
| 2 `xm-field-untiered` (`viewerId`, `approverId`) | Marked `(@param)` in `lob-ap.em.yaml`: they say for whom the view is projected, and the dialect's own example of the note is `viewerId`. `em lint` is unchanged by it (only `em-view-prop-untraced`) |
| 7 `xm-cell-empty` (Admin) | `InvoiceClosed` gets `for: [Clerk, Approver, Controller]`. The administrator keeps master data and opens no invoice; without a `for:` she had a surface in two phases and in no other |
| 7 `xm-cell-empty` (Approver 3, Controller 4) | Two read-only record surfaces. The document's own comment named these cells ("rejected-for-approver / paid-for-non-clerk") and no `during` covered them |
| 2 `xm-journey-step-unperformable` | The two journeys that pass through the approver are relays: `for: [Clerk, Approver]`, `for: [Controller, Approver]` |

What is left is 10 `xm-persona-waits` (info): the proposal's 3, and 7 more for the read-only
cells I added. Filling a cell with a surface that has nothing to do turns an empty cell into a
waiting one. That is the rule telling the truth, and it is why it is info.

`time-off.xm.yaml`, 1 error and 6 warnings to none: the bare `SubmitForm` surface is gone and
`SubmitRequest` is composed on `RequestHistory` (rendered to the requester, withheld from the
manager); the untiered props are in `on-demand`; `RejectRequest` lost its `confirm` (the reason
it asks for is the friction; two of two was the habit); the requester's journey is a relay.

One thing a resolver shows that a linter does not: wish W-11 of the testbed ("after approve,
advance to the next pending invoice", recorded as inexpressible) is now the **default**.
`ApproveInvoice` on `InvoiceDecision` resolves to `To(ApproverHome)`, because `enters: approved`
names a cell that composes no `Approval queue`. A test pins it.

## 5. The 23 situations, before and after

Method: the 57 situations of `prototypes/lean/s4-xm-interp/out/compare.md`, each given to
`xm resolve --persona P --position Game.x --history ...` on the scratch copies, once with one
role per persona and once with `roles: [host, player]`. The "shipped" column is that table's
(read off the C# on 2026-12-19, not executed). The script and its output are in my scratchpad
(`x1/situations.py`, `x1/situations.md`); the 23 rows that differ today:

| Game | # | Situation (viewer: Värd) | Shipped | Resolver, one role | Resolver, `roles: [host, player]` | |
| --- | ---: | --- | --- | --- | --- | --- |
| BB | 1 | lobby, host alone | `LobbyVärd`, no command | `StartAuction`, ask `NotEnoughPlayers` | the same | **remains** |
| BB | 5 | host has started | `Budgivning` + `PlaceBid` | `Budgivning`, withheld | `Budgivning` + `PlaceBid` | gone |
| BB | 9 | host has bid | `Väntan` | cannot happen | `Väntan` | gone |
| BB | 10 | a player bids, host has not | `Budgivning` + `PlaceBid` | `Väntan` | `Budgivning` + `PlaceBid` | gone |
| BB | 11 | round scored, lots left | `RundresultatVärd` + `AskNextLot` | no command | no command | **remains** |
| BB | 12 | last round scored | `RundresultatVärd` + `EndAuction` | no command | no command | **remains** |
| BB | 14 | next round begins | `Budgivning` + `PlaceBid` | withheld | rendered | gone |
| TTT | 1 | lobby, host alone | `LobbyVärd`, no command | `StartGame`, ask `NotEnoughPlayers` | the same | **remains** |
| TTT | 5 | host has started | `Pussel` + `SubmitSolution` | withheld | rendered | gone |
| TTT | 9 | host has answered | `Väntan` | cannot happen | `Väntan` | gone |
| TTT | 10 | a player answers, host has not | `Pussel` + `SubmitSolution` | `Väntan` | `Pussel` + `SubmitSolution` | gone |
| TTT | 11 | round scored, puzzles left | `RundresultatVärd` + `AskNextPuzzle` | no command | no command | **remains** |
| TTT | 12 | last round scored | `RundresultatVärd` + `EndGame` | no command | no command | **remains** |
| TTT | 14 | next round begins | `Pussel` + `SubmitSolution` | withheld | rendered | gone |
| MEM | 1 | lobby, host alone | `LobbyVärd`, no command | `StartGame`, ask `NotEnoughPlayers` | the same | **remains** |
| MEM | 5 | host has started | `Riktningsfråga` + `SubmitDirection` | withheld | rendered | gone |
| MEM | 9 | host has answered the direction | `Väntan` | cannot happen | `Väntan` | gone |
| MEM | 10 | a player answers, host has not | `Riktningsfråga` + `SubmitDirection` | `Väntan` | `Riktningsfråga` + `SubmitDirection` | gone |
| MEM | 15 | host has sized the difference | `Väntan` | cannot happen | `Väntan` | gone |
| MEM | 16 | a player sizes it, host has not | `Riktningsavslöjande` | `Väntan` | `Riktningsavslöjande` | gone |
| MEM | 17 | round scored, questions left | `RundresultatVärd` + `AskNextQuestion` | no command | no command | **remains** |
| MEM | 18 | last round scored | `RundresultatVärd` + `EndGame` | no command | no command | **remains** |
| MEM | 20 | next round begins | `Riktningsfråga` + `SubmitDirection` | withheld | rendered | gone |

| | BlindBudet (17) | Tänk Till Tusen (17) | Mer eller Mindre (23) | Total (57) |
| --- | ---: | ---: | ---: | ---: |
| Differ, one role | 7 | 7 | 9 | **23** |
| Differ, `roles: [host, player]` | 3 | 3 | 3 | **9** |
| of which: start hidden by state | 1 | 1 | 1 | 3 |
| of which: next and end are an automation's | 2 | 2 | 2 | 6 |

14 disappear, as predicted. 4 of them (BB 10, TTT 10, MEM 10, MEM 16) disappear only because
`Advances` is worded by role: a player's answer does not move a host who also plays. In the 9
that remain the **surface** agrees; only the commands differ. None of the 34 that agreed
changed. Mer eller Mindre 13 (the tap-through) is navigation and counted as agreeing, as the
table did: the resolver says `Riktningsavslöjande`, and no selector returns `Skillnadsfråga`.

Not shown by the language side: the application's rendered fragment. This is the resolver
against a table.

## 6. Tests and snapshots

| | Before | After |
| --- | ---: | ---: |
| Emlang.Tests | 464 | 469 |
| Xmlang.Tests | 90 | 164 |
| Total | 554 | **633** |
| Verified snapshots | 12 | 16 |

New in Xmlang.Tests: 17 (one per ruling), 23 (3 theories by 7 pairs, 2 facts: conformance),
18 (lint rules), 8 (resolved documents, of which 4 snapshots), 8 (Emlang additions), minus
tests that were replaced one for one. Seven tests changed their name and meaning with the rule
they tested: the three on `xm-phase-uncovered` became three on `xm-cell-empty`; "a command
offered in a phase without a success scenario is info" became "where a command is taken is
read from the declaration, never from scenarios"; the two "a lifecycle key ... is refused with
its line" became "... is the linter's finding and not an exception" (coordinator's fix 3); and
the persona test. No test was skipped and none was weakened.

Snapshots, each diff read before it was accepted: **8 changed** (`EmSpecShape`:
`IsTranslator`; `XmSpecShape`: `Roles`, `WritesPrimary`, `Locales`, and the document, which I
repaired so that `LintReportClean` stays clean; `LintReportDirty`: 3 new findings, 1 removed
rule, 1 reworded; specification examples 0, 2, 3, 4, 6), **4 unchanged**, **4 new** (the
resolved text of the toy pair, `lob-ap` and the sample; the sample as JSON).

The conformance properties run over the toy pair (4 viewers by 6 positions), a toy that says
nothing, three mutated toys (the Lean spike's mutation among them: a surface given to another
persona), `lob-ap` (5 by 11) and the sample (3 by 5). They are stated twice: by
`XmConformance.Violations`, and again in the test from the initiators alone.

## 7. What the design did not settle, and where it was wrong

1. **D16 and D6 (b) together offered `StartAuction` to a stranger.** `StartAuction(gameId)`
   carries no actor identity (the server stamps `hostPlayerId`), so by D16 it "can be sent
   without one"; it is composed only on `LobbyVärd`, `for: [Värd]`, so by D6 (b) "no surface
   applying to her composes it" and she is owed its bare form. A viewer with a join link would
   have had a start form. Ruled: a `for:` cannot take a command from a persona who holds its
   role; a viewer without a persona holds none, so for her it does. She has the bare form only
   of a command no surface composes. `JoinAuction` qualifies, `StartAuction` does not.
2. **D16 as worded renders an automation's command to a stranger**: no actor, so no actor prop
   on the command. Added: a person must be able to send it at all.
3. **The weakness the proposal named is real and is now a test.** On a surface without `for:`,
   a command that carries no identity is offered to anyone (the toy's `ReleaseOrder`). The
   specification says so in a note. The narrower fallback was not needed to implement D16 and
   I did not take it; whether the owner wants it is still open.
4. **"`PerInstance` on a `during`-less surface" is wrong for a command that creates.** See D8.
5. **The proposal removes `t:`; the dialect defines it.** See D17. A proposal about one
   language written on the day the other changed.
6. **`xm-cell-ambiguous` was listed as unchanged** and D4 changes what a cell is.
7. **`Current` is null when nothing is bound**, as the proposal's comment says. An application
   has to write `resolved.Current ?? XmResolver.Entry(...)`. I kept it: at an instance with an
   empty cell, the entry surface is not obviously where she should be.
8. **The resolver is not 420 lines.** `XmResolver.cs`, `XmResolved.cs` and `XmLabels.cs` are
   670, of which about 360 are code; the Lean one was 174 of code. The difference is the three
   things Lean did not have to do: a position that is declared, a destination per phase, and a
   viewer who is nobody.
9. **`xm lint` does not run `em lint`.** Since the coordinator's fix 3 the model never throws,
   so an Experience Model can be linted against an Event Model that has errors. Whether `xm
   lint` should refuse then is not decided; today it does not.
10. **The selection note in the specification** claims the rule picks the surface the three
    selectors pick in all 57 situations. That is what my table shows (surfaces agree in 57,
    commands differ in 9), and the shipped column is read, not run. The application's
    conformance test is what makes the sentence true or false.

## 8. The coordinator's fixes to `Emlang`

All seven done, with tests (`ConsumerFixesTests`, `EmParserTests`, `FormatterTests`).

| # | Done | Breaking |
| --- | --- | --- |
| 1 | `EmSyntaxException : FormatException` with `Line` and `Column`, thrown at all 22 refusals of `EmAst` and for a YAML error (`yaml parse error at line 4, column 21: ...`); a wrapped refusal keeps the position of what was refused | The YAML error message gained its position. `catch (FormatException)` still catches |
| 2 | `Emlang.Linting.LintConfig.Parse(text)` gives `LintConfig(Ignore, FmtKeys)`; the CLI uses it. The one-reader test is unchanged and still true: the config is read by `EmAst.ParseValue` and walked as an `EmValue`, so still exactly one file names the YAML parser, and the CLI now names it nowhere | no |
| 3 | `EmSpec.Of` never throws on a document `EmAst.Parse` accepted. A misplaced lifecycle key is not read by the model (and declares no rejection by naming); `em-lifecycle-unknown` reports it | **Yes**: a consumer that relied on the exception must ask the linter |
| 4 | The syntax node is `Emlang.Linting.EmNode`. `Emlang.EmElement` is the only `EmElement`; the two aliases in `Xmlang` are gone | **Yes**: `Emlang.Linting.EmElement` is `EmNode` (the record, `EmTest.Given/When/Then`, `EmSlice.Elements`) |
| 5 | No `em-type-unused` while the document has an `em-type-unknown` | A document can report one finding fewer |
| 6 | The dialect says an event with no `enters:` cannot move the phase: the generated `Evolve` pins it | text |
| 7 | `em fmt` keeps the props of every element in the order written, in steps and in tests | **Yes**, on purpose: the output of `em fmt` changes for every document whose props were not sorted |

Other changes to the API of E2's section 2, all additive: `EmInitiator.IsTranslator`,
`IsActor()`; `EmScenario.Rejection`, `Position`, `When`, `Given` (an `EmScenario` built by hand
in a test no longer equals a parsed one); `EmSpec.ActorRoles()`, `AutomationInputs()`,
`ActorPropsOf`, `CarriesActorIdentity`, `EntersOf`; `EmNames.IsActorProp`, `UndecoratedRole`.

**The question about identity props.** Only one rule reads them, `em-fold-untagged-event`
("every folded event declares one of the state's identity props"), and counting `packId`,
`questionPackId` and `winnerIds` as tags can only make it pass more often: an event that
carries `packId` and no `gameId` now satisfies it, so the rule is weaker, not wrong, and
produces no false finding today. I would stop finding tags by suffix and declare them (a
`tags: [gameId]` beside `props:` on the state element, required by a lint rule), because the
suffix also decides what an append condition is built from, and that is the wrong place for a
naming convention.

## 9. What I could not do, and what the application builder needs to know

Not done:

- **The three game documents are not converted** (read-only). In the real tree they still say
  `role:`, and their Event Models are untyped there.
- **Nothing in kvissig was touched**: no conformance test, no commands from the resolver, no
  endpoint.
- **Required input, bulk actions and links** are not computed; `self` is carried through and
  its member path is not resolved.
- **The conformance check cannot be shown to fail.** It is true by construction, as the Lean
  theorem was; the mutated pairs show the properties are not vacuous, not that the checker
  catches a wrong resolver. The Lean proof is about the Lean resolver, not this one.
- **No test runs the CLI as a process**; `XmReport` is in the library and is what the
  snapshots pin.

For the builder who comes next:

1. **The package will refuse the three game documents at startup.** `role:` is
   `xm-unknown-key`, an error, and `XmCatalog` fails fast on errors. Convert first:
   `roles: [host, player]` and `roles: [player]`. After that each game gives 0 errors,
   2 warnings (`xm-command-trigger-mismatch` on next and end: the documented difference) and
   4 info (3 `xm-then-restates-default`: the `then:` can be deleted; 1 `xm-persona-waits`:
   the player in the lobby).
2. **Nothing is packed.** kvissig consumes `Xmlang` from NuGet; it needs a project reference
   or a local feed to see this code. `XmPersona.Role` is gone (`Roles`), the generator's
   `Emlang.Linting.EmElement` is `EmNode`, and `EmSpec.Of` no longer throws.
3. **The conformance test over the 57 situations.** Per row: `PersonaFor(em, xm, rolesActedIn)`
   (`{host}` for the opener, `{player}` for a joiner, `{}` gives null); `NotCreated` is
   `XmPosition.Absent`, otherwise `In("Game", phase)`; the history as `XmHistoryEvent(slice,
   viewerIsActor)` through `LastAdvancing`; then `Resolve`. Compare the rendered surface with
   `Current` and the rendered commands with the `Rendered` commands of that surface. Expect
   **48 to agree and 9 to be pinned** (3 start, 6 next and end); 51 and 6 once the start button
   is drawn disabled. `xm resolve --history` reproduces any row by hand.
4. **Commands from the resolver at run time.** `Rendered` is the role clause. `Confirm` with
   `XmLabels.Confirm` is the `hx-confirm` text. `Refused(r)` is a disabled button with
   `XmLabels.Of(xm, locale, r)`. `Taken(guards)` with a non-empty list means: dry-run the
   decider, and if it answers one of those rejections, disable with its label.
   `StartAuction` gives `Taken([NotEnoughPlayers])`; `PlaceBid` gives `[LotAlreadyResolved]`,
   `SubmitSolution` gives `[AlreadySubmitted, DeadlinePassed, RoundAlreadyScored]`, and those
   need the viewer's input or identity, so the rule "where the transformer can form the command
   without the viewer's input" leaves them to be reported after the attempt.
5. **Endpoints.** An endpoint should refuse a command that `Resolve` for the caller's persona
   and the instance's position does not give as `Rendered` and not `Refused`. For a viewer
   without a persona at a started game the resolver gives `Budgivning` with `PlaceBid`
   withheld; the application renders her the bid form today.
6. **Selection stays hand-written**, and that is consistent with the package: `Current` needs
   the last advancing slice, which the request path does not have.

## 10. For the article

What surprised me is how little of the work was computing and how much was deciding who is
asking: the Defaults table reads as a list of answers, and writing it as a function forced the
question "for whom, where, after what" into the signature, where three of its five arguments
turned out to be facts that neither model holds. A default that is only described can be
generous; the same default as a function is caught the moment two of its rows are both true,
and here two rows that each read well (a stranger may send what carries no identity; nobody
loses a command to a `for:`) together handed the start button of a game to anyone with the
join link. The proposal predicted what four new lint rules would report on four documents
down to the count of 50 props, and what one line of YAML would do to 57 situations (23
differences to 9), and all of it held: the prediction was cheap because the specification had
already been implemented once, in Lean, by someone who had to stop seventeen times and choose.
And the smallest change did the most: `role:` became `roles:`, a key the parser now refuses
instead of ignoring, and 14 places where the product contradicted its own specification were
gone without a line of the product being touched.
