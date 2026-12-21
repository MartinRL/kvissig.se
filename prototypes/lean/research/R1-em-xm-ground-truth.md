Report of the em/xm ground-truth reader, dated 2026-12-19, read-only study.

# Ground truth on em/xm as they stand (read-only; nothing modified or committed)

Path prefixes: **X** = `C:\code\GitHub\xmlang`, **K** = `C:\code\GitHub\kvissig.se`, **A** = `C:\code\GitHub\MartinRL.github.io\articles`, **C** = `C:\code\GitHub\chronograph\content`.

## 0. Doc/code drift to know first

- **`X\emlang-dialect.md` is stale against its own linter.** It lists `orphan-exception`, `em-legacy-trigger`, `err:`/`exception:`, `trg:`/`trigger:` (lines 23-30, 69, 79). The code has `orphan-rejection`, no legacy rule, `rej`/`rejection`, `t`/`translator` (`X\src\emlang\Emlang\Linting\Linter.cs:30-47`, `EmAst.cs:91-101`).
- **kvissig's generator still keys the old aliases.** `K\src\Emlang.Generators\CodeGen\SpecModel.cs:60-67` and `TestModel.cs:81-88` know `exception`/`err`, not `rejection`/`rej`; only `x:` is common. This is an open item on `K\BOARD.md`.
- **The xmlang repo contains no interpreter.** `X\README.md:36` says the Xmlang package has one, but `X\src\xmlang\Xmlang` holds only `XmParser`, `XmModel`, `XmLinter`. `X\src\samples\RequestSample` has seven files and no Razor; `Web\Program.cs` parses the xm and prints a surface count.
- **No approval tests on rendered output exist in kvissig.** `C\the-screens-left-the-repo.md:171` and `X\README.md:59-60` claim them; grep finds no Verify usage in `K\src`. Verify snapshots exist only in `X\tests\Xmlang.Tests` (parser shapes, lint reports, spec example blocks).
- **CI does not lint.** `K\.github\workflows\ci.yml` runs `dotnet test` and the CodeHealth gate only. `xm lint` runs at web startup (errors only); `em lint` is manual.

## 1. Principles in the author's words

| Principle | Quote | Where |
|---|---|---|
| Equality contract | "part one's contract was equality, the artifact is exactly `f(spec, transformer)`, byte-identical on every regeneration" | `C\the-screens-left-the-repo.md:180` |
| Conformance contract | "the rendered output is never pinned, it need only stay within what the spec authorizes, as judged by the four oracles" | same line; summary at :253 |
| Conformance also covers agent-written bodies | "equality where the transformer is frozen, conformance where an agent writes against oracles, and only the equality side leaves git" | `A\two-stage-sdd-rocket.md` (para "One question follows naturally", about line 79) |
| Three strata | "Stratum 1, deterministic projection… make it a true build artifact"; "Stratum 2, constrained design… agent-generated, committed"; "Stratum 3, interpretation (no code at all)" | `A\code-as-build-artifact-research.md:107-111`; applied in `K\docs\analysis\code-as-build-artifact.md:13-17` |
| Opt-out doctrine | "the design opts *out*. Whole surfaces, handed back to hand-written Razor… a named boundary *beside* the derivation" | `C\…:219`; also `K\docs\adr\019-xm-runtime-interpreter.md:35-38` ("never new spec syntax") |
| Geometry prohibition | "Coordinates, dimensions, grids, containers, and breakpoints are NOT expressible… future versions MUST NOT add one" | `X\xmlang-spec.md:65-74` |
| One-way dependency | "The Event Model MUST NOT reference the Experience Model" | `X\xmlang-spec.md:46-53` |
| Judgment as data | "an Experience Model records judgment as data, never as geometry" | `X\xmlang-spec.md:67` |
| Defaults | "the Event Model alone determines the default experience, and each Experience Model entry replaces one informal artifact" | `X\xmlang-spec.md:318`; table 288-316 |

**Why YAML:** I found no passage arguing for it. It is inherited from upstream emlang (`X\xmlang-spec.md:21`, "MUST be a valid YAML file"). The nearest statements are:
- "YAML in git, generator owned in-house" (`A\code-as-build-artifact-research.md:45`).
- "The syntax is local; the semantics are mainstream" (`A\two-stage-sdd-rocket.md`, "What it costs").
- A forward-looking admission that the hand-written linter rules "should become declarative definitions that a generic engine evaluates" (`C\…:249`).

