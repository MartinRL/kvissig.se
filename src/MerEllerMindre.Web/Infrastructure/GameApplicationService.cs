using MerEllerMindre.Domain;

namespace MerEllerMindre.Web.Infrastructure;

/// <summary>
/// Imperative-shell command side: loads state via the <see cref="GameRepository"/>, runs the
/// pure <see cref="Decider.Decide"/>, and persists the resulting events. Also drives the
/// System processors ("gears"): when every player has guessed the current question the
/// reveal and scoring gears fire. The game is co-located (one room) so the gears fire on a
/// STATE condition (AllGuessesIn), never a timer. Progression is host-paced and is no gear:
/// the round-results "next" button posts AskNextQuestion or EndGame like any command
/// (GameSurfaces.Next picks which, ADR 024), and the decider refuses it out of turn (ADR 023).
///
/// The <see cref="GameContext"/> wires the Decider's external dependencies — real Guid/clock
/// plus the pack resolver from the file-system catalog.
/// </summary>
public sealed class GameApplicationService
{
    private readonly GameRepository _repo;
    private readonly GameContext _context;

    public GameApplicationService(GameRepository repo, FileSystemQuestionPackCatalog catalog)
    {
        _repo = repo;
        _context = new GameContext(Guid.NewGuid, () => DateTimeOffset.UtcNow, catalog.Find, Random.Shared.Next);
    }

    public GameState Load(Guid gameId) => _repo.Load(gameId);

    public Guid? ResolveJoinCode(Guid joinCode) => _repo.ResolveJoinCode(joinCode);

    /// <summary>Open a new lobby. The Decider mints gameId/joinCode/hostPlayerId itself, so
    /// the stream id comes off the produced LobbyOpened event.</summary>
    public Result<GameEvent[]> Open(OpenLobby command)
    {
        var result = Decider.Decide(GameState.Initial, command, _context);
        if (result is Ok<GameEvent[]> ok && ok.Value is [LobbyOpened opened, ..])
            _repo.Append(opened.GameId, ok.Value);
        return result;
    }

    /// <summary>Execute a command against an existing game stream.</summary>
    public Result<GameEvent[]> Execute(Guid gameId, GameCommand command)
    {
        var state = _repo.Load(gameId);
        var result = Decider.Decide(state, command, _context);
        if (result is Ok<GameEvent[]> ok && ok.Value.Length > 0)
            _repo.Append(gameId, ok.Value);
        return result;
    }

    /// <summary>
    /// A dry run (ADR 024): what the decider would answer to <paramref name="command"/> on
    /// <paramref name="state"/>, as the name of the rejection, or null when the command would
    /// be taken. Nothing is appended and nothing is read: the caller holds the folded state it
    /// is about to draw, so asking costs one Decide and no fold. It is how a surface knows that
    /// a command would be refused now without repeating the decider's rule.
    /// </summary>
    public string? Refusal(GameState state, GameCommand command) =>
        Decider.Decide(state, command, _context) is Err refused ? refused.Error.Value!.GetType().Name : null;

    /// <summary>Stage-1 reveal gear: fire RevealDirection the moment the last direction lands,
    /// dealing the −10 bonus and opening the mellansteg.</summary>
    public void RunRevealDirectionGear(Guid gameId)
    {
        var state = _repo.Load(gameId);
        if (state.Phase != GamePhase.Started)
            return;

        var i = state.CurrentQuestionIndex;
        if (state.AllDirectionsIn(i) && !state.DirectionRevealed(i))
            Execute(gameId, new RevealDirection(gameId, i));
    }

    /// <summary>Stage-2 scoring gear: fire ScoreDifference the moment the last difference lands.</summary>
    public void RunScoreDifferenceGear(Guid gameId)
    {
        var state = _repo.Load(gameId);
        if (state.Phase != GamePhase.Started)
            return;

        var i = state.CurrentQuestionIndex;
        if (state.AllDifferencesIn(i) && !state.Questions[i].Scored)
            Execute(gameId, new ScoreDifference(gameId, i));
    }
}
