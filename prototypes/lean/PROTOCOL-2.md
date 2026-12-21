# Lean for xm and em: protocol, second round

Registered 2026-12-19, after the four spikes of `PROTOCOL.md` reported and after the red team
(`REDTEAM.md`), and before either spike below was built. `PROTOCOL.md` stands unchanged.

## Why a second round

The red team's two heaviest objections were about missing evidence, not about wording:

1. Every result about decide bodies rests on one game. The languages are meant for line-of-business
   software, and the line-of-business testbed (`lob-ap`) has no decide body at all, so nothing was
   measured where proof is said to matter: money, authority and a nine-phase life cycle.
2. The first round said the Lean bodies are "tied to the C# by 40 shared tests only" and then
   recommended tests on the C# instead. Nobody measured the gap: nobody ran the Lean decider and
   the C# decider on the same histories.

## Spikes

| Spike | Folder | Question |
| --- | --- | --- |
| S5 | `s5-lob-lean-first/` | A line-of-business decider written in Lean FIRST, from the spec, where no C# exists: what do proofs give that the spec's examples do not? |
| S6 | `s6-differential/` | BlindBudet's Lean decider (S2) and C# decider run on the same random histories: do they agree? |

Dafny is not spiked. The first draft of the verdict called it the direct competitor on the strength
of an unverified web survey. That claim is withdrawn; the report says "untested".

## Predictions

| # | Spike | Prediction | Lead's confidence |
| --- | --- | --- | --- |
| P14 | S5 | Every decision test and fold test of the lob-ap `Invoice` model passes as a kernel-checked theorem, without `native_decide`, against bodies written from the spec alone | 70% |
| P15 | S5 | Writing those bodies forces at least ten choices that no scenario pins (uncovered command-by-phase cells, guard order, what an event does to the state) | 85% |
| P16 | S5 | At least three invariants about money, authority or life cycle are proved for every reachable state (candidates: nobody approves an invoice they submitted; an approval never exceeds the approver's limit; a terminal phase is never left; an invoice is paid only after it was approved and scheduled) | 60% |
| P17 | S5 | Two bodies both pass every test of the spec, and at least one registered invariant holds for one and is refuted, with a counterexample history, for the other: the examples do not pin what the invariant pins | 80% |
| P18 | S5 | Life-cycle facts of the finite phase machine (every phase is reachable; from every non-terminal phase a terminal one is reachable) are proved by kernel `decide`, without `native_decide` | 70% |
| P19 | S6 | On at least 10,000 random histories the Lean decider and the C# decider agree on every decision: accepted, rejected or thrown, the same rejection, the same events | 55% |
| P20 | S6 | The harness (history generator, both runners, comparison) is under 400 lines beyond what S2 already has, and one run of 10,000 histories takes under two minutes | 60% |

## What each outcome means

- **S5.** If P16 and P17 hold, the claim "a proof says what examples cannot" is shown where the
  languages are aimed, and "Judge of bodies" gets a yes for line-of-business deciders as a model
  beside the spec. If P16 fails (fewer than two invariants proved), or the proofs cost more than
  ten lines per line of body, the first round's "not the first thing to do" stands for
  line-of-business too. If P17 fails, examples pin more than the lead believes.
- **S6.** If the two deciders agree, the first round's proofs say something about the C# that
  runs, with tested and not proved confidence, and "the Lean model as an offline oracle" is a
  working option. Each disagreement is classified: the Lean transcription is wrong, the C# is
  wrong, or the two were never meant to agree (a throw the model turns into a value). If the
  transcription is wrong anywhere a theorem depends on, that theorem said nothing about the C#,
  and it is named. If the two cannot be compared mechanically at the stated cost, the option is
  rejected.

## Rules

The rules of `PROTOCOL.md` hold. In addition:

- No dotnet build or test inside the main kvissig tree. C# is built from a copy under the
  spike's own `out/`.
- One heavy process at a time, `LEAN_NUM_THREADS=2`.
- S5 writes down its invariants and its definition of "reachable" in `DEFINITION.md` before it
  attempts a proof.
- S6 writes down what "agree" means, and what is set aside (minted ids, the clock, the text of
  an exception), in `DEFINITION.md` before the first comparison.
