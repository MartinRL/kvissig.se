# K11. The deciders trust their context for fresh ids, and the specs say so

2026-12-21. Working copy `C:\code\GitHub\kvissig-work`. Nothing committed, nothing written
outside the copy. Every number below was measured in the copy; where something was read off
code and not run, it says so.

**In one paragraph.** The owner's ruling 3 is carried out. The id source of the generated
random histories is a counter and nothing else: it no longer hands out an old id one time in
a hundred. "Player ids are unique" is declared on the state element of the three specs (24,
20 and 21 sentences now; 36, 30 and 30 predicates), exercised by every state an accepted
decision leaves behind, and green on the fixed seed and on five other seeds of the day. The
one hand-written test that pinned what two players with one id do is removed. A join that
reuses an id the roster holds is caught by the sentence, by name, in 400 of 400 histories in
each game; in the variant that takes the first player's id it is caught by nothing else in
the game's Tests project. `dotnet test MerEllerMindre.slnx -m:1`: **998 passed, 0 failed, 0
skipped** (995 before).

## 0. Read this before copying files back

- 13 files: 12 changed, 1 new (this one), none deleted. Section 1 has the list. The copy was
  snapshotted (md5 of 3 195 files) before the first edit, and the list is the difference.
- Nothing to delete in the real repository.
- **Do not copy `out/k11/`.** It holds the three generated `Histories.g.cs` as the compiler
  wrote them after the change, for the diff of section 2.
- The three seams (`HistorySeam.cs`) are byte-identical. No package, no project file, no xm
  document, nothing of the web project, nothing under `prototypes/`, `proposals/` or
  `local-nuget/`, and none of `DESIGN.md`, `REPORT.md`, `BOARD.md`, `specs/bugs.md` or an
  existing `results/` file was touched.
- The Domain's public surface is unchanged: one comment in one body.
- Every changed file kept its line endings (LF in the copy, as before).

## 1. Files changed

| File | Before | After | What |
| --- | ---: | ---: | --- |
| `src/Emlang.Generators/CodeGen/HistoryHarness.cs` | 842 | 839 | the id source of `HistoryRun` (section 2) |
| `src/Emlang.Generators/CodeGen/HistoryDraws.cs` | 286 | 289 | three lines of the class comment: an id a COMMAND carries may still be old, an id the CONTEXT mints is new. Nothing emitted changes |
| `src/Emlang.Generators.Tests/HistoriesEmitterTests.cs` | 474 | 538 | the census of the invariants (three rows), and two new tests of the id source (section 4) |
| `src/TankTillTusen.Domain.Tests/ContextEdgeTests.cs` | 66 | 40 | the pinned test of two players with one id removed; the class comment says what it held and why it went |
| `src/TankTillTusen.Domain/Decider.Impl.cs` | 321 | 322 | one comment in `DecideScoreRound` (it said the id source hands two players one id). No code |
| `specs/blindbudet.em.yaml` | 1 347 | 1 351 | the sentence declared; the comment that said "not declared" says what is true |
| `specs/mer-eller-mindre.em.yaml` | 1 752 | 1 756 | the same |
| `specs/tank-till-tusen.em.yaml` | 1 497 | 1 500 | the same |
| `specs/CLAUDE.md` | 636 | 647 | "Random histories": a bullet on the id source. "Invariants": the bullet whose example (two players with one id, not declared) had become false, and one on an invariant that states what the model assumes of its context |
| `docs/adr/023-deciders-guard-their-own-gates.md` | 163 | 209 | amendment: the trust is stated in the specs and assumed by the generated test; the two rejected alternatives |
| `docs/adr/026-generated-random-histories.md` | 206 | 235 | amendment: the id source never repeats; one sentence of section 2 corrected in place with a pointer to it |
| `docs/adr/028-declared-invariants.md` | 123 | 165 | amendment: the sentence is declared; two sentences that said "not declared" point to it |
| `docs/analysis/examples-to-laws/results/K11-fresh-ids.md` | new | | this file |

