import Lean
import Mut.M00
import Mut.M01
import Mut.M02
import Mut.M03
import Mut.M04
import Mut.M05
import Mut.M06
import Mut.M07
import Mut.M08
import Mut.M09
import Mut.M10
import Mut.M11
import Mut.M12

/-!
S6, beside step 5: would the link S2 had (the spec's 40 tests, shared with the C#) have noticed the mutations?
For each mutated copy, every `BlindBudet.SpecTest.<name> : Bodies → Bool` the S2 notation generated is evaluated on
the copy's `bodies`. Run after `lake build s6mut`: `lake env lean scripts/SpecTestsOnMutants.lean`.
-/

open Lean Elab Command Meta

elab "#spec_tests_on_mutants" : command => do
  let env ← getEnv
  let tests := env.constants.fold (init := #[]) fun acc name info =>
    if name.getPrefix == `BlindBudet.SpecTest && !name.isInternal
        && info.type == mkForall `b .default (mkConst `BlindBudet.Bodies) (mkConst ``Bool) then acc.push name
    else acc
  for k in List.range 13 do
    let mutant := Name.mkStr `Mut (if k < 10 then s!"M0{k}" else s!"M{k}")
    let mut failing : Array Name := #[]
    for test in tests do
      let holds ← liftTermElabM <|
        unsafe evalExpr Bool (mkConst ``Bool) (mkApp (mkConst test) (mkConst (mutant ++ `bodies)))
      unless holds do failing := failing.push (test.replacePrefix `BlindBudet.SpecTest .anonymous)
    logInfo m!"{mutant}: {tests.size - failing.size} of {tests.size} spec tests hold; failing: {failing}"

#spec_tests_on_mutants
