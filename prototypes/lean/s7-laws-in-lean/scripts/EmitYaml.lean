import S7.BlindBudet.Spec

/-!
The round trip: write the Lean form of the BlindBudet document back as em YAML, and dump the Lean source the
elaborator generated from it. Run from the project folder:

    lake env lean --run scripts/EmitYaml.lean out

It is run by the interpreter and not built as an executable: linking one would pull in the whole of Lean, which
this machine has no memory to spare for.
-/

def main (args : List String) : IO Unit := do
  let dir := args.headD "out"
  IO.FS.createDirAll dir
  IO.FS.writeFile (dir ++ "/blindbudet.em.yaml") BlindBudet.model.toYaml
  IO.FS.writeFile (dir ++ "/generated.lean") BlindBudet.generatedSource
  IO.println s!"wrote {dir}/blindbudet.em.yaml ({BlindBudet.model.slices.length} slices) and {dir}/generated.lean"
