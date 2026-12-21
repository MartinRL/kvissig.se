import Lean
import S8.BlindBudet.Fixtures
import Mut.M00
import Mut.M01
import Mut.M02
import Mut.M03
import Mut.M04
import Mut.M05
import Mut.M07
import Mut.M08
import Mut.M09
import Mut.M10
import Mut.M11
import Mut.M12
import Mut.M13
import Mut.M14
import Mut.M15

/-!
S8, beside step 5 (after S6): would the spec's own 54 tests, shared with the C#, have noticed the mutations?
For each mutated copy, every `BlindBudet.SpecTest.<name> : Bodies Context → Bool` the notation generated is evaluated on
the copy's `bodies` and the fixtures of `Fixtures.lean`. Run after `lake build s8mut`: `lake env lean scripts/SpecTestsOnMutants.lean`.
-/

open Lean Elab Command Meta

elab "#spec_tests_on_mutants" : command => do
  let env ← getEnv
  let tests := env.constants.fold (init := #[]) fun acc name _ =>
    if name.getPrefix == `BlindBudet.SpecTest && !name.isInternal then acc.push name else acc
  for mutant in [`Mut.M00, `Mut.M01, `Mut.M02, `Mut.M03, `Mut.M04, `Mut.M05, `Mut.M07, `Mut.M08, `Mut.M09,
      `Mut.M10, `Mut.M11, `Mut.M12, `Mut.M13, `Mut.M14, `Mut.M15] do
    let mut failing : Array Name := #[]
    for test in tests do
      let holds ← liftTermElabM <|
        unsafe evalExpr Bool (mkConst ``Bool)
          (mkApp3 (mkConst test) (mkConst `BlindBudet.Context) (mkConst (mutant ++ `bodies))
            (mkConst `BlindBudet.fixtures))
      unless holds do failing := failing.push (test.replacePrefix `BlindBudet.SpecTest .anonymous)
    logInfo m!"{mutant}: {tests.size - failing.size} of {tests.size} spec tests hold; failing: {failing}"

#spec_tests_on_mutants
