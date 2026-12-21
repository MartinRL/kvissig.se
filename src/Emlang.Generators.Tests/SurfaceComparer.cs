using Emlang.CodeGen;

namespace Emlang.Generators.Tests;

/// <summary>
/// One spec-to-code surface mismatch. <see cref="Key"/> is stable so a shadow test can
/// allowlist a logged finding without matching the human-readable detail text.
/// </summary>
public record Divergence(string Game, char Kind, string Element, string Code, string Detail, int? SpecLine)
{
    public string Key => $"{Game}:{Kind}:{Element}:{Code}";
}

/// <summary>
/// Test-only harness: compares an emlang spec's c:/e:/x: surface against a Commands.cs /
/// Events.cs / Errors.cs source text, both directions. The spec side is the library's model
/// with the application's naming and type rules applied (<see cref="CSharp"/>). The emitter's
/// correctness proof is the round-trip: emitted text vs its own spec must yield zero divergences.
/// </summary>
public static class SurfaceComparer
{
    /// <summary>One prop of the spec as the C# surface must show it.</summary>
    private sealed record Prop(string Name, string Type, int Line);

    private static IReadOnlyList<Prop> Props(EmElement element) =>
        [.. element.Fields.Select(f => new Prop(CSharp.PascalCase(f.Name), CSharp.Type(f.Type), f.Line))];

    public static IReadOnlyList<Divergence> Compare(
        EmitTarget target, string specYaml, string commandsSource, string eventsSource, string errorsSource)
    {
        var spec = EmParser.Parse(specYaml).Elements;
        var divergences = new List<Divergence>();
        CompareKind(target.Prefix, 'c', spec, commandsSource, target.CommandUnion, divergences);
        CompareKind(target.Prefix, 'e', spec, eventsSource, target.EventUnion, divergences);
        CompareKind(target.Prefix, 'x', spec, errorsSource, target.ErrorUnion, divergences);
        foreach (var source in new[] { commandsSource, eventsSource, errorsSource })
            CompareNamespace(target, source, divergences);
        return divergences;
    }

    private static void CompareKind(
        string game, char kind, IReadOnlyList<EmElement> spec, string source, string unionName,
        List<Divergence> output)
    {
        var elements = spec.Where(e => e.Kind == kind).ToList();
        var records = CodeSurface.Records(source)
            .Where(r => r.Name != unionName)
            .ToDictionary(r => r.Name);

        foreach (var element in elements)
        {
            if (records.TryGetValue(element.Name, out var record))
                CompareProps(game, element, record, output);
            else
                output.Add(new(game, kind, element.Name, "missing-record",
                    "spec element has no committed record", element.Line));
        }

        foreach (var orphan in records.Keys.Except(elements.Select(e => e.Name)))
            output.Add(new(game, kind, orphan, "unspecced-record",
                "committed record has no spec element", null));

        CompareUnion(game, kind, elements, source, unionName, output);
    }

    private static void CompareProps(string game, EmElement element, CodeRecord record, List<Divergence> output)
    {
        var props = Props(element);
        var specNames = props.Select(p => p.Name).ToList();
        var codeNames = record.Parameters.Select(p => p.Name).ToList();

        foreach (var prop in props.Where(p => !codeNames.Contains(p.Name)))
            output.Add(new(game, element.Kind, element.Name, $"missing-prop:{prop.Name}",
                $"spec prop {prop.Name}: {prop.Type} has no positional param", prop.Line));

        foreach (var param in record.Parameters.Where(p => !specNames.Contains(p.Name)))
            output.Add(new(game, element.Kind, element.Name, $"extra-param:{param.Name}",
                $"positional param {param.Name}: {param.Type} has no spec prop", element.Line));

        foreach (var (prop, param) in props
            .Join(record.Parameters, p => p.Name, p => p.Name, (prop, param) => (prop, param))
            .Where(pair => pair.prop.Type != pair.param.Type))
            output.Add(new(game, element.Kind, element.Name, $"prop-type:{prop.Name}",
                $"spec says {prop.Type}, code says {param.Type}", prop.Line));

        var common = specNames.Intersect(codeNames).ToList();
        if (!specNames.Where(common.Contains).SequenceEqual(codeNames.Where(common.Contains)))
            output.Add(new(game, element.Kind, element.Name, "prop-order",
                $"spec order [{string.Join(", ", specNames)}] vs code order [{string.Join(", ", codeNames)}]",
                element.Line));
    }

    /// <summary>The namespace is an EmitTarget fact (the spec cannot say it) — verify the
    /// emitted files agree.</summary>
    private static void CompareNamespace(EmitTarget target, string source, List<Divergence> output)
    {
        var actual = CodeSurface.Namespace(source);
        if (actual != target.Namespace)
            output.Add(new(target.Prefix, 'n', actual ?? "(none)", "wrong-namespace",
                $"expected namespace {target.Namespace}", null));
    }

    private static void CompareUnion(
        string game, char kind, IReadOnlyList<EmElement> elements, string source, string unionName,
        List<Divergence> output)
    {
        if (CodeSurface.Union(source, unionName) is not { } union)
        {
            output.Add(new(game, kind, unionName, "missing-union", "union declaration not found", null));
            return;
        }

        var names = elements.Select(e => e.Name).ToList();
        foreach (var missing in names.Except(union.Members))
            output.Add(new(game, kind, missing, "union-missing",
                $"spec element is not a case of union {unionName}", null));
        foreach (var extra in union.Members.Except(names))
            output.Add(new(game, kind, extra, "union-extra",
                $"union {unionName} case has no spec element", null));
    }
}
