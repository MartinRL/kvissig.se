// xm-dump: everything the released C# packages (Xmlang 0.6.1, Emlang 0.5.0) know of a
// document pair, as JSON, for the S4 differential comparison with the Lean resolver.
//
//   dotnet bin/Release/net11.0/XmDump.dll <doc.xm.yaml> <out.json>
//
// There is no resolver in these packages: XmParser gives the document as written, EmParser
// the Event Model surface references resolve against, XmLinter the findings. This program
// calls those three and derives nothing of its own.

using System.Text.Encodings.Web;
using System.Text.Json;
using Emlang;
using Xmlang;

if (args is not [var xmPath, var outPath])
{
    Console.Error.WriteLine("usage: XmDump <doc.xm.yaml> <out.json>");
    return 2;
}

var xm = XmParser.Parse(File.ReadAllText(xmPath));
var dir = Path.GetDirectoryName(Path.GetFullPath(xmPath))!;
var em = EmParser.Merge([.. xm.Models.Select(m => EmParser.Parse(File.ReadAllText(Path.Combine(dir, m))))]);

// The commands initiators attach to: the first command of each slice chain, as EmSpec.InitiatorsOf reads it.
var commands = em.Chains
    .Select(c => c.Commands.FirstOrDefault()?.Name)
    .Where(n => n is not null)
    .Distinct()
    .Select(name => new
    {
        name,
        initiators = em.InitiatorsOf(name!).Select(i => new { role = i.Role, norm = i.NormalizedRole, origin = i.Origin, auto = i.IsAutomation }),
        terminalView = em.Chains.Where(c => c.Commands.FirstOrDefault()?.Name == name)
            .Select(c => c.TerminalView).Where(v => v is not null)
            .Select(v => v!.Lane.Length == 0 ? v.Name : $"{v.Lane} / {v.Name}").FirstOrDefault(),
    });

var dump = new
{
    document = xmPath,
    personas = xm.Personas.Select(p => new
    {
        name = p.Name,
        role = p.Role,
        norm = p.Role is null ? null : Emlang.Linting.EmNames.NormalizeRole(p.Role),
    }),
    surfaces = xm.Surfaces.Select(s => new
    {
        name = s.Name,
        @for = s.For,
        duringBare = s.During.Bare,
        duringPerModel = s.During.PerModel.Select(m => new { model = m.Key, phases = m.Value }),
        views = s.Compose.Where(i => i.View is not null).Select(i => new
        {
            name = i.View!.Name,
            primary = i.View.Primary,
            secondary = i.View.Secondary,
            onDemand = i.View.OnDemand,
            self = i.View.Self,
            // The fields of the referenced view as EmParser has them, with the (@param) flag.
            fields = (em.FindView(i.View.Name) ?? em.FindState(i.View.Name))?.Fields
                .Select(f => new { name = f.Name, param = f.IsParam }),
        }),
        commands = s.Compose.Where(i => i.Command is not null).Select(i => new
        {
            name = i.Command!.Name,
            prominence = i.Command.Prominence,
            confirm = i.Command.IsConfirmed(),
            then = i.Command.Then,
        }),
    }),
    journeys = xm.Journeys.Select(j => new { name = j.Name, @for = j.For, slices = j.Slices }),
    commands,
    phases = em.Phases.Select(p => new { model = p.Key, phases = p.Value }),
    scenarios = em.Scenarios.Select(s => new { slice = s.Slice, command = s.Command, state = s.State, phase = s.Phase, success = s.Success }),
    slices = em.Slices,
    lint = XmLinter.Lint(xm, em).Select(f => new { rule = f.Rule, severity = f.Severity.ToString().ToLowerInvariant(), message = f.Message }),
};

File.WriteAllText(outPath, JsonSerializer.Serialize(dump, new JsonSerializerOptions
{
    WriteIndented = true,
    Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
}));
return 0;
