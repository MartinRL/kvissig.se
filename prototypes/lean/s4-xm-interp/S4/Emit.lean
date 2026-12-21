import Lean.Data.Json
import S4.Load
import S4.Check

/-!
# The resolved document as JSON

Everything `xm-resolve` prints: the personas with their entry, navigation and reach, the commands
with their initiator sets, every cell of every persona with its surfaces, the selection within it
and the persona's standing, the unidentified viewer, and the findings of the three checks.
-/

open Lean (Json toJson)

namespace S4

def jlist {α : Type} (f : α → Json) (xs : List α) : Json := Json.arr (xs.map f).toArray

def jtexts (xs : List String) : Json := jlist Json.str xs

def jtext : Option String → Json
  | some s => .str s
  | none => .null

def Enablement.json : Enablement → Json
  | .enabled => Json.mkObj [("state", .str "enabled")]
  | .mayBlock xs => Json.mkObj [("state", .str "mayBlock"), ("rejections", jtexts xs)]
  | .disabled xs => Json.mkObj [("state", .str "disabled"), ("rejections", jtexts xs)]
  | .silent => Json.mkObj [("state", .str "silent")]

def Dest.json : Dest → Json
  | .next t => Json.mkObj [("kind", .str "then"), ("surfaces", jtexts [t])]
  | .candidates xs => Json.mkObj [("kind", .str "default"), ("surfaces", jtexts xs)]
  | .stay => Json.mkObj [("kind", .str "stay"), ("surfaces", jtexts [])]

def Offer.json (o : Offer) : Json :=
  Json.mkObj [("name", .str o.name), ("label", .str o.label), ("prominence", .str o.prominence),
    ("confirm", .bool o.confirm), ("assent", jtext o.assent), ("rendered", .bool o.rendered),
    ("enablement", o.enablement.json), ("destination", o.dest.json), ("line", toJson o.line)]

def RView.json (v : RView) : Json :=
  Json.mkObj [("name", .str v.name), ("self", jtext v.self), ("primary", jtexts v.primary),
    ("secondary", jtexts v.secondary), ("onDemand", jtexts v.onDemand), ("defaulted", jtexts v.defaulted)]

def RSurface.json (s : RSurface) : Json :=
  Json.mkObj [("name", .str s.name), ("heading", .str s.heading),
    ("kind", .str (if !s.default then "composed" else if s.views.isEmpty then "bareForm" else "default")),
    ("bound", .bool s.bound), ("for", jtexts s.audience),
    ("during", jlist (fun c => .str (c.1 ++ "." ++ c.2)) s.claims),
    ("views", jlist RView.json s.views), ("commands", jlist Offer.json s.commands), ("line", toJson s.line)]

def Move.json (m : Move) : Json :=
  Json.mkObj [("slice", .str m.slice), ("how", jtexts m.how), ("view", .str m.view),
    ("surface", .str m.surface), ("tied", jtexts m.tied)]

def Finding.json (f : Finding) : Json :=
  Json.mkObj [("check", .str f.check), ("level", .str f.level), ("text", .str f.text), ("line", toJson f.line)]

def cellJson (em : Em) (xm : Xm) (p : Persona) (cell : Cell) : Json :=
  Json.mkObj [("persona", .str p.name), ("model", jtext (cell.map (·.1))), ("phase", jtext (cell.map (·.2))),
    ("standing", .str (standing em xm p cell).name),
    ("live", jtexts (em.commands.filter (em.live · cell))),
    ("surfaces", jlist RSurface.json (resolve em xm p cell)),
    ("selection", jlist Move.json (selection em xm p cell))]

def report (pair : Pair) : Json × List Finding :=
  let em := pair.em
  let xm := pair.xm
  let ps := personas em xm
  let findings := checks em xm
  (Json.mkObj [
    ("document", .str pair.path),
    ("personas", jlist (fun p => Json.mkObj [("name", .str p.name), ("role", jtext p.role),
        ("norm", jtext (p.role.map normRole)), ("implicit", .bool p.implicit), ("entry", jtext (entry em xm p)),
        ("navigation", jtexts (globalNav xm p)), ("reach", jtexts (reach em xm p))]) ps),
    ("models", jlist (fun m => Json.mkObj [("name", .str m.name), ("phases", jtexts m.phases)]) em.models),
    ("commands", jlist (fun c => Json.mkObj [("name", .str c), ("automated", .bool (em.automated c)),
        ("terminalView", jtext ((em.terminalOf c).map refOf)),
        ("initiators", jlist (fun i => Json.mkObj [("role", .str i.role), ("norm", .str i.norm),
          ("origin", .str i.origin), ("auto", .bool i.auto)]) (em.initiatorsOf c))]) em.commands),
    ("cells", jlist id (ps.flatMap fun p => em.cells.map (cellJson em xm p))),
    ("unidentified", Json.mkObj [("entryForm", jtext (bareEntryForm em xm)),
        ("surfaces", jlist RSurface.json (resolve em xm unidentified none))]),
    ("findings", jlist Finding.json findings)], findings)

end S4
