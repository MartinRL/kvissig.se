---
title: "From Examples to Laws (field notes)"
description: "Running report of the build that followed the Lean investigation: the lifecycle declared, guards generated, random histories, invariants, and a Lean bench. Written as it happens, with an article in mind."
created: 2026-12-20
status: running log
language: en
series: practise-what-you-preach
---

# From Examples to Laws (field notes)

This is a log, not an article. It is written while the work runs, so that the article can be
cut from it afterwards: what was done in what order, what it cost, what was measured before and
after, what surprised, and which sentences might be worth keeping. Evidence is pointed at, not
repeated. Numbers carry their unit and their source.

Companion files: `DESIGN.md` (the decisions, normative for the builders), `../lean-for-xm-em.md`
(the investigation that led here, in Swedish), `../../../prototypes/lean/` (its evidence).

## The spine, as it looks today

Candidate arc for the article. It will change.

1. **A side question.** Could Lean replace the YAML, verify the specs, or be the generator?
   Six spikes, twenty predictions written down first, a red team. Mostly: no.
2. **The answer that was not about Lean.** A decide body that passes all 54 tests of an
   accounts-payable model pays a voided invoice. Another passes all 54 and can never submit
   anything. The specification's examples leave 85 choices open.
3. **The same hole, at home.** Three party games in production accepted "start" in any phase.
   A replayed POST rewound a running game. The linter rule that names those cells existed and
   was switched off, because it fired on every model.
4. **The diagnosis.** Examples say what can happen. They cannot say what must never happen.
   A specification with only examples is a language with tests and no type system.
5. **The repair, in the factory's own terms.** Declare the lifecycle; generate the guards.
   Then random histories, invariants with the predicate on the specification's side, and a
   proof assistant as the reviewer of last resort.
6. **What it cost and what it bought.** The ledger below.

Working titles: "From Examples to Laws"; "The Tests Said Yes"; "What Must Never Happen";
"A Specification With Tests and No Types".

## Ledger

Baseline is the tree on the morning of 2026-12-20, after the three defects were fixed by hand.
Later columns are filled in as steps land.

| Measure | Baseline | After step 1 | Source |
| --- | ---: | ---: | --- |
| Command-by-phase cells with no scenario, BlindBudet | 11 | closed: 28 cells, 7 taken, 21 refused, 0 undeclared | `em lint` before; `em matrix` after |
| Same, Mer eller Mindre | 15 | closed: 36 cells, 9 taken, 27 refused | same |
| Same, Tänk Till Tusen | 11 | closed: 28 cells, 7 taken, 21 refused | same |
| Same, accounts payable (`lob-ap`) | 117 (130 with the empty state) | closed: 168 cells, 22 taken, 146 refused, 0 undeclared; 50 key lines | same |
| Same, before the hand fix of 2026-12-20 (games) | 14, 17, 14 | | `../lean-for-xm-em.md` |
| Refused cells that had no guard at all in the code | 39 of 69 | 0 | builder's results K1 |
| Hand-written lines that test or set the phase, three deciders | 9 + 11 + 9 | 0 | `grep` on `Decider.Impl.cs` |
| `Decider.Impl.cs`, lines (BlindBudet, MEM, TTT) | 311, 556, 300 | 292, 533, 281 | `wc -l` |
| Generated `Decider.g.cs`, lines (same order) | 51, 61, 51 | 120, 148, 120 | emitted files |
| Lifecycle keys in the three specs | 0 | 58 | K1 |
| Rejection steps in the three specs | 51 | 31 | K1 |
| Scenarios changed to fit the declaration | | 0 of 140 | K1 |
| Generator, lines | 794 | 1,111 | `wc -l src/Emlang.Generators` |
| em specs, lines (BlindBudet, MEM, TTT) | 1,062, 1,440, 1,163 | 1,082, 1,462, 1,183 | `wc -l` |
| Tests in kvissig | 335 green | 472 green | `dotnet test`, real tree |
| Random-history probe, histories with nothing to report (of 10,000) | 1 | 7,577 | `prototypes/lean/edge-cases/fuzz.cs` |
| Linter rules, em / xm | 15 / 22 | 23 / 22 | reader's report R1; results A |
| Rules that check a property across more than one hop | 0 | 4 | same |
| Tests of the language repository | 100, of which 6 failing on Windows | 194 green | results A |

After step 1c (the deciders guard their own gates), measured in the real tree:

| Measure | After step 1 | After step 1c | Source |
| --- | ---: | ---: | --- |
| Random-history probe, histories with nothing to report (of 10,000) | 7,577 | 10,000 | `fuzz.cs`, unchanged |
| Probe: kinds of finding | 4 | 0 | same |
| Predicted inputs that throw (36-case probe, three games) | 18 | 2 | `prototypes/lean/edge-cases/predicted.cs` |
| Inputs accepted where no rule of the game allows it (same probe) | 12 | 0 | same |
| Rejections, three games | 40 | 57 | results K2 |
| Scenarios | 140 | 173 | same |
| Existing scenarios broken by a new gate | | 0 | same |
| `Decider.Impl.cs`, lines, three games | 1,106 | 1,209 | `wc -l` |
| Events whose phase is pinned by generated code | 0 | 18 of 27 | results K2 |
| Hand-written lines mapping a rejection to its text | 49 in three switches | 0 (57 labels in the experience documents) | same |
| Code health of the worst touched file | 9.47 | 10.0 | CodeScene gate |
| Tests in kvissig | 472 green | 549 green | `dotnet test`, real tree |

After steps 1b and 2a (one reader, typed specifications), and the three promises of the
experience language:

| Measure | Before | After | Source |
| --- | ---: | ---: | --- |
| Pieces of code that walk the Event Model's YAML | 4 | 1 | results E2, K4 |
| Generator, lines of C# | 1,216 | 972 | `wc -l`, real tree |
| Lint errors of the typed linter on the three specifications | 52 | 0 | `em lint` 0.9.2 |
| Annotations that were free text / types that lived only in comments | 20 / 29 | 0 / 0 | results E2 |
| Enums and records declared in `types:` | 0 | 6 and 24 | results K4 |
| Props with a range | 0 | 76 | same |
| Generated files that differ after the change | | 0 of 15 (5,731 lines) | same |
| Findings of typing in the 173 scenarios | | 0 | same |
| Places where annotation and code had drifted, this repository | 9 | 0, held by a test | same |
| Linter run by continuous integration | no | yes, by the compiler | same |
| HTTP cases that failed on the unchanged application (of 49 written first) | 31 | 0 | results K3 |
| `confirm: true` in the experience documents / acted on | 9 / 0 | 3 / 3 | same |
| Tests in kvissig | 549 green | 657 green | `dotnet test`, real tree |
| Tests of the language repository | 194 | 554 | results E2 |
| Linter rules, em | 23 | 35 | same |

Random histories, generated (step 3):

| Measure | Before | After | Source |
| --- | ---: | ---: | --- |
| Hand-written lines of history policy, per game | 130 (the comparison rig of 19 December, one game) | 0 | results K5 |
| Hand-written lines per game for the generated test (context and reference data) | | 22, 22, 26 | same |
| Generated history test, lines per game | 0 | 1,097, 1,164, 1,138 (761 of each the same text) | emitted files |
| Generator, lines of C# | 972 | 2,478 (762 of them the emitted harness text) | `wc -l`, real tree |
| Cells red on the first run / cells predicted red | | 6 / 6 | `results/K5-prediction.md`, stamped before the run |
| Defects behind them, fixed spec first | | 4 | results K5 |
| Planted mutations caught, of 22: scenarios / histories / histories alone / neither | | 18 / 15 / 0 / 4 | same |
| Of the 15: caught only by "this was never answered" | | 6 | same |
| Histories that reach the end of a game (of 400) | | 68.5%, 26.5%, 25.75% (the design predicted over 90%) | same |
| Cost per game, 500 histories | | 0.4, 0.45, 0.95 s | same |
| Predicted inputs that throw (36-case probe) | 2 | 0 | `predicted.cs`, real tree |
| Rejections / scenarios, three games | 57 / 173 | 58 / 175 | results K5 |
| Tests in kvissig | 657 green | 747 green | `dotnet test`, real tree |

