import S4.Model

/-!
# The resolver

For a persona and a cell (no phase, or one phase of one decision model) `resolve` gives the abstract
surfaces: which views with their fields by tier, which commands in order with prominence, `confirm`,
`then` or the default destination, whether the command is rendered to this persona and how the
Event Model's scenarios enable it. Where the xm is silent the defaults of the specification are
derived from the Event Model. Every choice the prose left is in DEFINITION.md under the number
named here. No geometry.
-/

namespace S4

/-! ## Who may send what -/

/-- The initiator set of a command: the initiators of every slice it heads. -/
def Em.initiatorsOf (em : Em) (c : String) : List Initiator :=
  (em.slices.filter fun sl => sl.command == some c).flatMap (·.initiators)

/-- The commands initiators attach to. -/
def Em.commands (em : Em) : List String := (em.slices.filterMap (·.command)).eraseDups

def Em.automated (em : Em) (c : String) : Bool := (em.initiatorsOf c).any (·.auto)

/-- The role clause of the enablement default (D3, D7). -/
def admits (em : Em) (p : Persona) (c : String) : Bool :=
  match p.role with
  | none => false
  | some r => (em.initiatorsOf c).any fun i => !i.auto && i.norm == normRole r

/-- D1: the personas written, or one per actor role of the Event Model. -/
def personas (em : Em) (xm : Xm) : List Persona :=
  if xm.personas.isEmpty then
    ((em.slices.flatMap (·.initiators)).filter (!·.auto)).foldl (init := []) fun acc i =>
      if acc.any fun p => p.role.map normRole == some i.norm then acc
      else acc ++ [{ name := i.role, role := some i.role, implicit := true }]
  else xm.personas

/-! ## Cells and activation (D4, D5) -/

/-- No phase, or a phase of a decision model. -/
abbrev Cell := Option (String × String)

def Em.cells (em : Em) : List Cell :=
  none :: em.models.flatMap fun m => m.phases.map fun v => some (m.name, v)

def During.isAll (d : During) : Bool := d.bare.isEmpty && d.perModel.isEmpty

/-- The (model, phase) pairs a `during` resolves to. -/
def During.claims (em : Em) (d : During) : List (String × String) :=
  (d.bare.flatMap fun v =>
    match em.models.filter (·.phases.contains v) with
    | [m] => [(m.name, v)]
    | _ => []) ++
  d.perModel.flatMap fun e =>
    (e.2.filter fun v => em.models.any fun m => m.name == (splitRef e.1).2 && m.phases.contains v).map
      fun v => ((splitRef e.1).2, v)

def Surface.active (em : Em) (s : Surface) (cell : Cell) : Bool :=
  s.during.isAll || match cell with
    | none => false
    | some c => (s.during.claims em).contains c

def Surface.appliesTo (s : Surface) (p : Persona) : Bool := s.audience.isEmpty || s.audience.contains p.name

/-! ## Composition and the default surfaces (D6) -/

def Item.command? : Item → Option CommandItem
  | .command c => some c
  | .view _ => none

def Item.view? : Item → Option ViewItem
  | .view v => some v
  | .command _ => none

def Surface.commandItems (s : Surface) : List CommandItem := s.compose.filterMap Item.command?

def Surface.viewItems (s : Surface) : List ViewItem := s.compose.filterMap Item.view?

def Surface.composes (s : Surface) (view : String × String) : Bool := s.viewItems.any fun v => splitRef v.ref == view

def Xm.composesCommand (xm : Xm) (c : String) : Bool := xm.surfaces.any fun s => s.commandItems.any (·.name == c)

def Xm.composesView (xm : Xm) (view : String × String) : Bool := xm.surfaces.any (·.composes view)

def bareItem (c : String) (line : Nat) : CommandItem :=
  { name := c, prominence := "primary", confirm := none, next := none, line }

def defaultViews (xm : Xm) (sl : Slice) : List Item :=
  (sl.views.eraseDups.filter fun v => !xm.composesView v).map fun v =>
    .view { ref := refOf v, primary := [], secondary := [], onDemand := [], self := none, line := sl.line }

