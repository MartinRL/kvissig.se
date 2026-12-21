namespace Emlang.Generators.Tests;

/// <summary>
/// A small auction that writes the four lifecycle keys in every shape they take: a scalar and
/// a list `during:`, a command taken everywhere (no `otherwise:` needed), an `otherwise:` that
/// is one name and one that is a mapping from position to name, a single and a list
/// `enters:`, and `absent:` on the state element. A lifecycle rejection is declared by naming
/// it and is no `x:` step of a slice (`em-lifecycle-rejection-as-step`, Emlang 0.9.4).
///
/// Every command has one decision test: the dialect puts a command in the decision model its
/// tests give (rule 1), and a command of no model has no row to guard. The document is a
/// fixture of the emitters, not a model that lints clean (its phases have no fold tests).
/// </summary>
internal static class LifecycleSpec
{
    internal const string Auction = """
        types:
          AuctionPhase: lobby | started | ended
        slices:
          Open:
            steps:
              - c: OpenAuction
                props: { hostName: string }
                during: absent
                otherwise: AuctionAlreadyExists
              - x: AuctionPackNotFound
              - e: Game / AuctionOpened
                props: { gameId: Guid }
                enters: lobby
            tests:
              an auction opens:
                given:
                  - s: Game
                when:
                  - c: OpenAuction
                then:
                  - e: Game / AuctionOpened
          Start:
            steps:
              - c: StartAuction
                during: lobby
                otherwise: AuctionAlreadyStarted
              - x: NotEnoughPlayers
              - e: Game / AuctionStarted
                enters: started
            tests:
              an auction starts:
                given:
                  - s: Game
                    props: { phase: lobby }
                when:
                  - c: StartAuction
                then:
                  - e: Game / AuctionStarted
          Bid:
            steps:
              - c: PlaceBid
                during: started
                otherwise: AuctionNotStarted
              - e: Game / BidPlaced
            tests:
              a bid is placed:
                given:
                  - s: Game
                    props: { phase: started }
                when:
                  - c: PlaceBid
                then:
                  - e: Game / BidPlaced
          Pause:
            steps:
              - c: TogglePause
                during: [lobby, started]
                otherwise: AuctionOver
              - e: Game / PauseToggled
                enters: [lobby, started]
            tests:
              a pause is toggled:
                given:
                  - s: Game
                    props: { phase: lobby }
                when:
                  - c: TogglePause
                then:
                  - e: Game / PauseToggled
          Peek:
            steps:
              - c: Peek
                during: [absent, lobby, started, ended]
              - e: Game / Peeked
            tests:
              anyone peeks:
                given:
                  - s: Game
                when:
                  - c: Peek
                then:
                  - e: Game / Peeked
          End:
            steps:
              - c: EndAuction
                during: started
                otherwise: { lobby: AuctionNotStarted, ended: AuctionOver }
              - e: Game / AuctionEnded
                enters: ended
            tests:
              an auction ends:
                given:
                  - s: Game
                    props: { phase: started }
                when:
                  - c: EndAuction
                then:
                  - e: Game / AuctionEnded
          Decision Model:
            steps:
              - s: Game
                absent: AuctionNotFound
                props:
                  phase: AuctionPhase
        """;
}
