# What each team member was told

Written by the lead on 2026-12-19, after the red team asked for the briefs to be on disk
(`REDTEAM.md`, objection 4). This is a summary, not the briefs word for word: the full texts are in
the session transcript. It lists everything a member was handed that could bear on a prediction.

## Round one

Every spike was given the same rules (those of `PROTOCOL.md`), the toolchain facts of this machine,
and the instruction to read `PROTOCOL.md` first and to report a failed prediction as a result.

| Member | Asked to do | Handed in the brief, beyond pointers to files |
| --- | --- | --- |
| R1, reader of em and xm | Read-only: the principles in the author's words, what is specified against hand-written, the lint rules classified, candidate theorems about the bodies, the cost of leaving YAML, what the xm interpreter is | The lead's hunch that no rule checks a multi-hop property, with three examples (a fold test's event list producible, every phase reachable, a persona stuck) |
| R2, reader of chem and chex | Read-only: how Lean is used at the employer, what was proved, verdicts, recent changes, a mapping to em and xm | Nothing beyond file locations |
| R3, web survey | Capabilities, routes into .NET, precedents, agent-written Lean, alternatives | The list of alternatives to compare (Dafny, F*, FsCheck, TLA+, Quint, Alloy, P) |
| S1, em checks in Lean | Three existing rules rewritten; one new multi-hop property with a soundness proof; five documents | **Two candidate definitions of the property (weak and strong), written by the lead.** **A fifth document (`time-off`) beyond the four the protocol names.** The example "GuessSubmitted before GameStarted" |
| S2, BlindBudet as a Lean DSL | Notation and generator, bodies, tests as theorems, properties over all inputs, measures, round trip | A one-paragraph summary of the game's rules (with the instruction to take the rules from the C#). Six properties to attempt. A list of edge cases to look at (worth 0, a negative bid, an empty lot list, a bid by a non-player) |
| S3, Lean emitting C# | The generator as a Lean program, byte for byte; sizes; one theorem | How to obtain the reference output |
| S4, xm resolver in Lean | A resolver with Defaults, three checks, one general theorem, a comparison with the C# | The three checks, and three candidate theorems to choose from |

## While they ran

- All spikes were told the machine was short of memory: one heavy process at a time.
- S3 was told to stop building in the main tree and to build the reference from a copy. It
  already had the reference files by then (see its `RESULTS.md`).
- The session was restarted at about 17:06. R3, S1, S2 and S4 were resumed from their
  transcripts at about 18:04.

Handed over at the resume:

- **S2** was told two things R1 had read in the C#, "to check rather than trust": `PlaceBid` has
  no player-membership guard, and ending an auction with no players takes `Max` of an empty
  sequence. It was also given a work order (bodies, then properties, then tests, then notation).
  So prediction P7 ("an attempted property shows behaviour no test pins") did not hold
  independently for those two findings.
- **S4** was told what R1 had established about the C# side: the package has no interpreter,
  surface selection in kvissig is hand-written, and `xm-phase-uncovered` returns early. It was
  told to compare against the hand-written selectors by reading them.
- **S1** was told only what was on disk and that its definitions stood.

## Red team

Given every file under this folder, the owner's question, and the lead's draft verdict in full,
with nine lines of attack named by the lead and the freedom to find others.

## Round two

S5 and S6 were briefed after `PROTOCOL-2.md` was written. Both were pointed at `REDTEAM.md`.
S5 was given candidate invariants and a suggested rule for its second body (the most permissive
body the tests allow), to be fixed in its own `DEFINITION.md` before any proof. S6 was given
five candidate mutations for its sensitivity run and the red team's criticism of the lead's
probe (`edge-cases/fuzz.cs`).
