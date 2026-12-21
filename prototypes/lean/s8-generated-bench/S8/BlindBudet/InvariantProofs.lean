import S8.BlindBudet.Counterexamples
import S8.BlindBudet.Kept
import S8.BlindBudet.Over
import S8.BlindBudet.Covered
import S8.BlindBudet.Invariants

/-!
# BlindBudet: the declared invariants, proved or refuted (P34)

`Invariants.lean` is generated: one `Prop` over the state per invariant the corpus fixture of the language
repository declares for BlindBudet (19 of them). Here each is stated of every reachable state,
`Reachable s → Invariant.<name> s` (the `Prop` carries its own `during:`), and is proved, or refuted by a state
that `reachable_play` builds. Three groups:

- proved from the theorems S7 left, as they stand (`State.Played`, `State.WF`);
- refuted by a reachable state (two of them S7 already had);
- proved from `State.Kept` (`Kept.lean`), the invariant S7 had not proved: what a revealed lot holds.

The derived prop `totalScore` an invariant reads is the `totalScore` of `Decider.lean`.
-/

namespace BlindBudet.Invariant

/-! ## Proved from S7's theorems as they stand -/

/-- Row 13. S7's `State.Played.bidders`, which is `every_bidder_is_a_player`. -/
theorem every_bidder_is_a_player_holds {s : State} (hr : Reachable s) : every_bidder_is_a_player s :=
  fun _ l hl p amount hbid => (reachable_played hr).bidders l hl (p, amount) hbid

/-- Row 15. S7's `State.Played.ended`. -/
theorem an_ended_auction_has_resolved_every_lot_holds {s : State} (hr : Reachable s) :
    an_ended_auction_has_resolved_every_lot s :=
  (reachable_played hr).ended

/-- Row 29. S7's `reachable_totalScore_bounds`. -/
theorem a_total_is_never_negative_holds {s : State} (hr : Reachable s) : a_total_is_never_negative totalScore s :=
  fun _ p _ => (reachable_totalScore_bounds hr p.playerId).1

/-! ## Refuted by a reachable state -/

/-- Row 9, "player ids are unique", is false of a reachable state: nothing in the decider makes a minted id new.
With an id source that repeats itself two players get one id (S7's
`a_repeating_guid_source_gives_two_players_one_id`). True of every history whose ids are fresh, which the
document does not say and the context does not promise. -/
theorem player_ids_are_unique_refuted : ∃ s, Reachable s ∧ ¬player_ids_are_unique s :=
  ⟨_, reachable_play [(Fixtures.context, .OpenAuction "Martin" "blindbudet"),
      (Fixtures.context, .JoinAuction default "Nils"), (Fixtures.context, .JoinAuction default "Sven")], by
    unfold player_ids_are_unique
    decide⟩

