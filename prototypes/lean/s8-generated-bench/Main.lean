import S8.Replay
import S8.BlindBudet.Decider

/-! S8: the comparison of tonight's C# decider with the bodies of `S8/BlindBudet/Decider.lean`. -/

/-- `outcome` (the generated guard, then the bodies, a throw still visible), `evolve` and `initial`, as they are. -/
def s8 : S8.Decider where
  initial := BlindBudet.initial
  outcome := fun state command context =>
    match BlindBudet.outcome state command context with
    | .ok events => .ok events
    | .rejected rejection => .rejected rejection
    | .throws site => .thrown site
  evolve := BlindBudet.evolve

def main (args : List String) : IO UInt32 :=
  S8.run [("S8: S8/BlindBudet/Decider.lean", s8)] args
