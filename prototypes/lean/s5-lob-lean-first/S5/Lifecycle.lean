import S5.Refutations

/-!
# lob-ap `Invoice`: the finite phase machine of B1

`DEFINITION.md`, last section. The machine has an edge from phase p to phase q when B1's table lets some kind of
command through in p and its accepted decision can lead to q. It is tied to B1 both ways:

- `B1_follows_the_machine`: no accepted decision on a reachable state leaves the edges (every state, command and
  context);
- `every_edge_is_taken`: each of the 18 edges is taken by a concrete decision on a state played from the empty
  state.

The three facts on the machine are proved by kernel `decide`: every phase is reachable from the empty state; from
every non-terminal phase a terminal phase is reachable; the terminal phases are exactly voided and discarded.
`B1_can_always_move_on` then says the same of states and not of phases: no reachable invoice is stuck.
-/

namespace AP

/-! ## The machine -/

/-- Where an accepted command of this kind leads from phase `p`: read off `evolve`. A release returns to the
phase held from, which for B1 is submitted or approved (I5). -/
def Kind.leadsTo : Kind → Phase → List Phase
  | .EditDraft, p | .RemindApprovers, p => [p]
  | .DiscardDraft, _ => [.discarded]
  | .SubmitInvoice, _ => [.submitted]
  | .WithdrawSubmission, _ | .ReopenInvoice, _ => [.draft]
  | .ApproveInvoice, _ | .ApproveInvoices, _ | .ReversePayment, _ => [.approved]
  | .RejectInvoice, _ => [.rejected]
  | .HoldInvoice, _ => [.onHold]
  | .ReleaseHold, _ => [.submitted, .approved]
  | .SchedulePayment, _ => [.scheduled]
  | .ExecutePaymentRun, _ => [.paid]
  | .VoidInvoice, _ => [.voided]

/-- The edges out of a phase, for a phase table. `none` is the empty state: `DraftInvoice` leads to draft. -/
def successors (pol : Policy) : Option Phase → List Phase
  | none => [.draft]
  | some p => Kind.all.flatMap fun kind => if pol kind p then kind.leadsTo p else []

/-- A path of one or more edges. -/
inductive Path (pol : Policy) (start : Option Phase) : Phase → Prop
  | edge {q : Phase} : q ∈ successors pol start → Path pol start q
  | next {q r : Phase} : Path pol start q → r ∈ successors pol (some q) → Path pol start r

/-- A phase is terminal when it has no edge to another phase. -/
def terminal (pol : Policy) (p : Phase) : Bool :=
  (successors pol (some p)).all fun q => q == p

/-! ## Reachability in the machine, computed -/

def addNew (seen : List Phase) : List Phase → List Phase
  | [] => seen
  | q :: rest => addNew (if seen.contains q then seen else seen ++ [q]) rest

/-- `fuel` rounds of adding the successors of everything seen. -/
def closure (pol : Policy) : Nat → List Phase → List Phase
  | 0, seen => seen
  | fuel + 1, seen => closure pol fuel (addNew seen (seen.flatMap fun p => successors pol (some p)))

/-- The phases reachable from `start` by one or more edges. Nine rounds are enough for nine phases. -/
def reach (pol : Policy) (start : Option Phase) : List Phase :=
  closure pol 9 (successors pol start)

theorem addNew_sound {P : Phase → Prop} :
    ∀ (new seen : List Phase), (∀ q ∈ seen, P q) → (∀ q ∈ new, P q) → ∀ q ∈ addNew seen new, P q
  | [], _, hseen, _ => hseen
  | r :: rest, seen, hseen, hnew => by
    refine addNew_sound rest _ ?_ (fun q hq => hnew q (List.mem_cons_of_mem _ hq))
    intro q hq
    split at hq
    · exact hseen q hq
    · rcases List.mem_append.mp hq with hq | hq
      · exact hseen q hq
      · rw [List.mem_singleton.mp hq]
        exact hnew r List.mem_cons_self

theorem closure_sound {pol : Policy} {start : Option Phase} :
    ∀ (fuel : Nat) (seen : List Phase), (∀ q ∈ seen, Path pol start q) →
      ∀ q ∈ closure pol fuel seen, Path pol start q
  | 0, _, hseen => hseen
  | fuel + 1, seen, hseen => by
    refine closure_sound fuel _ (addNew_sound _ seen hseen ?_)
    intro r hr
    obtain ⟨q, hq, hrq⟩ := List.mem_flatMap.mp hr
    exact .next (hseen q hq) hrq

/-- What `reach` lists is reachable. -/
theorem path_of_mem_reach {pol : Policy} {start : Option Phase} {q : Phase} (h : q ∈ reach pol start) :
    Path pol start q :=
  closure_sound 9 _ (fun _ hq => .edge hq) q h

/-! ## The three facts, by kernel `decide` -/

theorem every_phase_is_listed : ∀ p ∈ Phase.all, p ∈ reach lifecycle none := by
  decide

/-- **Every phase is reachable from the empty state.** -/
theorem every_phase_is_reachable (p : Phase) : Path lifecycle none p :=
  path_of_mem_reach (every_phase_is_listed p (Phase.mem_all p))

/-- **The terminal phases are exactly voided and discarded.** -/
theorem the_terminal_phases (p : Phase) : terminal lifecycle p = true ↔ p = .voided ∨ p = .discarded := by
  cases p <;> decide

theorem a_terminal_phase_is_listed :
    ∀ p ∈ Phase.all, terminal lifecycle p = false → ∃ q ∈ reach lifecycle (some p), terminal lifecycle q = true := by
  decide

