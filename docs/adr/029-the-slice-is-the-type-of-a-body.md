---
status: Accepted
type: architecture
created: 2026-12-21
---

# ADR 029: The slice is the type of a decide body

## Context
A slice of the Event Model lists, around its command, what the command's decision may be: the
rejections its hand-written body answers (`x:` steps) and the events that follow the command.
ADR 022 added the lifecycle around the bodies: a generated guard answers the lifecycle's
rejections (`absent:`, `otherwise:`), and DESIGN's rule 6 says that nothing else does.

None of that was in the type of a body. `DecidePlaceBid` returned `Result<AuctionEvent[]>`:
any of 18 rejections, any of 8 events. That a body answers only its own `x:` steps, never a
lifecycle rejection, and emits only the events of its own slice was held from outside, three
times over: a test that read the three `Decider.Impl.cs` as text for `new <LifecycleRejection>(`,
and two assertions of the generated history test (ADR 026: A3, and the second half of A4).

The Lean model of BlindBudet showed what that costs (`prototypes/lean/s7-laws-in-lean`,
DESIGN's "Amendment after the proof"). "The phase never goes backward" cannot be proved from
`during:`, `enters:` and the pinned phase alone: a body taken in `started` that may return any
event of the model can emit the opening event. With the slice as the TYPE of the body, nine
laws of the lifecycle hold for arbitrary bodies and nothing is proved about a body.

## Decision

### 1. What is generated
For every command, `Decider.g.cs` declares two unions, private and nested in `Decider`, and
the partial a body implements returns the second:

```csharp
private union PlaceBidEvent(BidPlaced);
private union PlaceBidDecision(Ok<PlaceBidEvent[]>, PlayerNotInAuction, BidNegative, LotAlreadyResolved, NotCurrentLot, AlreadyBid);

private static partial PlaceBidDecision DecidePlaceBid(AuctionState state, PlaceBid command, AuctionContext context);
```

- `<Command>Event`: the events that follow the command in its slice.
- `<Command>Decision`: `Ok` of an array of those, or one of the slice's `x:` steps. The
  rejections are cases of the decision itself and not a union of their own: C# converts a
  case to its union implicitly, and does not chain two such conversions, so a flat union is
  what lets a body write `return new NotCurrentLot();`.
- `Widen`: two functions a command, generated, that take the answer to the decider's own
  `Result<AuctionEvent[]>` case by case, with no default arm. The generated guard calls the
  body through it: `AuctionPhase.Started => Widen(DecidePlaceBid(state, command, context))`.

The slice is read once (`CommandSlice`), for this and for the history test.

### 2. What a body looks like

Before:

```csharp
private static partial Result<AuctionEvent[]> DecideAskNextLot(AuctionState state, AskNextLot command, AuctionContext context)
{
    if (!state.CurrentLotResolved)
        return new Err(new LotNotResolved());

    if (!state.HasNextLot)
        return new Err(new NoNextLot());

    return new Ok<AuctionEvent[]>([
        new NextLotStarted(state.GameId, state.CurrentLotIndex + 1)
    ]);
}
```

After:

```csharp
private static partial AskNextLotDecision DecideAskNextLot(AuctionState state, AskNextLot command, AuctionContext context)
{
    if (!state.CurrentLotResolved)
        return new LotNotResolved();

    if (!state.HasNextLot)
        return new NoNextLot();

    return new Ok<AskNextLotEvent[]>([
        new NextLotStarted(state.GameId, state.CurrentLotIndex + 1)
    ]);
}
```

A rejection is returned as itself. The accepted track names the slice's events.

### 3. What does not compile
Scratch edits in `DecidePlaceBid`, each built and reverted:

| A body that returns | The compiler |
| --- | --- |
| a lifecycle rejection: `return new AuctionNotStarted();` | `error CS0029: Cannot implicitly convert type 'Blindbudet.Domain.AuctionNotStarted' to 'Blindbudet.Domain.Decider.PlaceBidDecision'` |
| a rejection of another slice: `return new NameAlreadyTaken();` | `error CS0029: Cannot implicitly convert type 'Blindbudet.Domain.NameAlreadyTaken' to 'Blindbudet.Domain.Decider.PlaceBidDecision'` |
| an event of another slice: `new NextLotStarted(state.GameId, command.LotIndex)` in its `Ok` | `error CS0029: Cannot implicitly convert type 'Blindbudet.Domain.NextLotStarted' to 'Blindbudet.Domain.Decider.PlaceBidEvent'` |
| the old answer: `return new Ok<AuctionEvent[]>([...])` | `error CS0029: Cannot implicitly convert type 'Blindbudet.Domain.Ok<Blindbudet.Domain.AuctionEvent[]>' to 'Blindbudet.Domain.Decider.PlaceBidDecision'` |

### 4. What went away, and what did not
- **Gone**: the textual rule-6 assertion (`No_hand_written_body_returns_a_lifecycle_rejection`
  searched the bodies for `new <rejection>(` of five lifecycle rejections a game). A test of
  the emitter holds the types instead: no lifecycle rejection is a case of a decision type,
  and a decision type is exactly its slice.
- **Gone**: `LotGate` and `RoundGate`, helpers that returned `Err?` for two slices at once.
  A value cannot be of two slices' types. The two questions they asked are now members of the
  state (`IsResolved(i)`, `IsScored(i)`, beside `IsCurrent(i)`), asked in each body, as Mer
  eller Mindre's bodies already did.
- **Kept, and renamed**: `No_hand_written_body_reads_or_assigns_the_phase`. The type does not
  stop a body from READING the phase and refusing with a rejection of its own slice: that
  would be a second lifecycle, hidden in a body. It is still read off the text.
- **Kept**: A3 and A4 of the history test. For a body that compiles they cannot fail; like A2
  they are assertions about the generator now.

## Consequences
- **Rule 6 holds by type**, and so does "an accepted command emits only events of its slice",
  the fact the Lean proof needed. The C# bodies are no longer more than the bodies the Lean
  notation accepts.
- **A new `x:` step or `e:` step in a slice is a new case of a generated type.** A body may
  return it from that build on, and no body of another slice may.
- **A rejection two slices share** (`NotCurrentLot` in Place Bid and in Reveal Lot) is a case
  of both decision types. A helper that decides for two slices returns a bool, not a rejection.
- **The constraints hold**: the new types are private and nested, so the application's public
  surface is what it was (all public types are records); every switch is exhaustive, with no
  default arm; nothing throws; the bodies are a few lines shorter (BlindBudet 334 to 333,
  Tänk Till Tusen 323 to 321, Mer eller Mindre 581 to 585 for a longer comment).
- **What the type still does not say**: that a decision emits at least one event (an empty
  array is an `Ok`: A4's first half asserts it), how many of each, and in which order.
- **The slice types are not on the surface on purpose.** A caller of `Decide` sees what it
  saw. If the web shell ever wants to know, at compile time, what `PlaceBid` can answer, they
  would have to be public, and then they are part of the application's vocabulary.