Types in specs are free-text prop strings with parenthesized-note conventions; they are not a type system.

**"Two-pass" in code:** it is a metaphor (`A\two-stage-sdd-rocket.md:89`), not a two-pass generator.
- Pass 1 is two independent single-pass `IIncrementalGenerator`s (`K\src\Emlang.Generators\EmlangRecordsGenerator.cs:50-66`, `EmlangTestsGenerator.cs:12-26`). They emit records, unions, the two switches and `private static partial` declarations (`CodeGen\DeciderEmitter.cs:33-51`), plus tests.
- Pass 2 is the hand-written partial bodies in `Decider.Impl.cs`, checked by csc (CS8795 when one is missing).
- Each emitter re-parses the YAML; there is no shared symbol table.

## 2. Specified versus hand-written, measured

Generated line counts come from invoking today's built `Emlang.Generators.dll` in memory against the three specs. Test classification is by a PyYAML census.

| | Blindbudet | MerEllerMindre | TankTillTusen |
|---|---|---|---|
| em spec lines | 1026 | 1417 | 1126 |
| Slices (with command / without) | 16 (7/9) | 20 (9/11) | 16 (7/9) |
| Commands / events / rejections / views / states | 7 / 8 / 9 / 8 / 1 | 9 / 11 / 16 / 10 / 1 | 7 / 8 / 10 / 8 / 1 |
| Initiators (actor / automation) | 4 / 3 | 5 / 4 | 4 / 3 |
| Tests total | 40 | 49 | 43 |
| Decision tests (success / rejection) | 13 / 12 | 12 / 19 | 14 / 14 |
| Fold / projection tests | 5 / 10 | 5 / 13 | 5 / 10 |
| Generated Commands / Events / Errors / Decider (.g.cs lines) | 16 / 17 / 18 / 51 | 18 / 20 / 25 / 61 | 16 / 17 / 19 / 51 |
| Generated `SpecTests.g.cs` lines | 1053 | 1209 | 1121 |
| `Decider.Impl.cs` lines | 301 | 547 (about 170 are `QuestionSelection`) | 290 |
| Other committed domain residue: State / Projections / content | 95 / 138 / 193 | 129 / 202 / 234 (+71) | 111 / 137 / 248 |
| xm spec lines / surfaces | 261 / 8 | 299 / 10 | 258 / 8 |
| `*Surfaces.cs` lines | 267 | 360 | 287 |

The generator itself is 794 lines. The state record's shape is not generated: `s:` props are inert for emission, and `State.cs` is hand-written (redteam R11 calls this "dual specification", `X\rfcs\emlang-evidence\redteam.md:29`).

What the bodies hold that the spec does not determine:
- Scoring arithmetic and rounding.
- Guard precedence: the spec lists rejections per slice with no order.
- Sampling and selection.
- All of `Evolve` (which state field each event writes).
- Derived predicates (`AllBidsIn`, `TotalScore`, `DeadlinePassed`).
- Context wiring.

Typical residue:

```csharp
// K\src\Blindbudet.Domain\Decider.Impl.cs:214-218
var winnerProfit = winnerIds.Count == 0 ? 0 : winningBid == trueWorth ? 10
  : (int)Math.Round((trueWorth - winningBid) / trueWorth * 100m, MidpointRounding.AwayFromZero);
// K\src\MerEllerMindre.Domain\Decider.Impl.cs:267-269
mx <= 0 ? (byte)0 : (byte)Math.Min(100m, Math.Round(value / mx * 100, MidpointRounding.AwayFromZero));
// K\src\TankTillTusen.Domain\Decider.Impl.cs:214-218
reached is { } value ? (value == target ? -10 : Math.Min(Math.Abs(value - target), 100)) : 100;
// Blindbudet :106-108 (selection keyed on a slug substring)
command.PackId.Contains("mini") ? SampleLots(pack.Lots, MiniAuctionSize, context.NextRandom) : pack.Lots;
// Blindbudet :171-175 (guard order as a comment-documented decision)
if (state.Lots[command.LotIndex].Resolved) return new Err(new LotAlreadyResolved());
if (state.Lots[command.LotIndex].Bids.ContainsKey(command.PlayerId)) return new Err(new AlreadyBid());
```

## 3. Lint rule inventory

Classes: (a) local shape, (b) reference integrity at fixed depth, (c) coverage over a finite product, (d) multi-hop or graph property.

