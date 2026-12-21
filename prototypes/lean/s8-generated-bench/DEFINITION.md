# S8: definitions, written before any proof is built

Spike S8 of `../PROTOCOL-4.md`. Written 2026-12-21 between 09:14 and 09:30 by the machine's
clock, after reading and before the tool, the notation or any proof was touched. Nothing below
is changed after the first build of a proof or the first comparison; a change would be listed
as a departure in `RESULTS.md`.

## 0. Times and copies

- 09:01: reading started (`PROTOCOL-4.md` was on disk, dated 09:01; it says 09:10).
- 09:03: the sources of S7 were copied verbatim into `out/baseline/` (`S7/**`, `Main.lean`,
  `S7.lean`, `lakefile.toml`, `runner/`, `scripts/`). Their sha256 before I started is in
  `out/s7-sources.sha256.before`. Line counts of S8 are measured against these copies, after
  the one mechanical rename S7 itself used for its baseline: the module prefix `S7.` becomes
  `S8.` (`out/baseline-renamed/`).
- **09:13:21: the references were copied** into `out/refsrc/` (sha256 of every file in
  `out/refsrc.sha256`, tree status in `out/kvissig-src-status.txt`, head `56c052c` plus
  uncommitted changes):
  - the C#: `src/Blindbudet.Domain`, `src/Blindbudet.Domain.Tests`, `src/Emlang.Generators`
    (without `bin/`, `obj/`), `Directory.Build.props`, `global.json`, `NuGet.config`,
    `.emlang.yaml`, `local-nuget/`;
  - the YAML: `specs/blindbudet.em.yaml` (1,279 lines, the one with the root `types:` section),
    and from the language repository `rfcs/0001-evidence/lob-ap.em.yaml` (1,704 lines) and
    `tests/Emlang.Tests/fixtures/corpus-blindbudet.em.yaml`.
  These copies are "today's C#" and "today's YAML" for everything below. A later change of the
  application or of the language repository's documents is not followed.
- A fact found while copying, not a definition: `Decider.Impl.cs`, `State.cs`, `Lots.cs` and
  `Projections.cs` are byte-identical to S7's copy of 20 December 21:07. Only the document
  changed since (+80 -52: the `types:` section and typed props). So S7's bodies are today's.
- The language repository (`C:\code\GitHub\xmlang`) had uncommitted work when I started
  (`out/xmlang-status.before.txt`, `out/xmlang-worktree.before.diff`, head `a6c6f4e`). What I
  change there is measured against that state, not against its last commit.
- Before-numbers come from the installed `em` 0.9.2: `em lint specs/blindbudet.em.yaml` is OK;
  `em matrix` gives 7 commands x 4 positions = 28 cells, 7 taken, 21 refused. `lob-ap`: 0
  errors, 38 warnings (all `em-view-prop-untraced`); two models, Supplier 4 x 2 = 8 cells,
  Invoice 16 x 10 = 160 cells.

## 1. What "generated" means

Three kinds of file, and every Lean file of S8 is exactly one of them.

| Kind | Who writes it | Files |
| --- | --- | --- |
| **Generated** | the tool, `em lean`, from a YAML document; never edited by hand | `S8/BlindBudet/Spec.lean` (from `blindbudet.em.yaml`), `S8/BlindBudet/Invariants.lean` (from the corpus fixture), `S8/LobAp/*.lean` (from `lob-ap.em.yaml`) |
| **Library** | a person, once, for every model | `S8/Em/*.lean`: the notation (`em_model`, `em_check`, `em_laws`), the Lean types of the scalars |
| **Per model, by hand** | a person, for one model | the vocabulary the document does not declare (the context and its reference data), the fixtures the scenarios name, glue, the bodies, the proofs |

- "Never edited by hand" is checked, not promised: `scripts/regen.sh` runs the tool again on
  the copies of `out/refsrc/` and compares every generated file byte for byte with what is on
  disk; it is run after the last build and its output kept. A generated file starts with a
  line that says which document it was written from.
- The tool is deterministic: the same document and the same options give the same bytes (no
  clock, no path, no hash order). A test in the language repository pins the emitted text of
  a small fixture.
- A fix to the tool or to the notation while getting the document to elaborate is
  development, and is counted (iterations, lines). A special case for one document in the
  tool (a test on a name of BlindBudet) would be a hand edit by another road: there is none,
  or it is listed.
- What the tool emits is the document in the Lean notation, element for element in document
  order: `types:`, the slices with their steps, props and types, the lifecycle keys as
  written, the scenarios with their values. What the keys MEAN stays with the Lean
  elaborator (guards, pins, matrix), as in S7. Two things the tool does not leave to the
  elaborator, because the language library already holds them checked: the command-by-position
  matrix (emitted as an expectation the elaborator must agree with, cell by cell), and the
  predicates of `holds:` (emitted as Lean `Prop`s from the checked tree).

