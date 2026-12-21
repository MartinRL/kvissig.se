# S3 results: Lean as the em generator, C# as the target

Run 2026-12-19 on Windows 11, Lean 4.36.0, .NET SDK 11.0.101, Python 3.13.13 + PyYAML 6.0.3.
Judged against `../PROTOCOL.md` as registered. The measure was written down in `MEASURE.md`
before any Lean was compiled.

**Short answer.** A Lean program reproduces the Roslyn generator byte for byte: 12 of 12
files (Commands, Events, Errors and the stretch `Decider.g.cs`, three specs), on the first
run, in about the same number of lines. P9 held, P10 held, the kill criterion is not met,
and the protocol's verdict for that combination applies: **possible, no reason to move**.

## What was built

| File | Role | Physical lines | Code lines |
| --- | --- | --- | --- |
| `yaml2json.py` | YAML to wire JSON (stands where YamlDotNet stands) | 29 | 16 |
| `EmEmit/Model.lean` | the model; name, lane and type parsing; `resolve` (ports `SpecModel.cs` minus the YAML walk) | 105 | 60 |
| `EmEmit/Read.lean` | pass 1: wire JSON to the model | 82 | 57 |
| `EmEmit/Emit.lean` | pass 2: model to C# lines (ports `EmitTarget`, `SurfaceEmitter`, `DeciderEmitter`) | 97 | 65 |
| `Main.lean` | the `em-emit` executable | 51 | 35 |
| `EmEmit/Proofs.lean` | the theorems | 225 | 165 |
| `Axioms.lean` | `#print axioms` for each theorem | 11 | |
| `measure.py` | driver: runs all three specs, compares bytes, times, counts lines | 166 | |
| `MEASURE.md` | definitions, written before the first run | | |
| `lakefile.toml`, `lean-toolchain`, `EmEmit.lean` | project (options as the protocol requires, no dependencies) | | |

Generated C#, JSON, logs and the reference all sit under `out/` (ignored by
`prototypes/lean/.gitignore`). Nothing outside `s3-em-emit/` was edited; nothing committed.

## How the reference was obtained

By building the three Domain projects **in the main tree**, before the coordinator's rule
change that forbade it. No project file was edited:

```
dotnet build src/<X>.Domain/<X>.Domain.csproj --no-incremental \
  -p:EmitCompilerGeneratedFiles=true \
  -p:CompilerGeneratedFilesOutputPath=C:/code/GitHub/kvissig.se/prototypes/lean/s3-em-emit/out/ref/<slug> \
  -p:ReportAnalyzer=true -v:d
```

BlindBudet built on the first attempt. MerEllerMindre and TankTillTusen died of the machine's
memory shortage on that attempt (`0x800705AF`, commit limit) and were rebuilt once with
`--disable-build-servers` added. After the rule change there was no further `dotnet build`
anywhere; `dotnet build-server shutdown` was run. The copy under `out/refsrc/` was never
needed because all twelve reference files already existed. `git status` of the repository
shows only `?? prototypes/lean/`.

Per project the generator writes four files to
`out/ref/<slug>/Emlang.Generators/Emlang.Generators.EmlangRecordsGenerator/`:
stratum-1 vocabulary = `Commands.g.cs`, `Events.g.cs`, `Errors.g.cs`; decider skeleton =
`Decider.g.cs`. (`SpecTests.g.cs` belongs to the Tests projects and was not ported.)

## Commands and outcomes

| Command | Outcome |
| --- | --- |
| `lake build` (after `rm -rf .lake/build`) | success, 21 jobs, 11.1 s |
| `python measure.py` | 12 of 12 files byte-identical; run twice, same result |
| `python measure.py sizes` | the size table below |
| `lake env lean Axioms.lean` | the axiom list below |
| `lake exe em-emit` | works here (the non-ASCII profile path problem did not occur); `measure.py` calls `.lake/build/bin/em-emit.exe` directly |
| `grep -w "sorry\|axiom\|native_decide"` over the Lean sources | no match |

The first build took three attempts: one elaboration-order error in `Read.lean`, one
missing unfolding in a proof, and two rounds of deprecated lemma names (`if_pos` then
`ite_cond_eq_true`, both errors under `warningAsError`). The proofs needed no other repair.

Pipeline per spec: `python yaml2json.py <spec.em.yaml> out/json/<slug>.json`, then
`em-emit out/json/<slug>.json <out-dir> <namespace> <prefix> <spec-file-name> --bom`.
Namespace and prefix are read by `measure.py` from the csproj wiring
(`AdditionalFiles ... EmlangPrefix=`, namespace = project name), so no spec is named in any
script or Lean file. Nothing is special-cased.

## Equality contract, measured

Primary measure: `em-emit --bom` with the host's line end, against the reference file's bytes.