## 2. The generated harness, before and after

`HistoryRun` is the class the generator emits at the end of every `Histories.g.cs`. A seam's
`Context` hands its `NextId` to the decider as the context's id generator.

Before:

```csharp
private readonly List<Guid> _minted = [];

/// <summary>The id source of the context: the next id of the counter, and 1 time in 100
/// an id it has handed out before.</summary>
public Guid NextId()
{
    if (_minted.Count > 0 && _random.Next(100) == 0)
        return Pick(_minted);
    var id = new Guid(_minted.Count + 1, 0, 0, new byte[8]);
    _minted.Add(id);
    return id;
}
```

After:

```csharp
private int _minted;

/// <summary>The id source of the context: the next id of the counter, and never one it
/// has handed out before. An id the context mints is new: that is the whole contract of
/// an id generator, the deciders trust their context for it (ADR 023), and an invariant
/// such as "player ids are unique" stands on it. An id that is not new still reaches a
/// decider, in a command: a stranger's and a stale one (Stranger, FixedId, Id).</summary>
public Guid NextId() => new(++_minted, 0, 0, new byte[8]);
```

`Name` (the `#n` of a report) reads the counter instead of the list's length. Nothing else
of the harness changed, and it is still one text for the three games (the test that holds
that is green).

**The whole difference in what is generated**, measured: the three `Histories.g.cs` were
written out by the compiler (`-p:EmitCompilerGeneratedFiles=true --no-incremental`, into
`out/k11/gen-after/`) and compared with the ones K10 kept (`out/k10/gen-final/`). 38 differing
lines a game, the same 38 in each: the row of the new invariant (3 lines), its two predicate
methods (6 lines), and the id source with its comments (29 lines). Nothing else.

**What still sends an id that is not new.** The ruling is about ids the CONTEXT mints. An id
a COMMAND carries is a person's input, and every draw of one is as it was:

| Draw | Where | Unchanged |
| --- | --- | --- |
| a prop the state has by name and type (rule 3) | `gameId`, `joinCode` | the state's 92 times in 100, else a stranger |
| an id a record of the state holds under that name (rule 4) | `playerId` | one the state holds 85 in 100, a stranger 10, the stale one the last accepted command carried there 5 |
| any other id (rule 5) | | one of three fixed ids per name |
| the context's data, the clock, the packs, the puzzles | the three seams | byte-identical |

**A side effect that is not a decision.** `NextId` used to take one draw from the history's
random source for every id after the first. It takes none now, so every history of a seed is
another history than before. The counts of a normal run moved (section 6). No assertion
moved: every cell, every rejection, every range law and every invariant is still reached on
the fixed seed.

## 3. Every sentence declared

One sentence a game, the same in each, in the roster, after "names in the roster are
unique", in the predicate language as it is:

```yaml
player ids are unique:
  holds: all p in players, count(q in players where q.playerId == p.playerId) == 1
```

No `during:`: it speaks of every phase. What the generator makes of it:

```csharp
private static bool PlayerIdsAreUnique(AuctionState s) =>
    s.Players.All(p => s.Players.Count(q => q.PlayerId == p.PlayerId) == 1);

private static bool PlayerIdsAreUniqueExercised(AuctionState s) =>
    s.Players.Any();
```

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Sentences, before and after | 23, 24 | 19, 20 | 20, 21 |
| Predicates (one entry a `holds:`), before and after | 35, 36 | 29, 30 | 29, 30 |
| "player ids are unique", fixed seed 1, 400 histories: states checked | 6 850 | 7 323 | 9 032 |
| of which exercised it | 6 850 | 7 323 | 9 032 |
| the seed of the day of the run, 20261221, 100 histories: checked and exercised | 1 756 | 1 857 | 2 236 |
| 20261222 | 1 587 | 1 908 | 2 279 |
| 20261223 | 1 670 | 1 837 | 2 106 |
| 20261224 | 1 706 | 1 856 | 2 235 |
| 20261225 | 1 794 | 1 821 | 2 301 |
| 20261226 | 1 729 | 1 809 | 2 217 |

