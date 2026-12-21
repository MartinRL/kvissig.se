# Red team report on the lead's draft verdict

2026-12-19. I read every RESULTS, DEFINITION and MEASURE file, R1 to R3, `edge.cs` and `fuzz.cs`, and checked claims against `src/`, `specs/`, the xmlang repository, `ragnarok/chex-lean` and `factory-proofs`. I ran no build. Times are file modification times, local. Objections are ordered by how much they should change the verdict.

## Objections

### 1. The verdict is about three party games; the owner's target is filed under "where it would flip"

Severity: changes the verdict.

- `PROTOCOL.md:36-37`: "a result that holds only for the games is weak".
- S2 RESULTS section 1: "written for and run on BlindBudet only ... this one does". Its notation supports "exactly one decision model"; lob-ap declares two (`Supplier`, `Invoice`), so the notation cannot express the testbed.
- S3 has no lob-ap run. `edge.cs` and `fuzz.cs` cover BlindBudet and Mer eller Mindre only. No decide body for lob-ap exists anywhere (R1 section 7: "never rendered by a transformer").
- So items 1, 4 and 6, and the numbers 0.39, 0.72, 3.6 proof lines per body line and "eight unpinned behaviours", rest on one game.
- lob-ap is where the document judges found most: 20 of S4's 30 notes, and 117 uncovered command-by-phase cells (`s1-em-check/out/lob-ap.lint.txt`) against 14 to 17 per game. It also carries the rules where proof is said to beat sampling: `ExceedsApprovalLimit`, `CannotApproveOwnInvoice`, payment reversal (`lob-ap.em.yaml:566-625`).

"Money logic in a line-of-business decider" is the stated purpose of the languages, not an exotic flip condition.

Do: head items 1, 4 and 6 "for the games". Name the missing spike before saying "not the first thing to do": the lob-ap Invoice decider written in Lean first. No C# exists there, so objection (a), hand transcription, does not apply.

### 2. Item 4 rests on a probe that shows the weakness of its own recommendation, and omits the option the evidence points to

Severity: changes the verdict.

- `fuzz.cs` was written after S2 (18:49). Its invariants are S2's refuted candidates (`fuzz.cs:42-57`) and its generators are tuned to the known defects (a stranger one time in ten, amounts 996 and -1: `fuzz.cs:16`, `28-29`). It shows that random histories confirm known defects, not that they would have found them.
- Its output: 18,237 accepted decisions in 10,000 histories, 1.8 per history. 6,684 histories die on the empty state and none is clean. The lot index leaving the deck shows in 5 of 10,000, first at history 888. Its silence on scoring is thin evidence, and on a nine-phase invoice uniform commands would reach `paid` far more rarely.
- "(i) derivable from stratum 1 alone" is not shown. Prop types are free text (R1 section 1) and the probe hand-wrote every value generator.
- "(d) would close the transcription gap" is wrong as worded. Tests on the C# replace the Lean model; they tie it to nothing. What ties the two is running `Decider.lean` (it evaluates) and `Decide` on the same histories. That is the Cedar pattern in R3 (unverified) and the golden-file use the verdict itself accepts for xm in item 7. It was not considered.
- S2's author, who did the work, concludes: "The proofs, yes, beside the YAML and the C#" (section 10). The verdict overrules this without saying so. "A fraction of the cost" is unmeasured; S2 took under two hours (16:50 to 18:45).

Do: keep the order (matrix, then state-aware generated histories), add the Lean model as an offline oracle as a named third option, and report the S2 author's dissent.

### 3. The kill criterion for "Judge of documents" did not fire by its letter

Severity: changes the wording, and the claim of consistency.

The criterion reads "P2 fails and S4 finds nothing in any document". S4 found:

- in lob-ap, a surface whose comment says "rejected-for-approver / paid-for-non-clerk" and whose `during` lists `[voided, discarded]` (`lob-ap.xm.yaml:291-292`), with 14 empty persona and phase cells;
- six journey steps the journey's persona cannot perform;
- 13 views whose unlisted fields fall into `primary`;
- in all three kvissig pairs, a host to whom the model gives no answer command. This was classed "waits", not "stuck", by a definition whose author says she had already seen the case (`s4-xm-interp/DEFINITION.md:8-13`).