| Spec | File | Ref bytes | Ref form | Byte-identical | Without `--bom`: differing lines | With `--lf`: differing lines |
| --- | --- | --- | --- | --- | --- | --- |
| blindbudet | Commands.g.cs | 693 | BOM, CRLF | yes | 1 | 16 of 16 |
| blindbudet | Events.g.cs | 1237 | BOM, CRLF | yes | 1 | 17 of 17 |
| blindbudet | Errors.g.cs | 673 | BOM, CRLF | yes | 1 | 18 of 18 |
| blindbudet | Decider.g.cs (stretch) | 3202 | BOM, CRLF | yes | 1 | 51 of 51 |
| mer-eller-mindre | Commands.g.cs | 921 | BOM, CRLF | yes | 1 | 18 of 18 |
| mer-eller-mindre | Events.g.cs | 1846 | BOM, CRLF | yes | 1 | 20 of 20 |
| mer-eller-mindre | Errors.g.cs | 1145 | BOM, CRLF | yes | 1 | 25 of 25 |
| mer-eller-mindre | Decider.g.cs (stretch) | 4184 | BOM, CRLF | yes | 1 | 61 of 61 |
| tank-till-tusen | Commands.g.cs | 727 | BOM, CRLF | yes | 1 | 16 of 16 |
| tank-till-tusen | Events.g.cs | 1292 | BOM, CRLF | yes | 1 | 17 of 17 |
| tank-till-tusen | Errors.g.cs | 741 | BOM, CRLF | yes | 1 | 19 of 19 |
| tank-till-tusen | Decider.g.cs (stretch) | 3098 | BOM, CRLF | yes | 1 | 51 of 51 |

Causes of the two secondary columns, and what they say about the contract itself:

- **BOM (3 bytes, line 1).** Not in the generator's text. Roslyn's file writer adds it when
  `EmitCompilerGeneratedFiles` materialises the `SourceText`. The compiler never sees it.
- **Line ends (every line).** `StringBuilder.AppendLine` uses `Environment.NewLine`, so the
  C# generator emits CRLF on this machine and LF on Linux, where CI and the container build
  run. The "deterministic output" of the equality contract is deterministic per platform,
  not across them. `em-emit` mirrors that with the host default; `--lf` output equals the
  reference after line-end normalisation for all twelve files.

## Size

| Side | File | Physical | Code |
| --- | --- | --- | --- |
| Lean | Model.lean | 105 | 60 |
| Lean | Read.lean | 82 | 57 |
| Lean | Emit.lean | 97 | 65 |
| Lean | Main.lean | 51 | 35 |
| Lean | yaml2json.py | 29 | 16 |
| Lean | **total** | **364** | **233** |
| C# | CodeGen/SpecModel.cs | 131 | 88 |
| C# | CodeGen/SurfaceEmitter.cs | 42 | 31 |
| C# | CodeGen/DeciderEmitter.cs | 55 | 45 |
| C# | CodeGen/EmitTarget.cs | 16 | 9 |
| C# | EmlangRecordsGenerator.cs | 66 | 47 |
| C# | **total** | **310** | **220** |

