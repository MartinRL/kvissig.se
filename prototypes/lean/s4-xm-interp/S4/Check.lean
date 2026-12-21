import S4.Resolve

/-!
# What leaves a person or a command stranded

Three checks over a resolved document pair (DEFINITION.md, "The checks"), the analogue of
`chex-lean/Chex3/Check.lean`:

- C-i: every command is sent by someone: rendered to a persona in some cell, or automated.
- C-ii: no persona is stuck in a cell where the Event Model has a command that can succeed.
- C-iii: every `then` and every journey step exists and can be reached by its persona.

A `finding` fails the check; a `note` is what the definition says to list beside it.
-/

namespace S4

structure Finding where
  check : String
  level : String
  text : String
  /-- The line in the xm file, 0 where there is none. -/
  line : Nat := 0

def cellName : Cell → String
  | none => "(no phase)"
  | some c => c.1 ++ "." ++ c.2

def names (xs : List String) : String := ", ".intercalate xs

def Em.initiatorText (em : Em) (c : String) : String :=
  names ((em.initiatorsOf c).map fun i => (if i.auto then "auto " else "") ++ i.norm)

/-! ## C-i -/

def rendersIn (em : Em) (xm : Xm) (p : Persona) (cell : Cell) (c : String) : Bool :=
  (resolve em xm p cell).any fun s => s.commands.any fun o => o.name == c && o.rendered

def rendersTo (em : Em) (xm : Xm) (p : Persona) (c : String) : Bool :=
  em.cells.any fun cell => rendersIn em xm p cell c

/-- The commands nobody sends. -/
def unsent (em : Em) (xm : Xm) : List String :=
  em.commands.filter fun c => !em.automated c && !(personas em xm).any fun p => rendersTo em xm p c

def checkSent (em : Em) (xm : Xm) : List Finding :=
  let ps := personas em xm
  (unsent em xm).map (fun c =>
    { check := "i", level := "finding",
      text := s!"command '{c}' is rendered to no persona in any cell and no automation initiates it (initiators: {em.initiatorText c})" }) ++
  (xm.surfaces.flatMap fun s => s.commandItems.filterMap fun c =>
    let mine := ps.filter s.appliesTo
    if mine.any (admits em · c.name) then none else some
      { check := "i", level := "note", line := c.line,
        text := s!"surface '{s.name}' composes '{c.name}', which is rendered to none of its personas ({names (mine.map (·.name))}); initiators: {em.initiatorText c.name}" }) ++
  (ps.flatMap fun p => (em.commands.filter fun c => admits em p c && !rendersTo em xm p c).map fun c =>
    { check := "i", level := "note",
      text := s!"persona '{p.name}' may initiate '{c}' by the Event Model, and no cell renders it to her: it is composed only where she is not" })

/-! ## C-ii -/

inductive Standing where
  | terminal
  | acts
  | waits
  | stuck

def Standing.name : Standing → String
  | .terminal => "terminal"
  | .acts => "acts"
  | .waits => "waits"
  | .stuck => "stuck"

/-- The persona is rendered the command in the cell, it is live there and not disabled. -/
def actsWith (em : Em) (xm : Xm) (p : Persona) (cell : Cell) (c : String) : Bool :=
  em.live c cell && (resolve em xm p cell).any fun s => s.commands.any fun o => o.name == c && o.offerable

def standing (em : Em) (xm : Xm) (p : Persona) (cell : Cell) : Standing :=
  let live := em.commands.filter (em.live · cell)
  if live.isEmpty then .terminal
  else if live.any (actsWith em xm p cell) then .acts
  else if live.any fun c => em.automated c || (personas em xm).any fun q => q.name != p.name && actsWith em xm q cell c
  then .waits
  else .stuck

def checkStuck (em : Em) (xm : Xm) : List Finding :=
  (personas em xm).flatMap fun p => (em.cells.filter Option.isSome).flatMap fun cell =>
    let surfaces := resolve em xm p cell
    let live := names (em.commands.filter (em.live · cell))
    (match standing em xm p cell with
      | .stuck => [{ check := "ii", level := "finding",
                     text := s!"persona '{p.name}' is stuck in {cellName cell}: the Event Model lets [{live}] succeed there, none is rendered to her, to another persona or sent by an automation" }]
      | .terminal => []
      | _ => if surfaces.any (·.commands.any (·.rendered)) then [] else
          [{ check := "ii", level := "note", text := s!"persona '{p.name}' is rendered no command at all in {cellName cell}" }]) ++
    (if surfaces.any (·.bound) then [] else
      [{ check := "ii", level := "note", text := s!"persona '{p.name}' has no `during`-bound surface in {cellName cell} (empty cell)" }])

