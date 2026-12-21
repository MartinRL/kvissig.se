namespace Emlang.CodeGen;

/// <summary>
/// The per-consumer facts an emlang spec deliberately does NOT carry: the C# namespace and
/// the union-name prefix, plus this app's conventions for the state record (its Phase
/// property and the NotCreated member of the phase enum). Consumers declare the first two as MSBuild metadata on the spec's
/// AdditionalFiles item (EmlangPrefix, optional EmlangNamespace; namespace defaults to
/// RootNamespace). SpecFile is the spec's file name, used in generated-file headers.
/// </summary>
public record EmitTarget(string Namespace, string Prefix, string SpecFile)
{
    public string CommandUnion => Prefix + "Command";
    public string EventUnion => Prefix + "Event";
    public string ErrorUnion => Prefix + "Error";
    public string StateType => Prefix + "State";
    public string ContextType => Prefix + "Context";

    /// <summary>The state record's property the lifecycle dispatches on and assigns.</summary>
    public string PhaseProperty => "Phase";

    /// <summary>The phase enum's member for the empty state: the `absent` position.</summary>
    public string AbsentPhase => "NotCreated";

    /// <summary>Rule: `absent` is the enum's empty-state sentinel; a phase value is its
    /// PascalCase member.</summary>
    public string PhaseMember(string position) =>
        position == EmLifecycle.AbsentPosition ? AbsentPhase : CSharp.PascalCase(position);
}
