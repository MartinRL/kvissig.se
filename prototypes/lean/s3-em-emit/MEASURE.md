# S3 measure, written before the Lean program was built or run on the real documents

Written 2026-12-19 after the reference output of the first spec (BlindBudet) had been
obtained and inspected (step 1 of the task comes first by construction), before any Lean
was compiled. The definitions below are not changed after the first run; a departure is
listed in RESULTS.md.

## Reference

`out/ref/<spec>/Emlang.Generators/Emlang.Generators.EmlangRecordsGenerator/*.g.cs`, written by
`dotnet build <Domain.csproj> --no-incremental -p:EmitCompilerGeneratedFiles=true
-p:CompilerGeneratedFilesOutputPath=<abs>` on this machine (Windows). Observed on the first
spec: the files carry a UTF-8 BOM and CRLF line ends. The CRLF comes from
`StringBuilder.AppendLine` (`Environment.NewLine`), so the generator's text is platform
dependent; the BOM is added when Roslyn writes the `SourceText` (UTF-8 encoding) to disk.

## Equality (P9)

- **Primary**: `em-emit ... --bom` (newline = host default, as `Environment.NewLine`) compared
  byte for byte with the reference file on disk. "Byte-identical" means `bytes == bytes`.
- **Secondary, reported beside it**: the same run without `--bom` (the text as handed to
  `AddSource`, before Roslyn's file writer), and with `--lf` (what the C# generator would
  emit on Linux, which is where CI and the container build run). For a non-identical file:
  number of differing lines (unified diff over lines with line ends kept) and the cause.
- P9 holds if Commands, Events and Errors are all three byte-identical (primary) for at
  least one spec. No spec is special-cased by name; the only per-spec inputs are the
  EmitTarget facts the csproj already declares (namespace = project name, EmlangPrefix,
  spec file name), read from the csproj by the driver.

## Size (P10)

- Physical lines (`wc -l`) and, beside it, code lines (non-blank, not comment-only).
- Lean side: `EmEmit/Model.lean`, `EmEmit/Read.lean`, `EmEmit/Emit.lean`, `Main.lean`, plus
  `yaml2json.py` (it stands where YamlDotNet's loader stands). Proofs are counted separately
  and are NOT in the ratio (the C# tests are not either).
- C# side: `CodeGen/SpecModel.cs`, `CodeGen/SurfaceEmitter.cs`, `CodeGen/EmitTarget.cs`,
  `EmlangRecordsGenerator.cs`, and `CodeGen/DeciderEmitter.cs` if and only if the Lean
  program also emits `Decider.g.cs`. Not counted on either side: tests emitter and test model
  (not ported), the csproj, `IsExternalInit.cs`.
- P10 holds if Lean physical lines / C# physical lines is within 0.7 to 1.3.

## Theorem (attempted, stated before proving)

About the model-level functions `resolve` (pass 1's merge of step occurrences into elements,
the port of `SpecModel.Parse`'s dictionary) and `surface` (pass 2's declarations before
rendering), never about strings:

1. `n` is among the record names emitted for kind `k` iff some step occurrence of kind `k`
   in the document has name `n` (both directions of today's architecture test).
2. The union's case list is exactly the emitted record names.
3. The emitted record names have no duplicates. Expected to need a hypothesis: the C# key is
   `(kind, lane, name)`, so one name in two lanes gives two records; the attempt is to find
   the exact condition and prove it necessary and sufficient.