Ratio Lean / C#: **1.17** physical, **1.06** code. Not counted on either side, as written
in `MEASURE.md`: the tests emitter and test model (454 C# lines, not ported), the csproj,
`IsExternalInit.cs`.

Outside the ratio: `Proofs.lean` is 225 lines (165 code). The C# tests that guard the same
emitters (`SpecModelTests`, `SurfaceEmitterTests`, `SurfaceComparer`, `SurfaceComparerTests`,
`CodeSurface`, `DeciderEmitterTests`, `Fixture`) are 507 lines (300 code).

What is in one count and not the other: the Lean side carries wire decoding (17 lines), an
intermediate `Surface` value that exists so the proofs have something other than strings to
speak about, and command-line flags; it does not carry line tracking (`SpecProp.Line`,
`SpecElement.Line`). The C# side carries Roslyn plumbing (`EmlangEmit.Specs`, about 30 lines).

## Timings

| What | Time |
| --- | --- |
| `lake build`, clean `.lake/build`, toolchain present | 11.1 s |
| `lake build`, nothing changed | 0.4 s |
| Executable size (static link, `Lean.Data.Json` pulls the Lean library in) | 111.9 MB |

| Spec | `yaml2json.py` | `em-emit` | Sum | `EmlangRecordsGenerator` inside csc |
| --- | --- | --- | --- | --- |
| blindbudet | 124 ms | 76 ms | 200 ms | 39 ms |
| mer-eller-mindre | 139 ms | 87 ms | 226 ms | 106 ms |
| tank-till-tusen | 164 ms | 85 ms | 249 ms | 87 ms |

Lean columns are medians of 7 process runs, first measurement. A second measurement while
the machine was short of memory gave 157 to 243 ms and 106 to 148 ms. The Roslyn column is
from `-p:ReportAnalyzer=true` on a `--no-incremental` build, so it includes JIT and the YAML
parse and no caching; whole generator time in those builds was 0.10, 0.45 and 0.36 s, most
of it other generators. The whole `dotnet build --no-incremental` of one Domain project took
9 to 25 s wall. Both paths are noise next to the build. The Lean path is 2 to 5 times slower
per run, is paid on every build unless MSBuild inputs/outputs skip it, and is dominated by
process start (Python, and loading a 112 MB image).

## Lost and gained by leaving Roslyn

Lost:

- **Incremental generation inside the compilation.** The Roslyn pipeline re-runs only when
  the `AdditionalText` changes and feeds the result straight to the compiler and the IDE.
- **Live types in the IDE.** With an external step the records appear only after a real
  build; design-time builds do not run it.
- **One toolchain.** Every build machine (Windows dev, Linux CI, the container build) would
  need elan and Lean, or a prebuilt 112 MB binary per platform, plus Python and PyYAML (Lean
  core has no YAML reader; writing one is a project of its own).
- **Delivery.** Today a `ProjectReference` with `OutputItemType="Analyzer"`, and the
  per-consumer facts flow as MSBuild metadata (`EmlangPrefix`). The Lean program takes them
  as command-line arguments that an `Exec` task must assemble.
- **Locations.** The C# model tracks YAML line numbers (used in the spec-test messages and
  the comparer's findings). The JSON hop drops them unless the converter is extended. To be
  exact: the records generator reports no Roslyn diagnostic today, a bad cast in
  `SpecModel` is a generator crash (CS8785), so this loss is of a capability, not of
  something in use.
- **One parser.** `SpecModel` is shared with `TestsEmitter`, and the xmlang repository has
  its own C# `EmParser`. A Lean generator is one more reading of the dialect in one more
  language, the situation ADR 020 was written to end.

Gained:

- The theorems below, and through them one real finding about the generator (a name in two
  lanes).
- Total functions: the reader returns a reason naming the element
  (`Do: prop 'p' is not a type annotation`, exit 1) where the C# throws `InvalidCastException`.
- Nothing in speed, nothing in size, nothing in delivery.

### Wiring into `dotnet build`

1. **Pre-build `Exec`** (`BeforeTargets="CoreCompile"`, `Inputs` = spec and binary,
   `Outputs` = `$(IntermediateOutputPath)emlang\*.g.cs`, added to `Compile`). The files then
   exist on disk under `obj/`. "Generated code is never on disk" survives only in the weaker
   reading "never in git"; ADR 016's stronger reading (in the compilation only) is gone.
2. **Committed artefact.** Reverses ADR 016 outright: the 557 lines return to git as a
   lockfile and need a CI job that regenerates and diffs, which is an approval test again.
3. **NuGet task package with native binaries per runtime identifier.** Keeps `obj/` only,
   at 112 MB per platform.

## Can correctness be stated and proved?

Yes, for the model-level functions. `EmEmit/Proofs.lean`, no `sorry`, no `axiom`, no
`native_decide`. The main statement:

```lean
theorem emitted_record_names (t : Target) (k : Kind) (raw : List Element) :
    (∀ n, n ∈ (surface t k (resolve raw)).records.map (·.name) ↔ ∃ e ∈ raw, e.kind = k ∧ e.name = n) ∧
    (surface t k (resolve raw)).cases = (surface t k (resolve raw)).records.map (·.name) ∧
    (((surface t k (resolve raw)).records.map (·.name)).Nodup ↔ LaneFunctional k raw)
```

`raw` is the list of step occurrences the reader returns, `resolve` is pass 1's merge (the
port of the C# `byKey` dictionary), `surface` is pass 2's declarations before rendering. In
words, for commands, events or exceptions:

1. a record named `n` is declared if and only if some step of that kind is named `n` (both
   directions of the old architecture test);
2. the union's cases are exactly the declared records, in order;
3. no record is declared twice **if and only if** no name of that kind sits in two lanes
   (`LaneFunctional`).

Supporting theorems: `resolve_keys_nodup` (one element per key), `mem_resolve_keys` (no key
invented or lost), `recordNames_resolve_nodup_iff`, and `recordNames_can_repeat`, a concrete
counterexample closed by kernel `decide`.

| Theorem | Axioms (`#print axioms`) |
| --- | --- |
| `resolve_keys_nodup`, `mem_resolve_keys`, `mem_recordNames_resolve`, `recordNames_resolve_nodup_iff`, `emitted_record_names` | `propext`, `Classical.choice`, `Quot.sound` |
| `surface_cases` | `propext` |
| `recordNames_can_repeat` | none |

Those are Lean's three standard axioms; none is declared here.

**The "no duplicates" claim as first imagined is false, and the proof attempt is what showed
it.** The C# dictionary key is `(kind, lane, name)` and the emitter prints only the name.
`e: A / X` and `e: B / X` in one document give `public record X;` twice and
`public union PEvent(X, X);`. Checked on the executable (`out/neg/two-lanes`): it emits
exactly that, as the C# would, and warns on stderr. In C# the result is CS0101 far from the
YAML, and the test-side `SurfaceComparer` would throw first (`ToDictionary(r => r.Name)`).
None of the three specs does this. No lint rule in the dialect forbids it.

What resisted: nothing at this level. What was not attempted: anything about strings (that
the rendered line parses back to the declaration, that rendering is one-to-one on names),
and anything about the reader. Those need a grammar of the output and lemmas about `String`
that Lean core does not offer; they would cost more than the 225 lines spent.

**What such a proof is worth beside the existing tests.** The existing guard is not a byte
approval test: there is no snapshot in the repository. It is a round trip
(`SurfaceEmitterTests`: emitted text parsed back by `SurfaceComparer` against the same spec,
zero divergences) on three frozen specs. That test covers more per document than the
theorem (prop names, types, order, namespace, and the actual text) and less across
documents (three). The theorem covers every document and only names. It found one thing the
tests cannot find because no fixture exercises it; a five-line C# test or a lint rule fixes
that thing once it is known. So the proof's value here was as a way of asking the question,
not as a standing guarantee: the part of the compiler that is easy to prove is the part
that was least likely to be wrong, and the byte-level contract stays a matter of comparing
bytes in either language. To say anything about the **meaning** of the emitted C#, for
instance that the `Decide` switch is exhaustive over the union, or that a record's
positional parameters agree with what the spec tests construct, the statement needs a
semantics of the C# involved (records, C# 15 unions, partial methods, switch exhaustiveness,
name lookup). None exists in Lean, and Roslyn is the only executable definition. Short of
that, a theorem can speak about a declaration-level model of the output, which is what this
one does, and the gap between that model and the compiler's reading of the text stays
closed only by compiling it.