It is exercised by every state that has a player, and every state an accepted decision
leaves behind has one, so checked and exercised are the same number: the number of accepted
decisions. Green on all seven runs.

**Sibling sentences: none.** The brief asked for whatever was held back for the same reason.
Each spec held exactly one sentence back as a comment "with the evidence", this one. K7
(section 13) recorded that with two players on one id "nothing else is red: every other
sentence holds for them, the scoreboard included", so no other sentence had been weakened or
left out for the repeated id either. Section 9 lists two sentences that are true now and
that nobody had asked for; they are not declared.

**The comment in each spec** now says what the sentence stands on (the contract of the
context, no guard), that it was red in 3, 4 and 5 of 400 histories while the id source
repeated, the ruling, and the two rejected alternatives.

## 4. Tests removed, turned, and added

**Removed: 1.**
`TankTillTusen.Domain.Tests.ContextEdgeTests.Two_players_with_one_id_are_both_scored_by_the_one_solution_and_nothing_throws`.
What it held: a started game whose roster was the host Martin and a second player "Nils"
with MARTIN'S id, round 0 holding one solution under that id (an exact hit). `ScoreRound`
answered `Ok` with two `RoundScored` events, both for that one id, each a reached value of 100
and a round score of -10. In words: two players with one id are one identity to every map of
the state, the one solution answers for both, both are scored by it, and nothing throws (it
had thrown, on a table keyed by player id, until K5). It was pinned as "not decided". The
state it starts from now breaks a declared invariant, and no context within its contract
leads there, so it is removed and not rewritten. The class comment keeps the account.

**Nothing else pinned it.** BlindBudet's `ContextEdgeTests` is about a pack with no lot;
Mer eller Mindre has no such file; no scenario and no web test gives two players one id.

**Turned into what is true now**, as text: the comment of the three specs; the class comment
of `ContextEdgeTests`; the comment in `DecideScoreRound` (the per-player replay stays as it
is: it is the simpler code, and nothing depends on why it was written); the bullet of
`specs/CLAUDE.md`; two sentences of ADR 028 and one of ADR 026.

**Changed: 3 rows.** `A_game_declares_this_many_invariants_and_each_holds_is_an_entry`:
(23, 35, 4), (19, 29, 3), (20, 29, 4) became (24, 36, 4), (20, 30, 3), (21, 30, 4).

**Added: 4** (in `HistoriesEmitterTests`, where the derivation of the histories is pinned):

- `The_id_source_of_a_history_never_hands_out_an_id_twice`, three rows (seed and history
  1 and 1, 1 and 400, 20261221 and 7). The emitted `HistoryRun` is cut out of the emitted
  file, compiled, and asked for 5 000 ids with a stranger's id and a fixed id drawn in
  between each: no two minted ids alike, none of them a stranger's or a fixed id, and the
  42nd is still named `#42`.
- `A_command_still_carries_a_strangers_id_and_a_stale_one_and_the_id_source_draws_nothing`:
  the emitted text holds the one-line id source, the line of rule 4 that sends a stale id
  or a stranger, and the draw `run.Id("playerId", IdsPlayerId(state))`.

No assertion was weakened, no test skipped.

## 5. That it bites: the mutations

One at a time, each reverted; the game's whole Tests project run each time. Both replace the
one line `var playerId = context.NewGuid();` of the join body.

| | Mutation | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | --- | --- | --- | --- |
| A | `var playerId = state.HostPlayerId;` | 81 of 84 pass | 151 of 154 | 109 of 112 |
| | "player ids are unique", fixed seed | **400 of 400 histories** | **400 of 400** | **400 of 400** |
| | the seed of the day | 100 of 100 | 100 of 100 | 100 of 100 |
| | scenarios that fail | 1: "player can join lobby" | 1: the same | 1: the same |
| B | `var playerId = state.Players[0].PlayerId;` | 82 of 84 pass | 152 of 154 | 110 of 112 |
| | "player ids are unique", fixed seed | **400 of 400** | **400 of 400** | **400 of 400** |
| | scenarios and hand-written tests that fail | **0** | **0** | **0** |

