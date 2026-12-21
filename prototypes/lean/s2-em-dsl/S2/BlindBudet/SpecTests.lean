import S2.BlindBudet.Decider

/-!
# BlindBudet: the tests of the document, proved for the bodies

`em_check` states one theorem `BlindBudet.Holds.<test>` per test of the `em_model` and proves it by `decide`:
the kernel evaluates the bodies on the test. A test the bodies disagree with stops the build.
-/

em_check BlindBudet with BlindBudet.bodies