P2's instrument was also weak: S1's post hoc mutation run shows it accepts 41 of 85 swapped orders, approved-before-submitted among them.

The pattern is not bias toward the prior (the lead's prior on Judge was yes). It is one-directional: in Notation, Judge of documents and Judge of bodies the registered criteria came out for Lean or did not fire, and each verdict goes against Lean on grounds registered nowhere. The grounds may be good. They are judgment.

Do: write "criterion not met by its letter; rejected on cost", and say once that the registered criteria decided only the C# factory role.

### 4. "R1 found the same defects in minutes without Lean" is roughly true for BlindBudet, but not independent and not timed

Severity: changes the wording.

| S2 finding (section 5) | R1 section 4 |
| --- | --- |
| A stranger's bid | Item 6, same mechanism. S2 was handed it: "two facts I was asked to check rather than trust" |
| `AskNextLot` unguarded | Item 1 |
| Start on a started or ended auction | Item 2 |
| Unchecked lot index | Item 1, generic; the lobby path at index -1 is S2's and the lead's |
| `EndAuction` on the empty state | Item 1; also handed to S2 |
| Worth 0 or negative | Item 7, in part |
| A winner scoring 0 | Item 8, with the same example (996 of 1000) |
| `RevealLot` on the empty state throws; `JoinAuction` ignores the code; `OpenAuction` on a running auction | Not in R1 |

- Only the reader: everything in the other two games, including the one web-reachable defect outside BlindBudet that a run confirmed (the unbounded guess, MEM6).
- Only Lean: R1's conditional division by zero (item 7) proved dead on reachable states; `throws_iff` (exactly three kinds of input throw); the positive results as certainties.
- Neither was sure before a run: all of R1, which says so ("not from executing the deciders").

The briefs are not on disk, yet they carried a "candidate definition", a fifth document and two known defects. "In minutes" appears in no file. P7 held, but not independently.

Do: reword to "the reader found them first, and S2 was told two of them". Put the briefs in the folder.

### 5. The compiler analogy does not "break at stratum 2": the owner never extended it there, and one remedy contradicts a recorded position

Severity: changes the wording.

The owner's own text already says what the verdict presents as a discovery:

- `two-stage-sdd-rocket.md:85`: "The residual is one of many bodies that pass the same scenarios. The scenarios pin only what they assert", and "equality where the transformer is frozen, conformance where an agent writes against oracles".
- `code-as-build-artifact-research.md:109`: stratum 2 "is genuine design and no spec language will absorb it (that was MDA's fatal overreach)".

What the evidence contradicts is another sentence of that paragraph: review moves from "is this correct?" (the tests say). They do not say it: 14 to 17 empty cells per game, and a decider whose header reads "pure, total" (`Decider.Impl.cs:4`) and throws.

The remedies:

- "Un-suppress and fill the matrix" is already the owner's plan (`.emlang.yaml:6-7`; RFC emlang-0004 line 41). The same RFC's open objections 2 and 3 record why it stalls: it fires on every model, counts terminal phases, and has no promotion path. On lob-ap it means 117 scenarios. The new part is the evidence that empty cells hide behaviour.
- Remedy (iii), per-event phase effects, is a declared transition function. RFC emlang-0002 chose declaration by example and rejected declared forms: "Nothing about the query is declared outside the fold tests"; non-goals "A declared query" and "A `when:` predicate language"; open objection 4, a declared list "rejected for drift". A generated default-deny guard also puts behaviour into stratum 1. This is scope creep unless argued as an RFC against those lines.
- Remedy (ii), a named invariant with a hand-written predicate, fits the strata. It is a new element kind and needs an RFC.

Do: restate as "the stratum 2 oracles are thinner than the articles assume", and flag (iii) as conflicting with a recorded rejection.

### 6. Item 5 covers 39 percent of the generator

Severity: changes the wording.

- S3 ported 310 lines. `TestsEmitter`, `TestModel` and `EmlangTestsGenerator` (480 of 794 lines) were not ported. They emit `SpecTests.g.cs`: 1,053 of BlindBudet's 1,155 generated lines (R1 section 2).
- P9 as registered holds. "12 of 12" should read "12 of 12 attempted; the tests emitter was not attempted".
- S3 RESULTS says of the two-lanes duplicate that "the proof attempt is what showed it". Its own `MEASURE.md:51-53`, written before any Lean compiled, already states it. Reading found it. That supports the cross-cutting claim and should be corrected in S3.

### 7. Dafny is called "the direct competitor" on an unverified web survey

Severity: changes the wording.

- Nobody ran Dafny.
- R3's own facts cut both ways: the last stable release is v4.11.0 of August 2025, and the output uses `BigInteger` and `Dafny.ISequence` behind an adapter, in a codebase that requires records and `IReadOnlyList` and whose generator emits C# unions.
- The benchmark (82 against 27 percent) is contradicted locally: four spikes, about 5,700 lines of Lean, no `sorry`, all finished within two hours of registration.

Do: write "unknown; if proofs are wanted, spike both on the same decider".

### 8. The employer's precedent is stronger than "a side folder"

Severity: changes the wording.

The strongest honest case for more Lean:

- Agents now write it fast: here, and 14.3k lines with 309 theorems in three agent-days (R2 section 2).
- The notation result was strong.
- At the employer the checker and the drafter are Lean programs (`chex-lean/lakefile.toml`: `chex3-draft`, `chex3-check`). The TypeScript drafter and rule twins were deleted for them. The stated aim is "Lean holds the one reference definition of the language and the shipped code is tested against it" (`k-lean-verdicts.md:15`, `50-51`). For the owner's third question the precedent is a yes, offline.

What survives the evidence: offline only (CI was declined), 45k lines thrown away in 13 days, a small residue, and no route into .NET. "Never in the build" stands. "Occasional" understates it: a standing reference model beside the specification is the practice being cited.

### 9. The findings are real but small, and the verdict should say which matter

Severity: noted.

- None occurs in ordinary play.
- Restart needs a replayed POST to `/start`, which checks neither phase nor identity in all three games (`AuctionEndpoints.cs:146-153`, `GameEndpoints.cs:182-189`, `TankEndpoints.cs:137-144`). The game rewinds and no event is lost.
- A bid in the lobby is one 500 for its sender. The unbounded guess is a participant breaking her own game with a hand-made request. A winner scoring 0 is the documented formula.
- Worth fixing: phase guards on start and open, and a clamp on the guess.
- The larger result is positive and under-reported: for every reachable state, the scoring is right.

### 10. Protocol integrity otherwise holds

Severity: noted.

- `PROTOCOL.md` (16:47:55) precedes the first spike file (16:50:33). Both definition hashes match the files on disk (`2e54f9de`, `9e5c2325`).
- S4's definition (17:04:24) and resolver source (17:05:45) were written together, so "before the first build" is all it shows.
- S2 registered no definition, and two of P6's four properties got their hypotheses during proving.
- P1 held only as 0 = 0 in twelve cells and failed on the one document where a rule fires. Call it a failed prediction.
- S4's 23 of 57 differences were read off the C#, never executed.
- Item 7's "after the specification settles" is circular: S4's 17 decisions came from writing the definition.

## What survives

- The cross-cutting claim, more strongly than drafted. No defect in any document or body was found by a proof alone: S1 found none, S3's was known before proving, S2's headline was handed in, S4's came from writing the definition. Lean's distinct yield was certainty.
- No Lean in the build of the .NET application, no change of notation now, no move of the generator off Roslyn.
- The xm runtime does not implement its own Defaults table, and the tooling drift list is right. I checked `README.md:36`, `ci.yml`, the early return in `XmLinter.cs` and `AuctionSurfaces.cs:64-76`.
- Not surviving as written: "the kill criterion fires" in item 2; "closes the transcription gap" and "derivable from stratum 1 alone" in item 4; "the analogy breaks"; "Dafny is the direct competitor"; and the absence of "for the games".