In every run the two failing tests of the histories name this sentence and no other (a
history ends at its first failure, and the first join is where every history breaks). The
report lines of the fixed seed, as printed (mutation A; B prints the same two first lines):

```text
67. invariant "player ids are unique" is broken: JoinAuction in lobby
   in 400 of 400 histories
   holds: all p in players, count(q in players where q.playerId == p.playerId) == 1
   the state after: { gameId: #1, joinCode: #3, packId: "mini-ten", phase: Lobby, hostPlayerId: #2, players: [{playerId: #2, name: " ", isHost: true}, {playerId: #2, name: "Dee", isHost: false}], currentLotIndex: -1, ...
   the shortest is history 1, 2 decisions (the refused ones left out)
     OpenAuction(hostName: " ", packId: "mini-ten")                                ok: AuctionOpened
     JoinAuction(joinCode: #3, playerName: "Dee")                                  FAILED: "player ids are unique" is broken
   replay: EM_SEED=1 EM_HISTORY=1 dotnet test --filter "FullyQualifiedName~Histories"
```

```text
73. invariant "player ids are unique" is broken: JoinGame in lobby
   in 400 of 400 histories
   holds: all p in players, count(q in players where q.playerId == p.playerId) == 1
   the state after: { gameId: #1, joinCode: #3, questionPackId: "vast", phase: Lobby, hostPlayerId: #2, players: [{playerId: #2, name: " ", isHost: true}, {playerId: #2, name: "Cy", isHost: false}], currentQuestionIndex: -1, ...
   the shortest is history 1, 2 decisions (the refused ones left out)
     OpenLobby(hostName: " ", questionPackId: "vast", roundCount: 21)              ok: LobbyOpened
     JoinGame(joinCode: #3, playerName: "Cy")                                      FAILED: "player ids are unique" is broken
   replay: EM_SEED=1 EM_HISTORY=1 dotnet test --filter "FullyQualifiedName~Histories"
```

```text
70. invariant "player ids are unique" is broken: JoinGame in lobby
   in 400 of 400 histories
   holds: all p in players, count(q in players where q.playerId == p.playerId) == 1
   the state after: { gameId: #1, joinCode: #3, phase: Lobby, hostPlayerId: #2, players: [{playerId: #2, name: "Dee", isHost: true}, {playerId: #2, name: "🦊 Räven", isHost: false}], currentRoundIndex: -1, ...
   the shortest is history 1, 2 decisions (the refused ones left out)
     OpenLobby(hostName: "Dee", difficulty: Svår, roundCount: 11)                  ok: LobbyOpened
     JoinGame(joinCode: #3, playerName: "🦊 Räven")                                FAILED: "player ids are unique" is broken
   replay: EM_SEED=1 EM_HISTORY=1 dotnet test --filter "FullyQualifiedName~Histories"
```

Read with care:

- **The numbers 67, 73 and 70** are the place of the failure in the fixed seed's report:
  66, 72 and 69 coverage lines (C1 to C5) stand before it, because no history gets past the
  lobby under the mutation. They are in the logs and are no finding.
- **Why a scenario sees mutation A.** "player can join lobby" gives a lobby state that names
  no host id, so the mutated join emits the empty id, and the generated scenario asserts that
  a minted id is not the empty one (`Did not expect Guid to be {00000000-...}`). It catches
  the mutation by what the scenario leaves out, not by knowing the roster.
- **Mutation B is the measure.** The first player of that scenario's state has a real id, the
  scenario passes, and so does every other scenario and hand-written test of the game. The
  sentence is the only thing in the game's Tests project that fails. (The web tests and the
  generator's tests were not run under a mutation.)

