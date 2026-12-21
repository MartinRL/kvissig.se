#:project ../src/MerEllerMindre.Domain/MerEllerMindre.Domain.csproj

// Question-pack tooling. Run from repo root:
//   dotnet run tools/pack.cs                         report on the live pack
//   dotnet run tools/pack.cs -- report --staging     report over staging candidates
//   dotnet run tools/pack.cs -- check --staging --dir <d> --min 175
//                                                     machine-readable gate (exit 0/1) for the loop
//   dotnet run tools/pack.cs -- merge --out <path>    dedup+write a candidate pack
//   dotnet run tools/pack.cs -- cap --max N --out <kept> --park <wip>
//                                                     cap item frequency, park overflow
//   --min N                minimum card count for check (default 175)
//   --tol N                band tolerance in percentage points for check (default 5)
//   --cap N                item-frequency cap for report/check (default 4; raise to let
//                          recurring anchors like famous landmarks repeat as height/age refs)
//   --dir <stagingDir>     scan a different staging dir (report --staging + merge); default question-staging
//   --targets a,b,c,d      override band-target display percentages; default 15,40,30,15
//   --key question|pair|metricpair   dedup + duplicate-flag key (report + merge); default question.
//                          pair = the unordered {sakA,sakB} (logo decks share one stem).
//                          metricpair = questionText + unordered {sakA,sakB} (mixed-metric logo
//                          deck: the same brand pair may appear once PER metric, not twice within
//                          one metric — the namnfri frågestam identifies the metric).
// Reuses the Domain's parser + Decider.NormalizeDifference so band math has ONE source.

using System.Globalization;
using System.Text;
using MerEllerMindre.Domain;

const string LivePack = "src/MerEllerMindre.Domain/data/packs/mer-eller-mindre.csv";
var stagingDir = "question-staging";

// Style-guide band thresholds (specs/question-style-guide.md): the only numbers that
// live here; the normalization itself comes from Decider.NormalizeDifference.
int[] thresholds = [20, 60, 85];
string[] bandLabels = ["0-20", "21-60", "61-85", "86-100"];
int[] targets = [15, 40, 30, 15];
int ItemCap = 4; // items appearing more than this are flagged; --cap overrides
                 // (raised for the Familj deck so famous landmarks may recur as height/age anchors)

var argv = new List<string>(args);
var command = argv.Count > 0 && !argv[0].StartsWith('-') ? argv[0] : "report";
if (argv.Count > 0 && !argv[0].StartsWith('-')) argv.RemoveAt(0);

bool useStaging = argv.Remove("--staging");
bool force = argv.Remove("--force");
string? outPath = TakeOption("--out");
string? parkPath = TakeOption("--park");
string? maxOpt = TakeOption("--max");
int minOpt = int.Parse(TakeOption("--min") ?? "175");
int tolOpt = int.Parse(TakeOption("--tol") ?? "5");
ItemCap = int.Parse(TakeOption("--cap") ?? "4");
stagingDir = TakeOption("--dir") ?? stagingDir;
var targetsOpt = TakeOption("--targets");
if (targetsOpt is not null) targets = targetsOpt.Split(',').Select(int.Parse).ToArray();
var keyMode = TakeOption("--key") ?? "question";
if (keyMode is not ("question" or "pair" or "metricpair"))
{ Console.Error.WriteLine("--key must be 'question', 'pair' or 'metricpair'."); Environment.Exit(2); }
var positional = argv.Where(a => !a.StartsWith('-')).ToList();

switch (command)
{
    case "report":
        Report(LoadCards(positional.Count > 0 ? positional : DefaultSources(useStaging)));
        break;
    case "check":
        Check(LoadCards(positional.Count > 0 ? positional : DefaultSources(useStaging)));
        break;
    case "merge":
        Merge();
        break;
    case "cap":
        Cap();
        break;
    default:
        Console.Error.WriteLine($"Unknown command '{command}'. Use 'report', 'check', 'merge' or 'cap'.");
        Environment.Exit(2);
        break;
}

string? TakeOption(string name)
{
    var i = argv.IndexOf(name);
    if (i < 0) return null;
    if (i + 1 >= argv.Count) { Console.Error.WriteLine($"{name} needs a value."); Environment.Exit(2); }
    var value = argv[i + 1];
    argv.RemoveRange(i, 2);
    return value;
}

string[] DefaultSources(bool staging) =>
    staging ? StagingFiles() : [LivePack];