The resolver in the application:

| Measure | Before | After | Source |
| --- | ---: | ---: | --- |
| The 57 situations: agree / pinned as the documented difference / findings | predicted 51 / 6 / 0 | 51 / 6 / 0 | results K6 |
| `xm lint` under the new version, per document: errors, warnings, info | 2, 10 to 13, 3 | 0, 2, 1 | `xm lint`, real tree |
| Lines changed per experience document to get there | | 5 | results K6 |
| Hand-written code that says who may send what | three switches, 12 arms; a 44-line file | 0 | same |
| Hand-written code that says who she is and where the game is | | 7 lines per game | same |
| The table of the resolver's answers, code lines | | 119 | same |
| Markup added so that a test can read a rendered screen | | 2 attributes, 10 lines in 5 files | same |
| One answer to "may she send this" | 4 to 6 ns | 82 to 98 ns | same, measured on a busy machine |
| Resolving all 12 situations of a game, once at startup | | about 1 ms | same |
| HTTP cases for the viewer who is nobody that failed on the unchanged application | 15 of 24 | 0, with 2 cases stopped and pinned | same |
| Tests in kvissig | 747 green | 842 green | `dotnet test`, real tree |

Invariants, and the slice as the type of a body (step 4):

| Measure | Before | After | Source |
| --- | ---: | ---: | --- |
| Sentences declared on the state (predicates), per game | 0 | 23 (35), 19 (29), 20 (29) | results K7 |
| Red on the first run / predicted red | | 5 / 5, from two causes | `results/K7-prediction.md`, stamped before the run |
| Checks of a state in a normal run, per game | 0 | about 200,000 | results K7 |
| The predicate emitter, lines | | 338 | same |
| Generated history test, lines per game | 1,097, 1,164, 1,138 | 1,463, 1,476, 1,450 | emitted files |
| The eight planted errors "only an invariant would catch": caught by a named sentence | 0 | 7 | same |
| New planted errors caught by the histories and by no scenario | 0 of 22 | 2 of 6 | same |
| Share of a run spent on invariants | | 32% to 42% | the harness's own split |
| Kinds of wrong answer from a body that do not compile | 0 | 3 | results K7, compiler errors shown |
| Rejections / scenarios, three games | 58 / 175 | 60 / 177 | same |
| Tests in kvissig | 877 green | 943 green | `dotnet test`, real tree |

Records and state generated from `types:` (step 2b):

| Measure | Before | After | Source |
| --- | ---: | ---: | --- |
| Hand-written declarations (enums, records, states, views) | 54 | 0 | results K9 |
| The nine hand-written files of the three games, lines | 1,539 | 1,035 | `wc -l` |
| The reflection test that held spec and code together, lines | 306 | 0 (13 text cases remain) | results K9 |
| Differences in the public surface of the three assemblies | | 4, each listed | same |
| Generated files that differ after the move to the newest library | | 0 of 27 (10,881 lines) | same |
| Tests in kvissig | 943 green | 972 green | `dotnet test`, real tree |

The language follow-ups and the owner's two rulings:

