import S5

/-!
`#print axioms` on the main theorems (step 7 of the brief).
Run from the spike's folder, after `lake build`: `lake env lean scripts/Axioms.lean`.
-/

open AP

-- the tests as theorems (some of each kind, per body)
#print axioms Holds.B1.complete_draft_can_be_submitted
#print axioms Holds.B1.due_invoices_are_paid_by_the_run
#print axioms Holds.B1.reversal_returns_a_paid_invoice_to_approved
#print axioms Holds.B0.due_invoices_are_paid_by_the_run
#print axioms Holds.E0.state_folds_the_approval_and_payment_path
#print axioms Holds.E1.state_folds_the_approval_and_payment_path
#print axioms Holds.M.complete_draft_can_be_submitted

-- the two tables against the scenarios
#print axioms lifecycle_is_the_accepted_cells
#print axioms the_tables_differ_exactly_where_no_scenario_looks

-- what an accepted decision is
#print axioms move_of_ok
#print axioms step1_of_move
#print axioms good_reachable

-- the invariants for B1
#print axioms segregationOfDuties_for_every_table
#print axioms B1_segregationOfDuties
#print axioms B1_approvedWithinLimit
#print axioms B1_positiveTotal
#print axioms B1_terminalIsFinal
#print axioms B1_holdRemembers
#print axioms B1_paidAfterApprovedAndScheduled
#print axioms B1_compensationsCarryTheTotal
#print axioms pays_the_total_if_the_view_is_right

-- the refutations
#print axioms Refutations.B1_refutes_fourEyes_by_the_submitter
#print axioms Refutations.B1_refutes_fourEyes_by_an_editor
#print axioms Refutations.B1_refutes_paymentsEqualTheTotal
#print axioms Refutations.B0_segregationOfDuties
#print axioms Refutations.B0_refutes_fourEyes
#print axioms Refutations.B0_refutes_approvedWithinLimit
#print axioms Refutations.B0_refutes_positiveTotal
#print axioms Refutations.B0_refutes_terminalIsFinal
#print axioms Refutations.B0_pays_a_voided_invoice
#print axioms Refutations.B0_refutes_holdRemembers
#print axioms Refutations.B0_refutes_paidAfterApprovedAndScheduled
#print axioms Refutations.B0_refutes_compensationsCarryTheTotal
#print axioms Refutations.B0_refutes_paymentsEqualTheTotal
#print axioms Refutations.E0_never_leaves_draft
#print axioms Refutations.E1_refutes_segregationOfDuties

-- the life cycle
#print axioms every_phase_is_reachable
#print axioms the_terminal_phases
#print axioms a_terminal_phase_is_reachable
#print axioms the_machine_has_18_edges
#print axioms B0_has_no_terminal_phase
#print axioms B1_follows_the_machine
#print axioms Witnesses.edges_taken
#print axioms Witnesses.every_edge_is_taken
#print axioms B1_can_always_move_on
#print axioms B1_can_always_finish