## 2. Design decisions registered before building

1. **Where the target lives.** In the language library, `src/emlang/Emlang/Lean/`, as a
   renderer beside `Linting/EmMatrix.cs`; the CLI gets `em lean <spec> [-o <file>]`. It reads
   the model (`EmSpec`) and the syntax tree (`EmAst`) and no YAML.
2. **The Lean type of an em type.** Fixed by the library `S8/Em`, the same for every model:

   | em | Lean | Why |
   | --- | --- | --- |
   | `string` | `String` | as S7 |
   | `int`, any range | `Int` | unbounded; a range is not a type (it is a law or a domain) |
   | `byte` | `Nat` | never negative |
   | `decimal`, any range | `Int` | S7's choice, kept: an amount is an integer count of one common unit. Order, equality, subtraction and the ratio a score is built on are the same in any unit; `omega` works on `Int`; S7's 139 theorems are stated over it. A decimal literal in a scenario that is not a whole number is refused by the tool, loudly |
   | `bool` | `Bool` | |
   | `Guid`, `DateTimeOffset`, `DateOnly` | structures over `Nat`, `Int`, `Int` | opaque: copied and compared |
   | a name of `types:` | the inductive or structure generated from it | |
   | `T?`, `T[]`, `map<K, T>` | `Option T`, `List T`, `List (K × T)` | a map is an association list in insertion order, which is what the dialect says a map is and what S7 used |
   | the `phase` prop of a state | `Option Phase` | `none` is the position `absent` |

   In the comparison a C# decimal is carried as the integer count of 10^-28 (every C# decimal
   is one, exactly).
3. **Fixtures are an obligation, like the bodies.** The elaborator collects every name a
   scenario uses where a value is expected, with the type the prop gives it, into a structure
   of the model; a scenario is a function of the bodies and of that structure. So the
   generated document elaborates with no hand-written file in scope, a document without
   fixtures (lob-ap) elaborates with its scenarios, and the list of fixtures a person owes is
   itself generated.
