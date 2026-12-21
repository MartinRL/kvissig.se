import EmEmit

/-!
# em-emit: an emlang document's C# surface and decider skeleton

`em-emit <doc.json> <out-dir> <namespace> <prefix> <spec-file-name> [--bom] [--lf|--crlf]`
reads the wire JSON `yaml2json.py` wrote and writes `Commands.g.cs`, `Events.g.cs`,
`Errors.g.cs` and `Decider.g.cs`. The line end defaults to the host's, as
`Environment.NewLine` does in the C# generator; `--bom` adds the UTF-8 mark Roslyn's file
writer adds under `EmitCompilerGeneratedFiles`.
-/

open EmEmit

structure Options where
  bom : Bool := false
  newline : String := if System.Platform.isWindows then "\r\n" else "\n"

def Options.parse : List String → Options → Except String Options
  | [], o => pure o
  | "--bom" :: rest, o => parse rest { o with bom := true }
  | "--lf" :: rest, o => parse rest { o with newline := "\n" }
  | "--crlf" :: rest, o => parse rest { o with newline := "\r\n" }
  | flag :: _, _ => throw s!"unknown flag {flag}"

def usage : String :=
  "usage: em-emit <doc.json> <out-dir> <namespace> <prefix> <spec-file-name> [--bom] [--lf|--crlf]"

def main (args : List String) : IO UInt32 := do
  let source :: outDir :: ns :: pre :: specFile :: flags := args | IO.eprintln usage; return 2
  let options ← match Options.parse flags {} with
    | .ok o => pure o
    | .error e => IO.eprintln s!"em-emit: {e}\n{usage}"; return 2
  let doc ← match Lean.Json.parse (← IO.FS.readFile source) >>= Tree.ofWire >>= read with
    | .ok doc => pure doc
    | .error e => IO.eprintln s!"em-emit: {source}: {e}"; return 1
  let target : Target := { ns, pre, specFile }
  -- The C# generator declares a name twice when it sits in two lanes; say so, emit the same.
  for kind in [Kind.command, .event, .exception] do
    let names := recordNames kind doc
    if names.eraseDups.length != names.length then
      IO.eprintln s!"em-emit: {source}: a name is declared in two lanes: {names}"
  IO.FS.createDirAll outDir
  let mark : ByteArray := if options.bom then ⟨#[0xEF, 0xBB, 0xBF]⟩ else .empty
  let write (file : String) (lines : List String) : IO Unit :=
    IO.FS.writeBinFile (System.FilePath.mk outDir / file) (mark ++ (render options.newline lines).toUTF8)
  write "Commands.g.cs" (surfaceFile target .command doc)
  write "Events.g.cs" (surfaceFile target .event doc)
  write "Errors.g.cs" (surfaceFile target .exception doc)
  write "Decider.g.cs" (deciderFile target doc)
  return 0
