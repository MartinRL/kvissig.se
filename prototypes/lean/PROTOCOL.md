# Lean for xm and em: protocol

Registered 2026-12-19, before any spike was built or run. Written by the lead of the
investigation (Claude), not by the spike authors. Results go in each spike's `RESULTS.md`
and are judged against this file as it stands. A prediction that fails is reported as failed.

## The question

Could Lean 4 serve xm and em (github.com/MartinRL/xmlang, workbench: kvissig.se) in any of
three separate roles?

| Role | Meaning |
| --- | --- |
| Notation | Lean replaces YAML as the surface the languages are written in |
| Judge | Lean verifies documents, the languages' own rules, or the decide/evolve bodies |
| Factory | Lean is the language the em generator (two-pass compiler) and the xm interpreter are written in |

The roles are independent. Any may get a yes while the others get a no.

## The lead's prior, stated so it can be attacked

Judge beside the YAML: yes, small. Notation: no. Factory with C# as target: no.
Factory with Lean itself as target (elaborator as generator, proofs as the contract for
stratum 2): interesting, not for production. The red team is asked to attack this prior.

## Spikes

| Spike | Folder | Role tested |
| --- | --- | --- |
| S1 | `s1-em-check/` | Judge of documents and of the dialect's rules |
| S2 | `s2-em-dsl/` | Notation, Judge of bodies, Factory with Lean as target |
| S3 | `s3-em-emit/` | Factory with C# as target (equality contract) |
| S4 | `s4-xm-interp/` | Factory and Judge for xm (conformance contract) |

Documents: the three kvissig specs (`specs/*.em.yaml`, `specs/*.xm.yaml`), and the xmlang
repository's line-of-business testbed `rfcs/0001-evidence/lob-ap.{em,xm}.yaml`. The languages
are meant for line-of-business software, so a result that holds only for the games is weak.

## Predictions

| # | Spike | Prediction | Lead's confidence |
| --- | --- | --- | --- |
| P1 | S1 | Three existing `em-` rules rewritten in Lean agree with `em lint` on every document: no new finding from old rules | 85% |
| P2 | S1 | A multi-hop property no rule checks today (a fold test's event list is producible by the document's own decision tests, starting from the empty state) fails for at least one fold test in at least one of the documents | 70% |
| P3 | S1 | The check for that property is proved sound with no `sorry`, in under 250 lines | 75% |
| P4 | S2 | BlindBudet's vocabulary and tests in a Lean notation take no more than 1.5 times the lines of the same slices in YAML | 50% |
| P5 | S2 | Every ported test passes as a kernel-checked theorem without `native_decide` | 65% |
| P6 | S2 | At least four properties over all inputs are proved without Mathlib (profit within 0 to 100, an overbid never wins, all winners share the highest valid bid, an exact bid scores 10) | 70% |
| P7 | S2 | At least one attempted property shows behaviour no test pins: an edge case or an underspecification | 60% |
| P8 | S2 | At least three places are found where Lean's meaning and C#'s differ for the same expression (division by zero, rounding, number types, overflow) | 90% |
| P9 | S3 | A Lean program emits Commands, Events and Errors byte-identical to the Roslyn generator for at least one spec | 75% |
| P10 | S3 | Its line count is within 0.7 to 1.3 times that of the C# emitters it replaces: no decisive advantage from the language | 60% |
| P11 | S4 | The resolver is under 600 lines of Lean and covers the constructs the four xm documents use | 60% |
| P12 | S4 | Compared with the C# interpreter on every persona and phase, at least one difference traces to the prose specification leaving something open | 70% |
| P13 | S4 | The three kvissig xm documents have no stuck persona and no unreachable command: they are played to the end in production | 80% |

## Kill criteria, per role

- **Notation** is rejected if P4 fails, or if a wrong reference in the Lean notation gives an
  error that does not name the offending element, or if the YAML cannot be produced back
  from the Lean form in a state `em lint` accepts.
- **Judge of documents** is rejected as worth its cost if P2 fails and S4 finds nothing in
  any document: then Lean says nothing the linters do not already say.
- **Judge of bodies** is rejected if fewer than two of the four properties of P6 are proved,
  or if the differences of P8 are such that a proof about the Lean body says nothing
  reliable about the C# body that runs.
- **Factory with C# as target** is rejected if P9 fails. If P9 holds and P10 holds, the
  verdict is "possible, no reason to move".
- **Factory for xm** in the request path is not tested. A sidecar or FFI in production is
  out of scope for a single-instance .NET app. S4 tests Lean as the reference the C#
  interpreter is compared with.

## Rules for every spike

- Lean 4.36.0 as installed (`~/.elan/bin/lake`). No other toolchain, no Mathlib.
- `lakefile.toml` with `autoImplicit = false`, `relaxedAutoImplicit = false`,
  `warn.sorry = true`, `warningAsError = true`, as in `factory-proofs` and `chex-lean`.
- No `sorry`, no `axiom`. `native_decide` only where said, with the reason.
- Nothing outside the spike's own folder is changed. Nothing is committed.
- A definition a result depends on is written down before it is run on the real documents.
- The measure is not tuned after seeing the result. A departure from this protocol is
  listed as a departure.