## Other findings

- `SpecModel.Kinds` accepts `c`, `command`, `e`, `event`, `x`, `exception`, `v`, `view`,
  `s`, `st`, `state`. The dialect's table also lists `cmd:`, `evt:` and `err:`, and
  `TestModel.Kinds` accepts them. A step written `cmd: X` is silently skipped by the records
  generator. Ported as is and confirmed (`out/neg/acronym`).
- Differences between the port and the C# that the three specs do not exercise:
  `char.ToUpperInvariant` against Lean's ASCII-only `Char.toUpper` (a prop named `ålder`
  would differ); `Trim()` on all Unicode white space against ASCII white space; a duplicate
  YAML key (YamlDotNet throws, PyYAML keeps the last); YAML 1.1 against YamlDotNet's scanner
  in corner cases. Each is a way byte equality could break on a fourth document.

## Predictions and kill criterion

| # | Prediction | Result | Numbers |
| --- | --- | --- | --- |
| P9 | Commands, Events and Errors byte-identical for at least one spec | **held** | 3 of 3 specs, 9 of 9 files; Decider.g.cs 3 of 3 as well |
| P10 | Line count within 0.7 to 1.3 times the C# emitters | **held** | 364 / 310 = 1.17 physical, 233 / 220 = 1.06 code |

**Kill criterion "Factory with C# as target":** not met (P9 held). P9 and P10 both hold, so
the registered verdict is "possible, no reason to move".

Departures from the protocol or the measure:

- The BlindBudet reference was read before the Lean was written (the task orders it so);
  the `--bom` flag exists because of what was seen. Stated in `MEASURE.md` beforehand.
- Two reference builds and the later rule about a copy: see "How the reference was obtained".
- The cold build time is of a clean rebuild after the code compiled, not of the first attempt.

## Verdict

There is no reason to write this generator in Lean while its target is C#. The work is
string assembly over a small tree, Lean does it in the same number of lines and no better,
and leaving Roslyn costs the incremental pipeline, live types in the IDE, single-toolchain
builds and analyzer delivery, in exchange for a theorem about names whose one finding can be
kept with a lint rule. The equality contract is checked by comparing bytes whichever
language writes them, and Lean cannot say what the emitted C# means. The answer does change
in kind if the target were Lean itself: there is then no text and no second language, the
generator becomes an elaborator whose output the kernel checks, and the stratum-2 contract
could be a statement to prove where today it is a CS8795 seam. That is the only setting in
which Lean's advantage has anything to act on. This spike gives no evidence about what it
would cost (that is S2), and it would mean the deciders no longer run on .NET, so the lead's
prior, "interesting, not for production", stands unattacked from here.