**em: 15 rules implemented** (`Linter.cs:30-47`). The doc lists a sixteenth, `em-legacy-trigger` (info), which is not implemented. Upstream's `test-missing-command` is deliberately not implemented.

| Rule | Severity | Class |
|---|---|---|
| `command-without-event`, `orphan-rejection`, `slice-missing-event`, `em-initiator-after-command`, `em-param-note-malformed`, `em-given-todo` | warning | a |
| `em-given-not-one-state`, `em-fold-shape` | error | a |
| `em-actor-identity`, `em-then-outside-query`, `em-fold-untagged-event`, `em-state-without-fold`, `em-state-phase-without-fold` | error | b |
| `em-phase-transition-uncovered` (command × phase), `em-view-prop-untraced` (view prop × projection test) | warning | c |
| none | | d |

The two coverage rules are suppressed in kvissig (`K\.emlang.yaml:4-9`). Unsuppressed they fire 14/17/14 and 8/10/7 (Blindbudet / MerEllerMindre / TankTillTusen); the terminal phase `ended` has no scenario for any command in any game.

**xm: all 22 rule ids in `X\xmlang-spec.md:349-372` are emitted by `XmLinter.cs`.**

| Class | Rules |
|---|---|
| a | `xm-version-missing` (warning), `xm-confirm-not-boolean` (error), `xm-surface-without-view` (error), `xm-confirm-habituation` (warning), `xm-label-grammar` (error) |
| b, one hop | `xm-dangling-ref`, `xm-unknown-persona`, `xm-orphan-label`, `xm-self-field-missing`, `xm-unknown-phase`, `xm-ambiguous-phase`, `xm-label-arg-missing`, `xm-then-persona-mismatch` (all error); `xm-unknown-role`, `xm-surface-shadows-view` (warning); `xm-screen-lane-view` (info) |
| b, two-hop joins of fixed depth | `xm-command-trigger-mismatch`, `xm-origin-mismatch` (warning); `xm-then-restates-default`, `xm-command-phase-mismatch` (info) |
| c | `xm-phase-uncovered` (warning), `xm-cell-ambiguous` (info, pairwise) |
| d | none |

Spec MUSTs with no rule:
- Unknown root, surface or persona keys (the parser ignores them by design).
- Exactly one of `v:`/`c:` per compose item.
- The `prominence` enum.
- Non-empty `journeys.slices`.
- Name collisions across merged documents.
- Multi-document files (the parser reads `Documents[0]`).
- DTCG conformance of tokens.

**The entire Defaults table has no implementation in the xmlang repo** (entry surface, destination, selection within a cell, enablement, required input, links).

**Multi-hop questions, answered from the code:**

- **Are a fold test's `given` events constrained to be producible by the document's decision tests? No.**
  - The linter reduces a fold's `given` to a set of event-type names (`Linter.cs:91-94`); order, multiplicity and prop values are unread.
  - Only the reverse direction exists (`em-then-outside-query`, :231-234).
  - My census shows that in all three games the folded and emitted type sets coincide, but that is an accident of authorship, not enforced.
- **Is "every state has a fold test that produces it" (`X\README.md:74`) checked? Only by name and phase value.**
  - `em-state-without-fold` asks whether any fold targets that state name (:236); `em-state-phase-without-fold` asks whether some fold pins that phase string (:240).
  - A decision test's given state is built as `Initial with { props }` (`TestsEmitter.cs`, `EmitGiven`). The rest of its props (players, bids, indices) need not come from any fold, so tests can run on unreachable states.
  - Redteam R5 says the name-level reference "pins nothing" (`redteam.md:17`).
- **Is every phase reachable? Not checked.** "Phase-level reachability" in RFC emlang-0002 §3 (`X\rfcs\emlang-0002-decider-profile.md:281`) means "some fold pins the value". Nothing links the event that enters a phase to a decision that emits it.
- **Can a persona be stuck in a phase with no command? Not checked.**
  - `xm-phase-uncovered` returns early if any surface lacks `during` (`XmLinter.cs:205`). All three kvissig specs have a during-less `Katalog` surface, so the rule is vacuous on the whole workbench.
  - There is no per-persona or per-cell exit check.
- **Append condition** (`emlang-dialect.md:50`): prose only; no rule and no runtime check.
- **Selector co-domain:** hand-enumerated in a test (`K\src\MerEllerMindre.Web.Tests\AuctionEndpointsTests.cs:265-273`). The RFC evidence calls this "a wish for the model to know reachability" (`X\rfcs\0001-evidence\p1-residue.md:82`).

