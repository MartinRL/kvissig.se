import S8.BlindBudet.InvariantProofs
import S8.BlindBudet.SpecTests
import S8.BlindBudet.Totality
import S8.LobAp.Spec
import S8.Small.Spec

/-!
What each result rests on. Run from the project folder: `lake env lean scripts/Axioms.lean > out/axioms.txt`.
No `sorryAx` may appear; `propext`, `Classical.choice` and `Quot.sound` are Lean's own.
-/

-- The generated laws, for BlindBudet.
#print axioms BlindBudet.Lifecycle.accepted_only_during
#print axioms BlindBudet.Lifecycle.refused
#print axioms BlindBudet.Lifecycle.named_by_the_guard
#print axioms BlindBudet.Lifecycle.emits_own
#print axioms BlindBudet.Lifecycle.phase_after
#print axioms BlindBudet.Lifecycle.phase_after_all
#print axioms BlindBudet.Lifecycle.monotone_declared
#print axioms BlindBudet.Lifecycle.never_backward_from
#print axioms BlindBudet.Lifecycle.phase_never_backward

-- The same laws for accounts payable: a model without phases, and a model whose lifecycle goes back.
#print axioms LobAp.Supplier.Lifecycle.named_by_the_guard
#print axioms LobAp.Supplier.Lifecycle.emits_own
#print axioms LobAp.Supplier.Lifecycle.phase_never_backward
#print axioms LobAp.Invoice.Lifecycle.accepted_only_during
#print axioms LobAp.Invoice.Lifecycle.refused
#print axioms LobAp.Invoice.Lifecycle.named_by_the_guard
#print axioms LobAp.Invoice.Lifecycle.emits_own
#print axioms LobAp.Invoice.Lifecycle.phase_after
#print axioms LobAp.Invoice.Lifecycle.phase_after_all
#print axioms LobAp.Invoice.Lifecycle.goes_back
#print axioms LobAp.Invoice.HoldReleasedPick.toPhase_mem

-- A scenario of the generated document, as a theorem.
#print axioms BlindBudet.Holds.highest_bid_wins_and_pays_its_bid
#print axioms BlindBudet.Holds.state_folds_a_bid_into_the_decision_model

-- S7's theorems, carried.
#print axioms BlindBudet.reachable_played
#print axioms BlindBudet.reachable_wf
#print axioms BlindBudet.no_throw_is_reachable
#print axioms BlindBudet.phase_never_goes_backward

-- The declared invariants.
#print axioms BlindBudet.reachable_kept
#print axioms BlindBudet.reachable_won
#print axioms BlindBudet.reachable_covered
#print axioms BlindBudet.Invariant.a_resolved_lot_holds_a_bid_and_a_profit_for_every_player_holds
#print axioms BlindBudet.Invariant.the_winners_are_exactly_the_players_at_the_best_total_holds
#print axioms BlindBudet.Invariant.every_bidder_is_a_player_holds
#print axioms BlindBudet.Invariant.an_ended_auction_has_resolved_every_lot_holds
#print axioms BlindBudet.Invariant.a_total_is_never_negative_holds
#print axioms BlindBudet.Invariant.player_ids_are_unique_refuted
#print axioms BlindBudet.Invariant.the_current_lot_is_in_the_deck_refuted
#print axioms BlindBudet.Invariant.the_final_scoreboard_lists_every_player_once_refuted
#print axioms BlindBudet.Invariant.names_in_the_roster_are_unique_holds
#print axioms BlindBudet.Invariant.there_is_exactly_one_host_holds
#print axioms BlindBudet.Invariant.every_lot_before_the_current_one_is_resolved_holds
#print axioms BlindBudet.Invariant.nothing_is_held_for_a_lot_after_the_current_one_holds
#print axioms BlindBudet.Invariant.a_player_who_bid_over_the_worth_is_not_among_the_winners_holds
#print axioms BlindBudet.Invariant.a_player_who_bid_over_the_worth_scores_nothing_holds
#print axioms BlindBudet.Invariant.every_winner_placed_the_price_paid_holds
#print axioms BlindBudet.Invariant.if_every_bid_is_an_overbid_there_is_no_winner_holds
#print axioms BlindBudet.Invariant.if_there_is_no_winner_every_bid_is_an_overbid_holds
#print axioms BlindBudet.Invariant.a_player_who_bid_exactly_the_worth_wins_holds
#print axioms BlindBudet.Invariant.a_resolved_lot_shows_its_worth_holds
