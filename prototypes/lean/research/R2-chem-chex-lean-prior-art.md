Report of the chem/chex prior-art reader, dated 2026-12-19, read-only study.

# Lean 4 at ChronosHub: precedent for em/xm

Read-only study; I ran no builds or tests, so every build and test number below is quoted from READMEs and PRs. Paths are relative to these roots:

- **R** = `C:\code\GitHub\ragnarok` (`chex-lean/`, `brain/decisions/`)
- **F** = `C:\code\GitHub\factory-proofs`
- **E** = `C:\code\GitHub\em-dsl-schema` (shallow local clone, one commit; history read via `gh api`)
- **X** = `C:\code\GitHub\xmlang`

## 0. Bottom line

- Lean is used as a semantic model and checker beside chex. It has never been the notation, and it runs in no build and no CI.
- In 13 days the work produced about 45k lines of Lean for chex 0.2, all deleted, then 14.3k lines for chex 0.3 written in three days.
- What survived is small: typed language values, one soundness theorem of the form "empty findings implies property", a trust audit, and a drafter that is computed and measured, not proved correct.
- The most relevant result for em comes from factory-proofs experiment 4, which uses no Lean: examples fit a guard easily (91%) but almost never determine it (11.5%).

## 1. How Lean is used on chex

**Architecture** (`R/chex-lean/`, Lean `v4.36.0`, zero packages in `lake-manifest.json`):

- **A page is a Lean value.** `Chex3/Spec.lean:1-12`: "what the language cannot say cannot be drafted: a command has no rows, a way holds nothing, a condition is one of eight things and a source is one of fourteen". Keys the rules do not write yet stay untyped as `Tree`.
- **JSON in and out without Mathlib.** `Chex3/Wire.lean` (36 lines) imports core `Lean.Data.Json`. The model has its own `Tree` type whose maps keep key order (`Spec.lean:19-27`). The wire format encodes maps as `["o",[k,v],...]` and lists as `["a",...]` (`Wire.lean:4-10`, mirrored by `wire`/`unwire` in `spec.mjs`).
- **Reading and writing.** `Read.lean` is an `Except String` reader with path-prefixed errors, "used at the edge alone" (`Read.lean:3-8`); it relies on `partial def`. `Write.lean` gives `Page.tree`.
- **Four executables** (`lakefile.toml`): `chex3-spec` (read then write every page), `chex3-draft`, `chex3-check`, `chex-axioms`. Each is `main : List String → IO UInt32` taking `<in> <out>` JSON files.
- **Bun wrappers do all domain reading.** `spec.mjs` runs `lake build <exe>` via `spawnSync`. `check.mjs` imports chex's own TypeScript runtime (`../chex-core/runtime/*.ts`) to extract facts from the compiled app. `chem.mjs` (576 lines) shapes the chem and the briefs. The README is explicit that "the theorem is about those facts and not about how they are read" (`Chex3/README.md:546-547`).

**Proved.** PR 771 reports 309 theorems, all resting on `propext`, `Classical.choice` and `Quot.sound` only. The most important:

