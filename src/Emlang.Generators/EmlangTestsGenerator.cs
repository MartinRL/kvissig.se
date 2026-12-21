using Emlang.CodeGen;
using Microsoft.CodeAnalysis;

namespace Emlang.Generators;

/// <summary>
/// The tests stratum: in projects with EmlangEmit=tests, the spec's `tests:` GWT/GT cases
/// become SpecTests.g.cs in the project's own RootNamespace (enclosing-namespace lookup
/// resolves the domain types). TestsEmitter never throws — unmappable cases become failing
/// generated tests, so the generator only routes text. Beside it, Histories.g.cs: the test
/// of random histories that the spec's declarations give its decision model (ADR 026). The
/// spec is read and judged like in the records generator: a tests project built by itself
/// says the same about its spec.
/// </summary>
[Generator]
public sealed class EmlangTestsGenerator : IIncrementalGenerator
{
    public void Initialize(IncrementalGeneratorInitializationContext context)
    {
        context.RegisterSourceOutput(EmlangEmit.Specs(context), static (production, input) =>
        {
            if (input.Mode != "tests" || EmlangEmit.Read(production, input) is not { } spec)
                return;
            production.AddSource("SpecTests.g.cs", TestsEmitter.Emit(input.Target, spec));
            if (HistoriesEmitter.Emit(input.Target, spec) is { Length: > 0 } histories)
                production.AddSource(HistoriesEmitter.FileName, histories);
        });
    }
}