string[] StagingFiles() =>
    Directory.GetFiles(stagingDir, "*.csv")
        .Where(f =>
        {
            var name = Path.GetFileName(f);
            return !name.StartsWith('_')
                && !name.StartsWith("tmp_")
                && !name.EndsWith(".tmp.csv")
                && !name.EndsWith(".källor.csv");
        })
        .OrderBy(f => f)
        .ToArray();

List<Question> LoadCards(IEnumerable<string> files)
{
    var cards = new List<Question>();
    foreach (var file in files)
    {
        var slug = Path.GetFileNameWithoutExtension(file);
        var pack = QuestionPackCsvParser.Parse(slug, File.ReadAllText(file)); // fail-fast names the file via slug
        cards.AddRange(pack.Questions);
    }
    return cards;
}

// Merge-only: zip each staging file with its "<name>.källor.csv" sidecar POSITIONALLY
// (csv data-row N ↔ sidecar data-row N) so the merged pack carries a Source per card.
// Sidecars lack sakA/sakB and repeat the fråga, so position is the only reliable join.
// ponytail: positional zip, assumes neither file has blank rows (the loggor-mini staging has none).
List<Question> LoadCardsWithSources(IEnumerable<string> files)
{
    var cards = new List<Question>();
    foreach (var file in files)
    {
        var slug = Path.GetFileNameWithoutExtension(file);
        var pack = QuestionPackCsvParser.Parse(slug, File.ReadAllText(file));
        var sources = LoadSidecarSources(file);
        for (var i = 0; i < pack.Questions.Count; i++)
        {
            var src = i < sources.Count && sources[i].Length > 0 ? sources[i] : null;
            cards.Add(src is null ? pack.Questions[i] : pack.Questions[i] with { Source = src });
        }
    }
    return cards;
}

// Reads the källa column (fråga;källa;år) from the sidecar. källa is everything between the
// first and last ';' so it tolerates commas/parens inside the citation; år is always last.
List<string> LoadSidecarSources(string stagingFile)
{
    var dir = Path.GetDirectoryName(stagingFile) ?? ".";
    var sidecar = Path.Combine(dir, Path.GetFileNameWithoutExtension(stagingFile) + ".källor.csv");
    if (!File.Exists(sidecar)) return [];
    var lines = File.ReadAllText(sidecar).TrimStart('\uFEFF')
        .Split('\n').Select(l => l.TrimEnd('\r')).Where(l => l.Length > 0).ToList();
    var sources = new List<string>();
    foreach (var line in lines.Skip(1)) // skip header
    {
        var first = line.IndexOf(';');
        var last = line.LastIndexOf(';');
        sources.Add(first >= 0 && last > first ? line[(first + 1)..last].Trim() : "");
    }
    return sources;
}

// Dedup/duplicate-flag key. pair = unordered {sakA,sakB} so a single-metric logo deck
// sharing one frågestam dedups on the pair, not the identical text. metricpair prepends the
// frågestam so a mixed-metric deck allows the same pair once per metric but not twice within one.
string PairKey(Question q) =>
    string.Join('\u0001', new[] { q.ItemA.Trim(), q.ItemB.Trim() }.OrderBy(x => x, StringComparer.OrdinalIgnoreCase));
string KeyOf(Question q) =>
    keyMode switch
    {
        "pair" => PairKey(q),
        "metricpair" => q.QuestionText.Trim() + '\u0002' + PairKey(q),
        _ => q.QuestionText.Trim()
    };

int Band(Question q)
{
    var norm = Decider.NormalizeDifference(Decider.Distance(q.ValueA, q.ValueB), Math.Max(q.ValueA, q.ValueB));
    if (norm <= thresholds[0]) return 0;
    if (norm <= thresholds[1]) return 1;
    if (norm <= thresholds[2]) return 2;
    return 3;
}

