// S8: write down the histories the application's generated test plays (Histories.g.cs, ADR 026),
// in the JSONL form S8/Replay.lean reads. Usage: Histories <histories> <seed> <out.jsonl>
//
// Nothing here chooses a command or draws a value: the generated harness does, with the
// application's seam. This file is the observer the generator has no seam for. The harness
// calls `Decider.Decide` and `Decider.Evolve` by those names from the namespace
// Blindbudet.Domain.Tests; a class of that name in that namespace is found before the one of
// Blindbudet.Domain, so the calls arrive here. Decide wraps the context it was handed (so that
// every id, clock reading, pack lookup and draw of ONE decision is written down), asks the
// real decider, and records the command, the answer and the state the events fold to.
using System.Numerics;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Text.Json.Serialization.Metadata;
using Xunit;
using Real = Blindbudet.Domain.Decider;

namespace Blindbudet.Domain.Tests;

internal static class Decider
{
    public static Result<AuctionEvent[]> Decide(AuctionState state, AuctionCommand command, AuctionContext context) =>
        Recorder.Decide(state, command, context);

    public static AuctionState Evolve(AuctionState state, AuctionEvent emitted) => Real.Evolve(state, emitted);
}

internal static class Recorder
{
    // Every stored property of the real records, by reflection: camelCase, ids and instants as
    // numbers, a decimal as its whole count of 10^-28, dictionaries as lists of pairs in
    // enumeration order, an unset value as null.
    private static readonly JsonSerializerOptions Json = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        Converters = { new JsonStringEnumConverter(JsonNamingPolicy.CamelCase), new IdAsNumber(), new InstantAsTicks(), new DecimalAsUnits(), new Pairs<decimal>(), new Pairs<int>() },
        TypeInfoResolver = new DefaultJsonTypeInfoResolver { Modifiers = { StoredOnly } },
    };

    private static FileStream? _stream;
    private static Utf8JsonWriter? _writer;
    private static AuctionContext? _history;
    private static int _number;

    private static readonly List<Guid> Guids = [];
    private static readonly List<DateTimeOffset> Times = [];
    private static readonly List<int[]> Draws = [];
    private static readonly List<(string Slug, AuctionPack? Pack)> Finds = [];

    public static int Histories => _number;

    public static long Decisions { get; private set; }

    public static void Open(string path, int seed)
    {
        _stream = File.Create(path);
        _writer = new Utf8JsonWriter(_stream, new JsonWriterOptions { Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping });
        _writer.WriteStartObject();
        _writer.WriteNumber("seed", seed);
        _writer.WriteStartArray("packs");
        _writer.WriteEndArray();
        Write("initial", AuctionState.Initial);
        _writer.WriteEndObject();
        EndLine();
    }

    public static void Close()
    {
        EndHistory();
        _writer!.Dispose();
        _stream!.Dispose();
    }

    public static Result<AuctionEvent[]> Decide(AuctionState state, AuctionCommand command, AuctionContext context)
    {
        // The harness makes one context per history and hands it to every decision of it.
        if (!ReferenceEquals(context, _history))
        {
            EndHistory();
            _history = context;
            _number++;
            _writer!.WriteStartObject();
            _writer.WriteNumber("h", _number);
            _writer.WriteStartArray("steps");
        }

        Guids.Clear();
        Times.Clear();
        Draws.Clear();
        Finds.Clear();
        var observed = new AuctionContext(
            NewGuid: () => { var id = context.NewGuid(); Guids.Add(id); return id; },
            Now: () => { var now = context.Now(); Times.Add(now); return now; },
            FindPack: slug => { var pack = context.FindPack(slug); Finds.Add((slug, pack)); return pack; },
            NextRandom: bound => { var draw = context.NextRandom(bound); Draws.Add([bound, draw]); return draw; });

        Result<AuctionEvent[]> result;
        try
        {
            result = Real.Decide(state, command, observed);
        }
        catch (Exception thrown)
        {
            Step(command, null, null, thrown.GetType().Name, null);
            throw;
        }

        if (result is Ok<AuctionEvent[]> ok)
        {
            AuctionState? after;
            try
            {
                after = ok.Value.Aggregate(state, Real.Evolve);
            }
            catch (Exception)
            {
                after = null; // the harness folds the same events next and reports A5
            }

            Step(command, ok.Value, null, null, after);
        }
        else if (result is Err err)
        {
            Step(command, null, err.Error.Value!.GetType().Name, null, null);
        }

        return result;
    }

    private static void Step(AuctionCommand command, AuctionEvent[]? events, string? rejection, string? thrown, AuctionState? after)
    {
        Decisions++;
        var writer = _writer!;
        writer.WriteStartObject();
        writer.WritePropertyName("cmd");
        WriteTagged(command.Value!);
        writer.WriteString("tag", "generated");
        Write("guids", Guids);
        Write("now", Times);
        Write("draws", Draws);
        writer.WriteStartArray("finds");
        foreach (var (slug, pack) in Finds)
        {
            writer.WriteStartObject();
            writer.WriteString("slug", slug);
            Write("pack", pack);
            writer.WriteEndObject();
        }

        writer.WriteEndArray();
        writer.WriteStartObject("res");
        if (thrown is not null)
        {
            writer.WriteString("thrown", thrown);
        }
        else if (rejection is not null)
        {
            writer.WriteString("rejected", rejection);
        }
        else
        {
            writer.WriteStartArray("ok");
            foreach (var emitted in events!)
                WriteTagged(emitted.Value!);
            writer.WriteEndArray();
        }

        writer.WriteEndObject();
        if (after is not null)
            Write("state", after);
        writer.WriteEndObject();
    }

    private static void EndHistory()
    {
        if (_history is null)
            return;
        _writer!.WriteEndArray();
        _writer.WriteEndObject();
        EndLine();
        _history = null;
    }

    private static void Write<T>(string name, T value)
    {
        _writer!.WritePropertyName(name);
        JsonSerializer.Serialize(_writer, value, Json);
    }

    private static void WriteTagged(object value) // {"<record name>": {its props}}
    {
        _writer!.WriteStartObject();
        _writer.WritePropertyName(value.GetType().Name);
        JsonSerializer.Serialize(_writer, value, value.GetType(), Json);
        _writer.WriteEndObject();
    }

    private static void EndLine()
    {
        _writer!.Flush();
        _stream!.WriteByte((byte)'\n');
        _writer.Reset();
    }

    private static void StoredOnly(JsonTypeInfo info)
    {
        for (var i = info.Properties.Count - 1; i >= 0; i--)
            if (info.Properties[i].Set is null)
                info.Properties.RemoveAt(i);
    }

    /// <summary>A C# decimal is a 96-bit whole number and a scale of 0 to 28: every decimal is
    /// exactly a whole count of 10^-28. That count is what the Lean model computes on.</summary>
    public static BigInteger Units(decimal value)
    {
        Span<int> bits = stackalloc int[4];
        decimal.GetBits(value, bits);
        var mantissa = ((BigInteger)(uint)bits[2] << 64) | ((BigInteger)(uint)bits[1] << 32) | (uint)bits[0];
        var scale = (bits[3] >> 16) & 0xFF;
        var units = mantissa * BigInteger.Pow(10, 28 - scale);
        return bits[3] < 0 ? -units : units;
    }
}