| Theorem | File:line | Statement |
|---|---|---|
| `check_nil` | `Chex3/Check.lean:164` | If `check a = []`: every page is reached, every way gives its target all required inputs, every command has what it needs, every row is read where it is |
| `reach_reached` | `Check.lean:152` | The fixpoint reachability function is sound against the inductive `Reached` |
| `Source.ofSegments_segments`, `segments_injective` | `Write.lean:66,70` | A well-named source path round-trips and is injective |
| `given_opens`, `given_all`, `written_typed` | `Give.lean:292,139,234` | A way that lacks nothing gives its page every required input from a sure source of the right type |
| `placed_command_can_be_sent`, `left_out_for_a_reason`, `outcomes_cover_the_brief`, `every_value_asked_or_typed` | `Placed.lean:683,692,665,533` | A placed command is sendable; an omission carries a stated reason; every brief item is tried once; no command value is dropped |
| `seat_unbeaten`, `seat_order_free`, `sits_by_principles_order_free` | `Seat.lean:187,251`; `Weigh.lean:370` | The chosen host view is undominated, and is the same under any permutation when no tie is reported |
| `readRows_order_free`, `rows_order_free`, `no_tie_iff_settled`, `list_is_no_record` | `Rows.lean:1218,1484,1181,878` | How views nest is independent of declaration order |
| `used_iff`, `used_by_itself` | `Parts.lean:151,177` | A part is used exactly when its inputs and rows are available, independent of other requests |
| `offered_where_sent` | `While.lean:189` | "A command is offered in no state its tests refuse it in" |
| `in_one_tab`, `in_a_column` | `Tabs.lean:200`; `Board.lean:126` | Every row lands in exactly one tab, or in some column |
| `passes_named_once`, `page_every_pass` | `Passes.lean:97,100` | The 36 passes have unique names (`by decide`); the page is their fold |
| `red_never_leads`, `one_good_click` | `Stands.lean:113`; `Worked.lean:116` | A destructive action is never primary; at most one lead action per state |
| `tidy_names`, `marked_names`, `headFirst_keeps` and similar | `Tidy.lean:70`, `Marked.lean:130`, `Together.lean:127` | Rewriting passes add, drop and rename nothing |

**Only computed or tested, not proved:**

- The whole-page JSON round trip is a bun test (`test/spec.test.mjs`: 40 pages, 31 parts). The only round-trip theorem covers source paths.
- That drafted pages pass the check is a test (`test/check3.test.mjs`).
- The drafter (`Draft.lean` plus 36 order-dependent passes), parity, and every JS reader are unproved.
- `ChexAxioms.lean:19-22` states the limit: the audit does not say "that a statement says what its words claim, and that the programs ... run as the definitions the theorems are of".

**The measure** (`Chex3/README.md:103-123`): a 0-100 similarity between a drafted page and the hand-written one, compared as chex's own build reads both.

- It is the mean of fifteen facets: eleven about content (views, commands, ways, layout, fields, weight, place, asked, when, order, tabs) plus `given`, `drawn`, `inside` and `exact`.
- Current values: 89.5 overall, 100 on which views and commands a page holds, 46.4 on `exact` (`F/README.md:97`; `Chex3/parity.csv` last line).
- Mutation tests hold the measure itself: every single change must lower it, and renaming must not.

**Trust audit** (`R/brain/decisions/k-lean-trust-audit.md:28-36`):

- The lakefile sets `autoImplicit=false`, `relaxedAutoImplicit=false`, `warn.sorry=true`, `warningAsError=true`.
- `ChexAxioms.lean` (169 lines, `import Lean`) loads the built environment, walks every declaration's constants and exits 1 on `sorryAx`, any declared axiom, or `native_decide` axioms.
- It is tested against two deliberately broken fixture libraries (`test/AuditFixture.lean:18`, `test/SorryFixture.lean:12`).
- It costs "13 seconds a run" (`:54`), and was taken from google-deepmind/formal-papers because nothing stopped a bad proof "from landing in a proof an agent wrote" (`:47`).

**"Lean changes nothing in chex"** (`k-lean-changes-nothing-in-chex.md:32`): "The pull request changes no file in `chex/`, `bifrost/` or `.claude/`". In practice:

- Lean is a side folder that no app, build or CI depends on.
- Faults found are listed, not mended (`:40`).
- A draft "need not agree with the page a person wrote: how often it does is counted and printed, and no test fails on it".
- The stated reason: "The team can be shown what Lean found in the app they know. A pull request that also mends it shows 900 changed lines of pages instead" (`:64-65`).

**Was Lean proposed as the notation?** No. The nearest things:

- App data written out as Lean source (`chex-lean/ChexApp/`, 17 exports) was tried and deleted on 7 Dec. It "took most of what was left of the Lean build, and had to be written again by 17 exports each time a page changed" (`k-lean-checks.md:53`). The replacing rule: "No value of any app is in a Lean source."
- "**Lean reads the YAML itself.** Not tried" (`k-lean-checks.md:74`).
- The vision is reference semantics: "Lean holds the one reference definition of the language and the shipped code is tested against it" (`k-lean-verdicts.md:15`).

