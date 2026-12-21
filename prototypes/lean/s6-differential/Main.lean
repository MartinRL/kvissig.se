import S6.Replay
import S2.BlindBudet.Decider

/-! S6: the comparison of the C# decider with S2's own bodies, unmodified. -/

/-- S2's `outcome`, `evolve` and `initial`, as they are. -/
def s2 : S6.Decider where
  initial := BlindBudet.initial
  outcome := fun state command context =>
    match BlindBudet.outcome state command context with
    | .ok events => .ok events
    | .rejected rejection => .rejected rejection
    | .throws site => .thrown site
  evolve := BlindBudet.evolve

def main (args : List String) : IO UInt32 :=
  S6.run [("S2: S2/BlindBudet/Decider.lean, unmodified", s2)] args