| Measure | Before | After | Source |
| --- | ---: | ---: | --- |
| Tests of the language repository | 647 | 886 | `dotnet test`, xmlang |
| Readers of a scenario value | 3 (linter, C# generator, Lean printer) | 1 | results X2, K10 |
| Clauses of the selection rule that name the viewer without a persona | 1 (for nine hours) | 0 | results X3 |
| Moments of a two-round game where the spectator is resolved to what the owner ruled, of 39 | 30 | 39 | same |
| `xm lint` warnings per experience document | 2 | 0 | `xm lint` 0.9.5, real tree |
| Rows of the conformance test: agree / pinned | 51 / 6 | 51 / 6, by a smaller difference | results K10 |
| Scenarios, three games | 177 | 171 | same |
| Tests in kvissig | 972 green | 995 green | `dotnet test`, real tree |

Predictions registered before the work they are about, across the investigation and this run:

| Round | Registered | Predictions | Held | Failed | The failures |
| --- | --- | ---: | ---: | ---: | --- |
| Lean, round one | 2026-12-19, `PROTOCOL.md` | 13 | 11 | 2 | Old lint rules rewritten in Lean would agree with the linter (they found two findings it hides); a new multi-hop property would find a defect (0 of 31) |
| Lean, round two | 2026-12-19, `PROTOCOL-2.md` | 7 | 6 | 1 | The comparison rig would be under 400 lines (705) |
| Lean, round three | 2026-12-20, `PROTOCOL-3.md` | 6 | 4 | 2 | All three refuted properties would become theorems (two did; the third named a deck with no lots); one maintenance cycle would cost under 250 + 400 lines (658 + 893) |
| Lean, round four | 2026-12-21, `PROTOCOL-4.md` | 8 | 4, and half of 2 more | 2, and half of 2 more | Hand-written lines outside bodies and proofs under 120 (127); a second document under 80 lines of notation (266); "the same proof text for both documents" (two laws needed a second text); every invariant proved from the old theorems in under 30 lines (13 of 19 needed 641 lines of new proof) |
| Design study, types and invariants | 2026-12-20, proposal 4.8 | "twelve throws, nothing else" | 12 of 12 | "nothing else" | Four more inputs threw, three for one reason: a deck with no rounds |
| Design study, experience language | 2026-12-20, proposal 6.1 and 3.5 | counts per lint rule on four documents; 23 differences becoming 9 | all | none | |

| The resolver in the application | 2026-12-20, results X1 sections 4 and 5 | 51 agree and 6 differ of 57; lint counts per document before and after | all | none | The finding was outside the 57 |
| Invariants | 2026-12-21, `results/K7-prediction.md` | five sentences red from two causes and nothing else; four side predictions | 8 | 1 | Invariants would add under 0.3 s a game (0.57 to 0.93 s) |
| Generated random histories | 2026-12-20, `results/K5-prediction.md` | six cells that would be red, nine side predictions | 13 | 2 | The share of histories reaching the end in one game (68.5% against a range of 35 to 60%); "under a second a game" on the first run (2.2 s in one game) |

## Log

### 2026-12-19: the investigation (summary; details in `../lean-for-xm-em.md`)

- **Set-up.** Three roles for Lean tested separately (notation, judge, factory). Predictions and
  kill criteria registered before anything was built. Six spikes, about 9,500 lines of Lean,
  no `sorry`. A red team with no part in the work attacked the draft verdict.
- **Score.** Twenty predictions, sixteen held, four failed. Two of the lead's stated priors were
  wrong in the interesting direction: the Lean notation was smaller and stricter than predicted,
  and the new multi-hop property found nothing in any document.
- **What the red team changed.** The first verdict rested on three party games. It forced a
  second round: an accounts-payable decider written in Lean first, and the Lean and C# deciders
  of one game run on the same 10,000 random histories (317,626 decisions, zero differences).
- **The finding that mattered.** Two bodies pass all 54 tests of the accounts-payable model.
  Seven invariants are proved for the careful one. Six of them are refuted for the permissive
  one by histories of two to four commands: a draft is scheduled for payment with no approval;
  a voided invoice is paid. A third body passes all 54 tests and cannot submit an invoice at
  all. A fourth forgets who created the invoice, and its creator approves it.
- **And at home.** Read with the question "does this hold for every input?", the three games'
  deciders were not total. Confirmed by running them: start accepted in any phase; a bid in the
  lobby threw; an unbounded guess overflowed after it had been accepted.
- **The rule that already knew.** `em-phase-transition-uncovered` names exactly those cells.
  It was suppressed in the project's lint configuration, because it fired on every model.

Lines that might survive:

- "No defect was found by a proof alone. What the proofs gave was certainty that there were no
  more of that kind."
- "The forty shared tests caught four of twelve planted errors. Both wrong rounding rules
  passed all forty."
- "The rule that named the bug was switched off because it was right too often."

### 2026-12-20, morning: decisions

The owner's answers: fix the defects; a persona may hold more than one role; no backward
compatibility, no packaging ceremony, think greenfield; and "go, the more the better".

- **Fixed by hand, spec first**: start refused outside the lobby (three games), a bid or a
  solution refused before the start (two games), the difference normalization made total.
  Eight scenarios added, six guards written. 335 tests green.
- **A reversal.** The first recommendation for invariants was "a name and prose, no predicate",
  out of deference to an earlier decision of the languages. Asked to ignore history, the answer
  changed: the predicate belongs in the specification, because an oracle written by the author
  of the body is no oracle. Scenarios have that property today (the tests are generated from
  the specification); invariants should have it too.
- **The principle.** Examples for what can happen, declarations for what must never happen.

### 2026-12-20: step 1, the lifecycle declared

Design in `DESIGN.md`. Two builders at once, one per repository, with the design text as the
only contract between them. The application's builder worked in a copy of the repository so
that its builds could not collide with anything.

**Application side, landed** (`results/K1-kvissig-lifecycle.md`). Verified in the real tree:
472 tests green, the code-health gate green, no hand-written line left that tests or sets the
phase.

- **Four keys, 58 of them.** Every one of the 23 commands says `during:` and `otherwise:`;
  9 events say `enters:`; each state says `absent:`. The shape is the same in all three games.
- **The generator writes the guards.** One dispatch per command over the position: absent,
  then the phase, then the hand-written body. Every enum member is an arm.

  ```csharp
  private static Result<AuctionEvent[]> GuardPlaceBid(AuctionState state, PlaceBid command, AuctionContext context) =>
      state.Phase switch
      {
          AuctionPhase.NotCreated => new Err(new AuctionNotFound()),
          AuctionPhase.Lobby => new Err(new AuctionNotStarted()),
          AuctionPhase.Started => DecidePlaceBid(state, command, context),
          AuctionPhase.Ended => new Err(new AuctionNotStarted()),
      };
  ```

- **The examples had been right about everything they showed.** The declaration agreed with
  all 140 existing scenarios; not one had to change. And 39 of the 69 cells it closes had no
  guard at all.
- **The code did not get smaller, it moved.** The three hand-written bodies lost 61 lines, the
  generated deciders grew by 225, and the specifications paid 58 keys and got back 20 rejection
  steps. After the move, the `x:` steps of a slice are exactly what its hand-written body may
  return.
- **Closing the lifecycle made the other holes easier to see.** The random-history probe went
  from 1 clean history in 10,000 to 7,577. The findings that remain got more frequent, not
  rarer: a stranger's bid from 12 histories to 493, an index taken from the command from 41 to
  1,208, "next" past the last lot from 9 to 722. A history now lives long enough to reach them.
- **A declaration is less forgiving about names than an `if` is.** `if (phase != Started)
  return NotStarted` reads fine in code. Written as a row of a matrix it says that an auction
  which has ended "has not started". The design gained a mapping from position to rejection the
  same evening.
- **Three seams, each tried and reverted.** A phase in the C# enum that the specification does
  not list: a compile error at every guard. A phase in the specification that the enum lacks: a
  compile error. A command with no `during:`: an `#error` naming the line of the specification.
- **The new rejection reached the user interface as a compile error** in the web shell's
  exhaustive switch before any test ran, at the price of half a code-health point for one line
  of Swedish. That switch is the next thing to go: rejection copy belongs with the labels.

**Language side, landed** (`results/A-xmlang-lifecycle.md`). Packed into the application's
local feed as 0.9.1; the application's specs lint clean under it and its 472 tests pass.

- **Nine rules, four of them the first that follow more than one hop.** A fold test whose
  events lead somewhere else than the phase it pins; a fold test no history can produce; a
  phase no walk from the empty state reaches; a phase with no way out.
- **The property the proof assistant said could not be stated is now a short walk.** On
  19 December the Lean spike concluded that "the phase each decision needs is the phase the
  history has reached" had no place to be written, because nothing said where an event leads.
  With `enters:` it is the rule `em-fold-unproducible`.
- **Two documents that linted clean on 19 December are refused by name.**

  ```
  ring.em.yaml:42:13: error: fold test "a guess gives a game" cannot be produced: at event 1 of 1,
  'GuessSubmitted' is written by 'SubmitGuess', which is not taken in 'absent' (during: present)
  [em-fold-unproducible]
  ```

  And the ring cannot be rescued by a declaration: say its one command is taken on the empty
  state too, and the linter asks for a scenario that shows it there.
- **Accounts payable: 50 key lines answered 130 cells.** In a document of 1,525 lines, with 54
  tests, 130 of the invoice's 160 command-by-position cells were declared by nothing. Fifty
  lines of `during:`, `otherwise:`, `enters:` and `absent:` answer all of them, and no scenario
  was added. The cells through which a body that passed every test paid a voided invoice now
  answer `InvoiceNotDraft` and `InvoiceNotScheduled`.
- **The declaration argued with the examples.** Two of the document's scenarios expected a
  rejection of the body on an invoice that does not exist. With the guard order fixed (absent,
  then phase, then body) that answer cannot occur; both scenarios had to move, and both moves
  change what the sentence is about.
- **A name cannot be two things.** A rejection the lifecycle returns may not also be returned
  by a body. That forced new vocabulary (`InvoiceNotScheduled` beside `NoPaymentsDue`).
- **Found on the way:** six of the linter's own tests failed on Windows and passed in CI on
  Linux (a line-ending difference made a text replacement do nothing), and one test asserted
  nothing, because the rule it ignored no longer existed. The reference sample, which failed
  its own linter with 10 errors, lints clean.

Lines that might survive:

- "Fifty lines answered a hundred and thirty questions that fifty-four tests had left to
  whoever wrote the body."
- "The declaration argued with the examples, and the examples lost twice."
- "One of them is refused by a declaration no author can write without also showing a history
  that begins."

Lines that might survive:

- "The examples had been right about everything they showed and silent about most of what
  could go wrong."
- "Closing the lifecycle did not hide the remaining holes. It let the histories live long
  enough to fall into them."
- "Written as a row of a matrix, the guard said that an auction which has ended has not
  started."

### 2026-12-20, night: step 1c, the deciders guard their own gates

`results/K2-gates-names-labels.md`. Verified in the real tree: 549 tests green, code health
10.0 on every touched file, the probe clean.

- **A prediction, run before anything was fixed.** The design study had registered which
  commands would still throw after step 1, with line numbers, and that nothing else would.
  The builder wrote a 36-case probe first. All twelve predicted throws occurred. The sentence
  that looked safest, "nothing else", was wrong: four more inputs threw, three of them for one
  reason, a deck with no rounds. Whoever reads a body for what can go wrong reads it with a
  plausible deck in mind.
- **Twelve inputs were accepted where no rule of the game allows them.** A bid on a lot that is
  not open yet. A solution for a round that has not started, and so has no deadline. "Next"
  before the round is finished. "End" before the first round is over. None of them throws, so
  none of them shows up as a crash; they were simply taken.
- **Fourteen gates, by name, spec first.** A command that names another round than the current
  one; "next" and "end" out of turn; an answer from someone who is not a player. Thirty-three
  scenarios added.
- **Not one existing scenario broke.** The builder expected the new gates to invalidate given
  states. All 140 had always given a state in which their command was the right one for the
  current round. The examples had been well-behaved in exactly the way a caller is not.
- **"Too late" has its name.** With the mapping, the last column of every matrix reads
  `AuctionAlreadyEnded` where it read `AuctionNotStarted`.
- **An event that does not say where it leads cannot move the phase.** Eighteen of the 27
  events are pinned by generated code to the phase before them.
- **Three exhaustive switches deleted, exhaustiveness kept, later.** The Swedish text of each
  rejection was an arm of a C# switch, checked by the compiler. It is now a label in the
  experience document: 57 labels, one lookup. A missing label used to stop the build; it now
  stops the start, and a test. Code health went up.
- **The probe reached 10,000 clean histories of 10,000 without a character of it changing.**
  It still sends a stranger's bid one time in ten. And it showed the other side of the same
  coin: a uniformly random command is now refused seven times in eight, so random histories
  need a policy to go deep. That is step 3.
- **The bodies grew back.** The lifecycle took 61 hand-written lines out; the gates put 103 in.
  Gates on data are stratum 2: the specification names them and shows examples, a person or an
  agent writes them.
- **Left on purpose, for types to settle:** two throws in one game, on reference data no pack
  of the catalog can hold (an empty deck; card values that overflow when subtracted). A range
  on the type is the place to say a deck has at least one round.
- **The ground moved under the builder.** It was told to work around the old linter, which
  refused labels on rejections declared only by the lifecycle. The new linter was packed while
  it worked. The workaround was built, measured and removed within the hour.

Lines that might survive:

- "The prediction was right about every throw it named and wrong about the sentence that
  looked safest: nothing else."
- "The examples had been well-behaved in exactly the way a caller is not."
- "A missing text used to stop the compiler and now stops the start."
- "None of them throws, so none of them shows up as a crash. They were simply taken."

### 2026-12-21, night: an id the context mints is new

`results/K11-fresh-ids.md`, the owner's third ruling. The deciders trust their context for
fresh ids, and the specs say so.

- **The generated test had been handing the deciders an input their own decision record said
  could not happen.** An id minted twice, one time in a hundred. For a day that disagreement
  cost a throw, a pinned test and one sentence that could not be said. The owner settled it in
  a line: an id the context mints is new.
- **The id source is a counter now, and the sentence is declared.** "Player ids are unique"
  stands in the three specs as the written form of that trust. It is exercised by every state
  an accepted decision leaves behind.
- **It earns its line.** A join that reuses an id the roster already holds breaks the
  sentence by name in 400 of 400 histories in each game. In one variant nothing else in the
  game's tests notices.
- **A scenario caught the first planted error by accident.** It gave a state that names no
  host id, so the mutant emitted the empty id. The second variant is the honest measure.
- **What the sentence is.** In a proof it would be the hypothesis. Here it is declared as the
  conclusion, and the test can no longer break the assumption: only a body can.

Checked in the real tree after the merge: 998 tests green in Debug and in Release, both
linters clean, both gates green, the two probes unchanged.

Lines that might survive:

- "An id the context mints is new: that is the whole contract of an id generator."
- "The test had been handing the deciders an input their own decision record said could not
  happen."

### 2026-12-21, night: the application on the language of the day after

`results/K10-application-on-0.9.4.md` (the end state is 0.9.5), ADR 031. The application moved
to the language as the follow-ups left it, with the owner's two rulings built in.

- **Two readers had agreed on every value, and one could simply be deleted.** The library's
  reading of a scenario value replaced the generator's own, 80 lines out. The three generated
  test files did not move by a byte across 177 scenarios.
- **A derived prop without a body no longer compiles.** The specification names its
  parameters, the generator declares it as a partial member of the state record, and the
  hand-written half implements it. The public surface of the assemblies is identical.
- **The ruling did not close what it was meant to close.** With the host as the sender of
  "next" and "end", the two lint warnings per document are gone and the exception in the web
  shell is deleted. But the conformance table still says 51 rows agree and 6 are pinned, the
  same six. Behind "the model says a processor sends it" stood a second, smaller disagreement
  that nobody could see while the first was in the way: the product hides one of two buttons
  where the specification says to draw it disabled with its reason.
- **The spectator agrees everywhere.** A viewer who is nobody is drawn what the resolver
  resolves at all 26 moments of a game, and nothing is pinned.
- **The history test got shallower, and says so.** A person's command is always in turn, so
  the host's "next" is sent all through a round and refused by its gate, five times as often
  as before. In one game 12% of the histories now reach the end, where 27% did. Every
  coverage assertion still holds, with less room.
- **Three sentences of the language builder's list were wrong**, and each was found by a red
  test or a scratch edit: a test said to "still work" was the one red test after the bump, a
  table said to be deletable whole was needed with no game in view, and `x?.Name.Should()`
  silently skips an assertion when `x` is null.

Checked in the real tree after the merge: 995 tests green, both linters clean under 0.9.5
(no warning left in any experience document), both gates green, the two probes unchanged.

Lines that might survive:

- "Behind the disagreement everyone knew about stood a smaller one nobody could see while the
  first was in the way."
- "The ruling was expected to be six lines of YAML. It was twelve lines and six bodies, and
  it left a read model dead that no linter would have reported."

### 2026-12-21, evening: a rule that lasted nine hours

`DESIGN.md`, "The owner's rulings", and `xmlang/rfcs/0001-evidence/X3-selection-for-nobody.md`.
The owner made two product decisions. The spec follows the product: the host, and only the
host, sends "next" and "end". And the round results are for everyone, so a viewer who has the
link and is no member keeps what she sees today.

- **The two decisions met a rule written that afternoon.** The rule said that a viewer who is
  nobody is advanced only by what nobody in particular causes. It had been added to keep a
  stranger off a screen that said "your bid is placed". With "next" as a person's act, she
  would sit on the last round's results while the table played on: 9 of 39 moments in three
  games.
- **The clause had never been the thing that protected her.** On the documents as they stood,
  the rule with the clause and the rule without it gave the same surface at every one of the
  39 moments. The document's own `for:` had done the work. Three remedies had been applied to
  one fault that morning; the first was enough, the second watches for the next one, and the
  third was dead weight that turned into a defect the moment a person took over an
  automation's job.
- **What remains is the rule everybody already had.** An event advances every viewer but a
  peer. Whoever has no part in the game follows the game. One sentence shorter in the
  specification, one condition shorter in the code, 39 of 39 moments.
- **"The host sends it" is not six lines.** The dialect demands that an event of a person's
  slice says who acted. The decision changed who is accountable for the event, so the event
  must say so: twelve lines of specification and six bodies.
- **A processor's todo list outlives its processor.** With the two automations gone, the read
  model they gated on is a view nobody composes and nothing reads, and the defaults then owe
  it to every viewer. No lint rule speaks.
- **The guard reports the innocent too.** The lint rule for "a surface that addresses its
  reader and is for nobody" now fires on the round results, where the marked row is one she
  need not have. It cannot tell "your bid is placed" from "your row, if you have one". That
  is in the copy, not in the model.

Checked by the lead: 886 tests green in the language repository.

Lines that might survive:

- "A rule written for one viewer lasted nine hours."
- "Whoever has no part in the game follows the game."
- "The fault was repaired at the wrong one of two filters."
- "The decision changed who is accountable for the event, and the event must say so."

### 2026-12-21: the language, the day after

`xmlang/rfcs/0001-evidence/X2-language-follow-ups.md`. Five builders had used the two
languages for a day and each came back with a short list. Twelve items, none larger than a
function. The language repository went from 647 tests to 792.

- **The longest job was deleting.** The linter and the Lean printer each had their own
  reading of what a value in a scenario is. Now the library has one, the two callers are 78
  and 60 lines shorter, and the printed bytes did not move.
- **The smallest rule took the most care.** A viewer who is nobody is moved only by what
  nobody in particular causes. One condition in one function. To show that nobody else was
  moved, 27 moments in three games were asked for the stranger and the full output for the
  two personas was compared byte for byte.
- **Two of the reports were wrong in a way only building could show.** A row said to be
  unexercisable was not. And a syntax the lead proposed cannot be written in YAML without
  quotes, for the same reason the language had chosen a comma a day earlier.
- **One fix reached further than its report.** Making a join form at a started game say
  "already started" also changed what an approver's inbox says about a draft invoice, in a
  document nobody had mentioned.
- **A rule of the design was reversed by its own amendment.** A step that names a lifecycle
  rejection was "allowed and adds nothing". Since the slice became the type of a body it adds
  a case to that type, so it is an error now, and 28 such steps left the accounts-payable
  document.

Checked by the lead: 792 tests green in the language repository, the owner's four files
untouched, the three game specifications lint clean under the new version.

Lines that might survive:

- "Twelve items, none larger than a function, and the longest job among them was deleting."
- "A viewer who is nobody is moved only by what nobody in particular causes."

### 2026-12-21: no declaration left to write

`results/K9-records-from-types.md`, ADR 030. The enums and records of `types:`, the state
record and the view records are generated. 54 hand-written declarations are gone, and the
nine hand-written files went from 1,539 lines to 1,035. The test that held spec and code
together by reflection, 306 lines, is deleted. The generator is on the newest library, and
all 27 generated files were byte-identical across that move.

- **It changed 504 hand-written lines and not one behaviour, and its first build compiled.**
  The equality had been earned one step earlier, by a conformance test whose only reward was
  to be deleted.
- **Generation does not make everything impossible.** A generated record has to be `partial`
  so that a derived member can sit beside it, and the same door admits a hand-written
  property the specification never declared. "Do the two texts agree" shrank to "does the
  hand-written half store anything": thirteen cases where there were twenty-three, and no
  reflection.
- **The one defect was in the toolchain, and the examples had hidden it.** The first enum
  case ever written as the default of a record field crashes the linter. No specification
  had needed one.
- **What a person still writes in the three games** is 2,345 lines in thirteen files and no
  declaration at all: the bodies of decide and evolve, 32 derived members, 23 projections,
  two CSV parsers, a validator, a solver and a puzzle generator.

Checked in the real tree after the merge: 972 tests green, both linters clean, both gates
green, the two probes unchanged.

Lines that might survive:

- "A conformance test whose only reward was to be deleted."
- "What a person still writes is no declaration at all."

### 2026-12-21: the bench, generated

`../../../prototypes/lean/s8-generated-bench/RESULTS.md`, under `PROTOCOL-4.md`: eight
predictions registered before any file existed. Four held, two failed, two split.

The day before, keeping one Lean model in step with one day of change had cost 658
hand-written lines outside proofs, most of them a copy of the specification. Now the language
has a second target. `em lean` prints an Event Model in the Lean notation, and Lean elaborates
what it prints.

- **The specification changed its whole type system, and 139 theorems did not notice.** The
  541-line Lean document of the game is generated from today's YAML and was never edited. The
  bodies were carried with 2 changed lines, the three proof files with none. A proof about a
  body depends on the body and on the vocabulary; when the vocabulary is elaborated from the
  document the application builds from, a change of the document reaches the proofs only
  where it changes what they are about.
- **Hand-written per model outside bodies and proofs: 127 lines, where it was 558.** The
  prediction said under 120 and failed by 7. What is left is the context and one line per
  fixture.
- **A model nobody had written a line of code for.** The same tool printed the
  accounts-payable document: two decision models, one without phases, a lifecycle that goes
  back on purpose, an event that picks its phase. Lean proved six laws about any code anyone
  could write for it, and then named the five places where its lifecycle goes back, the first
  as a theorem. Getting there cost 266 lines of notation against 80 predicted, and showed
  nine things the notation had quietly assumed because every document so far had been a game.
- **The application's own generated histories, replayed.** A recorder listened to the
  generated test of random histories without changing the generator. First run: 4,000
  histories, 414,745 decisions, zero differences between the Lean bodies and the running C#,
  decimals with 28 digits included.
- **Stating is free and proving is not.** Nineteen invariants written as sentences came out
  as nineteen Lean statements for nothing. Sixteen are now theorems about every reachable
  state and three are false, each refuted by a short game. Six followed from the old theorems
  in a few lines. The other thirteen cost 641 lines of new proof, and twice the proof had to
  go back and read the code it was about.
- **The three refutations are findings about the document.** Two are false because nothing in
  the specification says that a new id is new. The third is the game opened on an empty pack.
  The application's test of random histories met the same two causes the same morning, from
  the other side.
- **The cost to watch is the language's, not the model's.** Twice in two days the language
  grew, and twice the Lean notation paid about 400 lines. That is the price of a second
  implementation of the dialect's meaning, and the C# generator pays the same price.
- **The library needed no change to be the source of a second target.** The printer is 801
  lines. One thing it had to work out for itself is where two targets could drift silently:
  what a value in a scenario is. That reading now moves into the library.

The builder's verdict changed from the day before: yes, keep it, as a thing run when the
rules change, because a cycle now costs the bodies and nothing else. And for a decider about
money or authority, start from the invariants: write the sentence in the document and get
back either a theorem or a twelve-command game that breaks it.

Checked by the lead: the Lean project builds with no warning, no `sorry`, no `axiom`; the four
generated files are byte for byte what the tool writes; the language repository's 647 tests
pass.

Lines that might survive:

- "The statement is generated; the proof is not."
- "A change of the document reaches the proofs only where it changes what they are about."
- "Nine things the notation had quietly assumed because every document so far had been a
  game."
- "Write the sentence, and get back either a theorem or a twelve-command game that breaks
  it."

### 2026-12-21: sixty-two sentences

`results/K7-invariants.md`, ADR 028 and 029. The three specifications now say what must
always be true of a game: 23, 19 and 20 sentences on the state element, each a predicate in
the closed predicate language. The generator turns each into C# and the generated test checks
it after every accepted decision of every random history, about 200,000 checks a game.

- **The first run had little to tell; the writing had a lot.** Sixty-two sentences about three
  games that had only ever had examples, and every one was already true of the code except
  two. Both were predicted, and both are things no example shows: a game opened on nothing,
  which no scenario opens, and two players with one id, which no scenario mints.
- **A game opened on nothing can never end.** In two games it started, its current round was
  round 0 of an empty deck, and every command was refused for ever. The proof assistant had
  named the same state a day earlier as the hypothesis its theorem needed. Both games now
  refuse at open, spec first.
- **The work was finding out what is a property of a state at all.** The wrong winner needed
  no law over a decision, because the fold stores the winners. The rounding cannot be said
  without writing the body a second time. "Which rejection answers first" is not about a
  state however it is phrased.
- **"An invariant must have been exercised" turned out to be a rule of grammar.** "If resolved
  then this, and if not then that" is true of every state and exercised by none. The test
  refused it until it was written as two sentences. Three rows of the design study's corpus
  have that shape and lint clean.
- **The sentences earn their lines on the mutations, not on the green run.** Seven of the
  eight planted errors that "only an invariant would catch" are now caught by a sentence, by
  name. Two new ones pass all 177 scenarios and are caught by one sentence each: a tie
  revealed as "less", and a fold that forgets when the second round started. The day before,
  no planted error was the histories' alone.
- **What the language cannot say is now a list with the missing construct beside each row.**
  Arithmetic, two states, the events of one decision, anything about a string beyond equality.
- **The slice became the type of a body.** A decide body now returns a type that holds only
  the events and rejections of its own slice. A lifecycle rejection, another slice's
  rejection and another slice's event are compiler errors. The bodies got shorter by a
  wrapper: `return new LotNotResolved();`. The test that read the bodies as text is reduced
  to what a type cannot hold.

Not declared, and left to the owner with the evidence: "player ids are unique" (red in 3, 4
and 5 of 400 histories, because the test's id source repeats on purpose), and anything about
a blank name or a card below zero.

Lines that might survive:

- "Sixty-two sentences, and every one was already true of the code except the two the
  examples could never have shown."
- "The rule that an invariant must have been exercised turned out to be a rule of grammar."
- "A tie revealed as 'less' passed all 177 scenarios and was caught by one sentence nobody
  had written down before."

### 2026-12-21: the shipped screens, held to a function

`results/K6-resolver-in-the-application.md`, ADR 027. The resolver of the experience language
went into the application. A conformance test drives the real application over HTTP into each
of the 57 situations of the three games, reads the rendered fragment, asks the resolver the
same question, and compares. The hand-written answer to "who may send what" is gone; the
resolver's answer is computed once per document at startup.

- **The test found nothing.** 51 situations agree and 6 are pinned as the documented
  difference, exactly as predicted, on the first run. The six are the same two commands in
  each game: the Event Model gives "next" and "end" to a processor, and the product has the
  host press a button. The linter warns about exactly those.
- **The finding came from the fifty-eighth situation, the one no table listed.** For a viewer
  who is nobody, the function derived from the two documents answers, once somebody has bid,
  with a screen that says "Ditt bud är lagt ✓" (your bid is placed). That is the same kind of
  false sentence as the "Du är med!" this step set out to remove. The falsehood sat in a
  document: a waiting surface declared for nobody in particular.
- **The code did not get shorter.** 21 lines of "who may send what" became 21 lines of "who
  she is", plus 119 for the table, and one answer went from 5 nanoseconds to 90. What changed
  is where the rule lives. Removing one word from a YAML file now takes the bid form from the
  host, and a test says in how many rows.
- **The shipped screens gave up almost nothing to be held to a function.** Two data
  attributes, ten lines of markup.
- **Two sides that agree prove nothing when the script never reached the situation.** Each
  row also names the surface it expects to be on. The builder broke the application twice to
  see the test fail: removing one button turned 19 of 61 red, 12 of them only because the
  games could no longer be advanced.
- **The viewer who is nobody.** At a lobby she was drawn the player's lobby and told she had
  joined. Now she is sent to the join form. At a started or ended game that form is drawn
  disabled with the reason beneath it, where it used to be enabled and answer an error.
- **A defect met on the way, older than the run.** The host holds the player role, so the join
  form of her own game is hers. Submitted under another name it replaces her identity, and
  then nobody can start the game.

Stopped by rule and left for a decision: what a spectator sees while others answer and at the
round results.

**The follow-up, the same day** (`results/K8-stranger-and-double-join.md`, 877 tests green in
the real tree):

- **One line of YAML per game and no code.** The waiting surface now says who it is for. The
  resolver changed 10 of its 23 answers for the viewer who is nobody, and none for anybody
  else. The application already drew what the resolver now says, so the pinned difference
  became an agreement, held at 20 moments of a started game.
- **The linter printed the same lines before and after.** It was silent about a surface that
  tells its reader something about herself and is declared for nobody. That is a rule to add.
- **The host who locked her own game could not be fixed in a document.** Neither language can
  say "she is already in": a persona is a set of roles, and joining is how one gets them. So
  the web shell refuses, in 8 lines per game, something the resolver still renders. Twelve of
  fifteen new tests failed on the code as it stood: four players on two phones, and a start
  button that did nothing.
- **What was left over is a product question nobody had asked.** Is there such a thing as a
  spectator? At the round results the resolver keeps her on the card of the finished round;
  the application draws her the player's results. Three answers are written down with what
  each takes; the smallest is one deleted line per document.

Lines that might survive:

- "The stranger was fixed with one line of YAML. The host could not be: neither language can
  say she is already in."
- "Is there such a thing as a spectator?"
- "A derivation repeats its premises faithfully."
- "The code did not get shorter. The rule moved from three files into two documents."
- "The conformance test needed a third witness."

### 2026-12-21, morning: the test nobody wrote

`results/K5-random-histories.md`, ADR 026. Every test project now gets a second generated
file: a test of random histories of the game's decision model. It reads only what the
specification declares. The matrix says where a command is taken. The initiator says whose it
is. The slice says what a body may answer and emit. The types say how to draw a prop, and a
range on an event or on the state is a law that every decision is held to.

A person writes 22, 22 and 26 lines per game: the context and some reference data. Of the 130
lines of hand-written policy in the comparison rig of 19 December, none survives.

- **Everything it found had been predicted, by asking one question of the bodies.** What do
  the types allow that no catalog holds? Six cells were named before the first run, with the
  exception each would throw. Six were red, and nothing else. Behind them, four defects: a
  game opened on a pack with no card; a distance between two decimals that does not fit a
  decimal; two players holding one id; and a product computed in 32 bits.
- **The declaration had been true of every example and false of the arithmetic.** A reached
  value is declared `int (1..)`. Every number in that game is between 1 and 999. The first
  value the law saw outside its range was -196608: 65536 times 65536 is 0 in 32 bits, and a
  build that ended there was accepted.
- **On code a scenario already looks at, the scenarios are the stronger test.** Of 22 planted
  mutations the 175 scenarios catch 18 and the histories 15. Not one is caught by the
  histories alone. Their own contribution is the four defects: inputs no example gives.
- **Six of the fifteen were caught by noticing an absence.** A removed gate throws nothing and
  breaks no range. It just stops answering. "Every rejection the document names was answered
  at least once" is the only assertion that sees it. The design had that as a report; the
  builder made it an assertion after measuring that the rarest rejection came 44 times.
- **One planted error could not exist.** A fold that moves the phase where no `enters:` says
  so behaves exactly like the original, because the generated code pins the phase.
- **The design's prediction about depth was wrong in all three games.** It said nine histories
  in ten would reach the end of a game. Measured: 68.5%, 26.5%, 25.75%. The document says who
  may send a command, not how often it makes sense to, so four decisions in five are refused.
- **What only an invariant would catch is now a list.** A bid on a lot that is not the current
  one, a skipped lot, the wrong winner, and a game that can never end pass every generated
  assertion. That list is the case for the next step.

Left to the owner, each pinned by a test that states what happens today: a card with a value
below zero (one is in the live catalog); BlindBudet and Tänk Till Tusen opened on an empty
pack start and can never end; two players with one id; a blank name is accepted.

Checked in the real tree after the merge: 747 tests green, both linters clean, the code-health
gate green, the two independent probes unchanged or better (10,000 of 10,000 histories with
nothing to report; 0 of 36 predicted inputs throw, 2 before).

Lines that might survive:

- "The test nobody wrote ran correctly the first time it ran."
- "A removed gate throws nothing and breaks no range. It just stops answering."
- "The declaration had been true of every scenario for months and was false of the
  arithmetic."
- "The document says who may send a command, not how often it makes sense to."

### 2026-12-20 to 21: the proof assistant, one day later

`../../../prototypes/lean/s7-laws-in-lean/RESULTS.md`, under `PROTOCOL-3.md`: six predictions
registered before the Lean model was touched. Four held, two failed.

On 19 December the Lean model of one game refuted three properties and proved that exactly
three kinds of input make the C# throw. On 20 December the application changed under it. This
round brought the model in step, with the lifecycle declared in the Lean notation and its
guards generated by the Lean elaborator, as the C# generator does it.

- **"The phase never goes backward" is proved once, for any bodies, where no body exists.**
  Nine theorems about the declaration are generated by one line, `em_laws BlindBudet`: a
  command is accepted only in a position of its `during:`; elsewhere it answers the declared
  rejection and no body is asked; the phase after an event is the one it enters; after an
  accepted decision the position is the one before or a later one. They are stated for an
  arbitrary body and proved in a module the bodies do not reach. The next game costs one line.
- **And the proof showed what the declaration was missing.** Monotonicity does not follow from
  `during`, `enters` and the pinned phase alone. A body taken in `started` that may return any
  event of the model can emit the opening event, which enters `lobby`. The proof needs one more
  fact: a body emits only the events of its own slice. In the Lean notation that became the
  type of the body. In the C# tonight nothing stops it, and the linter's walks already assume
  it. One assertion in the generated test, or one type in the generated skeleton, closes it.
- **Thirteen of 75 theorems are false tonight, and they are the right thirteen.** Twelve
  recorded what the code did in a concrete game, and one listed the throw sites; each now has
  its negation proved. No general theorem broke. The results about scoring are untouched: 55
  theorems compiled byte for byte, one of them about a function that changed under it.
- **Two of the three refuted properties are theorems. The third failed, and named its
  hypothesis.** "Every bidder is a player" and "no winner means every bid was an overbid" hold
  for every reachable state. "The current lot is inside the deck" is refuted on a state the
  gates do not exclude: a game opened on a pack with no lots. Nothing throws there; every
  command is refused, and the auction can never end. The prediction failed (80% confidence).
- **No throw is reachable.** Where the model proved "exactly three kinds of input throw", it
  now proves "none", for every reachable state, command and context.
- **The first run of the comparison found nothing.** 10,000 histories, 328,630 decisions, zero
  differences between the Lean bodies as first written and the C# of that evening. Carrying
  six guards and four gates over by hand, with the C# open beside it, introduced no error. In
  the table of decisions per command per position, every acceptance now sits in the one cell
  where the command is taken; a day earlier acceptances were in 20 of the 28 cells.
- **A planted error disappeared.** The one mutation that survived 10,000 histories on
  19 December (two guards of the join command in the wrong order) can no longer be planted:
  one of the two guards is not in a body any more.
- **The cost of one maintenance cycle, and a failed prediction about it.** An hour of wall
  clock, a third of it waiting for builds. 658 changed or added lines outside proofs and 893 in
  proofs, where the lead had predicted under 250 and 400. The application's own change was 69
  lines of hand-written C# and 246 of specification. The bodies took five minutes and were
  right the first time; the lines went to mirroring the specification by hand and to the
  proofs about the gates, which are hand-written and so open the bodies.

The builder's verdict: not this model beside these games on every change. Three things are
worth keeping. The laws of the declaration, if the application's generator states them too.
The invariants the predicate language cannot say (they need an index into the deck). And the
comparison, as a tool run when a decider's rules change: it noticed 12 of 14 planted errors
where the 54 scenarios noticed 7.

Lines that might survive:

- "The declaration moved the position out of the proofs and left the data in."
- "The thirteen theorems that broke are the ones that recorded what the code did. They should
  break. They are the regression tests of the model."
- "Lean's contribution was to show which assertion is missing."
- "It holds for the bodies the Lean notation accepts, which are fewer than the bodies the C#
  generator accepts."

### 2026-12-20, late night: the default experience, written down as a function

`results/X1-xm-language.md`. The language repository: 633 tests green, where 554 were. The
application takes this version in the next step.

- **The package now contains what its README always claimed.** A resolver: from the Event
  Model, the Experience Model, a viewer, a position and the last advancing slice, to the
  surfaces that viewer is shown, with tiers, prominence, confirmation, enablement and
  destination. About 670 lines, where the Lean reference was 270: it did not have a declared
  position, a destination per phase, or a viewer who is nobody.
- **Three of its five arguments are facts neither model holds.** Who is asking, where the
  instance is, and what happened last. The Defaults table reads as a list of answers; writing
  it as a function forced "for whom, where, after what" into the signature.
- **A default that is only described can be generous. As a function it is caught the moment
  two of its rows are both true.** Two rows that each read well (a stranger may send what
  carries no identity; nobody loses a command to a `for:`) together handed a game's start
  button to anyone with the join link. Found while writing the function, before any test, and
  ruled.
- **Every prediction of the design study held.** What four new lint rules would report on four
  documents, down to a count of 50 props; and what one line of YAML would do to 57 situations:
  23 differences between the specification and the shipped application with one role per
  persona, 9 with `roles: [host, player]` on the host. The prediction was cheap because the
  specification had already been implemented once, in Lean, by someone who had to stop
  seventeen times and choose.
- **The smallest change did the most.** `role:` became `roles:`, a key the parser now refuses
  instead of ignoring, and 14 places where the product contradicted its own specification were
  gone without a line of the product being touched.
- **A wish recorded as inexpressible became the default.** The testbed's "after approve,
  advance to the next pending invoice" falls out of the destination rule once the Event Model
  says which phase an event enters.
- **Filling an empty cell with a surface that has nothing to do turns an empty cell into a
  waiting one.** The accounts-payable document went from 29 warnings to none, and to ten notes
  that a persona waits.

Lines that might survive:

- "A default that is only described can be generous."
- "Three of the function's five arguments are facts neither model holds."
- "Fourteen contradictions between the product and its own specification were gone without a
  line of the product being touched."

### 2026-12-20, late night: one reader, and the specifications typed

`results/K4-one-reader-typed-specs.md`. Verified in the real tree: 657 tests green, the three
specifications lint clean under the new linter (52 errors before), code health green.

- **The generator stopped reading YAML.** Its three readers, 566 lines, are deleted; it reads
  documents through the language's own library, shipped inside the analyzer. The generator got
  shorter (1,216 lines to 972) and stricter at once: 227 lines of its own lifecycle rules went,
  and it gained errors it never had, without a line written for them.
- **A specification that does not lint does not build.** Every lint error is a compiler error
  on the line of the specification file:

  ```
  specs\mer-eller-mindre.em.yaml(947,102): error EM0002: em-test-value-type: test "all directions
  in reveals the answer and deals the bonus": prop 'bonusPoints' of event 'DirectionScored' is
  `int (-10..0)`, and `-20` is outside the range (-10..0), which is a law on an event, a state
  or a view
  ```

  The continuous-integration job never ran the linter. It does now, because the compiler does.
- **The equality contract held on the first build.** Three readers replaced, 281 props
  retyped, and all 15 generated files, 5,731 lines, are byte-identical before and after.
- **Typing found nothing wrong in the 173 scenarios.** They had been compiled as C# for months;
  the C# compiler had been their type checker all along. What it found was in the places nobody
  compiled, the comments: three states with fewer props than the code folds, an index that
  starts at a value the document never mentioned, a deadline typed as always present two lines
  below prose that says it can be missing. Nine drifts in this repository; in none of them was
  the document right against the code.
- **The drifts are held closed by a test,** which compares every enum, record and state prop
  of `types:` with the hand-written C#, field for field, until the records are generated.
- **Eight numbers in the scenarios sit outside their declared range, and all eight are right.**
  Each is on a command, in a scenario that expects a rejection: a round count of 3, a bid of -5.
  A range on a command is the expected domain; on an event it is a law. Had it meant a law
  everywhere, these would have been eight false findings.
- **A law that passed the linter and every test, and was false.** The scoring formula implies
  that no card value is negative, so the range was declared. Then the builder checked the
  catalog the law is about: 3,955 cards, one with a negative value ("is the ice in a hockey rink
  colder or warmer than the water in a competition pool?", -6 and 27 degrees). The range was
  taken back. The linter checks the document against itself; the law was about a catalog it has
  never seen.
- **What types cannot say:** that a list is not empty. The empty deck stays an invariant or a
  refusal at open, for step 4.

Lines that might survive:

- "The C# compiler had been the type checker of the examples all along. What nobody compiled
  was the comments."
- "In none of the nine drifts was the document right against the code."
- "The law passed the linter and every test and was false of one card in 3,955."
- "The continuous-integration job never ran the linter. It does now, because the compiler does."

### 2026-12-20, night: three promises of the experience language, kept

`results/K3-confirm-disabled-senders.md`. Verified in the real tree: 610 tests green (549
before), code health 10.0 on every touched file.

- **Tests first, on the application as it stood.** 49 HTTP cases written before any change:
  31 failed. Among them: a stranger who knows only the join link starts the game; a player who
  is not the host starts it; either advances it.
- **How little stood between a stranger and somebody's game.** The antiforgery token looks
  like a lock, but the join page hands one to anybody who asks. The QR code the host holds up
  to the room was the whole credential. Until tonight the only thing that kept a guest from
  starting the game was that nobody drew her a button.
- **Keeping the `confirm` promise meant deleting two thirds of its uses.** Nine command items
  said `confirm: true`; nothing in the application had ever read the key. Three are kept and
  implemented with the platform's own confirmation, the copy a label in the experience
  document. Six were never judgments of the product and are gone.
- **Asking the decider was cheaper than not asking.** The start button with one player was
  hidden, by a rule written three times in presentation code beside the same rule in three
  deciders. It is now drawn disabled with the label of the rejection, because the decider was
  asked: a dry run that appends nothing, 21 nanoseconds on a state the render had already
  folded.
- **One place per game says who may send what**, by the command's name, failing closed, and a
  test holds it against every command the Event Model declares. It is written by hand tonight
  and shaped to be replaced by the resolver's answer.
- **A refused post answers 200 with the poster's own screen.** Any text for a 403 would be a
  label for a rejection the Event Model never declared, and the linter calls that an orphan.
- **The code-health gate, not the design, made the last move.** It flagged the start and next
  handlers as duplicates; removing the duplication is what made the endpoint send the very
  command the surface had drawn, and three hand-written "gears" that chose between next and
  end a second time went away.
- **Still false, on purpose:** "next" and "end" are sent by the host's button while the model
  gives them to a processor. And a stranger whose start is refused is answered "Du är med!":
  the lobby surface is drawn to anybody.

Lines that might survive:

- "The only thing that kept a guest from starting the game was that nobody drew her a button."
- "Keeping the promise meant deleting two thirds of its uses."
- "Nine keys stood in documents headed 'nothing here is invented', six of them invented."

### 2026-12-20, night: types and predicates, on the language side

`results/E2-types-invariants-language.md`. The language repository: 554 tests green, where
194 were. The application has not taken this version yet; its specs are converted in the next
step.

- **One reader.** Four pieces of code used to walk the same YAML (two in the library, two in
  the application's generator) and had drifted. Now one file in the library names the YAML
  parser, and a test fails if a second one does. The model that the experience language
  resolves against is, by construction, the one the lint rules ran on.
- **A closed type grammar** in place of free-text annotations: eight scalars, an optional
  numeric range, four shapes, named records and enums in a root `types:` section, defaults.
- **Typing the accounts-payable testbed found nothing wrong in its 78 examples and seven
  things wrong in its declarations.** One record name with two shapes. A record named inside
  another and defined nowhere. A due date typed as always present, in a document whose own
  rejection says it can be missing. One enum written four ways. The examples had been right
  all along; it was the vocabulary they were written in that nobody had been made to close.
- **The type system's first victim was a tool.** The formatter had been writing every list in
  a test as a single string and every null as the text `<nil>`. For as long as a value was
  free text there was no one to notice.
- **A predicate language of about 1,000 lines, a good part of it refusals.** The work was less
  in saying what a predicate may say than in answering, with a reason, what someone will reach
  for first:

  ```
  invariant "the current lot is in the deck" of 'Game': `lots[...]`: indexing and lookup are
  not in the predicate language: `x[i]` and `m[k]` are partial, and the first thing they do is
  throw on the states an invariant exists to catch (the index outside the list, the key that is
  not there). Enter the collection with a quantifier: `all l at i in lots where i ==
  currentLotIndex, ...`
  ```

  The documentation of those refusals failed its own test twice: the alternatives it offered
  did not type.
- **The prediction that needed defending held without a fight.** 49 invariants over three
  games, lists inside maps inside records, and not one needed arithmetic. 4 of them read a
  hand-written derived prop.
- **Designed for two emitters.** From one checked tree, a 70-line sketch gives
  `s.Lots.All(l => l.Bids.All(kv => s.Players.Any(q => q.PlayerId == kv.Key)))` and another
  gives `∀ l ∈ s.lots, ∀ kv ∈ l.bids, ∃ q ∈ s.players, q.playerId = kv.1`.
- **Before-numbers for the application's three specs:** 20 of 281 annotations were free text
  the grammar refuses, and 29 more name a type that exists only in a comment. 52 errors in all,
  and until the phase enum is readable the lifecycle rules cannot run, so the count hides what
  comes after.
- **Accounts payable, invariants declared: 3.** Of its 17 properties in the corpus, 5 follow
  from the lifecycle or the generated test, 5 are laws about one decision (not built), 2 need
  a past the state does not keep, 1 reads another model. The honest size of what a predicate
  over the state can say there is small.

Lines that might survive:

- "The examples had been right all along. It was the vocabulary they were written in that
  nobody had ever been made to close."
- "The type system's first victim was a tool."
- "Most of a small language is its refusals."

### 2026-12-20: types, histories and invariants, designed before they are built

A read-only design study (`proposals/types-and-invariants.md`, 1,277 lines, nothing built).

- **Free text had drifted.** 541 annotated props in the four documents, 59 distinct annotation
  texts, and 12 places where the annotation and the code it claims to be have parted. The
  specification lacks 8 state props, 3 defaults and 22 record definitions that the code has.
- **A corpus before a language.** 67 properties that somebody actually wanted to state, from
  the Lean spikes, the reader and the confirmed defects. 9 follow from the declared lifecycle
  with no predicate at all, 34 are predicates over the state, 13 are laws about one decision,
  3 need history. The predicate language is sized by the 34 and by nothing else: 32 are written
  in it in full. No arithmetic, no indexing, no lookup, so it is total.
- **A prediction registered before the build.** The first run of the generated histories will
  throw on an index taken from the command in all three games; once the invariants are
  declared, seven will be red, fifteen failures. "If the first run shows something else, that
  is a finding about this proposal."
- **The designer overruled the lead three times.** The defects left "on purpose, not reachable
  through the web shell" that morning cannot stand beside a generated test, which knows the
  decider and not the shell. The stated reason for putting the predicate in the specification
  was too strong: a derived prop is written by the author of the body, and 4 of 34 predicates
  read one. And an invariant that a run never exercises must fail the run.

Lines that might survive:

- "The quick way to green is to teach the generator not to send what breaks."
- "A generated test knows the decider and not the shell."
- "Aggregates and arithmetic in an invariant are the body, written a second time, with its own
  rounding."

### 2026-12-20: the experience language, designed on the new ground

A read-only design study (`proposals/xm-decisions.md`, 799 lines, nothing built). It ruled on
the seventeen points an independent implementation had found open in the prose, and three of
the nine that were genuinely open turned out to exist for one reason: the Event Model did not
say in which phases a command is taken or which phase it leads to. The declared lifecycle of
step 1 rules them.

- **The 23 situations** where the shipped code differed from the specification: 14 disappear
  when the host persona holds two roles, 3 when the start button is rendered disabled with its
  reason, and 6 remain. Those six are not a role problem. The model says a processor sends
  "next" and "end"; the product has the host press a button.
- **A finding outside the language:** the role clause governs what is drawn, and nothing
  governs what is sent. Any caller can post "start" or "next". Fixed as part of the build.
- **Six of nine confirmations are deleted, not implemented.** They sat in documents that claim
  to record the product as built, and the product never asked.

Lines that might survive:

- "'The Event Model alone determines the default experience' is false as a sentence about an
  experience and true as a sentence about a function. Two honest teams would have produced two
  default experiences from one Event Model."
- "The role clause was a rule about buttons."

## Open questions for the article

- Is "a language with tests and no type system" fair to example-based specification, or only
  to the way it is used here?
- How much of the accounts-payable result is an artefact of one author writing both bodies?
- Does the declared lifecycle survive a model whose phases are not a single enum?
- The generated histories caught 15 of 22 planted errors and the scenarios 18, none the
  histories' alone. Their yield was four defects outside every example. Is that a test worth
  1,500 lines of generator, or a one-time audit? The answer depends on what invariants add.
- The proof showed that "the phase never goes backward" needs the slice as the type of a
  body. Is the slice, not the command, the unit the languages should type?
- A maintenance cycle of the Lean model cost five lines for every line the application
  changed. Does generating the mirror bring that to the bodies and the proofs alone?

## Evidence index

| What | Where |
| --- | --- |
| The investigation, verdict per role | `docs/analysis/lean-for-xm-em.md` |
| Protocols, briefs, red team | `prototypes/lean/PROTOCOL.md`, `PROTOCOL-2.md`, `BRIEFS.md`, `REDTEAM.md` |
| The six spikes | `prototypes/lean/s1-em-check` to `s6-differential`, each with `RESULTS.md` |
| The defects, run against the real deciders | `prototypes/lean/edge-cases/` |
| Design decisions of this run | `docs/analysis/examples-to-laws/DESIGN.md` |
| The two design studies | `docs/analysis/examples-to-laws/proposals/` |
| Builders' results, one file per step, each ending in sentences for the article | `docs/analysis/examples-to-laws/results/` |
| Predictions stamped before a first run | `results/K5-prediction.md`; `prototypes/lean/PROTOCOL-3.md`, `PROTOCOL-4.md` |
| The seventh spike: the Lean model one day later | `prototypes/lean/s7-laws-in-lean/RESULTS.md`, `DEFINITION.md` |
| The eighth spike: the bench, generated | `prototypes/lean/s8-generated-bench/` |
| What Lean was worth, post by post (Swedish) | `docs/analysis/lean-retro.md` |
| The language builders' results after the run | `xmlang/rfcs/0001-evidence/X2-language-follow-ups.md`, `X3-selection-for-nobody.md` |
| Decision records of the run | `docs/adr/022` to `026` (and later) |