Meanwhile the notation itself moved from YAML to JSON (section 4).

## 2. Principles, verdicts, findings, cost

- **K-lean-checks** (7 Dec, deprecated). One program reads the app as JSON; "A finding is the program's first output" (`:45`). It gave up app-specific theorems and "Proof by the kernel": most app checks already ran under `native_decide` (`:65`).
- **K-lean-drafter** (7 Dec, deprecated). The TypeScript drafter was deleted because two drafters "had to be held together by exports and checks, which took most of a build of about 20 minutes" (`:64-65`).
  - Goal: "design principles as axioms and a page's generation as a theorem" (`:66`).
  - Cost: "JavaScript hands over, and is not proved" (`:37`); about 0.1 s per draft, so tests went from 11 s to about 2 minutes (`:79`); and "A mistake in the model is now a mistake in every draft" (`:75`).
- **K-lean-findings-ledger** (7 Dec, deprecated). `findings.json` with statuses open, meant and postponed. Rules are "watched or enforced", so a new rule does not turn the build red (`:29-34`).
- **K-lean-principles-named** (8 Dec, deprecated; 841 lines). Each drafter choice is a named definition, "No principle is an axiom of Lean" (`:80`).
  - Three theorems on the set: `Design.ours_follows` (consistent), `Design.determined` (no choice left open), `Principle.independent` (none redundant). `drafters_agree` proves two conforming designs draft identically (`:92`).
  - Cost: "A principle cannot be added alone" (`:805`).
  - The record's own counts drift (62, 65, 53, 37). All of it was deleted on 17 Dec.
- **K-lean-verdicts** (10 Dec, deprecated). The TypeScript rule twins were deleted and the Lean model became the rule. But "What a page means is still read by this TypeScript, and nothing proves it" (`:32`), and "Reading a page in Lean is a larger step of its own" (`:71`).
- **K-lean-on-chex-03** (16-17 Dec, current). "chex 0.3 says in 51 keys what 0.2 said in 164" (`:22`). The model was rewritten because translating "would ... keep all 46,000 lines of the model of 0.2" (`:63`).

**What Lean found that the build did not:**

- The ledger at deletion (`R` commit `e8fa3947e`, `chex-lean/findings.json`) held 14 findings: 7 open, 1 postponed, 6 meant. Examples:
  - a card reading a field its view lacks;
  - a dialog box that starts with a value its option list does not offer (two forms);
  - two label slots naming non-existent fields;
  - a module view drawn nowhere;
  - a list laid out with a group-only layout.
- A design-system infinite redraw (`DsDetail`), exposed by a drafted page.
- In 0.3, of 43 seeded mistakes "its own build refuses most"; the check covers the rest (`Chex3/README.md:534-544`). The written app was clean. The drafts first drew 10 lines, then 24 more.
- Build gaps recorded along the way:
  - "24 sources on eight pages read nothing" (`:378`);
  - a `when` on a part is silently dropped (`:380`);
  - a `not` against the signed-in user "was let through by the build and left nothing out" (`:480`).

**Cost:**