/-! ## C-iii -/

/-- The surfaces the events of automations and of other roles put a persona on. -/
def movedTo (em : Em) (all : List Surface) (p : Persona) : List String :=
  em.slices.flatMap fun sl =>
    match sl.command, sl.terminal with
    | some _, some view =>
      if sl.initiators.any fun i => i.auto || some i.norm != p.role.map normRole
      then (all.filter fun s => s.appliesTo p && s.composes view).map (·.name)
      else []
    | _, _ => []

def reachStep (em : Em) (all : List Surface) (p : Persona) (seen : List String) : List String :=
  (seen ++ (all.filter fun s => seen.contains s.name && s.appliesTo p).flatMap fun s =>
    s.commandItems.flatMap fun c =>
      if admits em p c.name then
        match destination em all p s.name c with
        | .next t => if all.any fun x => x.name == t && x.appliesTo p then [t] else []
        | .candidates surfaces => surfaces
        | .stay => []
      else []).eraseDups

/-- REACH(P): entry, global navigation, the default surfaces, what events move her to, and from there
every destination of a command she is rendered. -/
def reach (em : Em) (xm : Xm) (p : Persona) : List String :=
  let all := allSurfaces em xm
  let start := ((entry em xm p).toList ++ globalNav xm p ++ (all.filter (·.default)).map (·.name) ++ movedTo em all p).eraseDups
  (List.range all.length).foldl (fun seen _ => reachStep em all p seen) start

/-- The persona is rendered the command on a surface she reaches. -/
def performs (em : Em) (all : List Surface) (reached : List String) (p : Persona) (c : String) : Bool :=
  admits em p c && all.any fun s => reached.contains s.name && s.appliesTo p && s.commandItems.any (·.name == c)

def checkReach (em : Em) (xm : Xm) : List Finding :=
  let all := allSurfaces em xm
  let ps := personas em xm
  let table := ps.map fun p => (p.name, reach em xm p)
  let reached (p : Persona) : List String := ((table.find? (·.1 == p.name)).map (·.2)).getD []
  let finding (line : Nat) (text : String) : Finding := { check := "iii", level := "finding", text, line }
  (xm.surfaces.flatMap fun s => s.commandItems.flatMap fun c =>
    match c.next with
    | none => []
    | some t =>
      match xm.surfaces.find? (·.name == t) with
      | none => [finding c.line s!"surface '{s.name}': '{c.name}' then '{t}' names no surface"]
      | some target =>
        let mine := ps.filter s.appliesTo
        ((mine.filter (!target.appliesTo ·)).map fun p =>
          finding c.line s!"surface '{s.name}': '{c.name}' then '{t}' does not apply to persona '{p.name}'") ++
        ((mine.filter fun p => admits em p c.name && target.appliesTo p && !(reached p).contains t).map fun p =>
          finding c.line s!"surface '{s.name}': '{c.name}' then '{t}' cannot be reached by persona '{p.name}'")) ++
  (xm.journeys.flatMap fun j =>
    let walkers := ps.filter fun p => j.audience.isEmpty || j.audience.contains p.name
    j.slices.flatMap fun step =>
      match em.slices.find? (·.name == step) with
      | none => [finding j.line s!"journey '{j.name}' walks slice '{step}', which the Event Model does not have"]
      | some sl => walkers.flatMap fun p =>
        match sl.command with
        | none =>
          if all.any fun s => (reached p).contains s.name && s.appliesTo p && sl.views.any s.composes then []
          else [finding j.line s!"journey '{j.name}' for '{p.name}': no view of step '{step}' is on a surface she reaches"]
        | some c =>
          if performs em all (reached p) p c || em.automated c then [] else
            match (ps.filter fun q => q.name != p.name && performs em all (reached q) q c).map (·.name) with
            | [] => [finding j.line s!"journey '{j.name}' for '{p.name}': step '{step}' cannot be reached: '{c}' is rendered to nobody on a surface they reach"]
            | others =>
              if others.any fun q => walkers.any (·.name == q) then [] else
                [{ check := "iii", level := "note", line := j.line,
                   text := s!"journey '{j.name}' for '{p.name}': step '{step}' is performed only by {names others}, outside the journey's `for`; '{c}' is not rendered to '{p.name}' (initiators: {em.initiatorText c})" }]) ++
  (ps.flatMap fun p => (xm.surfaces.filter fun s => s.appliesTo p && !(reached p).contains s.name).map fun s =>
    { check := "iii", level := "note", line := s.line,
      text := s!"surface '{s.name}' applies to '{p.name}' and nothing leads her to it" })

def checks (em : Em) (xm : Xm) : List Finding := checkSent em xm ++ checkStuck em xm ++ checkReach em xm

end S4