void Report(List<Question> cards)
{
    if (cards.Count == 0) { Console.WriteLine("No cards."); return; }

    var counts = new int[4];
    foreach (var c in cards) counts[Band(c)]++;

    Console.WriteLine($"Cards: {cards.Count}");
    Console.WriteLine();
    Console.WriteLine("Band       count   actual   target");
    for (var b = 0; b < 4; b++)
    {
        var pct = 100.0 * counts[b] / cards.Count;
        Console.WriteLine($"{bandLabels[b],-9}  {counts[b],5}   {pct,5:0.0}%   {targets[b],4}%");
    }

    var mer = cards.Count(c => c.ValueA >= c.ValueB);
    Console.WriteLine();
    Console.WriteLine($"Direction: Mer {mer} ({100.0 * mer / cards.Count:0.0}%)  Mindre {cards.Count - mer} ({100.0 * (cards.Count - mer) / cards.Count:0.0}%)");

    Console.WriteLine();
    Console.WriteLine("Top units:");
    foreach (var g in cards.GroupBy(c => c.Unit).OrderByDescending(g => g.Count()).Take(10))
        Console.WriteLine($"  {g.Count(),5}  {g.Key}");

    var items = cards
        .SelectMany(c => new[] { c.ItemA, c.ItemB })
        .GroupBy(x => x)
        .OrderByDescending(g => g.Count())
        .ThenBy(g => g.Key)
        .ToList();
    Console.WriteLine();
    Console.WriteLine("Top items (sakA + sakB):");
    foreach (var g in items.Take(25))
        Console.WriteLine($"  {g.Count(),5}  {g.Key}");
    var over = items.Where(g => g.Count() > ItemCap).ToList();
    Console.WriteLine($"Items over cap {ItemCap}: {over.Count}" +
        (over.Count == 0 ? "" : $"   ({string.Join(", ", over.Select(g => g.Key))})"));

    var dups = cards
        .GroupBy(KeyOf, StringComparer.OrdinalIgnoreCase)
        .Where(g => g.Count() > 1)
        .ToList();
    var dupLabel = keyMode switch
    {
        "pair" => "pair {sakA,sakB}",
        "metricpair" => "metric+pair (fråga + {sakA,sakB})",
        _ => "questionText"
    };
    Console.WriteLine();
    if (dups.Count == 0)
        Console.WriteLine($"No duplicate {dupLabel}.");
    else
    {
        Console.WriteLine($"DUPLICATE {dupLabel} ({dups.Count}):");
        foreach (var g in dups)
            Console.WriteLine($"  x{g.Count()}  {(keyMode == "question" ? g.Key : $"{g.First().ItemA} / {g.First().ItemB} [{g.First().QuestionText}]")}");
    }

    var smells = cards
        .Select(c => (card: c, smell: QuestionChecks.SameEntitySmell(c)))
        .Where(t => t.smell.flagged)
        .ToList();
    Console.WriteLine();
    Console.WriteLine($"Suspicious same-entity pairs ({smells.Count}):");
    foreach (var (card, smell) in smells)
        Console.WriteLine($"  {card.QuestionText}   ({smell.reason})");
}

// Deterministic gate for the ralph loop: actionable failure lines + exit code (0 pass, 1 fail).
// "done" is this exit code, never the agent's gut feeling.
void Check(List<Question> cards)
{
    var fails = new List<string>();

    if (cards.Count < minOpt)
        fails.Add($"count {cards.Count} < {minOpt} -> +{minOpt - cards.Count} cards");

    if (cards.Count > 0)
    {
        var counts = new int[4];
        foreach (var c in cards) counts[Band(c)]++;
        for (var b = 0; b < 4; b++)
        {
            var pct = 100.0 * counts[b] / cards.Count;
            var off = pct - targets[b];
            if (Math.Abs(off) > tolOpt)
                fails.Add($"band {bandLabels[b]}: {pct:0.0}% (mål {targets[b]}±{tolOpt}) -> " +
                    (off < 0 ? "+närmare-värde-par" : "-par i detta band"));
        }

        var mer = cards.Count(c => c.ValueA >= c.ValueB);
        var merPct = 100.0 * mer / cards.Count;
        if (Math.Abs(merPct - 50) > 10)
            fails.Add($"riktning Mer {merPct:0.0}% -> vänd ~{(int)Math.Round(Math.Abs(merPct - 50) / 100.0 * cards.Count)} par så större värdet blir {(merPct > 50 ? "sakB" : "sakA")}");

        var over = cards
            .SelectMany(c => new[] { c.ItemA, c.ItemB })
            .GroupBy(x => x)
            .Where(g => g.Count() > ItemCap)
            .ToList();
        foreach (var g in over)
            fails.Add($"cap: \"{g.Key}\" x{g.Count()} -> byt ut {g.Count() - ItemCap}");

        var dups = cards.GroupBy(KeyOf, StringComparer.OrdinalIgnoreCase).Where(g => g.Count() > 1).ToList();
        foreach (var g in dups)
            fails.Add($"dubblett x{g.Count()}: {g.First().QuestionText} -> ersätt {g.Count() - 1}");

        var smells = cards.Where(c => QuestionChecks.SameEntitySmell(c).flagged).ToList();
        foreach (var c in smells)
            fails.Add($"same-entity: {c.QuestionText} -> byt ut paret");
    }

    foreach (var f in fails) Console.WriteLine(f);
    Console.WriteLine(fails.Count == 0 ? "CHECK PASS" : "CHECK FAIL");
    Environment.Exit(fails.Count == 0 ? 0 : 1);
}

