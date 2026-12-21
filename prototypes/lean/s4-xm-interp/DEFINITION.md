# S4: what the resolver means, fixed before it was run on the four documents

Written 2026-12-19, after reading the specification (`xmlang-spec.md` v0.6.1,
`emlang-dialect.md`, RFC xmlang-0001), the C# sources and the four document pairs, and
BEFORE any Lean code of the resolver or the checks was compiled or run on a real document.
The YAML to JSON converter (`yaml2json.py`) carries no meaning and may be run at any time.

What I could not un-see from reading the documents, said here so that the definitions
below can be judged for tuning: (a) the three games compose the automation-initiated
"next / end" commands on the host's results surface, and the linter already warns about
it; (b) the games' host persona has role `host` while the bid / guess / solution commands
name only the role `Player`; (c) the LOB document has persona and phase combinations with
no `during`-bound surface; (d) the C# selectors (`*Surfaces.Select`) choose by host
identity and by per-round state. None of the definitions below was chosen to make any of
these come out one way; where the specification gives a rule I took it literally, and
where it gives none the choice is listed with the passage.

Each entry: the point, the passage, the choice. "Open" marks a point where two honest
implementers could differ.

## Roles, personas, cells

**D1. Implicit personas (open).** "`personas` absent: One implicit persona per Event Model
swimlane." A swimlane is every lane of every element; the linter reads roles from
initiators only. Choice: one implicit persona per distinct ACTOR initiator role (`a:`,
legacy `t:` that is not an automation), named by the raw role text of its first
occurrence, in document order. Automations get no persona.

**D2. Role comparison.** Lint table, `xm-unknown-role`: "roles compare normalized: leading
emoji stripped, lowercased". Dialect rule 8: "strip leading non-letter/digit characters,
trim, lowercase". Choice: as the dialect says, on both sides. Lean core has no Unicode
tables, so "letter or digit" is: ASCII letters and digits, and every code point from
U+00C0 up that is not in U+2000..U+2BFF, U+FE00..U+FE0F, U+1F000..U+1FAFF or U+E0000 up
(punctuation, symbols, variation selectors, emoji). Lowercasing is ASCII only. .NET uses
the real Unicode tables; a role beginning with a non-ASCII letter would lowercase
differently. No role in the four documents does.

**D3. A persona without `role`.** Enablement: "A composed command is rendered only to
personas whose `role` matches one of the command's initiator roles." Choice: a persona with
no role is rendered no command.

**D4. Cells (open).** "`during` x `for` forms the coarse activation lattice: which surfaces
exist for which persona in which phase." The specification does not say what a viewer has
before any instance of a decision model exists, nor how the phases of two decision models
combine. Choice: for each persona the cells are (i) one phase-less cell, "no instance in
view", and (ii) one cell per (decision model, phase value). A surface without `during` is
active in every cell ("If `during` is absent, the surface is active in all phases"). A
surface with `during` is active only in the cells of the model its values resolve to. No
product of phases across models is formed.

**D5. `during` resolution.** A bare value resolves to the model that declares it when
exactly one does; a map key names a model by the text after the first `/` (as the linter's
`EmSpec.Split`). A value that resolves to nothing is dropped: the linter reports it as an
error, the resolver does not repeat that.

## Defaults

