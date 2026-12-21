# xm decisions: seventeen rulings, several roles, and a resolver in the package

Proposal of the xm designer, 2026-12-20. A read-only study: nothing was built and no build was
run. Greenfield, one user, no backward compatibility: where a ruling drops something it is
dropped, not deprecated. Everything below was read off the sources listed at the end; where a
number is a count, it was counted by reading and the place is named.

## 0. The proposal on one page

| Question | Answer |
| --- | --- |
| The 17 points | All ruled (section 2). 7 as the Lean reference chose, 4 with a detail changed (D1, D11, D12, D15), 6 otherwise (D5, D6, D8, D14, D16, D17) |
| What the declared lifecycle rules for me | D4 (positions), D8 (enablement), D14 (destination) outright; the fallback of D12, "terminal" in D13, "offerable" in D15 and the routing in D16 in part |
| Several roles | `roles:` is a list, the only spelling. `role:` is gone |
| The 23 differences | **23 before. 9 after `roles: [host, player]`** (14 gone; of those, 4 also need the selection rule reworded by role, which D15 does). 6 after the start button is rendered disabled. 0 only after the Event Model says the host sends next and end, which is a product decision |
| `confirm:` | `hx-confirm` on the form satisfies the wording. But 6 of the 9 `confirm: true` should be deleted from the documents, not implemented |
| Resolver | Port it into the `Xmlang` package (about 420 lines), as a function of (em, xm, viewer, position, last advancing slice) |
| How far now | The conformance test over the 57 situations: yes. Commands (role, confirm, enablement) taken from the resolver at run time: yes. Replacing `Select` at run time: no |
| New lint rules | 4 asked for, 1 added, 1 companion (`xm-unknown-key`); `xm-phase-uncovered` is removed |
| Biggest disagreement | "The Event Model alone determines the default experience" is false as a sentence about a surface. It determines a function, and the function needs inputs the Event Model does not hold |

## 1. The ground the rulings stand on

Three definitions, used everywhere below. The first comes from `DESIGN.md` step 1.

