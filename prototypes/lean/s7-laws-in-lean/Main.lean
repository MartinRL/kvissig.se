import S7.Replay
import S7.BlindBudet.Decider

/-! S7: the comparison of tonight's C# decider with the bodies of `S7/BlindBudet/Decider.lean`. -/

/-- `outcome` (the generated guard, then the bodies, a throw still visible), `evolve` and `initial`, as they are. -/
def s7 : S7.Decider where
  initial := BlindBudet.initial
  outcome := fun state command context =>
    match BlindBudet.outcome state command context with
    | .ok events => .ok events
    | .rejected rejection => .rejected rejection
    | .throws site => .thrown site
  evolve := BlindBudet.evolve

def main (args : List String) : IO UInt32 :=
  S7.run [("S7: S7/BlindBudet/Decider.lean", s7)] args
