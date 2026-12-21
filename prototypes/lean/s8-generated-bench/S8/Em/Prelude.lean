/-!
# The scalars of em that Lean has no type for

`Guid`, `DateTimeOffset` and `DateOnly` are opaque to an em document: a decider copies them and compares them for
equality. They are the same for every model, so they are written here once and not per model. The other scalars
are read as Lean's own types (`Notation.lean`, `scalarTypes`).

This file imports nothing.
-/

namespace Em

/-- C# `Guid`: 128 bits. Here any natural number; `default` is `Guid.Empty`. Freshness is not modelled. -/
structure Guid where
  val : Nat
  deriving DecidableEq, Repr, Inhabited

/-- C# `DateTimeOffset`. Only ever copied and compared for equality. -/
structure DateTimeOffset where
  ticks : Int
  deriving DecidableEq, Repr, Inhabited

/-- C# `DateOnly`: a day, as a count of days. -/
structure DateOnly where
  days : Int
  deriving DecidableEq, Repr, Inhabited

/-- Days from 1970-01-01 to a day of the Gregorian calendar (the year from 1): the civil-date algorithm. -/
def daysFromCivil (y m d : Nat) : Int :=
  let year : Int := if m ≤ 2 then (y : Int) - 1 else y
  let era := year / 400
  let yearOfEra := year - era * 400
  let month : Int := if m > 2 then (m : Int) - 3 else (m : Int) + 9
  let dayOfYear := (153 * month + 2) / 5 + (d : Int) - 1
  let dayOfEra := yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
  era * 146097 + dayOfEra - 719468

/-- A day by year, month and day, as a scenario writes it: C# `new DateOnly(y, m, d).DayNumber`. -/
def DateOnly.ofYmd (y m d : Nat) : DateOnly :=
  ⟨daysFromCivil y m d + 719162⟩

/-- An instant by its UTC date and time to the second, as a scenario writes it: C# `UtcTicks`. -/
def DateTimeOffset.ofUtc (y m d hour minute second : Nat) : DateTimeOffset :=
  ⟨((((daysFromCivil y m d + 719162) * 24 + hour) * 60 + minute) * 60 + second) * 10000000⟩

end Em
