import Lean.Data.Json
import S8.BlindBudet.Vocabulary

/-!
# S8: replay the histories the C# recorded through a Lean decider, and compare

`DEFINITION.md` section 2 says what "agree" means; this file is that definition as code. The C# runner writes one
JSON line per history. Here each line is parsed, each command is decided by the Lean body with a context that hands
out the ids, the clock reading and the random draws the C# context handed out, and the answer and the folded state
are compared with what the C# did.

Both sides are rendered to JSON mechanically: the C# by reflection over its records, the Lean by `deriving ToJson`
over the types the S2 notation generated. Field names are therefore the spec's prop names on both sides.
-/

open Lean hiding Command
open BlindBudet

namespace S8

/-! ## JSON for the vocabulary: an id and an instant are numbers -/

instance : ToJson Guid := ⟨fun g => toJson g.val⟩
instance : FromJson Guid := ⟨fun j => (fun (n : Nat) => (⟨n⟩ : Guid)) <$> fromJson? j⟩
instance : ToJson DateTimeOffset := ⟨fun t => toJson t.ticks⟩
instance : FromJson DateTimeOffset := ⟨fun j => (fun (t : Int) => (⟨t⟩ : DateTimeOffset)) <$> fromJson? j⟩

deriving instance ToJson, FromJson for Lot, AuctionPack, Command
deriving instance ToJson for Player, LotRound, ScoreboardEntry, AuctionPhase, Event, Rejection, State

/-! ## A decider under comparison -/

/-- What a decider answers: S2's `Outcome`, under a name of this module so that a mutated copy of `Decider.lean`
(which declares its own `Outcome`) can be compared as well. -/
inductive Answer where
  | ok (events : List Event)
  | rejected (rejection : Rejection)
  | thrown (site : String)

structure Decider where
  initial : State
  outcome : State → Command → Context → Answer
  evolve : State → Event → State

/-- The shape the C# runner writes: `{"ok": [events]}`, `{"rejected": name}` or `{"thrown": site}`. -/
def Answer.json : Answer → Json
  | .ok events => Json.mkObj [("ok", toJson events)]
  | .rejected rejection => Json.mkObj [("rejected", toJson rejection)]
  | .thrown site => Json.mkObj [("thrown", site)]

/-- The ten stored fields. Lean's `phase := none` is the C# sentinel `NotCreated` (S2 item 12). -/
def stateJson (state : State) : Json :=
  if state.phase.isNone then (toJson state).setObjVal! "phase" (Json.str "notCreated") else toJson state

/-! ## What the C# recorded -/

/-- A pack lookup the C# context answered during one decision: the slug it was asked, and what it handed back. -/
structure Find where
  slug : String
  pack : Option AuctionPack
  deriving FromJson

structure Step where
  cmd : Command
  tag : String
  guids : List Guid
  now : List DateTimeOffset
  draws : List (Nat × Nat)
  finds : List Find := []
  res : Json
  state : Option Json
  deriving FromJson

structure History where
  h : Nat
  steps : List Step
  deriving FromJson

structure Header where
  packs : List AuctionPack
  initial : Json
  deriving FromJson

/-- The context of one decision: the k-th id the C# minted, its first clock reading, the pack the C# context
handed back for a slug during this decision (or, in a file that carries a catalog, the pack of that slug), and
the k-th draw the C# made, given only for the bound the C# asked for (otherwise an out-of-range draw). -/
def contextOf (packs : List AuctionPack) (step : Step) : Context where
  newGuid := fun k => step.guids.getD k default
  now := step.now.headD default
  findPack := fun slug =>
    match step.finds.find? (·.slug == slug) with
    | some found => found.pack
    | none => packs.find? (·.packId == slug)
  nextRandom := fun call bound =>
    match step.draws[call]? with
    | some (asked, draw) => if asked == bound then draw else bound
    | none => bound

/-! ## The comparison -/

structure Diff where
  history : Nat
  step : Nat
  /-- "decision" (class, rejection or events differ) or "state" (the folded states differ). -/
  what : String
  tag : String
  cmd : Command
  cs : Json
  lean : Json

structure Replayed where
  compared : Nat := 0
  diff : Option Diff := none
  /-- Decisions on which both throw: the C# exception type and the Lean site, outside the definition. -/
  throws : List String := []

/-- One history, up to and including its first decision that does not agree. -/
def replay (d : Decider) (packs : List AuctionPack) (history : History) : Replayed := Id.run do
  let mut state := d.initial
  let mut out : Replayed := {}
  for step in history.steps do
    out := { out with compared := out.compared + 1 }
    let answer := d.outcome state step.cmd (contextOf packs step)
    match step.res.getObjVal? "thrown", answer with
    | .ok type, .thrown site => out := { out with throws := s!"C# {type.compress} | Lean {site}" :: out.throws }
    | _, _ =>
      if step.res != answer.json then
        return { out with diff := some ⟨history.h, out.compared, "decision", step.tag, step.cmd, step.res, answer.json⟩ }
    if let .ok events := answer then
      state := events.foldl d.evolve state
      if step.state != some (stateJson state) then
        return { out with
          diff := some ⟨history.h, out.compared, "state", step.tag, step.cmd, step.state.getD .null, stateJson state⟩ }
  return out

