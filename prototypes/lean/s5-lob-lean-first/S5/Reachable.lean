import S5.Decider

/-!
# lob-ap `Invoice`: the log of decisions, and what "reachable" means

`DEFINITION.md`, section (b). A state is reachable, with its log, when it is the empty state, or comes from a
reachable one by folding the events of an accepted decision (any command, any context), or by a change of the
supplier's status, which is the one state prop no Invoice event carries.
-/

namespace AP

/-- One accepted decision, as an audit log would keep it. -/
structure Decision where
  /-- The state the decision read. -/
  before : Invoice
  command : Command
  /-- `context.actor`. -/
  actor : Guid
  /-- `context.approvalLimit context.actor`, as the context gave it at that moment. -/
  actorLimit : Int
  /-- What it appended. -/
  events : List Event
  deriving DecidableEq, Repr

def Decision.of (s : Invoice) (c : Command) (ctx : Context) (es : List Event) : Decision :=
  { before := s, command := c, actor := ctx.actor, actorLimit := ctx.approvalLimit ctx.actor, events := es }

/-- A log of accepted decisions, oldest first, and the state folded from it. -/
inductive Reachable (b : Body) : List Decision → Invoice → Prop
  | empty : Reachable b [] initial
  | step {log : List Decision} {s : Invoice} {c : Command} {ctx : Context} {es : List Event} :
      Reachable b log s → b.decide s c ctx = .ok es →
      Reachable b (log ++ [Decision.of s c ctx es]) (es.foldl b.evolve s)
  | supplierChanged {log : List Decision} {s : Invoice} (status : SupplierStatus) :
      Reachable b log s → Reachable b log { s with supplierStatus := status }

/-! ## Playing a script from the empty state -/

/-- One move of a script: decide, and if accepted, log the decision and fold its events. A rejection changes
nothing. -/
def playStep (b : Body) (acc : List Decision × Invoice) (move : Context × Command) : List Decision × Invoice :=
  match b.decide acc.2 move.2 move.1 with
  | .ok es => (acc.1 ++ [Decision.of acc.2 move.2 move.1 es], es.foldl b.evolve acc.2)
  | .error _ => acc

/-- A script played from the empty state: the log and the state it ends in. -/
def play (b : Body) (script : List (Context × Command)) : List Decision × Invoice :=
  script.foldl (playStep b) ([], initial)

theorem reachable_playStep {b : Body} {acc : List Decision × Invoice} (h : Reachable b acc.1 acc.2)
    (move : Context × Command) : Reachable b (playStep b acc move).1 (playStep b acc move).2 := by
  unfold playStep
  split
  · next es hd => exact .step h hd
  · exact h

theorem reachable_foldl_playStep {b : Body} :
    ∀ (script : List (Context × Command)) (acc : List Decision × Invoice), Reachable b acc.1 acc.2 →
      Reachable b (script.foldl (playStep b) acc).1 (script.foldl (playStep b) acc).2
  | [], _, h => h
  | move :: rest, acc, h => reachable_foldl_playStep rest (playStep b acc move) (reachable_playStep h move)

/-- Whatever is played from the empty state is reachable. -/
theorem reachable_play (b : Body) (script : List (Context × Command)) :
    Reachable b (play b script).1 (play b script).2 :=
  reachable_foldl_playStep script ([], initial) .empty

end AP
