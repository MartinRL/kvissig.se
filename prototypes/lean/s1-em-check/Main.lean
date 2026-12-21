import EmCheck

/-!
# em-check: what Lean says of an em document

`em-check [--gated] [--rules] [--folds] <file.json> ...` reads documents written by
`tools/yaml2json.py` and prints, for each:

- the findings of the three rules of `EmCheck/Rules.lean`, in the form `em lint` prints them;
- for each fold test, whether its events are producible, weakly and strongly.

`--gated` skips the first two rules where the reference linter skips them. `--rules` and
`--folds` print one part alone. The status is 1 where a file could not be read, 0 otherwise.
-/

open EmCheck

def report (gated rules folds : Bool) (file : String) (docs : List Document) : IO Unit := do
  for doc in docs do
    if rules then
      for f in threeRules gated doc do
        IO.println s!"{file}:{f.pos.line}:{f.pos.col}: error: {f.msg} [{f.rule}]"
    if folds then
      let a := doc.abstract
      let said := doc.folds.map (foldReport doc a)
      for (text, _, _) in said do IO.println text
      let weakFails := (said.filter fun (_, w, _) => !w).length
      let strongFails := (said.filter fun (_, _, s) => !s).length
      IO.println s!"summary {file}: {doc.steps.length} successful decision tests ({a.steps.length} distinct steps), {said.length} fold tests, weak fails {weakFails}, strong fails {strongFails}"

def main (args : List String) : IO UInt32 := do
  let flags := args.filter (·.startsWith "--")
  let files := args.filter (!·.startsWith "--")
  let only := flags.contains "--rules" || flags.contains "--folds"
  if files.isEmpty then
    IO.eprintln "em-check [--gated] [--rules] [--folds] <file.json> ..."
    return 1
  let mut status : UInt32 := 0
  for path in files do
    match fileRead (← IO.FS.readFile path) with
    | .error e =>
      IO.eprintln s!"em-check: {path}: {e}"
      status := 1
    | .ok (file, docs) =>
      report (flags.contains "--gated") (!only || flags.contains "--rules") (!only || flags.contains "--folds") file docs
  return status