## 4. Candidate theorems about the bodies

Existing approximations:
- 132 example spec tests.
- An architecture test that greps for the text `throw ` (`K\src\Blindbudet.Domain.Tests\BlindbudetArchitectureTests.cs:51-59`).
- Small example suites: `QuestionSelectionTests` (5), `SamplingTests` (1), `SolutionValidatorTests` (8), `SolverTests` (7, three seeded).
- No property-based testing library is referenced.

Arithmetic and LINQ exception behaviour below was checked against .NET `System.Decimal` and `Enumerable` in PowerShell, not by running the game assemblies.

**All three games**

1. **Totality of `Decide`** is claimed ("pure, total", `Decider.Impl.cs:4`) and is false on some inputs.
   - `EndAuction`/`EndGame` on a state with no players calls `Max`/`Min` on an empty sequence, which throws `InvalidOperationException` (Blindbudet :248, MerEllerMindre :325, TankTillTusen :240). `Initial` is such a state; no guard or rejection is declared.
   - Command-supplied indices are unchecked: Blindbudet :171 and :184, TankTillTusen :161 and :186, MerEllerMindre :205 and :273.
   - `AskNext*` has no guard and emits index + 1 unconditionally (Blindbudet :236-239, MerEllerMindre :314-317, TankTillTusen :228-231). The `HasNext` check lives only in the web shell (`K\src\MerEllerMindre.Web\Infrastructure\AuctionApplicationService.cs:81-86`).
2. **Phase monotonicity (lobby → started → ended) is false at the decider level.**
   - `Start*` guards only `NotCreated` and fewer than two players (Blindbudet :148-158, MerEllerMindre :171-182, TankTillTusen :143-153). It succeeds from `Started` or `Ended`, and `Evolve` then resets the phase to `Started` and the index to 0.
   - `End*` has no phase guard. No spec scenario covers either case.
3. **Decide/evolve coherence** should hold: the `TotalScore` carried on each scored event equals `Fold(...).TotalScore(player)` after applying the emitted events (Blindbudet :228-230 with `State.cs:91-94`). It relies on the already-resolved guard. Tests pin single examples.
4. **Winner set:** non-empty iff there are players, and every winner sits at the extreme total (max for Blindbudet, min for the other two).
5. **Roster:** names unique (join guard), exactly one host, players fixed after start. Id uniqueness depends on the injected `NewGuid`.

**Blindbudet**

6. **An overbid never wins** holds (:197-212). The converse, "a valid player bid implies a winner", is false: `PlaceBid` has no membership guard (:161-180, unlike MerEllerMindre :192). A non-player's higher valid bid sets `winningBid` (:207) while `winnerIds` filters on `Players` (:208-211), giving no winners and a non-zero `PricePaid`.
7. **Profit in [0,100], never negative** (decimal, round away from zero, cast to int) holds only if bids are non-negative.
   - That is enforced in `Decide` (:166), not in `Evolve` or the type.
   - With `trueWorth = 0` and a negative bid in state, :218 divides by zero (`DivideByZeroException`).
   - The lot parser does not require `trueWorth > 0`.
8. **Scoring shape:** an exact bid scores a flat 10, but a winning bid within 0.5% under worth scores 0 (996 of 1000 gives 0). So "winner profit > 0" is false, and profit is discontinuous at exactness.
9. **`SampleLots`** returns a duplicate-free sub-list of size min(count, pool) only if `next(n)` lies in [0, n) (:116-128).

**MerEllerMindre**

10. **`roundScore` in [-10,100]**, bonus in {-10, 0}, difference points in [0,100] (:223, :295-297).
11. **`NormalizeDifference` is not total.**
    - `value / mx * 100` overflows decimal for large guesses (1e27 / 0.5 × 100 throws `OverflowException`).
    - `SubmitDifference` rejects only negative guesses (:254), and the endpoint parses an unbounded decimal (`K\src\MerEllerMindre.Web\GameEndpoints.cs:236`; I saw no clamp at the parse site and did not read the whole handler).
    - If nothing clamps, `ScoreDifference` throws on a reachable state and the round can never be scored.
    - A negative value in state makes the `(byte)` cast throw.
