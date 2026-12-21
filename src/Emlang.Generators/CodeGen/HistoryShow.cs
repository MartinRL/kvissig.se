using System.Collections.Generic;
using System.Linq;

namespace Emlang.CodeGen;

/// <summary>
/// How a typed value is written for a person to read: the commands of a failing history with
/// their values, and the whole state (which is also how two states are compared: prop for
/// prop, as declared). A scalar goes through the harness's Text (an id is the n-th one the
/// history minted), a record through a Show method emitted for it, field by field.
/// </summary>
internal sealed class HistoryShow
{
    private readonly EmTypes _types;
    private readonly List<string> _records = [];
    private int _names;

    public HistoryShow(EmTypes types) => _types = types;

    /// <summary>Every name the expression introduces is its own: two optionals of one record
    /// are two pattern variables of one scope.</summary>
    public string Of(string expression, EmType? type)
    {
        var item = "v" + _names++;
        return type switch
        {
            EmScalarType => $"Text(run, {expression})",
            EmEnumType => $"{expression}.ToString()",
            EmRecordType named when _types.Record(named.Name) is not null => Record(named.Name, expression),
            EmOptionalType optional => $"({expression} is {{ }} {item} ? {Of(item, optional.Of)} : \"none\")",
            EmListType list => $"Many({expression}.Select({item} => {Of(item, list.Of)}))",
            EmMapType map => $"Many({expression}.Select({item} => {Of(item + ".Key", map.Key)} + \": \" + {Of(item + ".Value", map.Value)}))",
            _ => "\"?\"",
        };
    }

    /// <summary>The members of a value, each `name: value`, joined by a separator.</summary>
    public string Members(string of, IEnumerable<EmField> fields, string separator)
    {
        var members = fields.Select(field => $"\"{field.Name}: \" + {Of($"{of}.{CSharp.PascalCase(field.Name)}", field.Type)}").ToList();
        return members.Count == 0 ? "\"\"" : string.Join($" + \"{separator}\" + ", members);
    }

    /// <summary>One Show method per record a shown value reaches, the ones those reach included.</summary>
    public IEnumerable<string> Records()
    {
        for (var i = 0; i < _records.Count; i++)
        {
            var record = _types.Record(_records[i])!;
            yield return $"    private static string Show(HistoryRun run, {record.Name} v) => \"{{\" + {Members("v", record.Fields, ", ")} + \"}}\";";
        }
    }

    private string Record(string name, string expression)
    {
        if (!_records.Contains(name))
            _records.Add(name);
        return $"Show(run, {expression})";
    }
}
