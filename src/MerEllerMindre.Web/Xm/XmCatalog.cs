using Emlang;
using Xmlang;

namespace MerEllerMindre.Web.Xm;

/// <summary>
/// Loads the load-bearing xm spec pair (Experience Model + its Event Model) from
/// AppContext.BaseDirectory\specs at startup and lints it, throwing on ANY error — the
/// FileSystemQuestionPackCatalog fail-fast philosophy: a broken spec must kill the deploy,
/// never degrade a rendered screen. Spec + interpreter always deploy atomically (the spec
/// never reaches the browser), which deletes SDUI's version-skew failure class.
///
/// Beside the lint it holds the copy of the rejections exhaustive (ADR 023): every rejection
/// the Event Model declares must have a label, because an endpoint answers a refused command
/// with that label and nothing else. The compiler used to hold this through an exhaustive
/// switch per game; now a missing label stops the start instead of the build.
///
/// Each pair is also resolved here, once: <see cref="Experience"/> holds what the resolver of
/// the xm package says every viewer is shown and may send in every position (ADR 027).
/// </summary>
public sealed class XmCatalog
{
    public XmSpec Blindbudet { get; }
    public EmSpec BlindbudetModel { get; }
    public Experience BlindbudetExperience { get; }
    public XmSpec TankTillTusen { get; }
    public EmSpec TankTillTusenModel { get; }
    public Experience TankTillTusenExperience { get; }
    public XmSpec MerEllerMindre { get; }
    public EmSpec MerEllerMindreModel { get; }
    public Experience MerEllerMindreExperience { get; }

    public XmCatalog(string specsDirectory)
    {
        (Blindbudet, BlindbudetModel) = Load(Path.Combine(specsDirectory, "blindbudet.xm.yaml"));
        (TankTillTusen, TankTillTusenModel) = Load(Path.Combine(specsDirectory, "tank-till-tusen.xm.yaml"));
        (MerEllerMindre, MerEllerMindreModel) = Load(Path.Combine(specsDirectory, "mer-eller-mindre.xm.yaml"));
        BlindbudetExperience = new Experience(BlindbudetModel, Blindbudet);
        TankTillTusenExperience = new Experience(TankTillTusenModel, TankTillTusen);
        MerEllerMindreExperience = new Experience(MerEllerMindreModel, MerEllerMindre);
    }

    private static (XmSpec Xm, EmSpec Em) Load(string xmPath)
    {
        var xm = XmParser.Parse(File.ReadAllText(xmPath));
        var dir = Path.GetDirectoryName(xmPath)!;
        var em = EmParser.Merge([.. xm.Models.Select(m => EmParser.Parse(File.ReadAllText(Path.Combine(dir, m))))]);

        var errors = XmLinter.Lint(xm, em).Where(f => f.Severity == XmSeverity.Error).ToList();
        if (errors.Count > 0)
            throw new InvalidOperationException(
                $"{Path.GetFileName(xmPath)} fails xm lint: "
                + string.Join("; ", errors.Select(e => $"{e.Rule}: {e.Message}")));

        var unlabelled = Rejections.Unlabelled(xm, em);
        if (unlabelled.Count > 0)
            throw new InvalidOperationException(
                $"{Path.GetFileName(xmPath)} has no '{Rejections.Locale}' label for {string.Join(", ", unlabelled)}: "
                + "every rejection its Event Model declares needs one, it is the text a refused command answers with");
        return (xm, em);
    }
}