internal sealed class IdAsNumber : JsonConverter<Guid>
{
    public override Guid Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions options) => throw new NotSupportedException();

    public override void Write(Utf8JsonWriter writer, Guid value, JsonSerializerOptions options) => WriteId(writer, value);

    // The 128 bits as one unsigned number (little-endian), so any id is a distinct Lean Nat.
    public static void WriteId(Utf8JsonWriter writer, Guid value)
    {
        Span<byte> bytes = stackalloc byte[16];
        value.TryWriteBytes(bytes);
        var (low, high) = (BitConverter.ToUInt64(bytes), BitConverter.ToUInt64(bytes[8..]));
        if (high == 0)
            writer.WriteNumberValue(low);
        else
            writer.WriteRawValue(new UInt128(high, low).ToString());
    }
}

internal sealed class InstantAsTicks : JsonConverter<DateTimeOffset>
{
    public override DateTimeOffset Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions options) => throw new NotSupportedException();

    public override void Write(Utf8JsonWriter writer, DateTimeOffset value, JsonSerializerOptions options) => writer.WriteNumberValue(value.UtcTicks);
}

internal sealed class DecimalAsUnits : JsonConverter<decimal>
{
    public override decimal Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions options) => throw new NotSupportedException();

    public override void Write(Utf8JsonWriter writer, decimal value, JsonSerializerOptions options) => writer.WriteRawValue(Recorder.Units(value).ToString());
}

internal sealed class Pairs<TValue> : JsonConverter<IReadOnlyDictionary<Guid, TValue>>
{
    public override IReadOnlyDictionary<Guid, TValue> Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions options) => throw new NotSupportedException();

    public override void Write(Utf8JsonWriter writer, IReadOnlyDictionary<Guid, TValue> value, JsonSerializerOptions options)
    {
        writer.WriteStartArray();
        foreach (var (key, item) in value)
        {
            writer.WriteStartArray();
            IdAsNumber.WriteId(writer, key);
            if (item is decimal amount)
                writer.WriteRawValue(Recorder.Units(amount).ToString());
            else
                writer.WriteNumberValue(Convert.ToInt64(item));
            writer.WriteEndArray();
        }

        writer.WriteEndArray();
    }
}

internal sealed class Lines : ITestOutputHelper
{
    private readonly System.Text.StringBuilder _text = new();

    public string Output => _text.ToString();

    public void Write(string message) => _text.Append(message);

    public void Write(string format, params object[] args) => _text.AppendFormat(format, args);

    public void WriteLine(string message) => _text.AppendLine(message);

    public void WriteLine(string format, params object[] args) => _text.AppendFormat(format, args).AppendLine();
}

internal static class Program
{
    private static int Main(string[] args)
    {
        var (histories, seed, path) = (int.Parse(args[0]), int.Parse(args[1]), args[2]);
        Environment.SetEnvironmentVariable("EM_HISTORIES", args[0]);
        Environment.SetEnvironmentVariable("EM_SEED", args[1]);
        Environment.SetEnvironmentVariable("EM_HISTORY", null);
        var clock = System.Diagnostics.Stopwatch.StartNew();
        Recorder.Open(path, seed);
        var output = new Lines();
        string verdict;
        try
        {
            new Histories(output).The_fixed_seed_holds_every_assertion_and_takes_every_cell_of_the_matrix();
            verdict = "the generated test is green: every assertion held and every cell of the matrix was taken";
        }
        catch (Exception failed)
        {
            verdict = "THE GENERATED TEST FAILED: " + failed.Message;
        }

        Recorder.Close();
        Console.OutputEncoding = System.Text.Encoding.UTF8;
        Console.WriteLine(output.Output);
        Console.WriteLine(verdict);
        Console.WriteLine($"recorded: {Recorder.Histories} histories (asked for {histories}), {Recorder.Decisions} decisions, seed {seed}, {new FileInfo(path).Length / 1_000_000} MB, {clock.ElapsedMilliseconds} ms");
        return 0;
    }
}