/-- **From every non-terminal phase a terminal phase is reachable.** -/
theorem a_terminal_phase_is_reachable (p : Phase) (h : terminal lifecycle p = false) :
    ∃ q, Path lifecycle (some p) q ∧ terminal lifecycle q = true := by
  obtain ⟨q, hq, hterminal⟩ := a_terminal_phase_is_listed p (Phase.mem_all p) h
  exact ⟨q, path_of_mem_reach hq, hterminal⟩

/-- The machine has 19 edges labelled by a kind of command, between 18 distinct pairs of phases (both ways of
approving lead from submitted to approved). -/
theorem the_machine_has_18_edges :
    ((none :: Phase.all.map some).map fun p => (successors lifecycle p).length).sum = 19 ∧
    ((none :: Phase.all.map some).map fun p => (addNew [] (successors lifecycle p)).length).sum = 18 := by
  decide

/-- For contrast, B0's table: no phase is terminal. From every phase some command leads to another phase. -/
theorem B0_has_no_terminal_phase : ∀ p ∈ Phase.all, terminal asScenariosShow p = false := by
  decide

/-! ## The machine is B1's -/

/-- **No accepted decision of B1 on a reachable state leaves the edges.** -/
theorem B1_follows_the_machine {log : List Decision} {s : Invoice} {c : Command} {ctx : Context}
    {es : List Event} (h : Reachable B1 log s) (hd : B1.decide s c ctx = .ok es) :
    ∃ q ∈ successors lifecycle s.phase, (es.foldl evolve s).phase = some q := by
  have hs := step1_of_move (good_reachable h).hold.1 (move_of_ok hd)
  cases hs <;> simp_all only [List.foldl, evolve] <;> exact ⟨_, by decide, rfl⟩

namespace Witnesses

open Fixtures Refutations

/-! One script per edge: its last command takes the edge. -/

def toDraft : List (Context × Command) := [drafts clerk [line1]]
def toSubmitted : List (Context × Command) := toDraft ++ [submits clerk 1]
def toRejected : List (Context × Command) := toSubmitted ++ [rejects approver 2]
def toHeldFromSubmitted : List (Context × Command) := toSubmitted ++ [holds controller 2]
def toApproved : List (Context × Command) := toSubmitted ++ [approves approver 2]
def toHeldFromApproved : List (Context × Command) := toApproved ++ [holds controller 3]
def toScheduled : List (Context × Command) := toApproved ++ [schedules clerk 3]
def toPaid : List (Context × Command) := toScheduled ++ [runs 12500]

def all : List (List (Context × Command)) :=
  [ toDraft,                                  -- (empty) → draft      DraftInvoice
    toDraft ++ [edits clerk 1 [line1]],       -- draft → draft        EditDraft
    toDraft ++ [discards clerk 1],            -- draft → discarded    DiscardDraft
    toSubmitted,                              -- draft → submitted    SubmitInvoice
    toSubmitted ++ [withdraws clerk 2],       -- submitted → draft    WithdrawSubmission
    toSubmitted ++ [reminds],                 -- submitted → submitted  RemindApprovers
    toRejected,                               -- submitted → rejected RejectInvoice
    toRejected ++ [reopens clerk 3],          -- rejected → draft     ReopenInvoice
    toHeldFromSubmitted,                      -- submitted → onHold   HoldInvoice
    toHeldFromSubmitted ++ [releases controller 3],  -- onHold → submitted  ReleaseHold
    toApproved,                               -- submitted → approved ApproveInvoice
    toHeldFromApproved,                       -- approved → onHold    HoldInvoice
    toHeldFromApproved ++ [releases controller 4],   -- onHold → approved   ReleaseHold
    toApproved ++ [voids approver 3],         -- approved → voided    VoidInvoice
    toScheduled,                              -- approved → scheduled SchedulePayment
    toScheduled ++ [voids approver 4],        -- scheduled → voided   VoidInvoice
    toPaid,                                   -- scheduled → paid     ExecutePaymentRun
    toPaid ++ [reverses clerk 6] ]            -- paid → approved      ReversePayment

/-- The edge a script's last command takes, if every command of the script was accepted. -/
def edgeOf (script : List (Context × Command)) : Option (Option Phase × Option Phase) :=
  if (play B1 script).1.length = script.length then
    some ((play B1 script.dropLast).2.phase, (play B1 script).2.phase)
  else none

/-- The edges the eighteen scripts take: every command accepted, and these are the phases before and after the
last one. -/
theorem edges_taken :
    all.map edgeOf =
      [ some (none, some .draft), some (some .draft, some .draft), some (some .draft, some .discarded),
        some (some .draft, some .submitted), some (some .submitted, some .draft),
        some (some .submitted, some .submitted), some (some .submitted, some .rejected),
        some (some .rejected, some .draft), some (some .submitted, some .onHold),
        some (some .onHold, some .submitted), some (some .submitted, some .approved),
        some (some .approved, some .onHold), some (some .onHold, some .approved),
        some (some .approved, some .voided), some (some .approved, some .scheduled),
        some (some .scheduled, some .voided), some (some .scheduled, some .paid),
        some (some .paid, some .approved) ] := by
  decide

/-- **Every edge of the machine is taken** by a decision of B1 on a state played from the empty state. -/
theorem every_edge_is_taken :
    ∀ p ∈ none :: Phase.all.map some, ∀ q ∈ successors lifecycle p, some (p, some q) ∈ all.map edgeOf := by
  rw [edges_taken]
  decide

end Witnesses

end AP