12. **Non-positive values:** if both card values are ≤ 0, `mx <= 0` normalises everything to 0, so every guess scores the same. Mixed-sign cards clamp at 100. The parser does not constrain sign.
13. **Direction tie** resolves to `Mer` (:212).
14. **`PickBalanced`** should return a subset of the pool of size `count`; the result can be short if the pool contains record-equal duplicates (`_seen` is a `HashSet<Question>`, :447 and :487). `Apportion` sums to `count`.

**TankTillTusen**

15. **`roundScore` in {-10} ∪ [1,100]**; a non-submitter scores exactly 100 (:214-218, int arithmetic).
16. **Validator soundness** (`K\src\TankTillTusen.Domain\Puzzles.cs:56-93`): each operand used at most once, all intermediates positive. `Add`/`Mul` are unchecked int; they are safe for the fixed pool (largest product 937,500,000), but `Puzzle.Numbers` is not constrained by type.
17. **A stored solution that replays to null** silently scores 100 (:198-218); the "already validated" comment is an unproved invariant.
18. **`PuzzleGenerator.Generate`** is `while (true)`, terminating "with probability 1" (`Puzzles.cs:206-209`), so it is not total for an arbitrary `nextRandom`.
19. **`SubmitSolution`** has no phase, current-round or membership guard: a round with null `StartedAt` never trips the deadline (:171), so submissions to unstarted rounds are accepted.

## 5. Switching-cost inventory