| Term | Definition |
| --- | --- |
| Position | Where one decision model is: `absent`, or one phase value, or `present` for a model without a `phase` prop |
| What the lifecycle declares | For a command `c`: the positions it is taken in (`during:`), the rejection that answers elsewhere (`otherwise:`, or the model's `absent:`), and the phase its slice leads to (`enters:` on its events) |
| Situation | A viewer (a persona, or none), a position, and for selection only: the slice whose event last advanced that viewer |

A surface is about at most one decision model. That sentence is already in the specification
(line 113: "the decision model the surface is about"); the rulings take it seriously.

## 2. The seventeen rulings

### 2.1 Overview

| # | Point | Open | Ruling in one sentence | Against the Lean choice | The lifecycle decides it |
| --- | --- | --- | --- | --- | --- |
| D1 | Implicit personas | yes | One per actor role, holding that one role, named by the role text without its decoration; automations give none | Same, except the name (Lean: raw text with emoji) | no |
| D2 | Role comparison | | One definition, the dialect's rule 8, on both sides, with Unicode letters and case | Same rule; Lean's ASCII approximation is a limit of Lean core, not a ruling | no |
| D3 | Persona without roles | | An observer: surfaces apply, no command is rendered | Same | no |
| D4 | Cells | yes | A cell is (persona, position); a `during`-less surface is about no instance and is navigation; `during` may name `present`, never `absent`; no product across models | Same shape; `present` is new, and the phase-less cell is now the declared `absent` | **yes** |
| D5 | `during` resolution | | A bare value belongs to the one model that declares it; a map key is the model's name, exactly | Differs: no "text after the first slash" | no |
| D6 | Default surfaces | yes | Per slice a person can use; views are owed globally, commands per persona; automation slices and automation input views give none | **Differs twice** | no (it uses `auto:`, which the dialect already has) |
| D7 | Role clause | | It applies to composed commands and bare forms alike; a withheld command is absent from the experience and present in the resolver's output | Same | no |
| D8 | Enablement by state | yes | Two layers: the lifecycle refuses or takes by declaration; a taken command's state guards are asked of the decider | **Differs**: Lean's four states inferred from scenarios become three, two of them declared | **yes** |
| D9 | Field tiers | yes | Tiers as written, unlisted projected props join `primary` in Event Model order, unlisted `(@param)` props are not fields | Same | no |
| D10 | Order | | Views, then commands, each in compose order | Same | no |
| D11 | Labels | | The resolver returns names; labels are looked up per locale by a separate function | Differs in form: Lean bakes in the first locale | no |
| D12 | Entry | yes | The first `during`-less surface that applies; else the bare form of the first command she may send that is taken in `absent` | Same first half; the fallback is sharper | in part |
| D13 | Global navigation | | The `during`-less surfaces that apply, in document order | Same | "terminal phase" becomes exact |
| D14 | Destination | yes | `then`; else the surface for the phase the command's events `enter` | **Differs**: one surface per resulting phase, not a candidate list | **yes** |
| D15 | Selection | yes | By role, not by persona: an event advances a viewer unless she holds one of its slice's actor roles and someone else sent it | Same structure; "offerable" is now declared, and the rule is worded for several roles | in part |
| D16 | Unidentified viewer | yes | She lacks an identity, not a role: surfaces without `for`, and only the commands that can be sent without an actor identity | **Differs**: Lean withholds everything, which makes the three games unopenable | in part |
| D17 | Loading | | One YAML document per file; `a:` and `auto:` only; several model files concatenate | Differs: the legacy `t:` heuristic and the multi-document clause go | no |

### 2.2 Each ruling, with reason and specification text

#### D1. Implicit personas

| | |
| --- | --- |
| Ruling | With no `personas`, there is one implicit persona per distinct actor role (roles compared normalized, D2), in order of first occurrence. Its `roles` is that one role. Its name is the role as first written with leading decoration stripped (`host`, `Player`). An `auto:` initiator gives no persona |
| Reason | The dialect says "a swimlane is canvas grouping and nothing else" and "leading emoji in a swimlane are decoration and carry no meaning" (`emlang-dialect.md:30,36`). A persona name is a label key and a `for:` reference; decoration in it helps nobody. That the host also plays is not derivable: it is exactly a departure an xm records (section 3) |
| Against Lean | Lean keeps the raw text including the emoji. Everything else is the same |

Specification text, Defaults table, first row:

> | `personas` | One implicit persona per actor role of the Event Model (the role of an `a:` initiator, compared normalized). Its name is the role as first written, leading decoration stripped; its `roles` is that one role. An automation gives no persona |

#### D2. Role comparison

| | |
| --- | --- |
| Ruling | Roles compare normalized on both sides by the dialect's rule 8: strip leading characters that are not letters or digits, trim, lowercase. Letter, digit and case are Unicode's, culture-invariant |
| Reason | One definition. The lint table's own wording ("leading emoji stripped, lowercased") is a second, looser one. The C# already does the dialect's (`EmAst.cs:41-47`) |

Specification text, Personas section (and the parenthesis in the `xm-unknown-role` row is deleted):

> Roles compare normalized, as the decider dialect defines it (rule 8): leading characters that are not letters or digits are stripped, the rest is trimmed and lowercased. Letters, digits and case are Unicode's, culture-invariant.

#### D3. A persona without roles

| | |
| --- | --- |
| Ruling | A persona with no `roles` is an observer. Surfaces apply to it; no command is rendered to it, on a composed surface or a bare form |
| Reason | The role clause, read literally. It also gives read-only personas (an auditor) a spelling without new vocabulary |

> A persona with no `roles` is an observer: surfaces apply to it and no command is rendered to it.

#### D4. Cells

| | |
| --- | --- |
| Ruling | A cell is a persona and a position. The positions are `absent` (no instance in view) and, per decision model, each phase value, or `present` for a model without phases. A surface with `during` is about that model and is active in the positions it names. A surface without `during` is about no instance: it is active in every position, and it is what the entry and global-navigation rules range over. `during` may name `present`; it MUST NOT name `absent`. No product of positions across models is formed |
| Reason | A surface is about one model (line 113). What a viewer has "before any instance exists" is the declared position `absent`; nothing needs inventing. `present` is admitted because a record surface of a phase-less model (`SupplierRecord` in `lob-ap.xm.yaml`) is about an instance, and without a `during` it lands in global navigation, where it cannot be opened without an identity. `absent` is refused because a surface about an instance that does not exist is about nothing: that is the `during`-less surface |
| Lifecycle | Decides it. `absent` and `present` are the reserved words of `DESIGN.md` |
| Consequence | "If `during` is absent the surface is active in all phases" stays true, but it no longer means "every phase is covered": the early return in `XmLinter.LintPhaseCoverage` rests on that reading and falls (section 6) |

Specification text, replacing the first bullets of "Phase activation with `during`":

> - A decision model is in one **position**: `absent` (no event of it exists), one of its phase values, or `present` if its state element declares no `phase`. Positions are the Event Model's (see the decider dialect); `absent` and `present` are reserved
> - A surface MAY contain a `during` key naming the positions, of the one decision model the surface is about, in which it is active
> - `during` MUST be a list of positions (valid when every value belongs to exactly one decision model) or a map from a decision model's name to a list of its positions
> - `during` MAY name `present`. It MUST NOT name `absent` (`xm-unknown-phase`): a surface about no instance carries no `during`
> - A surface without `during` is about no instance. It is active in every position, and it is what the entry and navigation defaults range over
> - `during` × `for` is the activation lattice: a **cell** is one persona in one position. Positions of different decision models are never combined

#### D5. `during` resolution

| | |
| --- | --- |
| Ruling | A bare value resolves to the model that declares it when exactly one does. A map key is the decision model's name, compared exactly. A value that resolves to nothing is a lint error and activates nothing |
| Reason | The dialect: a swimlane on a state "carries no meaning". Accepting `State / Game` as a key keeps a dead spelling alive. All three games write `{ Game: [...] }` already |
| Against Lean | Lean (and `EmSpec.Split` in the linter) takes the text after the first `/`. Dropped |

> A map key MUST be the name of a decision model, exactly as its state element writes it.

#### D6. Default surfaces when `surfaces` is present

| | |
| --- | --- |
| Ruling | (a) A slice gives a default surface only if a person can use it: it has an actor initiator, or it is a view slice whose view is not an automation's input (a `v:` step that precedes an `auto:` step in some slice). (b) The default surface of a slice holds the slice's views that no written surface composes (views are owed globally), and its command for each persona who may send it and to whom no written surface that applies to her composes it (commands are owed per persona). (c) A default surface is for all personas, in all positions, every field `primary`, prominence `primary`, no confirm. (d) A default surface without a view is a bare form. A separate input page a transformer gives a composed command is that item's rendering, not a surface |
| Reason for (a) | That a processor's view is "never shown" is today a comment convention (`Todo /`). The dialect already has the fact: "an automation names a processor that decides from a view". Lean gives 17 default surfaces (5, 5, 7) for those views and commands; the application has none and is right |
| Reason for (b) | "Composition restricts nothing, it only aggregates" (line 203). The Event Model says who may send a command (the initiator set) and does not say who may read a view. So an xm cannot take a command from a persona who holds its role: she keeps the bare form. An xm can scope a view, with `for:`, because nothing in the Event Model contradicts it |
| Against Lean | Lean reads "composed" globally for commands too, which lets a `for:` hide a command from an admitted persona; the theorem's second half had to be weakened for it. With (b) the strong form holds: **the xm never removes a command**. The likely mistake behind such a document is reported by a lint rule instead (`xm-command-composed-elsewhere`, section 6) |
| Closes | The spec-open difference "BlindBudet serves a bare page for `OpenAuction` though `Katalog` composes it" (d): it is the rendering of the composed item |

Specification text, Defaults:

> | `surfaces` | One surface per slice a person can use: a slice with an actor initiator, or a view slice whose view is not an automation's input. Every field `primary`; every action `primary`; active in all positions; for all personas |
>
> When `surfaces` is present, the default surface of a slice holds what the written surfaces leave: its views that no surface composes, and its command for every persona who may send it and to whom no surface applying to her composes it. A slice with nothing left gives none. A default surface with no view is a **bare form**. An Experience Model can scope a view with `for:`; it cannot take a command from a persona who holds its role.
>
> A slice initiated only by automations gives no default surface, and a view that is an automation's input (a `v:` step before an `auto:` step) gives none unless a surface composes it.
>
> How a composed command collects its input (in place, or on a page of its own) is the transformer's; such a page is the item's rendering, not a surface.

#### D7. The role clause applies everywhere

| | |
| --- | --- |
| Ruling | Every command item, composed or default, is rendered to a persona only if she may send it. A withheld command is absent from the experience; the resolver keeps it in its output with `Rendered = false` |
| Reason | The clause says "composed", and a bare form that ignored it would grant what the Event Model refuses. Keeping withheld items in the output is what lets a test and a linter see them |

Text: the first sentence of the Enablement row under D8.

#### D8. Enablement by state

| | |
| --- | --- |
| Ruling | Two layers. **Lifecycle, declared:** a rendered command whose `during` does not list the position in view is refused there; it is rendered disabled with the label of the rejection the Event Model declares (`otherwise:`, or the model's `absent:`). **Guards, asked:** a command the lifecycle takes may still be refused by a state guard. Its state guards are the rejections of its slice, other than the lifecycle's, for which the Event Model holds a rejection scenario and a success scenario in the same position with equal `when` props and different `given`. Where the transformer can form the command without the viewer's input, it asks the decider (decide on the current state, nothing appended) and renders the command disabled with the answering guard's label. Everything else is reported after the attempt |
| Reason | "Which phases is a command live in" was inferred from success scenarios because the Event Model did not say. It says now, closed world (`DESIGN.md` rule 5). The remaining half ("would be rejected in the current state") was never a property of a phase; it is a property of a state, and only the decider knows it. The specification's parenthesis stays as the test for which rejections are worth asking about |
| Lifecycle | Decides the first layer completely. Lean's `silent` disappears; `disabled` becomes `Refused(rejection)`; `enabled` and `mayBlock` become `Taken(guards)` |
| "Match" | Equality of the `when` props after YAML parsing (Lean's reading). "In the same position" is added: a rejection in another phase is the lifecycle's now |
| On a `during`-less surface | The position is that of the instance the command addresses (a row of a worklist), so both layers run per instance |

Specification text, Enablement row:

> | Enablement | A command is rendered to a persona only if one of the persona's `roles` matches the role of one of the command's actor initiators; this holds for composed commands and bare forms alike. A rendered command that the lifecycle refuses in the position in view (the position is not in the command's `during`) is rendered disabled with the label of the rejection the Event Model declares for it there, never hidden. A rendered command that the lifecycle takes may still be refused by a **state guard**: a rejection of its slice for which the Event Model holds a rejection scenario and a success scenario in the same position, with equal `when` props and different `given`. Where the transformer can form the command without the viewer's input, it MUST ask the decider before rendering (decide on the current state, appending nothing) and render the command disabled with the label of the state guard that answers; never hidden by state alone. Every other rejection is reported after the attempt. On a `during`-less surface both steps apply to the instance the command addresses |

#### D9. Field tiers

| | |
| --- | --- |
| Ruling | Tiers as written. Every projected prop of the view listed in no tier joins `primary`, after the listed ones, in Event Model order. A `(@param)` prop listed nowhere is not a field. A `(@param)` prop that is listed stays where it is written (it is the projection's input control). A view's props are those of its props-richest occurrence |
| Reason | I considered sending unlisted props to `on-demand` when a `fields` key is present, because all 13 partial tierings in the testbed plainly do not mean "primary". I keep `primary`, because the central claim is that an xm records only departures, and the specification's own example relies on it (`RecentPayments` lists only `secondary`; the rest stay primary). The 13 are a different authoring style (enumerate what matters), and a lint rule that recognises that style is the right tool (`xm-field-untiered`, section 6) |
| Against Lean | Same |

Specification text, added to "View items and field salience":

> - A prop annotated `(@param)` is an input of the projection, not a field: unlisted, it is not defaulted into any tier; listed, it stays in the tier written

#### D10. Order

| | |
| --- | --- |
| Ruling | The abstract surface is two ordered lists: views, then commands, each in compose order. `prominence` defaults to `primary`. `confirm` is true iff the scalar is `true` |
| Reason | The v0.4.0 command-order default, taken as the structure of the output. No change to the text |

#### D11. Labels

| | |
| --- | --- |
| Ruling | The resolver returns element names, never copy. A second function looks labels up for a locale: the element's label or its name; a field's label or its name; `$confirm` or a generic question made of the command's own label. The locale is the transformer's choice; with none, the first in document order |
| Reason | "No copy beyond label keys." Baking a locale into the surface makes the surface a function of something that is not judgment. `$empty`, `$values` and ICU arguments are lookups the same function serves; nothing is derived from the Event Model |

> Where a transformer has no locale to prefer, it uses the first locale of the document.

#### D12. Entry

| | |
| --- | --- |
| Ruling | The first surface in document order that applies to the persona and carries no `during`, whether or not it renders her a command. Otherwise the bare form of the first command, in Event Model order, that she may send and that is taken in `absent`. Otherwise the bare form of the first command she may send. Otherwise none |
| Reason | An entry form must be sendable from nothing; "taken in `absent`" is now a declared fact, so the fallback can ask for it. A surface that shows her something and offers nothing is still where she starts (an observer has an entry too) |

> | Entry surface | A persona's entry surface is the first surface in document order that applies to the persona and carries no `during`, whether or not it renders her a command. A persona with no such surface enters through the bare form of the first command, in Event Model order, that she may send and that is taken in `absent`; failing that, of the first command she may send |

#### D13. Global navigation

| | |
| --- | --- |
| Ruling | The `during`-less surfaces that apply to the persona, in document order. A terminal phase is one in which no command is taken |
| Reason | As written. "Terminal" had no definition; `DESIGN.md` gives one ("a terminal phase (one where no command is taken)"). The application conforms here: `Slutställning` offers "Spela igen" to the catalog |

> | Global navigation | The surfaces the entry rule ranges over, in document order; `during`-bound surfaces are reached through destinations and links; a surface bound to a terminal phase (one in which no command is taken) offers a return to the entry surface |

#### D14. Destination after a command

| | |
| --- | --- |
| Ruling | `then`, if written. Otherwise: the command's resulting phases are the `enters` of the last event of its slice that carries one, and the issuing position if none does. For each resulting phase the destination is the surface the selection default (D15) gives the viewer in that phase when this slice's event is the last to have advanced her. If no `during`-bound surface of that cell composes the slice's terminal view: the first `during`-less surface applying to her that composes it. If there is none, or it is the issuing surface: stay. One resulting phase gives one destination. Several give one per phase, and the phase the instance is in afterwards picks |
| Reason | "In the resulting phase" was unanswerable; Lean returned every surface composing the terminal view (up to 7 for one accounts-payable command) and left the choice to run time. `enters:` answers it. A list-valued `enters` (`ReleaseHold`: back to `submitted` or `approved`) is the one place the body still decides, and the answer is a map, not a guess |
| Lifecycle | Decides it |
| Checked by reading | `StartAuction` on `LobbyVärd`: enters `started`, terminal view `Lot card`: `Budgivning` (the written `then` restates it). `PlaceBid`: no `enters`, `Bid progress`: `Väntan`. `EndAuction`: enters `ended`, `Scoreboard`: `Slutställning`. `ApproveInvoice` on `InvoiceDecision`: enters `approved` (declared in the working copy of `lob-ap.em.yaml`), terminal view `Approval queue`, composed by no bound surface of Approver × approved, so the `during`-less `ApproverHome`: back to the inbox, which is wish W-11 of the testbed, by default |

> | Destination after a command | `then`, if written. Otherwise the command's resulting phases are those named by `enters` on the last event of its slice that carries one, or the issuing position if none does. For each, the destination is the surface the selection default gives the viewer in that phase when this slice's event is the last to have advanced her; if no `during`-bound surface of that cell composes the slice's terminal view, the first `during`-less surface applying to her that composes it; if there is none, or it is the issuing surface, the issuing surface (stay). Several resulting phases give one destination each; the phase the instance is in after the command picks. A rejected command re-presents the issuing surface |

#### D15. Selection within a cell

| | |
| --- | --- |
| Ruling | One `during`-bound surface in the cell: that one. Several: take the most recent event of the instance that advanced the viewer and whose slice's terminal view some surface of the cell composes; select the surface composing that view. An event advances the viewer when she is its actor, when its slice has no actor initiator, or when she holds none of the roles of its slice's actor initiators. It does not advance her when she holds one of those roles and someone else was the actor. Ties, and the case where no event qualifies: a surface rendering her a command that is taken in the cell's phase comes before one that does not; then document order |
| Reason | The text says "a peer of the viewer's own persona". With one role per persona that was the same as "of her role". With several it is not: a player's bid must not move a host who also plays and has not bid yet, and under the persona wording it does (4 of the 23 situations, section 3.5). The rule is about capacity, so it is worded by role. "Offerable" meant "has one" in Lean and still does; what it is made of is now declared (rendered, and taken in the phase) rather than inferred from scenarios |
| Needs | The last advancing slice. The Event Model does not hold it; the instance's event log and the actor identity on each event do (section 5.5) |

> | Selection within a cell | If the cell holds one `during`-bound surface for the persona, that surface. If several: the surface composing the terminal view of the slice of the most recent event that advanced the viewer and whose terminal view a surface of the cell composes. An event advances the viewer when she is its actor, when its slice has no actor initiator, or when she holds none of the roles of its slice's actor initiators; it does not advance her when she holds one of those roles and another viewer was its actor. Where several surfaces compose that view, or no event qualifies, a surface rendering her a command taken in the cell's phase comes before one that does not; then document order |

The non-normative note after `during` (line 143) is rewritten to match: "another persona's
event moves her" becomes "an event of a role she does not hold moves her", and its last
sentence loses "and all three clean-room probes" until someone reruns them.

#### D16. The unidentified viewer

| | |
| --- | --- |
| Ruling | Who the viewer is, is transformer input: a persona, or none. A viewer with no persona lacks an identity, not a role. She sees the surfaces with no `for:`. A command is rendered to her only if it can be sent without an actor identity: the actor prop its event carries (dialect rule 8, `<role>Id` or `<verb>By`) is not a prop of the command. At an instance in view she is routed to the bare form of the first such command taken in the instance's position, where one exists |
| Reason | Read literally ("commands withheld") nobody can open a game: every viewer is unidentified until she opens or joins. The Event Model already separates the two kinds of command. `OpenAuction(hostName, packId)` and `JoinAuction(joinCode, playerName)` carry no actor identity; their events mint one (`hostPlayerId`, `playerId`). `PlaceBid(gameId, playerId, ...)` carries one, so a viewer who has none cannot send it. Zero vocabulary, derived, and it gives the three games exactly what they ship: the catalog offers opening to anyone, the join form is reachable, a bid needs a player |
| Against Lean | Lean withholds every command and names the first bare form in Event Model order as the entry form. That is the literal text and it is the reading that cannot be right |
| Honest weakness | In a model whose commands never carry the actor (accounts payable: the server stamps `draftedBy`), every command is "sendable without an identity", and only `for:` keeps it from a stranger. All its command-bearing surfaces have a `for:`, so nothing is granted, but the author must know that `for:`-less plus a command means "anyone". This is the ruling I am least sure of. The fallback is narrower: an unidentified viewer is rendered only commands taken in `absent`, plus bare forms. It needs the same code |
| How a viewer gets a persona | Not xm's. Where roles are taken by acting (the games), the transformer SHOULD assign the persona with the fewest roles that holds every role the viewer has acted in, ties by document order: the opener has acted as host and is `Värd`; a joiner has acted as player and is `Spelare`, not `Värd` |

> | Unidentified viewer | A viewer for whom the transformer has no persona. She sees the surfaces with no `for:`. A command is rendered to her only if it can be sent without an actor identity: the actor prop its event carries is not a prop of the command. At an instance in view she is routed to the bare form of the first such command taken in the instance's position, where one exists |
>
> Non-normative. Which persona a viewer is, is the transformer's input (a sign-in, a claim, the actor identity an instance's events carry for her). Where roles are taken by acting, the persona with the fewest roles that holds every role she has acted in is the natural choice.

#### D17. Loading

| | |
| --- | --- |
| Ruling | One YAML document per file. Several `model:` files are concatenated in the order written; a slice name declared twice is an error. Initiators are `a:` and `auto:`; the legacy `t:` and its System-or-gear heuristic are removed. Initiators attach to the first command of their slice |
| Reason | The multi-document clause is a MUST nobody implements (`XmParser` reads `Documents[0]`) and nobody uses. The legacy trigger is the one place a tool reads a kind from a lane's text, which the dialect forbids in the same paragraph that allows it. Greenfield |
| Not mine | The key aliases disagree between the dialect table (`trg`, `trigger`, `err`, `exception`) and `EmParser` (`translator`, `rej`, `rejection`). The em designer settles it; I would keep only the short forms `a auto c e x v s` |

Specification text: delete "A file MAY contain multiple YAML documents ..." from Overview and
the first two bullets of "Document structure"; keep the collision rule and add:

> Several `model` documents are read in the order written and resolved as one; a slice name declared by two of them MUST be reported as an error.

## 3. Several roles per persona

### 3.1 The key

```yaml
personas:
  Värd:
    roles: [host, player]     # the host also plays
  Spelare:
    roles: [player]
```

| Shape considered | Verdict |
| --- | --- |
| `roles:` a list of strings, always a list | **Chosen.** One spelling. The list is a set: order carries no meaning, a repeat is harmless |
| `role:` taking a string or a list | Rejected. Two spellings of one fact, and a scalar that silently means a one-element list |
| Keep one `role:`, add `a: host` to every player slice in the Event Model | Rejected. Rule 8 (`em-actor-identity`: "exactly one actor prop") then asks `BidPlaced` for a host identity, and it says the host bids as host. She bids as a player; that she is one person in two capacities is a fact about the person, which is what a persona is |
| Personas made of personas (`Värd: is: [Spelare]`) | Rejected. A second relation between personas; every `for:` list would need a subsumption rule |

The values are written undecorated and lowercase (`host`, `player`); comparison is normalized
(D2), so `🧑‍🏫 host` still matches, but decoration in an xm has no reader.

Specification text, Personas section (replaces the two `role` bullets and the example):

> - A persona MAY contain a `roles` key: a list of the Event Model actor roles the persona holds (the role of an `a:` initiator)
> - `roles` MUST be a list of strings. Its order carries no meaning. A role matching no actor initiator role SHOULD be reported as a warning (`xm-unknown-role`)
> - A persona MAY hold several roles: one person acting in several capacities. Two personas MAY hold the same roles
> - A persona MUST NOT contain keys other than `roles` and `props` (`xm-unknown-key`)

`xm-unknown-key` (error) is a necessary companion, not an extra: the parser ignores unknown
keys by design, so a leftover `role: host` would parse to a persona with no roles, who is
rendered nothing, silently. R1 already lists "unknown root, surface or persona keys" as a
MUST with no rule.

### 3.2 What each rule that reads a role must do

| Rule | Today (`XmLinter.cs`) | With `roles` |
| --- | --- | --- |
| `xm-unknown-role` (warning) | The persona's one role is not in `em.InitiatorRoles`, which includes automation roles (`LintPersonas`) | One finding per role of a persona that matches no **actor** initiator role. A role that only matches an automation (`system`) is reported: no command is ever rendered for it |
| `xm-command-trigger-mismatch` (warning) | Only on `for:`-scoped surfaces; the set of roles of the listed personas against all initiators of the command (`LintCommandTriggers`) | The union of the roles of every persona the surface applies to (all personas when there is no `for:`) against the command's actor initiator roles; fires when the intersection is empty. Automations no longer count as a match |
| `xm-origin-mismatch` (warning) | The surface an origin names admits no persona with the initiator's role; skips `for:`-less surfaces (`LintOrigins`) | ... admits no persona **one of whose roles** is the initiator's role. A `for:`-less surface admits every persona and is checked against all of them |
| `xm-then-persona-mismatch` (error) | The `then` surface must apply to every persona of the composing surface (`LintThen`) | ... to every persona of the composing surface **to whom the command is rendered**. A persona who is not rendered the command never takes its `then` |
| `xm-command-phase-mismatch` | Reads no role | Unchanged by roles; rewritten by the lifecycle (section 6.2) |
| `xm-cell-ambiguous` | Compares `for` lists, reads no role | Unchanged |
| New rules of section 6 | | `xm-journey-step-unperformable`, `xm-command-composed-elsewhere` and `xm-persona-waits` all use "one of her roles matches an actor initiator of the command" |

Counts on the four documents after the three games write `roles: [host, player]`:
`xm-unknown-role` 0; `xm-command-trigger-mismatch` 6 (next and end on `RundresultatVärd`, 2 per
game, as today); `xm-origin-mismatch` 0 (no origin names a surface); `xm-then-persona-mismatch` 0.

### 3.3 Implicit personas

D1. One per actor role, each holding one role. The Event Model cannot know that the host also
plays; the default experience has two people where the product has one in two capacities. The
line `roles: [host, player]` is the smallest example there is of what an xm is for.

### 3.4 The role clause with several roles

> A command is rendered to a persona only if one of the persona's `roles` matches the role of one of the command's actor initiators.

The theorem of the Lean spike keeps its first half unchanged in form (`∃ r ∈ p.roles, ∃ i ∈
initiators, ¬i.auto ∧ i.norm = normRole r`) and gains the strong second half by D6: the xm never
removes a command.

### 3.5 The 23 situations, recomputed

Read off `AuctionSurfaces.cs:21-38,64-76,168-180`, `TankSurfaces.cs:21-37,82-94,165-176`,
`GameSurfaces.cs:23-44,71-83,168-183`, the three xm documents and the initiators of the three
Event Models (`a: host` on open and start, `a: Player` on join and the answer commands, `auto:
System` on reveal, score, next and end). "Specification" is the specification as ruled in
section 2. The viewer is `Värd` in every row.

| Game | # | Situation | Shipped C# | Specification, one role | Specification, `roles: [host, player]` | After |
| --- | --- | --- | --- | --- | --- | --- |
| BB | 1 | lobby, host alone | `LobbyVärd`, no command, a footer text | `StartAuction`, guard `NotEnoughPlayers` | the same | **remains** (state) |
| BB | 5 | host has started | `Budgivning` + `PlaceBid` | `PlaceBid` withheld | `PlaceBid` rendered | gone |
| BB | 9 | host has bid | `Väntan` | cannot happen | `Väntan` (her own event) | gone |
| BB | 10 | a player bids, host has not | `Budgivning` + `PlaceBid` | `Väntan` | `Budgivning` + `PlaceBid` (a peer's event) | gone, by D15 |
| BB | 11 | round scored, lots left | `RundresultatVärd` + `AskNextLot` | no command | no command (`auto: System`) | **remains** |
| BB | 12 | last round scored | `RundresultatVärd` + `EndAuction` | no command | no command | **remains** |
| BB | 14 | next round begins | `Budgivning` + `PlaceBid` | withheld | rendered | gone |
| TTT | 1 | lobby, host alone | no command, a footer text | `StartGame`, guard `NotEnoughPlayers` | the same | **remains** (state) |
| TTT | 5 | host has started | `Pussel` + `SubmitSolution` | withheld | rendered | gone |
| TTT | 9 | host has answered | `Väntan` | cannot happen | `Väntan` | gone |
| TTT | 10 | a player answers, host has not | `Pussel` + `SubmitSolution` | `Väntan` | `Pussel` + `SubmitSolution` | gone, by D15 |
| TTT | 11 | round scored, puzzles left | `RundresultatVärd` + `AskNextPuzzle` | no command | no command | **remains** |
| TTT | 12 | last round scored | `RundresultatVärd` + `EndGame` | no command | no command | **remains** |
| TTT | 14 | next round begins | `Pussel` + `SubmitSolution` | withheld | rendered | gone |
| MEM | 1 | lobby, host alone | no command, a footer text | `StartGame`, guard `NotEnoughPlayers` | the same | **remains** (state) |
| MEM | 5 | host has started | `Riktningsfråga` + `SubmitDirection` | withheld | rendered | gone |
| MEM | 9 | host has answered the direction | `Väntan` | cannot happen | `Väntan` | gone |
| MEM | 10 | a player answers, host has not | `Riktningsfråga` + `SubmitDirection` | `Väntan` | `Riktningsfråga` + `SubmitDirection` | gone, by D15 |
| MEM | 15 | host has sized the difference | `Väntan` | cannot happen | `Väntan` | gone |
| MEM | 16 | a player sizes it, host has not | `Riktningsavslöjande` | `Väntan` | `Riktningsavslöjande` (the reveal, an automation, was the last to advance her) | gone, by D15 |
| MEM | 17 | round scored, questions left | `RundresultatVärd` + `AskNextQuestion` | no command | no command | **remains** |
| MEM | 18 | last round scored | `RundresultatVärd` + `EndGame` | no command | no command | **remains** |
| MEM | 20 | next round begins | `Riktningsfråga` + `SubmitDirection` | withheld | rendered | gone |

| | BlindBudet | Tänk Till Tusen | Mer eller Mindre | Total |
| --- | ---: | ---: | ---: | ---: |
| Situations | 17 | 17 | 23 | 57 |
| Differ today | 7 | 7 | 9 | **23** |
| Gone with `roles: [host, player]` and the D15 wording | 4 | 4 | 6 | **14** |
| of which need the D15 wording (the key alone leaves them) | 1 | 1 | 2 | 4 |
| Remain: next and end are automation-initiated | 2 | 2 | 2 | 6 |
| Remain: start hidden by state | 1 | 1 | 1 | 3 |
| **Differ afterwards** | 3 | 3 | 3 | **9** |

The ladder from there:

| Step | Differences left | What it takes |
| --- | ---: | --- |
| Today | 23 | |
| `roles: [host, player]`, D15 by role | 9 | 3 lines of YAML, the specification text |
| Start rendered disabled with the rejection's label (section 4) | 6 | the application |
| The Event Model says the host sends next and end | 0, or 6 again in a new form | a product decision (section 9.2) |

None of the 34 situations that agreed changes. I rechecked each against the by-role wording:
a player whose peer answers stays (she holds the role, someone else sent it); a player is moved
by the host's start (she does not hold `host`); the host is not moved by a join (she holds
`player`, someone else sent it), and the lobby cell has one surface for her anyway.

## 4. `confirm:` and "never hidden by state alone" in the application

### 4.1 What the specification asks

| Clause | Text (lines 168-169, 312) | Does a native browser confirmation satisfy it |
| --- | --- | --- |
| Assent | "the transformer MUST obtain the viewer's explicit assent before issuing the command; the form of assent (dialog, inline second step, typed re-entry) is transformer-defined" | **Yes.** `hx-confirm` shows `window.confirm` before htmx issues the request; "dialog" is the first form the text names. The bundled htmx is 2.0.4 |
| Copy | "The assent copy is the command's `$confirm` label; absent, transformers MUST use the command's own label in a generic question" | The attribute's value. Absent `$confirm`: the label and a question mark |
| Disabled | "rendered disabled with the blocking rejection's label, never hidden by state alone" | A disabled button and the label beneath it |

### 4.2 What is there today

| Fact | Where |
| --- | --- |
| `ActionForm.razor` posts at once; `CommandModel` has no confirm field; nothing reads `XmCommandItem.Confirm` or `IsConfirmed()` | `Components/Xm/ActionForm.razor` (24 lines), `Xm/RenderModel.cs` |
| 9 command items carry `confirm: true` (start, next, end in each game) and no document has a `$confirm` label | counted: 3 + 3 + 3; `$confirm` 0 |
| With one player the start command is left out of `Commands` and a footer says "Behöver minst 2 spelare · 1 ansluten(a)" | `AuctionSurfaces.cs:64-76`, `TankSurfaces.cs:82-94`, `GameSurfaces.cs:71-83` |
| No xm labels `NotEnoughPlayers`; the copy "Det behövs minst 2 spelare." lives in `Describe()` | the three `*Endpoints.cs` |

### 4.3 The smallest honest implementation

| File | Change | Lines |
| --- | --- | ---: |
| `Xm/RenderModel.cs` | `CommandModel` gains `string? Confirm = null` and `string? DisabledReason = null` | 2 |
| `Components/Xm/ActionForm.razor` | On both forms `hx-confirm="@Model.Confirm"` (Razor omits a null attribute); on the button `disabled="@(Model.DisabledReason is not null)"`; after it, when set, `<p class="muted center">@Model.DisabledReason</p>` | 8 |
| new `Xm/Commands.cs` | One function builds a `CommandModel` from the xm: the surface's command item (`IsConfirmed()`), the label entry (`Self`, `Confirm`, generic fallback), an optional blocking rejection whose label becomes `DisabledReason`. The three surfaces files stop writing `new CommandModel(...)` by hand, which is how `confirm` was forgotten | 25 |
| `AuctionSurfaces.cs`, `TankSurfaces.cs`, `GameSurfaces.cs` | `LobbyHost` always emits the start command; `canStart` and the footer text go; the blocking rejection comes from the decider. `NextCommand` goes through the helper | 3 × 10 |
| the three application services | `Probe(gameId, command)`: `Decide` on the folded state, nothing appended, returning the rejection or null | 3 × 6 |
| the three xm documents | `$confirm` on the start command; `NotEnoughPlayers: Det behövs minst 2 spelare.`; `confirm: true` removed where 4.4 says so | 3 × 4 |
| `Web.Tests` | The three "start unlocks" tests assert a disabled button with the reason before the second player and an enabled one after; three new assertions on the `hx-confirm` text | 60 |

The probe is the point of "calls the decider": the surfaces file today repeats the guard
(`Players.Count >= 2`), which is the decider's sentence written twice. `StartAuction(gameId)`
needs no typed input, so the transformer can form it and ask.

### 4.4 What each game would show, and what I would delete

| Game | Command | `confirm: true` today | Shown if implemented as written (generic question) | Recommendation | Copy (`$confirm`) |
| --- | --- | --- | --- | --- | --- |
| BB | `StartAuction` | yes | "Starta auktion?" | **Keep.** Joining closes at the start (`JoinAuction` answers `AuctionAlreadyStarted`): a consequence to others | "Starta auktionen? Sedan kan ingen fler gå med." |
| BB | `AskNextLot` | yes | "Nästa budrunda?" | **Delete.** Once per round, up to 21 times a game: this is what `xm-confirm-habituation` exists to prevent | |
| BB | `EndAuction` | yes | "Visa slutställning?" | **Delete.** After the last round nothing is lost | |
| TTT | `StartGame` | yes | "Starta spel?" | Keep | "Starta spelet? Sedan kan ingen fler gå med." |
| TTT | `AskNextPuzzle`, `EndGame` | yes | "Nästa pussel?", "Visa slutställning?" | Delete | |
| MEM | `StartGame` | yes | "Starta omgång?" | Keep | "Starta omgången? Sedan kan ingen fler gå med." |
| MEM | `AskNextQuestion`, `EndGame` | yes | "Nästa fråga?", "Visa slutställning?" | Delete | |

The three documents say in their headers "reverse-engineered AS-IMPLEMENTED" and "nothing here
is invented". The nine `confirm: true` were invented: the product never asked. Implementing all
nine would put a dialog on every round. Three stay.

`xm-confirm-habituation` fires today on `LobbyVärd` in all three games because one of one
commands is "more than half". After the deletion it would still fire there. The rule should
need at least two commands on the surface (section 6.2).

### 4.5 The start button with one player

| | |
| --- | --- |
| Rendered today | No button. Footer: "Behöver minst 2 spelare · 1 ansluten(a)" |
| The specification | The button, disabled, with the label of `NotEnoughPlayers` |
| After the change | `<button type="submit" class="btn" disabled>Starta auktion</button>` and beneath it "Det behövs minst 2 spelare." The roster's own pill already says "1 med", so the count in the footer is not lost |
| How the application knows | `Probe(gameId, new StartAuction(gameId))` answers `NotEnoughPlayers`; the resolver has listed it as a state guard of the command (rejection scenario "cannot start without enough players" and success scenario "auction can be started": same position `lobby`, equal `when` props, different `given`) |

## 5. A resolver in C#

### 5.1 Where it lives and what it is

In the `Xmlang` package, beside the linter: `XmResolver.cs` and `XmResolved.cs`. A port of
`S4/Resolve.lean` in structure (activation, default surfaces, tiers, role clause, enablement,
destination, entry, navigation, selection, unidentified viewer). It is not a port of Lean's D6,
D8, D14 and D16, which section 2 rules differently. Pure, total, no IO, no geometry, no copy.

### 5.2 What goes in

```csharp
namespace Xmlang;

/// Where the instance in view is.
public abstract record XmPosition
{
    /// No instance in view: every decision model is absent.
    public sealed record Absent : XmPosition;
    /// An instance of Model in Phase: a declared phase value, or "present" for a model without phases.
    public sealed record In(string Model, string Phase) : XmPosition;
}

public sealed record XmSituation(
    XmPersona? Viewer,           // null: the unidentified viewer (D16)
    XmPosition Position,
    string? LastSlice = null);   // the slice whose event last advanced this viewer (D15); null: none known

public sealed record XmPersona(string Name, IReadOnlyList<string> Roles);   // replaces (Name, Role)
```

### 5.3 What comes out

```csharp
public sealed record XmResolved(
    IReadOnlyList<XmResolvedSurface> Surfaces,   // every surface active for the viewer here: written, then default
    string? Current);                            // the selection default's pick among the during-bound ones; null if none is bound

public enum XmSurfaceKind { Written, Default, BareForm }

public sealed record XmResolvedSurface(
    string Name,
    XmSurfaceKind Kind,
    bool Bound,                                  // active by a `during`, not by having none
    IReadOnlyList<XmResolvedView> Views,
    IReadOnlyList<XmResolvedCommand> Commands);

public sealed record XmResolvedView(
    string View,
    string? Self,
    IReadOnlyList<string> Primary,               // listed, then defaulted
    IReadOnlyList<string> Secondary,
    IReadOnlyList<string> OnDemand,
    IReadOnlyList<string> Defaulted);            // the part of Primary no tier listed

public sealed record XmResolvedCommand(
    string Command,
    string Prominence,                           // primary | secondary | overflow
    bool Confirm,
    bool Rendered,                               // the role clause; a withheld item stays in the list
    XmEnablement Enablement,
    XmDestination Destination);

public abstract record XmEnablement
{
    /// The lifecycle takes it here. StateGuards: the rejections to ask the decider about.
    public sealed record Taken(IReadOnlyList<string> StateGuards) : XmEnablement;
    /// The lifecycle refuses it here: disabled, with this rejection's label.
    public sealed record Refused(string Rejection) : XmEnablement;
    /// On a during-less surface: decided for the instance the command addresses.
    public sealed record PerInstance : XmEnablement;
}

public abstract record XmDestination
{
    public sealed record Stay : XmDestination;
    public sealed record To(string Surface) : XmDestination;
    /// `enters` is a list: the phase the instance is in afterwards picks.
    public sealed record ByPhase(IReadOnlyDictionary<string, string> SurfaceByPhase) : XmDestination;
}
```

### 5.4 The functions

```csharp
public static class XmResolver
{
    public static IReadOnlyList<XmPersona> Personas(EmSpec em, XmSpec xm);                       // D1: written, or implicit
    public static IReadOnlyList<XmPosition> Positions(EmSpec em);                                 // Absent, then model by model
    public static XmPersona? PersonaFor(EmSpec em, XmSpec xm, IReadOnlyCollection<string> rolesActedIn);   // D16 note
    public static XmResolved Resolve(EmSpec em, XmSpec xm, XmSituation situation);
    public static bool Advances(EmSpec em, XmPersona viewer, string slice, bool viewerIsActor);   // D15, one event
    public static string? Entry(EmSpec em, XmSpec xm, XmPersona? viewer);                         // D12
    public static IReadOnlyList<string> Navigation(XmSpec xm, XmPersona? viewer);                 // D13
}

public static class XmLabels                                                                      // D11
{
    public static string Of(XmSpec xm, string locale, string element);                 // the label, else the name
    public static string Of(XmSpec xm, string locale, string element, string field);
    public static string Confirm(XmSpec xm, string locale, string command);            // $confirm, else the label and "?"
    public static string? Empty(XmSpec xm, string locale, string element, string? field = null);
}
```

What the resolver needs from `EmSpec`, to be agreed with whoever builds the lifecycle into
`EmParser` (I would rather receive these than parse YAML a second time):

| Need | For | Today |
| --- | --- | --- |
| The models and their positions, `present` included | D4 | `Phases` has only models with a phase enum |
| The model of a command; the positions it is taken in; the rejection that answers in another | D8, D15, lint | missing (`during:`, `otherwise:`, `absent:`) |
| The phases a command leads to | D14 | missing (`enters:`) |
| Initiators in step order, so that "a view before an `auto:` step" can be read | D6 | `Collect` keeps initiators out of `Steps` |
| Whether a command carries its event's actor prop | D16 | missing |
| Scenarios with the rejection's name, the `when` props and the `given`, comparable | D8 guards | `EmScenario` has only `Success` and `Phase` |
| The slice an event belongs to | D15 at run time | derivable from `Chains` |

### 5.5 What the resolver cannot decide

"The selection default calls the decider" is the phrase to check. With the lifecycle declared,
this is the whole list of what is still asked at run time, and of whom:

| Not decided by the resolver | Who decides | Why |
| --- | --- | --- |
| Which persona the viewer is | The transformer (a sign-in; in the games, `viewer == HostPlayerId`) | Not in either model (D16) |
| The position | The application: the folded state's phase | A fact of the instance |
| The last advancing slice | The application: the event log and the actor identity on each event, through `Advances` | A fact of the instance's history. This, not a decider call, is what selection needs |
| Whether a state guard holds now | **The decider**, by a dry run, for commands needing no typed input | The only remaining call to the decider. `NotEnoughPlayers` is the one case in the three games |
| Which phase a list-valued `enters` picked | The application: the state after the command | The body picks (`ReleaseHold`) |
| Enablement of a command on a `during`-less surface | The application, per row | The position is the row's |
| A transition that is not an event | Nobody: it is navigation | `Skillnadsfråga` is reached by a GET (situation 13 of Mer eller Mindre); `Select` never returns it and neither does the resolver |
| Which of next and end to offer | Nothing in the models | The Event Model has no rejection on either; by the specification both are enabled. The application picks by `hasNext` (section 9.2) |

So the selection default does not call the decider. It reads the history. The enablement
default calls the decider, for one kind of rejection, and only where no input is needed.

### 5.6 Use (a): a conformance test in the application

One test class, `XmConformanceTests`, in `MerEllerMindre.Web.Tests`.

| Piece | What it is |
| --- | --- |
| A situation | (game, script, viewer). The script is the ordered list of commands with the participant who sends each; the viewer is one participant |
| The 57 as data | The rows of `out/compare.md`, each written as its script. BlindBudet: 1 `[Open M]`/M; 2 `[Open M, Join N]`/M; 3 same/N; 4 `[.., Join O]`/N; 5 `[.., Start]`/M; 6 same/N; 7 `[.., Bid N]`/N; 8 `[.., Bid O]`/N; 9 `[.., Bid M]`/M; 10 `[.., Bid N]`/M; 11 all bids of a two-lot pack/M; 12 the last lot/M; 13 as 11/N; 14 `[.., Next]`/M; 15 same/N; 16 `[.., End]`/M; 17 same/N. Tänk Till Tusen is the same 17 with solutions. Mer eller Mindre has 23: the two-stage round adds the reveal, the tap-through and the difference |
| Running a script | Through the real application service (as the endpoint tests already do over HTTP with one cookie jar per participant), so the state is produced by the real decider and gears |
| State to persona | `viewer == state.HostPlayerId` gives the roles acted in `{host}`, a joined player `{player}`, nobody `{}`; then `XmResolver.PersonaFor` |
| State to position | `state.Phase`: `NotCreated` is `Absent`; otherwise `In("Game", phase in lower case)` |
| The last advancing slice | Folded over the script itself with `XmResolver.Advances(em, persona, slice, senderIsViewer)`. The test knows who sent what; no reflection, no event inspection |
| The hand-written side | The surface and the commands actually rendered. Four surfaces opt out of `SurfaceRenderer` and their commands sit in hand-written Razor (`Pussel`, `Riktningsfråga`, `Riktningsavslöjande`, `Skillnadsfråga`: 16 of the 57 rows land on them), so `Select` and `Screen(...).Commands` cannot be compared for every row. Put `data-surface` on the wrapper and `data-command` on each command form (two attributes in `SurfaceRenderer.razor` and `ActionForm.razor`, the same two in the four hand-written screens) and read the rendered fragment. The test is then about what is rendered, not about what a function says |
| The assertion | For every row: rendered surface = `resolved.Current`; rendered commands (with disabled and reason) = the `Rendered` commands of that surface with their enablement, the state guard resolved by the probe |
| Expected result | After section 4 is built: 51 rows agree. The 6 next and end rows are asserted as the exact difference they are (resolver: no command rendered; application: one), with the reason in the row, so that the test turns red the day either side changes. That is a characterization, not a weakened assertion |

Size: the resolver and its types in the package about 420 lines, its own tests about 350; the
conformance test about 350 lines with its three script helpers; about 10 lines of attributes.

### 5.7 Use (b): the resolver at run time

| Cut | What changes | Size | Verdict |
| --- | --- | --- | --- |
| b1. Commands from the resolver | `Screen` asks `Resolve` for the selected surface's commands and maps each to a `CommandModel` through the route table: rendered or not, confirm, disabled with reason. `viewerIsHost ? [...] : []` and `canStart` disappear from three files. `Select` still picks the surface. Needs persona and position only | about 40 lines out, 50 in | **Do it**, after (a) is green. It is where all three kinds of non-conformance live, and it makes them impossible to reintroduce by hand |
| b2. `Select` from the resolver | `Select(state, viewer)` becomes `Resolve(...).Current`. Needs the last advancing slice on the request path: the service must hand out events, and each event must give its slice and its actor without reflection. The generator can emit both (`em-actor-identity` already guarantees the prop exists) | 3 × 15 lines of `Select` out; about the same in, plus generator work | **Not now** |

### 5.8 Recommendation

Build the resolver in the package, the conformance test, and b1. Stop there.

| Reason | |
| --- | --- |
| The package's claim becomes true | The README says the package holds an interpreter; after this it holds the derivation the specification describes, tested on four documents |
| The specification becomes checkable in the product | Today 23 of 57 situations contradict it and nothing notices |
| b2 buys little here | It deletes three functions of fifteen lines and adds a dependency of selection on the event log. The conformance test already pins them to the derivation; if they drift, it fails |
| b2 is the right experiment later | When the generator emits slice and actor on events, `Select` becomes one generic function for every game, and game four needs none. That is an article of its own, not a step of this run |

## 6. Lint rules

### 6.1 New rules

Counts by reading the four documents as they are today (one role per persona). "After roles"
is with `roles: [host, player]` on the three hosts.

| Id | Severity | The rule in one sentence | BB | TTT | MEM | LOB | After roles |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `xm-cell-empty` | warning | A persona has a `during`-bound surface in some phase of a decision model and none in another phase of that model | 0 | 0 | 0 | **14** | unchanged |
| `xm-field-untiered` | warning | A view item writes a `primary` list and leaves a projected prop of the view in no tier, so the prop joins `primary` | 0 | 0 | 0 | **13** items, 50 props | unchanged |
| `xm-journey-step-unperformable` | warning | A journey step's command has only actor initiators and no persona of the journey holds one of their roles | 1 | 1 | 2 | 2 | 0, 0, 0, 2 |
| `xm-command-composed-elsewhere` | warning | A persona may send a command by the Event Model, and every surface that composes it excludes her by `for`: she is left its bare form | 0 | 0 | 0 | 0 | unchanged |
| `xm-persona-waits` | info | In a phase where some command is taken, the surfaces bound to that phase render a persona none of them | 2 | 2 | 2 | 3 | 1, 1, 1, 3 |
| `xm-unknown-key` | error | A root, persona, surface, composition item or journey carries a key the specification does not define | 0 | 0 | 0 | 0 | catches a leftover `role:` |

Where the numbers come from:

| Rule | Detail |
| --- | --- |
| `xm-cell-empty`, LOB 14 | Approver in draft, rejected, paid (3); Controller in draft, rejected, scheduled, paid (4); Admin in all seven non-terminal phases (7), because the `for`-less `InvoiceClosed` gives her voided and discarded and nothing gives her the rest. The document's own comment at line 291 names four cells `InvoiceClosed` was meant to cover and its `during` at line 292 lists two. In the games every persona has a surface in lobby, started and ended |
| `xm-field-untiered`, LOB 13 | The 13 compositions listed in `out/compare.md` (1, 1, 5, 5, 4, 5, 4, 3, 5, 4, 5, 4, 4 props). `InvoiceDraft` would show `holdReason`, `rejectionReason`, `voidReason`, `paymentDate`, `bankReference` as primary on a draft. Not reported: a view item with no `fields` key (`Katalog` in Mer eller Mindre and Tänk Till Tusen) and one that writes only `secondary` or `on-demand`: those take the default on purpose. `viewerId` and `approverId` are counted because the Event Model does not mark them `(@param)`; it probably should |
| `xm-journey-step-unperformable` | BB `VärdensAuktion`: Place Bid. TTT `VärdensSpel`: Submit Solution. MEM `VärdensSpel`: Submit Direction, Submit Difference. LOB `RegisterToPaid` (Clerk) and `DisputeAndRelease` (Controller): Approve Invoice. A step performed by an automation is observed, not performed, and is not reported; a journey for several personas is a relay and a step is fine if any of them performs it (`RejectAndResubmit`) |
| `xm-command-composed-elsewhere` | 0 everywhere. The mutation of the Lean spike (`LobbyVärd` given to `Spelare`) gives 1. This is the brief's "a command rendered to no persona that could send it" in the form it takes once D6 guarantees the bare form: the command is never lost, the mistake is still worth a line |
| `xm-persona-waits` | Today: the host in `started` in every game (the fact "the host cannot answer by the model": `Budgivning` has no `for`, so `xm-command-trigger-mismatch` is silent), and the player in `lobby` in every game (true and intended). LOB: Clerk in scheduled and onHold, Approver in onHold, by the `during:` its Event Model declares in the working copy (17 commands: `scheduled` takes only the payment run and `VoidInvoice`, `onHold` only `ReleaseHold`). It is info because waiting is a design, not a defect. It is my addition; the lead may drop it |

### 6.2 Existing rules that change

| Rule | Change | Reason |
| --- | --- | --- |
| `xm-phase-uncovered` | **Removed.** `xm-cell-empty` replaces it | It returns early when any surface has no `during` (`XmLinter.LintPhaseCoverage`), which is the case in all four documents: it has never fired on real input. Under D4 the reason for the early return is false (a `during`-less surface is about no instance and covers no phase). A phase no surface claims is the limiting case of an empty cell and is reported for every persona who has a surface elsewhere in the model |
| `xm-command-phase-mismatch` | From "no success scenario in that phase" (info) to "the surface is bound to a phase in which the command's `during` does not take it" (warning) | The declaration makes it exact: there the command is always disabled. 0 on the four documents |
| `xm-confirm-habituation` | Applies to surfaces composing at least two commands | One of one is "more than half"; the rule fires on every `LobbyVärd` for a single, justified confirm |
| `xm-unknown-role`, `xm-command-trigger-mismatch`, `xm-origin-mismatch`, `xm-then-persona-mismatch` | Section 3.2 | |
| `xm-unknown-phase` | Also reports `absent` in a `during` | D4 |

## 7. What is false in the texts today

| # | Where | The sentence | Why it is false | The corrected sentence |
| --- | --- | --- | --- | --- |
| 1 | xmlang `README.md`, Packages, the `Xmlang` bullet | "Parser (`XmParser`), linter, and interpreter (resolves xm specs against em specs)." | The package holds `XmParser`, `XmModel`, `XmLinter` and nothing else. The same README says a few lines later "This repository is the two DSLs, parsers, and linters only" | Now: "Parser (`XmParser`) and linter (`XmLinter`); the linter resolves an xm document's references against its Event Model." After section 5: "Parser, linter and resolver (`XmResolver`: the Defaults table as a function from Event Model, Experience Model, viewer and position to an abstract surface). Rendering is the application's." |
| 2 | README, opening paragraph and the diagram | "an interpreter (at request time, conformance contract) for UI rendering"; the diagram's interpreter box ends in "Conformance contract" | No conformance contract exists and nothing tests one. The one interpreter (kvissig's) reads surface names, tier lists, labels and tokens, and no persona, `for`, `during`, `prominence`, `confirm` or `then` | "an interpreter in the application renders surfaces from the xm at request time; its conformance to the Defaults is tested against the package's resolver." (true once 5.6 exists; until then delete "conformance contract") |
| 3 | README, Dialect Positions, first row | "Surfaces in xm map 1:1 to decision model slices." | Only the default does. A written surface composes views of several slices; a decision model slice gives no surface at all | "By default one surface per slice; a written surface composes views and commands across slices." |
| 4 | README, Dialect Positions, last row | "each rejection shows its own label as a disable reason" | Only a lifecycle refusal or a state guard disables; every other rejection is reported after the attempt. No shipped code does either | "a command the lifecycle or a state guard refuses is rendered disabled with that rejection's label; every other rejection is reported after the attempt." |
| 5 | README, Packages note | "RequestSample demonstrates both patterns: generated domain vocabulary + an interpreter for UI rendering." | `RequestSample/Generators`, `Web/Components` and `Web/Pages` are empty. `Program.cs` (62 lines) parses the xm, prints a count and serves hand-written endpoints. Its README shows an Event Model syntax that is not emlang, and its xm has a surface with no view (`SubmitForm`), which the specification makes an error | Delete the sentence, or the sample, until it does one of the two |
| 6 | `xmlang-spec.md:304` | "These rows state what every shipped interpreter and every clean-room probe computed identically" | No shipped interpreter computes any row. The three hand-written selectors contradict two of them in 23 of 57 situations | "These rows are the default experience, normatively. The package's resolver implements them; an application's conformance is a test against it." |
| 7 | `xmlang-spec.md:143` (note) | "another persona's event moves her ... a peer's event does not. This reproduces the selectors of all three testbed games and all three clean-room probes." | With the host as a persona of her own, a player's answer is "another persona's event" and moves the host; the shipped selectors do not do that (4 situations) | The D15 wording by role; the last sentence becomes "With the hosts holding both roles, this reproduces the selectors of the three testbed games in the 57 situations of the conformance test." |
| 8 | `xmlang-spec.md:292`, `:80-81` | "One implicit persona per Event Model swimlane"; "`role` ... attaching it to an Event Model swimlane ... (swimlanes are optional in emlang)" | The dialect: "a swimlane is canvas grouping and nothing else". Every element has one. Roles are the roles of actor initiators | D1 and section 3.1 |
| 9 | `xmlang-spec.md:118-119` | "A declared phase value that no surface claims SHOULD be reported as a warning (`xm-phase-uncovered`)"; "If `during` is absent, the surface is active in all phases" | The rule is vacuous on every document that has a catalog or a worklist, and the second sentence has been read as "covers all phases" | D4 and `xm-cell-empty` |
| 10 | `xmlang-spec.md:318` | "the Event Model alone determines the default experience" | Section 9.1 | "the Event Model determines the default experience of a viewer in a position; an Experience Model records the departures." |
| 11 | `xmlang-spec.md:22`, `:32`, `:57-62` | "`*.emlang.yaml`"; `model: billing.emlang.yaml` | The convention is `*.em.yaml` since 2026-08-25, and a test in kvissig enforces it | `*.em.yaml`, `model: billing.em.yaml` |
| 12 | `xmlang-spec.md:362` | "`xm-unknown-role`: A persona `role` matches no initiator role" | The code accepts an automation's role, for which nothing is ever rendered | "... matches no **actor** initiator role" |
| 13 | `xmlang-spec.md:27`, `:376-377` | "A file MAY contain multiple YAML documents ..." | `XmParser` and `EmParser` read `Documents[0]`; the rest is silently ignored | Deleted (D17) |
| 14 | the three kvissig xm documents, header | "(xmlang v0.2.0)", "nothing here is invented", and the finding that fine selection "stays a hand-written selector" because v0.2 "declares [it] inexpressible" | They declare `xmlang: "0.6"`; v0.6 says selection is derived; and 9 `confirm: true` and 9 `then:` were added that the product never did (the 9 `then:` restate the default, as `xm lint` says) | Rewrite the header once the conformance test exists; delete the 9 `then:` (dead weight by the specification's own metric) and 6 of the 9 `confirm:` |
| 15 | kvissig `docs/adr/019`, Decision | "Owns surface composition, field order, salience tiers, labels, personas, `during:`/`for:`." | The runtime reads no persona, `during` or `for`; a hand-written function decides all three | A postscript: "Until 2026-12 the runtime read composition order, tiers and labels only; personas, `during` and `for` were restated by hand in `Select`. See `xm-decisions.md`." |

## 8. Build order

Each step stands alone and leaves both repositories green. Lines are rough. One practical
point first: kvissig consumes `Xmlang` 0.6.1 from NuGet (`MerEllerMindre.Web.csproj:11`) and
`DESIGN.md` says nothing is packed. Steps 6 to 8 need the application to see the new package
code; the lead chooses between a project reference to the sibling checkout and a local feed.

| # | Step | Where | Files | Lines | The tests that prove it |
| --- | --- | --- | --- | --- | --- |
| 1 | The texts: sections 2 and 3 into the specification, the Defaults rows, the lint table, section 7 | xmlang | `xmlang-spec.md`, `README.md` | 150, 20 | `SpecExampleTests` still parses every example in the specification |
| 2 | `roles:`: model, parser, the four rules of 3.2, `xm-unknown-key`; the documents | xmlang; kvissig `specs/`; `lob-ap.xm.yaml`; the sample's xm | `XmModel.cs`, `XmParser.cs`, `XmLinter.cs`; 5 YAML | 70 source, 12 YAML, 130 test | One firing and one silent case per rule; `xm lint` on the four documents gives `xm-unknown-role` 0 and `xm-command-trigger-mismatch` 6 |
| 3 | The lint rules of section 6; `xm-phase-uncovered` out | xmlang | `XmLinter.cs` | 130 source, 200 test | The table of 6.1 as assertions on copies of the four documents, before and after roles; the Lean mutation as a fixture |
| 4 | What the resolver needs from `EmSpec` (5.4), with the builder of the em lifecycle | xmlang (emlang) | `EmParser.cs` | 90 source, 100 test | `EmParserTests`: positions, taken, refusal, enters, automation inputs, actor prop, comparable scenarios |
| 5 | `XmResolver`, `XmResolved`, `XmLabels` | xmlang | 2 new files | 420 source, 350 test | One test per ruling D1 to D17 on the Lean spike's toy pair. Two properties over every persona and position of the toy pair, the mutation and the four documents: never grants; never removes. Verified snapshots of the resolved output of the four documents |
| 6 | `confirm`, disabled with reason, the probe, the labels (section 4) | kvissig | `RenderModel.cs`, `ActionForm.razor`, new `Commands.cs`, 3 surfaces files, 3 services, 3 xm | 110 source, 12 YAML, 60 test | 3 endpoint tests rewritten (button disabled with the reason, then enabled); 3 new on the `hx-confirm` text |
| 7 | The conformance test over the 57 situations (5.6) | kvissig | new `XmConformanceTests.cs`; 2 attributes in 6 Razor files | 350 test, 10 source | Itself: 51 rows agree, 6 pinned as the documented difference |
| 8 | Commands from the resolver at run time (5.7, b1) | kvissig | 3 surfaces files | 40 out, 50 in | Step 7 stays as it is; the three endpoint suites stay green |
| 9 | Next and end: the Event Model and the product decide (9.2) | kvissig | 3 em, 3 deciders, 3 surfaces, 3 xm | depends on the decision | Step 7: 57 of 57 |

Steps 1 to 3 need nothing from the lifecycle work and can start at once. Step 4 is the joint
with it. Steps 5 to 8 follow in order.

**The one thing I would not do:** put the resolver on the request path for surface selection
in this run (5.7, b2). It trades three small functions, which the conformance test already
pins, for a dependency of every render on the event log and for generator work, and the
showroom gains nothing a visitor can see. Its time comes with game four.

## 9. Disagreements

### 9.1 "The Event Model alone determines the default experience"

False as a sentence about an experience. True, after this run, as a sentence about a function.

| The default needs | Is it in the Event Model |
| --- | --- |
| Which phases a command is taken in; which phase it leads to | Not until now. Three of the nine open points existed for this reason. With `during:` and `enters:`: yes |
| Who the viewer is | No, and it cannot be (D16) |
| Which event last advanced her | No: it is in the instance's history. The Event Model gives the rule (`Advances`), not the fact |
| Whether a state guard holds now | No: the decider knows, for the current state |
| That the host also plays | No: it is the first line of the xm |

The independent implementation had to decide 17 things and 9 of them were open; two honest
teams would have produced two default experiences from one Event Model. So "alone determines"
was not true in v0.6.1. What I would write instead is in row 10 of section 7. The claim that
survives is narrower and still worth making: given a viewer, a position and a history, the
default experience is a pure function of the Event Model, and the package contains that
function.

### 9.2 `roles: [host, player]` does not close the role-clause differences. It closes 14 of 20

The other 6 are not a role problem. `AskNextLot` and `EndAuction` (and their sisters) have
`auto: System` as their only initiator. The Event Model says a processor sends them. The
product has the host press a button, and the only thing that ever sends them is that button's
POST (`RunNextGear` in `AuctionApplicationService.cs`). No role a persona could hold matches an
automation, and it should not: "the Experience Model arranges what the Event Model allows". The
linter has said so since v0.6 (`xm-command-trigger-mismatch`, 2 per game); the RFC named it
"emlang debt 2" and said the row and the fix would ship together. The row shipped.

| Option | What it says | Cost | After it |
| --- | --- | --- | --- |
| A. The Event Model says the truth: `a: host /Round scores` on next and end, no `auto:` | The host paces the game, which is the first goal written in the persona's own `props` | 2 slices per game; `NextLotStarted` and `AuctionEnded` gain `hostPlayerId` by rule 8, as `AuctionStarted` already has | The resolver renders **both** to the host, because the Event Model has no rejection on either. The application renders one, by `hasNext`. That is "hidden by state alone" again: 6 rows in a new form |
| A plus a rejection | `AskNextLot` answers a rejection when no lot is left; `EndAuction` is taken any time in `started` (ending early becomes a feature) and gets `prominence: secondary` | 1 rejection, 1 label and 1 scenario per game; the body's guard | 57 of 57. The last round shows "Nästa budrunda" disabled with its reason and "Visa slutställning" beside it |
| B. Leave it | The 6 rows stay, pinned in the conformance test with the reason | nothing | 51 of 57, said out loud |

I recommend A with the rejection, and I say plainly that it changes the product (a disabled
button on the last round, and a way to end early). It is the owner's call, not xm's. What xm
must not do is the fourth option: teach the role clause that a host may send an automation's
command.

A related fact for the lead, outside xm: the role clause governs rendering only. `PostStart`
and `PostNext` execute for any caller; nothing checks that the poster is the host
(`AuctionEndpoints.cs`). And an unidentified viewer at a started game is rendered the bid form
today (`SelectStarted` returns `Budgivning` for a null viewer); D16 withholds it.

### 9.3 `confirm: true` should mostly be deleted, not implemented

The premise is that `confirm` "is acted on nowhere" and should be. It should, for 3 of the 9.
The other 6 were never judgments of the product; they were written into documents that claim
to record the product as built. Implementing them would add a dialog to every round of every
game. Section 4.4.

### 9.4 The conformance test cannot be only about `Select`

The brief asks to hold the three `Select` functions against the resolver. `Select` returns a
surface name. Of the 23 differences, 18 are in the commands and only 8 in the surface
(`out/compare.md`: surface in 2, 2 and 4 rows; commands in 6, 6 and 6). A test over `Select`
alone would have seen 8 of the 23. The commands come from `Screen(...)` or, for four surfaces,
from hand-written Razor that no pure function exposes (16 of 57 rows). Hence the two data
attributes and a test on the rendered fragment (5.6).

### 9.5 A port of `Resolve.lean`, but not of its rulings

Asked for as a port. The structure ports. Four of its choices do not (D6, D8, D14, D16): two
because the lifecycle now says what Lean had to infer, two because I rule otherwise. The Lean
output files in `out/` are therefore not golden files for the C# resolver; the theorem's two
statements are, as properties, and the second gets stronger.

### 9.6 Small ones

| Point | Position |
| --- | --- |
| The 9 `then:` in the three games | All restate the default (`xm-then-restates-default` fires on each). `then` was "provisionally admitted" with this as its dead-weight metric; on this testbed the metric reads 9 of 9. Delete them from the documents. The key stays for the accounts-payable return-to-worklist case, where D14 now gives the same answer by default for `ApproveInvoice`; if a second testbed finds no `then` that departs, remove the key |
| `xm-persona-waits` | Mine, not asked for. It is the lint form of the one fact of the four that no proposed rule otherwise reports |
| `present` in `during` | Mine, not asked for. Two lines in the linter; without it a record surface of a phase-less model sits in global navigation |

## Sources read

| What | Where |
| --- | --- |
| The language | `xmlang/xmlang-spec.md` (v0.6.1), `README.md`, `emlang-dialect.md`, `rfcs/xmlang-0001-interaction-model.md` §4 |
| The package | `src/xmlang/Xmlang/XmParser.cs`, `XmModel.cs`, `XmLinter.cs`; `src/emlang/Emlang/EmParser.cs`, `Linting/EmAst.cs`; `src/samples/RequestSample` |
| The independent implementation | `prototypes/lean/s4-xm-interp/RESULTS.md`, `DEFINITION.md`, `S4/Resolve.lean`, `S4/Check.lean`, `S4/Model.lean`, `out/compare.md`, `out/*.findings.txt`; `prototypes/lean/research/R1-em-xm-ground-truth.md` §3, §6 |
| The application | `specs/*.xm.yaml`, `specs/*.em.yaml`; `src/MerEllerMindre.Web/Xm/*`, `Presentation/*Surfaces.cs`, `Components/Xm/*`, `*Endpoints.cs`, `Infrastructure/AuctionApplicationService.cs`; `src/Blindbudet.Domain/Decider.Impl.cs`; `src/MerEllerMindre.Web.Tests`; `docs/adr/019-xm-runtime-interpreter.md` |
| The testbed | `xmlang/rfcs/0001-evidence/lob-ap.xm.yaml`, `lob-ap.em.yaml` |
| The new ground | `docs/analysis/examples-to-laws/DESIGN.md` |

Not verified, and said so: the three Event Models of the games do not carry `during:` and
`enters:` yet (the accounts-payable one does, uncommitted, in the xmlang working copy), so
every statement above about what a game command is taken in or leads to is read from its
scenarios, guards and comments; `EmParser` as read has no lifecycle surface, and section 5.4
describes it as read; the line counts of section 8 are estimates from the size of the Lean
sources and of the existing C#; nothing here was compiled or run.
