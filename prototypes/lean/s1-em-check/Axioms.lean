import EmCheck

/-! What the theorems rest on. Run with `lake env lean Axioms.lean` after `lake build`. -/

#print axioms EmCheck.search_sound
#print axioms EmCheck.check_sound
#print axioms EmCheck.check_complete
#print axioms EmCheck.check_iff
#print axioms EmCheck.check_false
#print axioms EmCheck.Producible.mono
#print axioms EmCheck.unproducible_nil
#print axioms EmCheck.mem_unproducible
#print axioms EmCheck.strong_weak
#print axioms EmCheck.ring_unproducible
#print axioms EmCheck.ring_only_nil
#print axioms EmCheck.ring_fold_never_producible
#print axioms EmCheck.backwards_unproducible
#print axioms EmCheck.backwards_never_producible
#print axioms EmCheck.forwards_producible