| Consumer | Reads | If Lean is the source of truth | If Lean emits YAML |
|---|---|---|---|
| Roslyn generator (6 csproj, `AdditionalFiles` + `EmlangPrefix`; filter on `.em.yaml`, `EmlangRecordsGenerator.cs:20`) | Own YamlDotNet parsers on netstandard2.0 inside csc | Cannot run Lean inside the compiler; needs a pre-build step or a rewrite | Unchanged, if the emitted YAML keeps key order (record parameter and switch-arm order follow YAML order), emoji slice keys and bare-word fixture names |
| `Fixtures.cs` seam (bare words resolve to `Fixtures.*`, ADR 017) | Spec test values | Needs an equivalent symbolic-reference notion | Unchanged |
| `XmCatalog` runtime (`K\src\MerEllerMindre.Web\Xm\XmCatalog.cs:22-41`; specs copied by `MerEllerMindre.Web.csproj:20-22`) | Both YAMLs at boot via NuGet Xmlang 0.6.1 | New loader, or Lean in the Docker build | Unchanged; YAML must exist at publish |
| `em` (parse, lint, fmt) and `xm` (lint) CLIs | YAML text; `em` uses the line-aware `EmAst` | Rules re-hosted or made redundant | Unchanged, but lint line numbers point into a derived file |
| Go `emlang` for diagram and fmt (`K\specs\CLAUDE.md:28-33`) | Upstream grammar | No change | No change |
| Architecture tests (`K\src\MerEllerMindre.Domain.Tests\ArchitectureTests.cs:152-168`) | File naming under `specs\` | Edit | Unchanged |
| Frozen spec fixtures (`K\src\Emlang.Generators.Tests\Fixture.cs`); xmlang snapshot and spec-example tests; the `lob-ap` testbed | YAML | Regenerate | Unchanged |
| Authoring instructions (`K\specs\CLAUDE.md`, 355 lines; `K\CLAUDE.md`; `K\.claude\constitution.md`; ralph prompt) | YAML cheat-sheets | Rewrite | Add "edit Lean, not YAML" |
| NuGet API (`EmParser.Parse(string)`, `XmParser.Parse(string)`, `XmLinter.Lint(XmSpec, EmSpec)`, `Linter.Lint(EmDocument)`) | YAML text in; records out | `XmLinter` is parser-independent (takes records); em `Linter` is tied to the YAML AST | Unchanged |
| Published positions ("Two YAML-based DSLs", `X\README.md:3`; "MUST be a valid YAML file", `xmlang-spec.md:21`) | — | Spec and articles change | Unchanged |

Facts that bear on the cost:
- **The dialect is already a hard fork.** "upstream tools do not read dialect files and no export is offered" (`emlang-dialect.md:11`). The Go tools reject `s:` as an unknown key (`X\rfcs\emlang-evidence\compat.md` §1), so no external ecosystem consumes these files, and Go `diagram`/`fmt` presumably fail on the dialect specs (I did not run them).
- **There are four em parsers plus one xm parser**, each with its own kind table: `EmAst`, `EmParser`, `SpecModel`, `TestModel`, `XmParser`. They have already drifted (§0).
- **A further YAML consumer is planned:** a Blazor generator for CritterStackHelpDesk reading both specs as `AdditionalFiles` (`X\rfcs\xmlang-0002-frontend-architecture.md:118`).

## 6. What the xm "interpreter" is today

It lives entirely in kvissig.

- **Load and lint:** `XmCatalog` parses both specs at startup and throws on any lint error. The `EmSpec` it loads is used only for that lint; nothing else reads the `*Model` properties.
- **Surface selection is hand-written per game:** `{Auction,Game,Tank}Surfaces.Select(state, Guid? viewer) → string` (`K\src\MerEllerMindre.Web\Presentation\AuctionSurfaces.cs:21-37`, `GameSurfaces.cs:23-43`). It is not derived from em or xm.
- **Materialisation:** `{…}Surfaces.Screen(XmSpec xm, <Game>RenderContext c) → XmScreenModel` (`AuctionSurfaces.cs:39`). It is public, static and pure; the context is `(State, Viewer, Token, JoinUrl, …)`.
- **Abstract surface type:** `XmScreenModel(XmSurface Surface, IReadOnlyDictionary<string, Field> Fields, IReadOnlyList<CommandModel> Commands, Token, Heading?, Sub?, Footer?, PollPath?, …)` (`Xm\RenderModel.cs`), over a closed `Field` hierarchy: `TextField`, `RosterField`, `TableField`, `BarsField`, `QrField`, `StepsField` (`Xm\Fields.cs`).
- **Rendering:** `Components\Xm\SurfaceRenderer.razor:91-97` walks `Surface.Compose` by tier and looks fields up in the bag.

**Is there a callable pure function before Razor? Yes: `Screen(...)`.** Caveats for a differential test:
- It takes domain state, not em.
- The model carries CSS idiom strings, routes, the poll path and Swedish copy literals.
- Its collections have reference equality, so a diff needs serialisation.
- It lives in a net11 web assembly.

**Defaults are not derived at runtime.** `CommandDefaultPage.razor` is a hand-parameterised form, and the opt-out surfaces bypass the interpreter (`GameEndpoints.cs:269-273`, `TankEndpoints.cs:206-208`).

**Tests:**
- HTTP characterisation tests on semantic HTML markers (`AuctionEndpointsTests`, `GameEndpointsTests`, `TankEndpointsTests`).
- Two selector unit tests.
- `XmTokenTests`.
- `GameSurfacesLogoTests`.

## 7. RFC evidence, uncommitted diffs, boards

- **Uncommitted diffs in X** (4 files) are pure de-identification: ChronosHub references become the `lob-ap` domain and IBM Carbon in `rfcs\xmlang-0002-frontend-architecture.md`, `rfcs\0001-evidence\design-first-PROTOCOL.md` and `rfcs\emlang-evidence\PLAN.md`. `BOARD.md` drops three items. Nothing concerns verification or notation.
- **No mention of Lean, TLA+, Alloy, proofs, model checking or executable semantics** anywhere in the RFCs or specs, and no stated plan to leave YAML.
- Nearest relevant material:
  - Redteam R5 and R11, cited above.
  - `emlang-0004-lints.md` open objection 8: "nothing in it is enforceable".
  - `p2-senseA.md` row D4: the selection default "calls the decider, which every transformer has", so the xm Defaults presuppose an executable decider.
  - A planned mechanical conformance oracle, `xm check <manifest>` (`xmlang-0002-frontend-architecture.md:78`).
  - `SYNTHESIS.md:78`: the line-of-business testbed was "never rendered by a transformer".
  - RFC headers still read "accepted, not yet implemented" although the lints are implemented.
- **Open on `X\BOARD.md`:**
  - Design-first protocol kill numbers.
  - Run the design-first experiment.
  - `RequestSample` `time-off.em.yaml` fails `em lint` with 10 errors (the reference sample violates the dialect).
  - xm workshop format, deferred.
- **Open on `K\BOARD.md` and relevant here:** the `err`/`exception` → `rej`/`rejection` alias follow-up, and a coverage metric.

## Where I am unsure

- Generated line counts assume today's built generator DLL matches source (sources are dated 2026-09-14; the DLL was built 2026-12-19).
- The falsifying inputs in §4 come from code reading plus .NET semantics checks, not from executing the deciders.
- Whether web endpoints clamp difference guesses or bid sizes beyond the parse site is unverified.