def commandName (cmd : Command) : String :=
  match cmd with
  | .OpenAuction .. => "OpenAuction" | .JoinAuction .. => "JoinAuction" | .StartAuction .. => "StartAuction"
  | .PlaceBid .. => "PlaceBid" | .RevealLot .. => "RevealLot" | .AskNextLot .. => "AskNextLot"
  | .EndAuction .. => "EndAuction"

def describe (result : Json) : String :=
  match result.getObjVal? "thrown", result.getObjVal? "rejected" with
  | .ok type, _ => s!"throws {type.compress}"
  | _, .ok name => s!"rejects with {name.compress}"
  | _, _ => "accepts"

def stateFields : List String :=
  ["gameId", "joinCode", "packId", "phase", "hostPlayerId", "players", "currentLotIndex", "lots", "finalScoreboard",
   "winnerIds"]

/-- The kind of a difference: what the report groups by. -/
def Diff.kind (d : Diff) : String :=
  if d.what == "state" then
    let fields := stateFields.filter fun k => d.cs.getObjValD k != d.lean.getObjValD k
    s!"{commandName d.cmd}: same events, folded states differ in {fields}"
  else
    s!"{commandName d.cmd}: C# {describe d.cs}, Lean {describe d.lean}"

structure Tally where
  name : String
  decider : Decider
  compared : Nat := 0
  notCompared : Nat := 0
  differing : Nat := 0
  firstAt : Option Nat := none
  kinds : Std.HashMap String (Nat × Diff) := {}
  throws : Std.HashMap String Nat := {}

def Tally.add (t : Tally) (packs : List AuctionPack) (position : Nat) (history : History) : Tally :=
  let r := replay t.decider packs history
  let t := { t with
    compared := t.compared + r.compared
    notCompared := t.notCompared + (history.steps.length - r.compared)
    throws := r.throws.foldl (fun m k => m.insert k (m.getD k 0 + 1)) t.throws }
  match r.diff with
  | none => t
  | some d =>
    { t with
      differing := t.differing + 1
      firstAt := t.firstAt <|> some position
      kinds := t.kinds.insert d.kind (match t.kinds[d.kind]? with | some (n, first) => (n + 1, first) | none => (1, d)) }

def Tally.report (t : Tally) (histories : Nat) (initial : Json) : IO Unit := do
  IO.println s!"== {t.name} =="
  unless initial == stateJson t.decider.initial do
    IO.println s!"THE EMPTY STATES DIFFER: C# {initial.compress} | Lean {(stateJson t.decider.initial).compress}"
  IO.println s!"histories {histories}; decisions compared {t.compared}; decisions not compared (after a history's \
    first difference) {t.notCompared}; histories with a difference {t.differing}; first at history number \
    {match t.firstAt with | some n => toString n | none => "none"}"
  for (kind, n) in t.throws.toList.mergeSort (fun a b => a.1 ≤ b.1) do
    IO.println s!"  both throw, {n} decisions: {kind}"
  for (kind, n, d) in t.kinds.toList.mergeSort (fun a b => a.2.1 ≥ b.2.1) do
    IO.println s!"  DIFFERENCE in {n} histories: {kind}"
    IO.println s!"    first: history {d.history}, step {d.step} (generator intent: {d.tag}), command {(toJson d.cmd).compress}"
    IO.println s!"    C#:   {d.cs.compress}"
    IO.println s!"    Lean: {d.lean.compress}"

/-- `<histories.jsonl>`: one pass over the file, every decider in `deciders` compared on every history. -/
def run (deciders : List (String × Decider)) (args : List String) : IO UInt32 := do
  let some path := args.head? | IO.eprintln "usage: <histories.jsonl>"; return 2
  let file ← IO.FS.Handle.mk path .read
  let header ← IO.ofExcept (Json.parse (← file.getLine) >>= fromJson? (α := Header))
  let mut tallies := deciders.map fun (name, decider) => ({ name, decider } : Tally)
  let mut histories := 0
  let mut (parsing, replaying) := (0, 0)
  repeat
    let t0 ← IO.monoNanosNow
    let line ← file.getLine
    if line.isEmpty then break
    let history ← IO.ofExcept (Json.parse line >>= fromJson? (α := History))
    let t1 ← IO.monoNanosNow
    histories := histories + 1
    tallies := tallies.map (·.add header.packs histories history)
    parsing := parsing + (t1 - t0)
    replaying := replaying + ((← IO.monoNanosNow) - t1)
  for t in tallies do t.report histories header.initial
  IO.println s!"time: reading and parsing {parsing / 1000000} ms, replaying and comparing {replaying / 1000000} ms \
    ({deciders.length} decider(s))"
  return if tallies.all (·.differing == 0) then 0 else 1

end S8