- At `e8fa3947e` the folder held 343 `.lean` files and 59,226 lines, with 2,012 lines starting with `theorem`. Subtracting Chex3's 14.3k lines leaves about 45k for 0.2, matching the "46,000".
- 0.2 was built 5-16 Dec; 0.3 was built 16-18 Dec (94 of the PR's commits fall on those three days).
- PR 693: +20,034 lines, 106 files, 250 commits dated 9-18 Dec via the API, all agent-written in Claude Code sessions directed by Yuriy.
- `lake build` on this machine: 225 jobs in about 4.5 minutes (`F/README.md:92`). 192 bun tests.
- 0.2 drafter tests: about 30 minutes serial, 319 s in 8 groups, 43 s cached (0.2 README:495).

**Why "written again, not translated"** (`Chex3/README.md:60-76`): 0.2 was "a chain of about 90 passes over a page's JSON". 0.3 aims at "one question, answered once". Honest caveat: 36 order-dependent passes came back, and "the tests, not the measure alone, say whether a pass can go" (`:76`).

**Abandoned:** the TypeScript drafter, the app as Lean data, `native_decide` proofs of app facts ("the data is too large for the kernel", 0.2 README:625-626), the TypeScript rule twins, the ledger, the named principles with their three set theorems, and the whole 0.2 model. Lean in CI was declined ("i dont think we need ci now").

## 3. factory-proofs (`F`, started today, three commits 11:57-12:22)

1. **Groundedness** (`groundedness/ground.py`, 304 lines of Python). A least fixed point over `from` edges: a field is grounded if it is an origin or copies a grounded field.
   - Six models, 430 slices, 4,973 fields, 3,493 copied: 0 dangling, 0 ungrounded (`F/README.md:26-34`).
   - Side findings: "enters once" holds per hop, not per field (72.6% have one origin); `AcceptanceNoteWritten.v1` is read by nothing; 388 of 1,057 live event fields are copied by no view ("Many are folded by decision bodies, which the model cannot show").
2. **Ring counterexample** (`ring/ring.chem.json`). Four fields copy each other in a circle. The unchanged chem 7.1 validator with all 69 rules says `VALID, with 0 warning(s)` (`:53`). Each rule checks one hop; none checks that hops terminate.
3. **Lean soundness proof** (`lean/FactoryProofs/Grounded.lean`, 119 lines, no imports).
   - Proved: `reach_grounded` (:54), `ungrounded_nil` (:71), `ring_ungrounded` (:107, `by decide`), `ring_only_id_grounded` (:111), `ring_title_never_grounded` (:120).
   - Not proved: completeness. Not modelled: nested fields and multi-source views (`F/README.md:73`).
   - It has the same shape as `check_nil`: inductive Prop, Bool fixpoint, "empty implies property".
4. **Guards** (`guards/`, protocol registered in commit `a3e76ae` before any hook was read). Ragnarök release 48: 141 command slices, 922 tests, 593 refusal labels. The drafter uses 7 literal kinds over event history and command values, with rules of at most 2 literals.

   | Hypothesis | Predicted | Measured |
   |---|---|---|
   | H1: a refusal gets a rule that fits | at least 60% | 541/593 = 91.2% |
   | H2: exactly one smallest rule | at least 50% | 62/541 = 11.5% (median 5 candidates) |
   | H3: a hook refusal has an example in its slice | at least 95% | 318/395 = 80.5% |
   | H4: same facts as the hand-written guard | at least half | 18/51 |

   - Of 38 sampled guards with an example: "18 are drafted as written, 12 need one more example to be, and 8 need a larger vocabulary" (`guards/RESULTS.md:84`).
   - "A rule that fits can be absurd" (`:125`).
   - A second example already cuts fit from 94% to 65%: "the examples starting to do their work" (`:133`).
   - Leave-one-out: 13 of 133 correct.
   - Conclusion (`:131`): "It will not write most guards. It will say, for each refusal, which rules the examples still allow, and so which example is missing."

**The six findings** (`F/README.md:107-116`):

1. The validator accepts a ring.
2. One live event is read by nothing.
3. The Lean audit does not run on at least one Windows machine.
4. 19 hook refusals have no example anywhere in the model.
5. 43 commands refuse a caller without a user record and have no example for it.
6. 188 of 593 tested refusals are answered by shared rules the model has no place for.

**For em stratum 2:** tests bound a decide body from below but do not determine it. A drafter's useful output is the list of missing examples.

## 4. Recent changes in chem, chex, chrum

- **chem 5.0 to 5.6** (26 Oct to 8 Dec): transport moved out to chop; query requests; view reshaping; EVENT-005; clock and external bindings in tests; object paths and a `map` type.
- **chem 6.0** (written 9 Nov, merged 9 Dec): "chem is JSON" (`E/CHANGELOG.md:129`). No "Why" paragraph is recorded; the rationale is in issue #84 (6 Nov, still open):
  - "A large chem is slow to read, and JSON could read the same model about 20× faster", measured on EMC's 4.9 MB, 80k-line chem: 1.0 s and +165 MB as YAML against 0.03-0.11 s as JSON.
  - "The schema check is JSON Schema, so validation needs no YAML-to-JSON conversion."
  - Acknowledged costs: "**No comments.**" and "Harder to read and review".
  - Strict JSON also enabled duplicate-key refusal and a root `signature` over RFC 8785 JCS ("A signature in a trailing comment can't be written in JSON").
  - Comments move into the model: "What a reader needs belongs in the model, where tools see it" (`E/MIGRATION.md:138-139`).
- **chem 7.0** (13 Dec): tags typed on the event, because "events and their tags only accumulate, so nothing about a stored event may depend on a live slice".
- **chem 7.1** (18 Dec): views read views (VIEW-002 to 008), so a layered setting becomes one composite projection instead of "hand-written glue".
- **chrum** (10 Dec): chop renamed, JSON, version 3.
- **chex exists twice.**
  - `E/chex/SPEC.md` is draft 0.1, still YAML, and says "The essence taken from xmlang: judgment as data, never as geometry" (`:7`).
  - Ragnarök's running chex went from 0.2 (a folder of YAML, 164 keys) to 0.3 (one `app.json`, 51 keys, with a generated JSON Schema) on 15-17 Dec. Yuriy: "chex 3.0 can very well just be JSON, a single file".
  - Also new: chex-vanilla (15 Dec) and chex-core (17 Dec), two runtimes on one app.
- Ragnarök's own chem is still format 5 YAML (`F/README.md:28`).

**Implications for em/xm:**

- Both siblings left YAML for machine reasons (scale, schema gate, signing) and accepted the loss of comments. None of those pressures exists at em/xm size.
- chem hashes "the parsed model, never ... the text" (`E/SPEC.md:413` ff.), so verification attaches to the parsed model, not the notation.
- The Lean rewrite was triggered by the language shrinking, not by Lean. A Lean model is cheap to redo when it holds types and one function per question, and expensive when it mirrors an implementation.

## 5. Construct mappings and transfer

**chem and em**

| Construct | chem 7.1 | em dialect 1.1 |
|---|---|---|
| Unit | Slice with four patterns (command, query, automation, translation), versions, content hashes, signature | Slice with `a:`/`auto:` initiators; no versions or hashes |
| Events | Catalog with versions and typed tags | `e:` with props; props ending in `Id`/`Ids` are tags |
| Consistency (DCB) | Explicit `boundary: [{tags, events}]` | Derived: "Fold tests define the query" (`X/emlang-dialect.md:49`) |
| State | None in the model; the hook folds | `s:` decision model with props and a `phase` enum |
| Decision tests | Given events, when values, then events or one free-text `error` (`E/SPEC.md:1312`) | Given exactly one state (`:51`), then events or a named `x:` |
| Field lineage | Per-field `source` (user, system, generated, external, caller) and `from` | None; props are typed notes |
| Views | Reads, reshaping, scope reads, views reading views | `v:`, projection tests, `(@param)` |
| Guard language | None: "Expressions or picks in views" rejected (`E/SPEC.md:1390`); hooks hand-written | None; bodies in `Decider.Impl.cs` |
| Access, validation, hosting | `caller`, validation checks, chrum | Actor identity lint only |

**chex and xm**

| Construct | chex | xm 0.6.1 |
|---|---|---|
| Unit | Page (`at`, `for`, `places`), parts, tabs, groups | Surface (`for`, `during`, `compose`) |
| Geometry | 0.3 has `layout` and `at: title/status/header/footer/side/tab` (`R/chex-vanilla/docs/chex-0.3.md:86-87`); draft 0.1 claims none | Prohibited (`X/xmlang-spec.md:65`) |
| Data wiring | Explicit: 14 source kinds, `inputs`, `gives` | None; derived, plus `self:` |
| Conditions | `when`/`where` with 8 condition kinds | `when:` rejected; `during` phases |
| Salience, prominence, confirm, destructive | Yes (taken from xm) | Yes |
| Navigation | Ways, `on: {then}` | `then:` plus derived destination |
| Defaults | 0.1: "`screens` has no default" (`E/chex/SPEC.md:137`) | Normative Defaults table (`:286-316`) |

**Drafter versus Defaults.** The chex drafter is a function from chem plus a brief to a full page artifact, which is then compared with a hand-written page.

- A brief names the page's audience, inputs, views, ways, commands, parts and picks (`Placed.lean:166-195`). That is roughly an xm surface's `for` plus `compose`.
- xm's Defaults do the same derivation normatively at request time and write no artifact.
- `offered_where_sent` is xm's Enablement default (`X/xmlang-spec.md:312`).
- `command_needs_what_is_not_optional` (`Placed.lean:542`) parallels Required input (`:313`).

**Transfer verdicts**

| ChronosHub result | Verdict | Why |
|---|---|---|
| Typed spec with read/write, round trip held by test | With adaptation | Lean core has no YAML parser, so em/xm need a YAML-to-JSON step (the existing .NET parsers); the types are small |
| `check_nil` and `Grounded` pattern | With adaptation | Fits xm reachability, phase coverage and `then` persona match, and em's closed-model lints; same proof shape |
| Order-freedom theorems | With adaptation | xm's selection-within-a-cell default has tie-breaks ("then declaration order"); determinism of Defaults is the natural theorem |
| Trust audit (lakefile options, `ChexAxioms.lean`) | As is | Generic; but see the Windows failure |
| Groundedness of `from` | Not at all today | em has no per-field lineage |
| Guards experiment | With adaptation | em is better placed (given is a state, rejections are named, phase is an enum), but one example per rejection would under-determine in the same way |
| Named principles with three set theorems | With adaptation, not recommended | ChronosHub deleted it after nine days |
| Parity measure | Not at all | xm has no hand-written pages and no geometry to compare |
| App data as Lean source, `native_decide` on app facts | Not at all | Tried and abandoned there |

## 6. Practical Lean lessons for this machine

- **Toolchain.** elan is at `~/.elan/bin` and is not on PATH. No default toolchain is configured, so `lake` only works inside a folder with a `lean-toolchain` file (`leanprover/lean4:v4.36.0`). Call `~/.elan/bin/lake`.
- **Lakefile.** `lakefile.toml` with the four `[leanOptions]`, one `[[lean_lib]]` and one `[[lean_exe]]` per program. `warningAsError` means an unused variable or simp argument stops the build.
- **JSON.** Use `import Lean.Data.Json` and convert at once into your own tree. Programs take file arguments, not stdin.
- **Tactics** (occurrence counts in `Chex3/*.lean`): `simp` 436, `exact` 284, `rfl` 205, `cases` 139, `split` 105, `unfold` 102, `rcases` 46, `decide` 33, `omega` 12, `induction` 5. There is no `grind`, `aesop` or Mathlib, and no `native_decide` outside the audit fixture. Proofs are mostly `simp only [defs, List.mem_filter, ...] at h` followed by case splits over `List` and `Bool` functions.
- **Modelling style that made this work.** `Bool`-valued functions on `List`, with `String` names, `DecidableEq` and `deriving Repr`; `structure` with defaults; inductive Props only for reachability and groundedness.
- **Tests.** `bun test` in the Lean folder; wrappers use `spawnSync(..., { shell: process.platform === 'win32' })`.
- **Known problem.** `lake exe chex-axioms` fails here with "failed to read file" on a toolchain file that exists, "a different one on each run. Not investigated" (`F/README.md:99`). The non-ASCII user path is the suspect; the built `chex3-*.exe` binaries do exist.
- **Time.** A 119-line proof file took under 25 minutes of commit time. 14.3k lines with 309 theorems took three agent-days. A full build takes 4.5 minutes.

## 7. Where I am unsure

- I did not re-run any build, test or audit.
- The PR 693 commit list from the API starts on 9 Dec although the work began on 5 Dec; the earlier history was probably rebased.
- No decision record for chem's JSON move exists in the local clones (ADR-021 and ADR-023 are cited but absent); issue #84 is the only rationale I found.
- My line-start grep finds 306 theorems in `Chex3/*.lean` against the audit's 309; the difference is attributed or indented declarations.
- The `k-lean-*` decisions are Yuriy's; factory-proofs is the author's own and "none of them has been shown to them yet".