def defaultCommands (xm : Xm) (sl : Slice) : List Item :=
  match sl.command with
  | some c => if xm.composesCommand c then [] else [.command (bareItem c sl.line)]
  | none => []

/-- What a slice still owes the experience once the xm has composed what it composes. -/
def defaultSurface (xm : Xm) (sl : Slice) : Surface :=
  { name := sl.name, audience := [], during := { bare := [], perModel := [] },
    compose := defaultViews xm sl ++ defaultCommands xm sl, line := sl.line, default := true }

def defaultSurfaces (em : Em) (xm : Xm) : List Surface :=
  (em.slices.map (defaultSurface xm)).filter fun s => !s.compose.isEmpty

/-- The surfaces written, then the default ones, in document order. -/
def allSurfaces (em : Em) (xm : Xm) : List Surface := xm.surfaces ++ defaultSurfaces em xm

/-! ## Views (D9) -/

def Em.findView (em : Em) (ref : String) : Option View :=
  (em.views.find? fun v => (v.lane, v.name) == splitRef ref) <|> (em.states.find? fun v => v.name == (splitRef ref).2)

structure RView where
  name : String
  self : Option String
  primary : List String
  secondary : List String
  onDemand : List String
  /-- The fields no tier lists, which the default puts last in `primary`. -/
  defaulted : List String

def resolveView (em : Em) (v : ViewItem) : RView :=
  let listed := v.primary ++ v.secondary ++ v.onDemand
  let defaulted := ((((em.findView v.ref).map (·.fields)).getD []).filter fun f => !f.param && !listed.contains f.name).map (·.name)
  { name := v.ref, self := v.self, primary := v.primary ++ defaulted, secondary := v.secondary, onDemand := v.onDemand, defaulted }

/-! ## Commands: enablement (D8), destination (D14) -/

def Scenario.inCell (s : Scenario) : Cell → Bool
  | none => s.phase.isNone
  | some c => s.state == some c.1 && s.phase == some c.2

/-- A command with a success scenario in the cell. -/
def Em.live (em : Em) (c : String) (cell : Cell) : Bool :=
  em.scenarios.any fun s => s.command == c && s.inCell cell && s.success

/-- A rejection that the state decides: a success scenario sends the same props from another state. -/
def Em.blocking (em : Em) (r : Scenario) : Bool :=
  !r.success && r.rejection.isSome &&
    em.scenarios.any fun s => s.success && s.command == r.command && s.whenProps == r.whenProps && s.given != r.given

inductive Enablement where
  | enabled
  | mayBlock (rejections : List String)
  | disabled (rejections : List String)
  | silent

def enablement (em : Em) (c : String) (cell : Cell) : Enablement :=
  let blocks := ((em.scenarios.filter fun s => s.command == c && s.inCell cell && em.blocking s).filterMap (·.rejection)).eraseDups
  if em.live c cell then (if blocks.isEmpty then .enabled else .mayBlock blocks)
  else if blocks.isEmpty then .silent else .disabled blocks

inductive Dest where
  /-- `then`. -/
  | next (surface : String)
  /-- The surfaces composing the terminal view of the command's slice; the phase picks one. -/
  | candidates (surfaces : List String)
  | stay

def Em.terminalOf (em : Em) (c : String) : Option (String × String) :=
  (em.slices.filter fun sl => sl.command == some c).findSome? (·.terminal)

def destination (em : Em) (all : List Surface) (p : Persona) (issuing : String) (c : CommandItem) : Dest :=
  match c.next, em.terminalOf c.name with
  | some t, _ => .next t
  | none, none => .stay
  | none, some view =>
    match (all.filter fun s => s.appliesTo p && s.composes view && s.name != issuing).map (·.name) with
    | [] => .stay
    | names => .candidates names

/-! ## Labels (D11) -/

def Xm.label (xm : Xm) (element : String) : String :=
  ((xm.labels.find? (·.element == element)).bind (·.self)).getD element

