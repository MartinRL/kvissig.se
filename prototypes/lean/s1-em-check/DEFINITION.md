# S1: the definitions, fixed before the run

Written 2026-12-19, before `em-check` existed and before the property was run on any of the
five documents. Not changed afterwards; anything that had to change is listed under
"Departures" in `RESULTS.md`.

## What I had seen when this was written

- `blindbudet.em.yaml` and `time-off.em.yaml`, read in full.
- `mer-eller-mindre.em.yaml`, `tank-till-tusen.em.yaml`, `lob-ap.em.yaml`: only counts
  (slices, tests, decision tests, fold tests per state name: `Game` 5, `Game` 5,
  `Supplier` 3 and `Invoice` 13). No fold list of these three had been read.
- The output of `em lint` on all five, the dialect text, `Linter.cs`, `EmAst.cs`, and the
  lines of RFC emlang-0002 that state the three rules.

From BlindBudet I already expect: the weak property holds for its five folds, and the strong
one fails for four of them (no fold test asserts the state for each prefix). That expectation
did not shape the definitions; it is said here so it can be held against me.

## Part A: the three existing rules, as the dialect text states them

A **decision test** is a test with a non-empty `when`. A **fold test** is a test with no
`when`, a non-empty `given` of events only, and a `then` of exactly one state. The **query**
of a state name is every event name in the `given` of a fold test whose `then` is that name.
Names are compared without their swimlane. Each YAML document of a file is judged alone.

| Rule | Read as |
| --- | --- |
| `em-then-outside-query` | In a decision test whose `given` holds exactly one state: each event in `then` whose name is not in that state's query. Reported at the event. |
| `em-state-without-fold` | In a decision test: each state in `given` that has props and whose name is the `then` of no fold test. Reported at the state. |
| `em-fold-shape` | In a test with no `when` whose `then` holds a state: an empty `given`, or else a non-event in `given`; and, separately, more than one element in `then`. Reported at the first state of `then`. |

One difference from the reference linter is known beforehand, from reading `Linter.cs`: it
skips the first two rules for a decision test that already broke `em-given-not-one-state`
(one state beside an event in `given`, for example). The dialect text and RFC emlang-0002
state both rules without that condition, so the Lean rules do not have it. `em-check --gated`
adds the condition back, to show whether it accounts for the whole difference.

## Part B: producible

### The abstraction

Of one YAML document, only this is kept. `E` is the type of event names.

- A **step** for every decision test whose `given` holds exactly one state and whose `then`
  holds at least one event and no exception:
  `model` (the state's name), `empty` (the state has no props), `phase` (the scalar value of
  its `phase` prop, if any), `emits` (the event names of `then`, in order).
- A **fold** for every fold test: `model`, `phase` (of the `then` state), `events` (the event
  names of `given`, in order).
- Props other than `phase` and the question "are there any" are not read. Tags (identity
  props) are not read. Swimlanes are not read. Test order and slice order are not read.

### One relation, three parameters

```
Producible steps ok fits : List E → Prop
  nil  : Producible []
  step : Producible L → d ∈ steps → ok L d → fits d C → Producible (L ++ C)
```

`L` is the history so far, `C` the chunk one decision appends. `ok L d` says whether
decision `d` may be taken after `L`; `fits d C` says whether `C` is what `d` emits.

### What a fold test must satisfy

A fold test `f` of model `M` lists the events of `M`'s query, not the whole history of the
system (a document may hold several models, and one decision may emit events another model
does not read). So `f.events` is judged **relative to M**:

- `steps` = every step of the document with its `emits` cut down to the names in `M`'s
  query; a step whose cut `emits` is empty is left out.
- `fits d C` (**runs**): `C` is not empty, and `C` and `d.emits` are equal once every run of
  the same name is shortened to one. A decision test that emits
  `LotRevealed, RoundScored, RoundScored` (two players) fits a chunk with one, two or five
  `RoundScored`: how many is in the props, which are not read.
- `ok L d` for a step on **another** model than `M` is always true: `L` shows only `M`'s
  events, so it says nothing of another model's state.
- `ok L d` for a step on `M`:

  | | `d.empty` | `d` gives a state with props |
  | --- | --- | --- |
  | **weak** | `L = []` | `L ≠ []` |
  | **strong** | `L = []` | some fold test of `M` has exactly the events `L`, and the two phases are equal where both are pinned |

  Weak is the candidate definition with the other direction added: a decision test given
  the empty state may be used only while nothing has happened, because the dialect defines
  the empty state as "the query matched no events". Strong is the candidate definition.

The property of a document: **every fold test's `events` is producible**, weak or strong.

For a document with one model whose query holds every emitted event (the three games), this
is the candidate definition read literally: the first chunk comes from a decision test on
the empty state, every later chunk from one on a state with props.

### What is deliberately not done

- An event name that no successful decision test emits is not free. A fold that lists one is
  not producible, and the report says which name it was.
- Projection tests (`given` events, `then` a view) are not judged: a view's `given` lists
  only what the view reads and no query says what that is.
- A step on another model is not checked at all, so the property is necessary and not
  sufficient for "some history of the whole system projects to this list".

### Two side measurements, reported only where they differ

- **exact**: `fits d C` is `C = d.emits` (cut to the query), no runs.
- **first-only**: weak without the added direction: `L = []` requires `d.empty`, nothing else.

They are the same relation with another parameter, so the same theorem covers them. They do
not count for P2.

### What is to be proved

1. `check_sound`: if the check accepts a list, the list is producible. Generic in `steps`,
   `ok` and `fits`.
2. `check_complete`, if it comes cheaply: the converse, so that a rejected list is known not
   to be producible and a finding is not an artefact of the search.
3. `unproducible_nil`, in the style of `ungrounded_nil`: a document for which the check
   lists no fold has every fold producible.
4. A smallest document that `em lint` accepts and whose fold is not producible, with a proof
   that it is not.

### Verdicts on a failing fold

- **genuine defect**: the order or the content of the list cannot occur, or an event has no
  decision test that could have emitted it there.
- **deliberate abbreviation**: the list is a possible history with steps left out, or the
  state it needs is not asserted for every prefix.
- **artefact**: the failure comes from what the abstraction does not read (tags, props,
  another model).
