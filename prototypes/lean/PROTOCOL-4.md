# PROTOCOL-4: the bench, generated (spike S8)

Registered 2026-12-21, 09:10, by the lead, before any file of S8 exists.
Rules of `PROTOCOL.md` to `PROTOCOL-3.md` apply unchanged: Lean 4.36.0, no `sorry`, no
`axiom`, no `native_decide`, warnings are errors, a `DEFINITION.md` on disk before the first
proof, every number measured, a failed prediction reported as failed.

## Why

S7 kept one Lean model in step with one day of change. It cost 658 lines outside proofs and
893 in proofs, against 250 and 400 predicted. Its builder named where the 658 went: mirroring
the specification by hand (the document, the lifecycle keys, the scenarios) and checking the
mirror with `em parse` and `em matrix`. "That is work a generator should do."

S8 asks whether it can. The Event Model is read by one library (`Emlang`). A second target of
that reader emits the Lean document. If that works, a maintenance cycle costs the bodies and
the proofs, and a second model costs its vocabulary and its bodies.

## What is built

1. A Lean target in the language repository: from an em document, the text of the Lean
   document that `em_model` elaborates (slices, steps, props with their types, lifecycle keys,
   scenarios), and whatever else can be derived (the vocabulary of `types:`, the statement of
   every declared invariant as a `Prop` over the state).
2. BlindBudet on the generated document, with S7's bodies and proofs.
3. A second document through the same notation: accounts payable (`lob-ap`), whose lifecycle
   goes backward on purpose (hold and release). No bodies are required for it.
4. Histories for the comparison drawn by the policy the application's generator now derives
   (`Histories.g.cs`, ADR 026), in place of the hand-written policy of S6 and S7.

## Predictions

| # | Prediction | Confidence |
| --- | --- | ---: |
| P27 | The Lean document generated from today's `blindbudet.em.yaml` elaborates with no hand edit, and every scenario of the document is a kernel-checked theorem by `decide` | 70% |
| P28 | With the document generated, what is hand-written for BlindBudet outside bodies and proofs (vocabulary, fixtures, glue) is under 120 lines of code. S7: 558 (document 402, vocabulary 82, fixtures 74) | 60% |
| P29 | S7's 139 hand-written theorems build against the generated document with fewer than 40 changed lines | 65% |
| P30 | `lob-ap` elaborates under the same notation with fewer than 80 changed or added lines of `Notation.lean` | 50% |
| P31 | On `lob-ap`, the laws of the declaration other than monotonicity are proved by the same generated text; monotonicity fails, and fails with a message that names the command and the event that go back | 60% for the first half, 35% for the message |
| P32 | Histories drawn by the generated policy of the application can be replayed against the Lean decider without changing the application's generator | 55% |
| P33 | If they can: zero differences on the first run, over at least 100,000 decisions | 85% |
| P34 | At least three quarters of the invariants declared for BlindBudet in the language repository's corpus fixture translate mechanically to a Lean `Prop`, and each translated one is proved from S7's theorems in under 30 lines or refuted by a reachable state | 55% |

## Kill criteria

- If the generated document needs a hand edit per slice to elaborate, the target is not worth
  having: stop after BlindBudet and say so.
- If `lob-ap` needs the notation rewritten (more than 300 lines), stop there and report what
  the notation assumed about games.

## What does not count as a difference

As in `PROTOCOL-3.md`: a later change of the application is not a difference; the copy of the
C# taken at the start of the spike is the reference. Inputs outside the contract of the
context (a random source that draws outside its bound) are set aside and named.