/-- Row 10, "the current lot is in the deck", is false of a reachable state: an auction opened on a pack with no
lots starts, and its current lot index is 0 in a deck of none (S7's `an_empty_deck_has_no_current_lot`). True
under "the deck has a lot" (`current_lot_in_deck`). -/
theorem the_current_lot_is_in_the_deck_refuted : ∃ s, Reachable s ∧ ¬the_current_lot_is_in_the_deck s :=
  ⟨Counterexamples.voidGame, reachable_play _, by
    unfold the_current_lot_is_in_the_deck
    decide⟩

/-- A whole game in which the id source repeats itself: Nils and Sven get one id. One bid covers both, both lots
are revealed, and the auction ends. -/
def twinGame : State :=
  play ([.OpenAuction "Martin" "blindbudet", .JoinAuction default "Nils", .JoinAuction default "Sven",
      .StartAuction Counterexamples.game, .PlaceBid Counterexamples.game Counterexamples.host 0 50,
      .PlaceBid Counterexamples.game Counterexamples.game 0 60, .RevealLot Counterexamples.game 0,
      .AskNextLot Counterexamples.game, .PlaceBid Counterexamples.game Counterexamples.host 1 10,
      .PlaceBid Counterexamples.game Counterexamples.game 1 20, .RevealLot Counterexamples.game 1,
      .EndAuction Counterexamples.game].map fun command => (Fixtures.context, command))

/-- Row 19, "the final scoreboard lists every player once, with their total", is false of a reachable state for
the same reason as row 9: with two players on one id the scoreboard holds two rows for that id, both with its
total. The game is played to its end, so the state is `ended`. -/
theorem the_final_scoreboard_lists_every_player_once_refuted :
    ∃ s, Reachable s ∧ s.phase = some .ended ∧
      ¬the_final_scoreboard_lists_every_player_once_with_their_total totalScore s :=
  ⟨twinGame, reachable_play _, by decide, by
    unfold the_final_scoreboard_lists_every_player_once_with_their_total
    decide⟩

/-! ## Proved from `State.Kept` -/

/-- A roster without a name twice has each name once. -/
theorem one_of_each_name : ∀ (players : List Player), (players.map (·.name)).Nodup →
    ∀ p ∈ players, (players.filter fun q => Decidable.decide (q.name = p.name)).length = 1
  | [], _, _, hp => by cases hp
  | x :: xs, hn, p, hp => by
    simp only [List.map_cons, List.nodup_cons] at hn
    rcases List.mem_cons.mp hp with rfl | hp
    · have htail : (xs.filter fun q => Decidable.decide (q.name = p.name)) = [] :=
        List.filter_eq_nil_iff.mpr fun q hq => by
          have hne : q.name ≠ p.name := fun h => hn.1 (List.mem_map.mpr ⟨q, hq, h⟩)
          simpa using hne
      simp [htail]
    · have hne : x.name ≠ p.name := fun h => hn.1 (List.mem_map.mpr ⟨p, hp, h.symm⟩)
      simpa [List.filter_cons, hne] using one_of_each_name xs hn.2 p hp

/-- Row 7. -/
theorem names_in_the_roster_are_unique_holds {s : State} (hr : Reachable s) : names_in_the_roster_are_unique s :=
  fun _ => one_of_each_name s.players (reachable_kept hr).names

/-- Row 8. -/
theorem there_is_exactly_one_host_holds {s : State} (hr : Reachable s) :
    there_is_exactly_one_host_and_it_is_the_host_player s := by
  intro hne
  obtain ⟨hd, rest, hp, h1, h2, h3⟩ := (reachable_kept hr).host hne
  have hrest : (rest.filter fun p => p.isHost) = [] :=
    List.filter_eq_nil_iff.mpr fun q hq => by simp [h3 q hq]
  refine ⟨by rw [hp]; simp [h1, hrest], fun p hpm hhost => ?_⟩
  rw [hp] at hpm
  rcases List.mem_cons.mp hpm with rfl | hq
  · exact h2
  · rw [h3 p hq] at hhost
    cases hhost

/-- Row 11. Before the start there is no lot before the current one; from the start on it is S7's
`State.Played.earlier`. -/
theorem every_lot_before_the_current_one_is_resolved_holds {s : State} (hr : Reachable s) :
    every_lot_before_the_current_one_is_resolved s := by
  intro hne n l hl hlt
  have hphase : s.phase = some .lobby ∨ s.phase = some .started ∨ s.phase = some .ended := by
    rcases hp : s.phase with _ | p
    · exact absurd hp hne
    · cases p <;> simp
  have hearlier : s.phase = some .started ∨ s.phase = some .ended → l.resolved = true := fun hph => by
    have h := (reachable_played hr).earlier hph (n : Int) (by omega) hlt
    simpa [lotResolved, lotAt?_natCast, hl] using h
  rcases hphase with hph | hph | hph
  · have hcur := (reachable_kept hr).waiting (Or.inr hph)
    omega
  · exact hearlier (Or.inl hph)
  · exact hearlier (Or.inr hph)

/-- Row 12. -/
theorem nothing_is_held_for_a_lot_after_the_current_one_holds {s : State} (hr : Reachable s) :
    nothing_is_held_for_a_lot_after_the_current_one s :=
  fun _ n l hl hgt => ((reachable_kept hr).later n l hl hgt).1

/-- Row 23. An unrevealed lot has no winner; a revealed one has the winners `resolve` names, and S7's
`overbid_never_wins` is about those. -/
theorem a_player_who_bid_over_the_worth_is_not_among_the_winners_holds {s : State} (hr : Reachable s) :
    a_player_who_bid_over_the_worth_is_not_among_the_winners s := by
  intro _ l hl p b hbid hover
  have hh := (reachable_kept hr).held l hl
  cases hres : l.resolved with
  | false =>
    rw [(hh.fresh hres).2.1]
    simp
  | true =>
    rw [(hh.revealed hres).2.1]
    exact overbid_never_wins s.players l (lookup_of_mem_nodup (reachable_wf hr l hl).bids_nodup hbid) hover

/-- Row 24. -/
theorem a_player_who_bid_over_the_worth_scores_nothing_holds {s : State} (hr : Reachable s) :
    a_player_who_bid_over_the_worth_scores_nothing s := by
  intro _ l hl hres p b hbid hover q v hprofit hq
  subst hq
  obtain ⟨_, _, _, _, pw, _, h5⟩ := ((reachable_kept hr).held l hl).revealed hres
  have hnot : q ∉ (resolve s.players l).winnerIds :=
    overbid_never_wins s.players l (lookup_of_mem_nodup (reachable_wf hr l hl).bids_nodup hbid) hover
  have hv := h5 (q, v) hprofit
  simpa [hnot] using hv

/-- Row 25. S7's `winners_share_highest_valid_bid`, read off the lot. -/
theorem every_winner_placed_the_price_paid_holds {s : State} (hr : Reachable s) :
    every_winner_placed_the_price_paid_which_is_the_highest_valid_bid s := by
  intro _ l hl price hprice
  have hh := (reachable_kept hr).held l hl
  have hres : l.resolved = true := by
    cases hres : l.resolved with
    | false =>
      rw [(hh.fresh hres).2.2.1] at hprice
      cases hprice
    | true => rfl
  obtain ⟨_, hw, hp, _, _⟩ := hh.revealed hres
  have hpaid : (resolve s.players l).winningBid = price := by
    rw [hp] at hprice
    exact Option.some.inj hprice
  subst hpaid
  refine ⟨fun w hwin => ?_, fun hlen => ?_, fun k b hb hvalid => ?_⟩
  · rw [hw] at hwin
    exact ⟨w, _, mem_of_lookup (winners_share_highest_valid_bid s.players l hwin).1, rfl, rfl⟩
  · rw [hw] at hlen
    obtain ⟨w, hwin⟩ := List.exists_mem_of_length_pos hlen
    exact (winners_share_highest_valid_bid s.players l hwin).2.1
  · cases hnil : (resolve s.players l).winnerIds with
    | nil =>
      have hover : l.lot.trueWorth < b := no_winner_means_all_overbid hr hl hnil (k, b) hb
      omega
    | cons w ws =>
      have hwin : w ∈ (resolve s.players l).winnerIds := by
        rw [hnil]
        exact List.mem_cons_self
      exact (winners_share_highest_valid_bid s.players l hwin).2.2 (k, b) hb hvalid

/-- Row 26. S7's `no_winner_of_all_overbid`. -/
theorem if_every_bid_is_an_overbid_there_is_no_winner_holds {s : State} (hr : Reachable s) :
    if_every_bid_is_an_overbid_there_is_no_winner_and_nothing_is_paid s := by
  intro _ l hl hres hall
  obtain ⟨_, hw, hp, _, _⟩ := ((reachable_kept hr).held l hl).revealed hres
  have h := no_winner_of_all_overbid s.players l (fun kv hkv => hall kv.1 kv.2 hkv)
  refine ⟨by rw [hw]; exact h.1, fun price hprice => ?_⟩
  rw [hp, h.2] at hprice
  exact (Option.some.inj hprice).symm

/-- Row 27. S7's `no_winner_means_all_overbid`. -/
theorem if_there_is_no_winner_every_bid_is_an_overbid_holds {s : State} (hr : Reachable s) :
    if_there_is_no_winner_every_bid_is_an_overbid s := by
  intro _ l hl hres hnil k b hb
  obtain ⟨_, hw, _⟩ := ((reachable_kept hr).held l hl).revealed hres
  exact no_winner_means_all_overbid hr hl (by rw [← hw]; exact hnil) (k, b) hb

/-- Row 28. S7's `exact_bid_wins`: the bidder is a player (`State.Played.bidders`), so the exact bid wins, and the
profit a winner's entry holds is the flat 10. -/
theorem a_player_who_bid_exactly_the_worth_wins_holds {s : State} (hr : Reachable s) :
    a_player_who_bid_exactly_the_worth_wins_and_scores_exactly_ten s := by
  intro _ l hl hres p b hbid hexact
  subst hexact
  obtain ⟨_, hw, _, _, pw, hpw, h5⟩ := ((reachable_kept hr).held l hl).revealed hres
  obtain ⟨player, hplayer, hid⟩ := (reachable_played hr).bidders l hl (p, l.lot.trueWorth) hbid
  have hlookup : l.bids.lookup player.playerId = some l.lot.trueWorth := by
    rw [hid]
    exact lookup_of_mem_nodup (reachable_wf hr l hl).bids_nodup hbid
  obtain ⟨hwin, _, hten⟩ := exact_bid_wins s.players l hplayer hlookup
  have hwin' : p ∈ (resolve s.players l).winnerIds := by
    have hid' : player.playerId = p := hid
    rw [← hid']
    exact hwin
  have hpw10 : pw = 10 := Option.some.inj (hpw.symm.trans hten)
  refine ⟨by rw [hw]; exact hwin', fun q v hprofit hq => ?_⟩
  subst hq
  have hv := h5 (q, v) hprofit
  simpa [hwin', hpw10] using hv

/-- Row 31. -/
theorem a_resolved_lot_shows_its_worth_holds {s : State} (hr : Reachable s) :
    a_resolved_lot_shows_its_worth_and_it_is_the_worth_of_its_card s := by
  intro _ l hl
  have hh := (reachable_kept hr).held l hl
  refine ⟨fun hres => by rw [(hh.revealed hres).1]; simp, fun hres => (hh.fresh (by simpa using hres)).1,
    fun w hworth => ?_⟩
  cases hres : l.resolved with
  | false =>
    rw [(hh.fresh hres).1] at hworth
    cases hworth
  | true =>
    rw [(hh.revealed hres).1] at hworth
    exact (Option.some.inj hworth).symm

/-- Row 16. `State.Won` (`Over.lean`): what `EndAuction` computed is what an ended auction holds. -/
theorem the_winners_are_exactly_the_players_at_the_best_total_holds {s : State} (hr : Reachable s) :
    the_winners_are_exactly_the_players_at_the_best_total_and_there_is_one totalScore s :=
  fun hph =>
    have won := reachable_won hr hph
    ⟨won.nonempty, won.players, won.best, won.all⟩

/-- Row 14. The bid is `State.Kept` (a reveal needs every bid in); the profit is `State.Covered`
(`Covered.lean`): a fact about the state after the whole reveal, not after each of its events. -/
theorem a_resolved_lot_holds_a_bid_and_a_profit_for_every_player_holds {s : State} (hr : Reachable s) :
    a_resolved_lot_holds_a_bid_and_a_profit_for_every_player s := by
  intro _ l hl hres q hq
  obtain ⟨_, _, _, hall, _⟩ := ((reachable_kept hr).held l hl).revealed hres
  obtain ⟨j, hj⟩ := lotAt?_of_mem hl
  refine ⟨?_, reachable_covered hr j l hj hres q hq⟩
  cases hb : l.bids.lookup q.playerId with
  | none =>
    have hsome := hall q hq
    simp [hb] at hsome
  | some b => exact List.mem_map.mpr ⟨(q.playerId, b), mem_of_lookup hb, rfl⟩

end BlindBudet.Invariant