**D6. Default surfaces when `surfaces` is present (open).** Table: "`surfaces` absent: One
surface per slice; every field `primary`; every action `primary`; active in all phases."
And: "A view or command not composed onto any surface remains reachable through the
defaults; composition restricts nothing, it only aggregates", "Bare command forms (commands
composed on no surface ...) MUST remain reachable". The text does not say what the default
surface of a slice holds when SOME of the slice's elements are composed. Choice: one
default surface per slice, named by the slice, composing exactly those of the slice's views
(every `v:` step, in step order, once each) that no surface of the xm composes, and its
first command if no surface of the xm composes it. A slice with nothing left gets no
default surface. A default surface with no
view is a "bare form". With no `surfaces` at all this is the table's row. Default surfaces
are for all personas, in all cells, every field primary, prominence primary, no confirm.
  - "Composed" is global, not per persona: a command composed only on surfaces whose `for`
    leaves out a persona its initiator set admits gets NO bare form for that persona. The
    literal text ("commands composed on no surface") gives this; "composition restricts
    nothing" pulls the other way. Check (i) reports such a (persona, command).
  - Processor-facing views (the `Todo /` lane by the documents' convention) are not
    excluded: the specification has no such exclusion. They come out as default surfaces.
  - A `s:` step is not a view; decision-model slices give no default surface.

**D7. The role clause applies everywhere.** Choice: every command item, composed or
default, carries `rendered` = the persona's normalized role is the normalized role of an
actor initiator of a slice whose first command is that command. A withheld item is kept in
the output with `rendered: false`, so the difference shows; it is never dropped.

**D8. Enablement by state, at the grain of a phase (open).** "A command the Event Model
shows would be rejected for this viewer in the current state independent of typed input (a
rejection scenario whose `given` differs from a success scenario's while its `when` props
match) is rendered disabled with the blocking rejection's label, never hidden by state
alone." The resolver has a phase, not a state. Choice, per command and cell:
  - a scenario is a test with a `when` command; it is a success when its `then` is not
    empty and holds no `x:` (as `EmParser`), else a rejection named by its first `x:`;
  - a rejection scenario is STATE-BLOCKING when a success scenario of the same command has
    the same `when` props (structural equality of the props map) and a different `given`;
  - a scenario belongs to cell (M, p) when its single given state is M with `phase: p`; to
    the phase-less cell when its given state pins no phase;
  - `enabled`: a success in the cell and no state-blocking rejection; `mayBlock [x..]`:
    both; `disabled [x..]`: state-blocking rejections and no success; `silent`: neither
    (the Event Model has no success and no state-blocking rejection of this command in
    this cell).
"`when` props match" is read as equality; "match" could also mean "same keys".
  - LIVE in a cell = has a success scenario in it. Used by check (ii).

**D9. Field tiers.** "A field not listed in any tier defaults to `primary` ... fields
defaulted into `primary` follow the listed primary fields, in Event Model prop order."
Choice: tiers as written; then every prop of the view that is listed in no tier is appended
to primary in Event Model order. Open: a `(@param)` prop ("an input the projection takes,
never projected data", dialect) that is listed nowhere is NOT defaulted into primary; one
that is listed stays where it is written. A `v:` may name a decision model (the linter
accepts it). A view's props are those of its props-richest occurrence in `steps`.

**D10. Order.** "Composed commands SHOULD render after all of a surface's view content."
Choice: the abstract surface is two ordered lists, views then commands, each in compose
order. `prominence` defaults to `primary`; `confirm` is true iff the raw scalar is `true`.

**D11. Labels (simplified).** Heading = the surface's label in the first locale of the
document, else its name. A command's label likewise, else its Event Model name. The assent
copy = `$confirm`, else none (the transformer's generic question). Field labels, `$empty`,
`$values` and ICU arguments are not resolved.

## Navigation

**D12. Entry (open).** "A persona's entry surface is the first surface in document order
that applies to the persona and carries no `during`; a persona with no such surface enters
through the bare form of its first initiated command." Choice: the first xm surface
without `during` whose `for` admits the persona, whether or not it renders her any command.
Else the first slice in Event Model order whose command her role may initiate and that has
a default surface. Else none.

**D13. Global navigation.** "The surfaces the entry rule ranges over, in document order":
the xm surfaces without `during` that apply to the persona.

**D14. Destination after a command (open).** "The surface applicable to the viewer's
persona that composes the terminal view of the command's slice, in the resulting phase; if
there is none, or it is the issuing surface, the issuing surface (stay) ... `then`
overrides." The Event Model does not give "the resulting phase" as data (no command to
phase function). Choice: `then` if written; else the CANDIDATES: every surface applying to
the persona that composes the last `v:` step of the first slice headed by the command,
other than the issuing surface, in document order (xm surfaces, then default surfaces);
none = stay. The phase picks among the candidates at run time.

**D15. Selection within a cell (open).** "If several, the surface composing the terminal
view of the slice whose event fired most recently for the viewer: the viewer's own
command's event, an automation's event, or another persona's event advance the viewer; an
event from a peer of the viewer's own persona does not. Ties are broken by offerable
commands, then declaration order." Choice: per cell and per slice that has a command and a
terminal view, the candidates are the cell's `during`-bound surfaces composing that view.
Ties: surfaces with at least one OFFERABLE command first (rendered to the persona and not
`disabled` in the cell), then document order. Whether "by offerable commands" means "has
one" or "has more" is not said; I took "has one". How a slice moves a persona: `own` (her
role is in its initiator set: it moves her when she sent it, not when a peer did),
`automation`, `other` (an actor role that is not hers). One slice may be several of these.

**D16. Unidentified viewer (open).** "Sees only surfaces with no `for:`, with commands
withheld, and is routed to the bare entry form where one exists." Which form is "the bare
entry form" is not said. Choice: surfaces with no `for`, every command `rendered: false`;
entry form = the first default surface without a view in Event Model slice order.

## Other

**D17. Several model files** are merged by concatenation; only the first YAML document of
a file is read (as the C# does). Element kinds and initiator kinds are the dialect's table
(`a`, `actor`, `auto`, `automation`; legacy `t`, `trg`, `trigger` read as automation when
the role normalizes to `system` or begins with the gear emoji; `c`/`cmd`/`command`,
`e`/`evt`/`event`, `x`/`err`/`exception`, `v`/`view`, `s`/`st`/`state`). Initiators attach
to the first command of their slice.

## The checks

**C-i. Every command is sent by someone.** For each first command of a slice: it is
AUTOMATED (some initiator is an automation) or OFFERED (rendered to some persona on some
surface in some cell). Otherwise a finding. Two further lists, not failures of C-i:
composed items rendered to no persona the composing surface applies to (the linter's
`xm-command-trigger-mismatch` covers the `for:`-scoped ones), and (persona, command) pairs
where the role is admitted and no cell renders the command to her (D6).

**C-ii. No persona is stuck.** For persona P and cell (M, p):
  - TERMINAL: no command is live in the cell (D8). Nothing is asked of a terminal cell.
  - ACTS: some surface of the cell renders P a command that is live in it and not
    `disabled`.
  - WAITS: P does not act, and some command live in the cell is automated or is one that
    another persona acts with in the same cell. This is how "an automation or another
    persona moves the phase on" is decided from the Event Model: by its success scenarios
    per phase, not by a phase transition function, which the Event Model does not carry.
  - STUCK: none of these. A finding.
Reported beside it, as an observation and not a failure: cells where P has no
`during`-bound surface at all (EMPTY), and non-terminal cells where P is rendered no
command at all.

**C-iii. Every `then` and every journey step exists and can be reached.**
REACH(P) is the least set of surface names holding: P's entry surface; P's global
navigation; every default surface (always reachable, D6); for a surface in the set and a
command it renders to P, the `then` target or every destination candidate (D14); and, for
every slice whose command is automated or has an actor role other than P's, every surface
applying to P that composes the slice's terminal view (D15: such events move her). It
over-approximates: phases are not tracked, so what it calls unreachable is unreachable on
any reading.
  - a `then` names a surface that exists, applies to every persona of the composing
    surface (`xm-then-persona-mismatch`), and is in REACH(P) for every such P the command
    is rendered to;
  - a journey step names a slice that exists. For each persona P of the journey: PERFORMED
    (the slice's command is rendered to P on a surface in REACH(P)), OBSERVED (the command
    is automated, or rendered to another persona on a surface in that persona's reach), VIEW
    (no command; a view of the slice is on a surface in REACH(P)), else UNREACHABLE: a
    finding. An OBSERVED step performed only by personas outside the journey's `for` is
    listed as a note;
  - a surface that applies to P and is not in REACH(P) is listed (the chex "unreached").

## The theorem

Fixed before the proof was attempted: conformance, in two halves, for every Event Model,
every Experience Model, every persona and every cell.
  1. NEVER GRANTS. If the resolver renders a command to a persona, on a composed or a
     default surface, then the persona has a role and that role, normalized, is the
     normalized role of an actor initiator of a slice headed by that command.
  2. NEVER DROPS A BARE FORM. If a command heads a slice, no surface of the xm composes
     it, and the persona's role is admitted for it, then in EVERY cell the resolver renders
     it to that persona.
The second half is deliberately not "the xm never removes a command": under D6 that
stronger statement is false (a `for`-scoped composition can hide a command from an admitted
persona), and C-i reports where.
