import S8.BlindBudet.Spec
import S8.LobAp.Spec
import S8.Small.Spec

/-!
What the elaborator generated from each generated document: the Lean source `em_model` produced and elaborated
(the vocabulary, stratum 1, the obligations, the lifecycle matrix, the dispatch). None of it is on disk in the
sources; this writes it out to be read. Run from the project folder:

    lake env lean --run scripts/DumpGenerated.lean out/generated

It replaces S7's `scripts/EmitYaml.lean`, which wrote the Lean form of the document back as YAML to check a
mirror written by hand. There is no mirror to check any more.
-/

def main (args : List String) : IO Unit := do
  let dir := args.headD "out/generated"
  IO.FS.createDirAll dir
  for (name, source) in [("BlindBudet", BlindBudet.generatedSource), ("LobAp.Supplier", LobAp.Supplier.generatedSource),
      ("LobAp.Invoice", LobAp.Invoice.generatedSource), ("Small", Small.generatedSource)] do
    IO.FS.writeFile (dir ++ "/" ++ name ++ ".lean") source
    IO.println s!"wrote {dir}/{name}.lean ({(source.splitOn "\n").length} lines)"
