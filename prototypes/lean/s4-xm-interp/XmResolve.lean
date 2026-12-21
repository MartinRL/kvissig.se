import S4

/-!
# xm-resolve

    xm-resolve <pair.json> <resolved.json>

Reads a document pair as `yaml2json.py` wrote it, resolves every (persona, cell), runs the three
checks, writes all of it as JSON and prints the findings, a line each, with the time it took.
-/

open S4

def main (args : List String) : IO UInt32 := do
  match args with
  | [input, output] =>
    let t0 ← IO.monoMsNow
    let text ← IO.FS.readFile input
    match load text with
    | .error e =>
      IO.eprintln s!"{input}: {e}"
      return 2
    | .ok pair =>
      let t1 ← IO.monoMsNow
      let (json, findings) := report pair
      IO.FS.writeFile output json.pretty
      let t2 ← IO.monoMsNow
      for f in findings do
        IO.println s!"{f.level} C-{f.check}{if f.line == 0 then "" else s!" (line {f.line})"}: {f.text}"
      let failed := (findings.filter (·.level == "finding")).length
      IO.println s!"{pair.path}: {failed} finding(s), {findings.length - failed} note(s); read {t1 - t0} ms, resolved, checked and written {t2 - t1} ms"
      return 0
  | _ =>
    IO.eprintln "usage: xm-resolve <pair.json> <resolved.json>"
    return 2