4. **The context is a parameter.** The document cannot say what the context is (ADR 026: "not
   derived"). The obligations, the dispatch and the laws are generated for any type `Context`.
5. **The empty state is generated** from the state element: the zero of each prop's type, or
   its declared default. It is no longer an obligation.
6. **The YAML round trip of S7 is dropped** (`Model.toYaml`, `scripts/EmitYaml.lean`): it
   existed to check a mirror written by hand. The matrix expectation of section 1 replaces
   the `em matrix` half of it.
7. **A document with several decision models** (lob-ap has two) is emitted as one `em_model`
   per model, by the tool: the notation stays a notation for one decision model.
8. **An `x:` step that names a lifecycle rejection** (lob-ap lists `InvoiceNotFound` and the
   `otherwise:` names as `x:` steps; the application's games never do) "adds nothing", as the
   language's rule 7 says: it is not a rejection a body can return. S7 made it an error.

Decisions 3, 4 and 7 were taken with lob-ap in view and before either document was run.
P30 is measured on what lob-ap needs AFTER BlindBudet builds (section 3), and this is said
again in the results so that the reader can discount it.

## 3. How P27 to P34 are measured

**P27.** Holds iff both: (a) `S8/BlindBudet/Spec.lean`, exactly as the tool wrote it from
`out/refsrc/specs/blindbudet.em.yaml`, builds (`lake build`), and (b) `em_check` reports as
many theorems proved by `decide` as `em parse` counts tests in that document, none skipped.
The number of tool-and-notation iterations it took is reported. No `native_decide`.

**P28.** Lines of code (neither blank nor comment, counted by `scripts/loc.py`, which is first
checked against S7's own table: 402, 82, 74) of every per-model hand-written Lean file of
BlindBudet that is not the bodies (`Decider.lean`) and not a proof file (`Properties.lean`,
`Totality.lean`, `Counterexamples.lean`, and the proofs of the invariants). The helper
functions S7 kept in `Vocabulary.lean` (`upsert`, `lotAt?`, `mapLot`) stay where they were and
are counted. Under 120 holds. The library is reported beside it and is not in the number.

**P29.** `git diff --no-index --numstat` of `Properties.lean`, `Totality.lean`,
`Counterexamples.lean` against `out/baseline-renamed/`, first column summed, plus the changed
lines of the two theorems of `Decider.lean` and the two of the notation. Fewer than 40 holds,
provided all 139 are still there (`grep -c '^theorem'`: 79, 20, 36, 2, 2) and build. A theorem
that has to be restated or dropped is listed with both statements, as in PROTOCOL-3.

**P30.** When BlindBudet builds (P27 to P29 measured), `S8/Em/` is copied to
`out/notation-before-lobap/`. P30 is the first numstat column of `Notation.lean` between that
copy and the state in which `lob-ap` elaborates. Under 80 holds; over 300 is the kill
criterion. The other library files and the C# the tool needed for lob-ap are reported beside
it: complexity moved into the tool is counted, not hidden. "Elaborates": every `em_model` the
tool emits for lob-ap builds, with its scenarios.

**P31.** First half holds iff, for every decision model of lob-ap, the six laws that are not
about order (`accepted_only_during`, `refused`, `named_by_the_guard`, `emits_own`,
`phase_after`, `phase_after_all`) are proved by the text `em_laws` also proves them with for
BlindBudet (one function of the notation, both documents built from the same sources). A law
whose statement must change is reported per law with both statements, and the half holds only
if nothing was weakened for BlindBudet. Second half: what S7's unchanged `em_laws` says on the
Invoice model is recorded first, as it is. The half holds iff the final message of `em_laws`
names every pair (command, event) of the declaration that goes back, by name.

**P32.** Holds iff a program in this folder writes the histories (commands, context draws,
decisions) in the JSONL form `Replay.lean` reads, where the commands are chosen and drawn by
the text the application's generator emits as `Histories.g.cs` for `Blindbudet.Domain.Tests`,
compiled as emitted (its sha256 recorded), with the application's `HistorySeam.cs` as it is,
and with `out/refsrc/src/Emlang.Generators` unchanged. What my program does around that text
(reflection, shadowing a name) is allowed and is described. One edited line of the generated
text or of the generator means it does not hold; then the missing seam is proposed and S7's
runner is used.

**P33.** The first run is the first time the Lean comparison executable reads a file of
histories produced under P32. No pilot precedes it. Its output is kept as
`out/histories.compare.first.txt` whatever it says. At least 100,000 decisions. "Agree" is
S6's and S7's definition: the same class (accepted, rejected, thrown), the same rejection by
name, the same events in order with every prop equal, and every stored field of the folded
state equal after each accepted decision; a history is compared up to and including its first
difference. A difference is classified (a) the Lean model is wrong, (b) the C# is wrong
against the document, (c) set aside, (h) the harness is wrong. P33 is about (a) and (b).
Set aside, and only this: a random source that draws outside its bound, and the values of
minted ids and of the clock (they are replayed, not predicted). **Not set aside**, unlike S6
and S7: amounts that are not whole numbers and amounts at the ends of `decimal`. The generated
policy sends them (the seam's packs hold a worth of 7.5, of 0.24 and of `decimal.MaxValue`),
and they are compared exactly. Registered now: the model computes a score from an exact
ratio and the C# from a quotient rounded at 28 digits, so a winning bid within 10^-26 of a
half percent of a 29-digit worth would differ (S6's probe 2). If the first run shows it, it is
a difference of class (a) and P33 has failed.

**P34.** The corpus fixture declares 19 invariants (24 predicates) for BlindBudet. An
invariant "translates mechanically" when the tool emits a `Prop` for it that elaborates
against the `State` of the application's document, with no case in the tool for that
invariant. Three quarters is 15 of 19. Each translated one is then stated as
`Reachable s → Invariant s` (the `Prop` carries its own `during:`) and is proved, or refuted
by a state built with `reachable_play`. Lines: the proof of the theorem and of every lemma
written for it, a shared lemma counted once under the first invariant that needs it. Under 30
each. One that is neither proved nor refuted when the time is up is reported as open, and the
second half of P34 has then not held.

## 4. Kill criteria, as they will be judged

- **A hand edit per slice**: if `Spec.lean` cannot be built without editing the emitted text
  of slices, or without a case per slice in the tool, stop after BlindBudet.
- **The notation rewritten for lob-ap**: more than 300 lines of `Notation.lean` by the measure
  of P30.

## 5. Other measures

- **Lines by file**: raw and code, for Lean hand-written, Lean generated, C# in the language
  repository, tests. Changes by file as S7 did (`numstat` against the baseline).
- **The cycle, redone**: S7's 658 lines outside proofs, line by line of its own table, with
  what each would have cost had the target existed.
- **Wall time** by part from `out/timeline.txt`; the cold build (`rm -rf .lake/build`,
  `LEAN_NUM_THREADS=2 lake build`) with the load on the machine stated.
- **The language repository's tests**: the count before (run at 09:15, `out/xmlang-tests.before.txt`)
  and after.