def Xm.assent (xm : Xm) (command : String) : Option String :=
  (xm.labels.find? (·.element == command)).bind (·.confirm)

/-! ## The abstract surface -/

structure Offer where
  name : String
  label : String
  prominence : String
  confirm : Bool
  assent : Option String
  /-- The role clause: withheld commands stay in the list with `false` (D7). -/
  rendered : Bool
  enablement : Enablement
  dest : Dest
  line : Nat

structure RSurface where
  name : String
  heading : String
  default : Bool
  /-- Active in this cell by a `during`, not by having none. -/
  bound : Bool
  audience : List String
  claims : List (String × String)
  views : List RView
  commands : List Offer
  line : Nat

def offer (em : Em) (xm : Xm) (all : List Surface) (p : Persona) (cell : Cell) (issuing : String) (c : CommandItem) : Offer :=
  { name := c.name, label := xm.label c.name, prominence := c.prominence, confirm := c.confirm == some "true",
    assent := xm.assent c.name, rendered := admits em p c.name, enablement := enablement em c.name cell,
    dest := destination em all p issuing c, line := c.line }

def resolveSurface (em : Em) (xm : Xm) (all : List Surface) (p : Persona) (cell : Cell) (s : Surface) : RSurface :=
  { name := s.name, heading := xm.label s.name, default := s.default, bound := !s.during.isAll,
    audience := s.audience, claims := s.during.claims em, line := s.line,
    views := s.viewItems.map (resolveView em),
    commands := s.commandItems.map (offer em xm all p cell s.name) }

/-- What a persona has in a cell: the surfaces that apply to her and are active, written then default. -/
def resolve (em : Em) (xm : Xm) (p : Persona) (cell : Cell) : List RSurface :=
  ((allSurfaces em xm).filter fun s => s.appliesTo p && s.active em cell).map
    (resolveSurface em xm (allSurfaces em xm) p cell)

/-! ## Navigation (D12, D13, D15, D16) -/

def globalNav (xm : Xm) (p : Persona) : List String :=
  (xm.surfaces.filter fun s => s.during.isAll && s.appliesTo p).map (·.name)

def entry (em : Em) (xm : Xm) (p : Persona) : Option String :=
  match globalNav xm p with
  | first :: _ => some first
  | [] => (em.slices.find? fun sl =>
      !(defaultSurface xm sl).compose.isEmpty && (sl.command.map (admits em p)).getD false).map (·.name)

def Offer.offerable (o : Offer) : Bool :=
  o.rendered && match o.enablement with
    | .disabled _ => false
    | _ => true

/-- Where a slice's event puts a persona within a cell, and how the slice moves her. -/
structure Move where
  slice : String
  how : List String
  view : String
  surface : String
  tied : List String

def selection (em : Em) (xm : Xm) (p : Persona) (cell : Cell) : List Move :=
  let bound := (resolve em xm p cell).filter (·.bound)
  em.slices.filterMap fun sl =>
    match sl.command, sl.terminal with
    | some _, some view =>
      let tied := bound.filter fun r => r.views.any fun v => splitRef v.name == view
      let mine := p.role.map normRole
      let how := (if sl.initiators.any fun i => !i.auto && some i.norm == mine then ["own"] else []) ++
        (if sl.initiators.any (·.auto) then ["automation"] else []) ++
        (if sl.initiators.any fun i => !i.auto && some i.norm != mine then ["other"] else [])
      match tied.filter (·.commands.any Offer.offerable) ++ tied.filter (!·.commands.any Offer.offerable) with
      | first :: _ => some { slice := sl.name, how, view := refOf view, surface := first.name, tied := tied.map (·.name) }
      | [] => none
    | _, _ => none

/-- D16: the viewer with no persona. -/
def unidentified : Persona := { name := "", role := none }

def bareEntryForm (em : Em) (xm : Xm) : Option String :=
  ((defaultSurfaces em xm).find? fun s => s.viewItems.isEmpty).map (·.name)

end S4