## 6. The numbers of a normal run, before and after

Fixed seed 1, 400 histories, at most 150 decisions. "Before" is the copy as received.

| | BlindBudet | Mer eller Mindre | Tänk Till Tusen |
| --- | ---: | ---: | ---: |
| Decisions, before | 48 341 | 58 628 | 53 654 |
| after | 48 579 | 58 598 | 53 372 |
| Accepted, before | 6 836 | 7 317 | 9 094 |
| after | 6 850 | 7 323 | 9 032 |
| Histories that reach `ended`, before | 217 | 49 | 111 |
| after | 198 | 45 | 112 |
| Predicates declared, before and after | 35, 36 | 29, 30 | 29, 30 |
| Checks of a state, before | 184 607 | 152 655 | 190 321 |
| after | 191 652 | 160 032 | 198 102 |
| of which on a state that exercised the predicate, before | 119 743 | 112 663 | 158 211 |
| after | 124 970 | 119 220 | 166 772 |
| The least exercised predicate, before | 200 | 46 | 90 |
| after | 186 | 39 | 89 |
| Range laws; values checked, before | 15; 80 449 | 20; 67 465 | 32; 1 318 675 |
| after | 15; 78 744 | 20; 66 968 | 32; 1 312 892 |

The differences other than the new predicate come from the shifted random source (section
2), not from a rule: a history of the same number now draws other commands. The least
exercised predicate is in all six columns member 4 of "the winners are exactly the players
at the ... total", which only an ended game with a loser exercises. Times are not compared:
they were between 0.6 and 1.6 seconds a game in both runs, on a machine doing other work.

## 7. Test counts

`dotnet test MerEllerMindre.slnx -m:1`:

| Project | Before | After | |
| --- | ---: | ---: | --- |
| Blindbudet.Domain.Tests | 84 | 84 | |
| MerEllerMindre.Domain.Tests | 154 | 154 | |
| TankTillTusen.Domain.Tests | 113 | 112 | the pinned test removed |
| MerEllerMindre.Web.Tests | 269 | 269 | |
| Emlang.Generators.Tests | 375 | 379 | three rows and one fact on the id source |
| **Total** | **995** | **998 passed, 0 failed, 0 skipped** | |

## 8. Lint, gates, probes, seeds

- **Lint.** `out/tools/em.exe lint` and the `em` on PATH (both 0.9.5) on the three specs:
  `OK (no issues found)`, six times; again after the last edit.
- **The whole suite**, `-m:1`, after the last change of a source or a spec: 998 of 998, no
  failed, no skipped line. No test reads a file under `docs/`, so the amendments written
  after it change no test.
- **Five other seeds of the day** (`EM_TODAY=20261222` to `20261226`, the whole suite each
  time): 998 of 998 five times. The histories of each game were also run alone on each seed
  with the detailed logger, to see that the seed was the one asked for and to read the count
  of the new sentence (section 3).
- **Code health.** `CLAUDE_PROJECT_DIR=<copy> bash .claude/hooks/codehealth.sh --changed <
  /dev/null`: exit 0, twice (before and after the mutations were reverted). The one changed
  file in its scope, Tänk Till Tusen's `Decider.Impl.cs`, scores 10.0. The two generator
  files are outside its scope and score what they scored before: `HistoryHarness.cs` 7.49,
  `HistoryDraws.cs` 9.09.
- **Architecture.** `CLAUDE_PROJECT_DIR=<copy> bash .claude/hooks/arch-fitness.sh <
  /dev/null`: exit 0, twice.