void Merge()
{
    if (outPath is null) { Console.Error.WriteLine("merge requires --out <path>."); Environment.Exit(2); return; }

    // ponytail: --force guard, names the triple-size clobber ceiling.
    // Blindly merging all ~888 staging candidates into the live pack would triple its
    // content and break the curated count; refuse unless explicitly forced.
    if (Path.GetFullPath(outPath) == Path.GetFullPath(LivePack) && !force)
    {
        Console.Error.WriteLine($"Refusing to overwrite the live pack '{LivePack}'. Pass --force if you really mean it.");
        Environment.Exit(2);
        return;
    }

    var cards = LoadCardsWithSources(StagingFiles());
    var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
    var kept = new List<Question>();
    var dropped = 0;
    foreach (var c in cards)
        if (seen.Add(KeyOf(c))) kept.Add(c);
        else dropped++;

    var dupLabel = keyMode switch
    {
        "pair" => "pair {sakA,sakB}",
        "metricpair" => "metric+pair (fråga + {sakA,sakB})",
        _ => "questionText"
    };
    WritePack(kept, outPath);
    Console.WriteLine($"Wrote {kept.Count} cards to {outPath} (dropped {dropped} duplicate {dupLabel}).");
    Console.WriteLine();
    Report(kept);
}

void Cap()
{
    if (maxOpt is null || !int.TryParse(maxOpt, out var max) || max < 1)
    { Console.Error.WriteLine("cap requires --max <N> (N >= 1)."); Environment.Exit(2); return; }
    if (outPath is null) { Console.Error.WriteLine("cap requires --out <keptPath>."); Environment.Exit(2); return; }
    if (parkPath is null) { Console.Error.WriteLine("cap requires --park <wipPath>."); Environment.Exit(2); return; }

    if ((Path.GetFullPath(outPath) == Path.GetFullPath(LivePack)
        || Path.GetFullPath(parkPath) == Path.GetFullPath(LivePack)) && !force)
    {
        Console.Error.WriteLine($"Refusing to overwrite the live pack '{LivePack}'. Pass --force if you really mean it.");
        Environment.Exit(2);
        return;
    }

    var cards = LoadCards([LivePack]);
    var seen = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
    var kept = new List<Question>();
    var parked = new List<Question>();
    foreach (var c in cards) // stable order
    {
        seen.TryGetValue(c.ItemA, out var a);
        seen.TryGetValue(c.ItemB, out var b);
        if (a < max && b < max)
        {
            seen[c.ItemA] = a + 1;
            seen[c.ItemB] = b + 1;
            kept.Add(c);
        }
        else parked.Add(c);
    }

    WritePack(kept, outPath);
    WritePack(parked, parkPath);
    Console.WriteLine($"Capped at {max}/item: kept {kept.Count} to {outPath}, parked {parked.Count} to {parkPath}.");
    Console.WriteLine();
    Report(kept);
}

void WritePack(List<Question> cards, string path)
{
    var withSource = cards.Any(c => c.Source is not null); // loggor-mini => 8 cols; other packs stay 7
    var sb = new StringBuilder();
    sb.Append('\uFEFF'); // BOM so Excel reads sv-SE UTF-8
    sb.Append(withSource
        ? "fråga;sakA;sakB;värdeA;värdeB;enhet;differensfråga;källa\n"
        : "fråga;sakA;sakB;värdeA;värdeB;enhet;differensfråga\n");
    var sv = CultureInfo.GetCultureInfo("sv-SE");
    foreach (var c in cards)
    {
        var fields = new List<string>
        {
            Q(c.QuestionText), Q(c.ItemA), Q(c.ItemB),
            Q(c.ValueA.ToString(sv)), Q(c.ValueB.ToString(sv)),
            Q(c.Unit), Q(c.DifferencePrompt)
        };
        if (withSource) fields.Add(Q(c.Source ?? ""));
        sb.Append(string.Join(';', fields)).Append('\n');
    }
    File.WriteAllText(path, sb.ToString(), new UTF8Encoding(false));
}

static string Q(string field) =>
    field.Contains(';') || field.Contains('"') || field.Contains('\n') || field.Contains('\r')
        ? "\"" + field.Replace("\"", "\"\"") + "\""
        : field;