- **Probes**, run from the copy's root, `prototypes/` untouched:
  - `fuzz.cs`, its one line: "10000 histories of up to 40 commands: 49173 accepted, 350827
    rejected, 10000 histories with nothing to report". As K7 recorded it.
  - `predicted.cs`, 36 lines, the last: "X-TTT9 | Tänk Till Tusen SubmitSolution on round 0
    of a game opened on a set with no puzzles | predicted: not mentioned | observed: not
    reachable: OpenLobby rejected: PuzzleSetEmpty". No row observes a throw: 28 are
    rejected, 7 not reachable, 1 accepted.
  - `edge.cs`, 15 lines, the last: "MEM6 ScoreDifference for that question: accepted".
  - None of the three prints a case with a repeated id: no line of their output mentions one
    id held twice, a duplicate or two players on one id (searched for). Read off the output,
    not off the sources.
- `dotnet build-server shutdown` after every build and test run; one build at a time.

## 9. What the decision does not settle, and what surprised

1. **The sentence states an assumption, and the test can no longer break the assumption.**
   That is the ruling, and it should be read for what it is: in the histories the context
   always keeps its contract, so "player ids are unique" can only be broken by a BODY (one
   that reuses an id), never by a context. It says nothing about a production context that
   would repeat. In a proof it would be the hypothesis; here it is declared as the conclusion
   and the hypothesis is ADR 023's amendment.
2. **Only the roster has a sentence.** The context also mints the game's id, the host's id
   and the join code (three calls at open). Nothing declares that those differ from each
   other, and the old id source could make them equal too. Nobody held such a sentence back
   and the ruling names one sentence, so none is declared. The predicate language can
   probably say it (`gameId != joinCode`); whether it is worth a line is the owner's.
3. **"Nobody is listed twice among the winners"** is the other sentence that is true now and
   was false with a repeated id (the winners are computed from the players). Not declared,
   for the same reason, and not run.
4. **`specs/bugs.md` still calls it open.** The entry of the throw in `DecideScoreRound`
   ends "Öppen fråga till ägaren: två spelare med samma id är fortfarande en och samma
   identitet för resten av tillståndet, se `ContextEdgeTests`", and says the id source
   repeats one time in a hundred. Both are history now and the test it points to is gone. The
   brief said the file needs nothing unless a defect is found, so it is as it was; one line
   there would close it.
5. **The existing results and the report are frozen and describe the old source** (K5, K7,
   K7's prediction, `REPORT.md`). Untouched, as asked. `DESIGN.md` already has the ruling.
6. **The fix K5 made for the throw stays.** `DecideScoreRound` replays a solution per player
   and builds no table keyed by id. It was written against an input that is now outside the
   contract; it is also the simpler code, so only its comment changed.
7. **Removing one draw moved every history.** I expected the counts to be the old ones plus
   a row. They are other histories (section 6): BlindBudet reaches `ended` in 198 of 400
   where it was 217. Nothing fell below a threshold, but a builder who compares K7's or
   K10's counts with a run of today should know that the id source is why they differ.
8. **A scenario caught the first mutation by accident** (section 5). Had I planted only the
   one the brief suggested, the table would have said "also caught by a scenario", which is
   true of that line and false of the idea. The second mutation is caught by the histories
   alone: a third such case beside K7's N2 and N4.
9. **`HistoryHarness` is internal and the tests have no access to internals**; the public
   `HistoriesEmitter` is their only door. The new test therefore compiles the class as it
   stands in the emitted file, which is the better subject anyway.
10. **The shortest failing histories open with a host called `" "`.** The blank name is
    still the owner's open call (K7, section 13); nothing here touches it.
11. **Not done:** a deep run (`EM_HISTORIES=10000`); the web tests under a mutation; `xm
    lint` (no xm document changed).

## 10. For the article

The generated test had been handing the deciders an input their own decision record said
could not happen, an id minted twice, one time in a hundred, and for a day that disagreement
cost a throw, a pinned test and one sentence that could not be said, until the owner settled
it in a line: an id the context mints is new. With the id source reduced to a counter,
"player ids are unique" went into the three specs as the written form of that trust, and it
earns its line: a join that reuses an id the roster already holds breaks it by name in 400
of 400 histories, and in one variant nothing else in the game's tests notices.
