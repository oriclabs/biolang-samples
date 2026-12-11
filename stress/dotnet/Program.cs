// The stress harness's .NET driver. stress/run_stress.py builds and runs it;
// it has the same command line, and writes the same JSON, as
// stress/python/stress.py.
//
//   BioLangStress roundtrip --out report.json
//   BioLangStress large <test> <size>            (prints one JSON line)
//   BioLangStress builtins --cases cases.jsonl --start 0 --results out.jsonl --timeout 20
//   BioLangStress lifecycle --out report.json
//
// Values cross the .NET SDK as JsonNode (the wire format), so a round trip
// is judged against the wire value the case means: "2.0" for a whole
// double, {"$float": "NaN"} for NaN, and so on.

using System.Diagnostics;
using System.Globalization;
using System.Numerics;
using System.Text;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.Json.Serialization.Metadata;
using BioLang;

namespace BioLangStress;

public static class Program
{
    const string Sdk = "dotnet";

    static readonly JsonSerializerOptions Relaxed = new()
    {
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
        TypeInfoResolver = new DefaultJsonTypeInfoResolver(),
    };
    static readonly JsonSerializerOptions Indented = new()
    {
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
        TypeInfoResolver = new DefaultJsonTypeInfoResolver(),
        WriteIndented = true,
    };

    public static int Main(string[] argv)
    {
        Console.OutputEncoding = new UTF8Encoding(false);
        string? area = null, outPath = null, cases = null, results = null;
        var rest = new List<string>();
        int start = 0;
        double timeout = 20;
        for (int i = 0; i < argv.Length; i++)
        {
            string Next() => i + 1 < argv.Length ? argv[++i] : throw new ArgumentException($"{argv[i]} needs a value");
            switch (argv[i])
            {
                case "--out": outPath = Next(); break;
                case "--cases": cases = Next(); break;
                case "--start": start = int.Parse(Next(), CultureInfo.InvariantCulture); break;
                case "--results": results = Next(); break;
                case "--timeout": timeout = double.Parse(Next(), CultureInfo.InvariantCulture); break;
                default:
                    if (area is null) area = argv[i]; else rest.Add(argv[i]);
                    break;
            }
        }
        switch (area)
        {
            case "roundtrip": Roundtrip.Run(outPath!); break;
            case "large": Large.Run(rest[0], int.Parse(rest[1], CultureInfo.InvariantCulture)); break;
            case "builtins": Builtins.Run(cases!, start, results!, timeout); break;
            case "lifecycle": Lifecycle.Run(outPath!); break;
            default:
                Console.Error.WriteLine($"unknown area {area}");
                return 2;
        }
        return 0;
    }

    // ------------------------------------------------------------ helpers

    public static string Json(JsonNode? node, bool indent = false) =>
        node is null ? "null" : node.ToJsonString(indent ? Indented : Relaxed);

    public static void WriteReport(string path, string area, JsonArray results)
    {
        var body = new JsonObject
        {
            ["sdk"] = Sdk,
            ["area"] = area,
            ["version"] = Session.EngineVersion,
            ["results"] = results,
        };
        File.WriteAllText(path, Json(body, indent: true), new UTF8Encoding(false));
    }

    public static string Truncate(string text, int limit)
    {
        if (text.Length <= limit) return text;
        var cut = limit - 3;
        if (char.IsHighSurrogate(text[cut - 1])) cut--;
        return text[..cut] + "...";
    }

    public static string FirstLine(string text)
    {
        var i = text.IndexOf('\n');
        return (i < 0 ? text : text[..i]).TrimEnd('\r');
    }

    /// <summary>"Kind: first line" for a BioLang error, "Type: message" otherwise.</summary>
    public static string ErrorText(Exception e) => e is BioLangException b
        ? (FirstLine(b.Message).StartsWith(b.Kind + ":", StringComparison.Ordinal)
            ? FirstLine(b.Message)
            : $"{b.Kind}: {FirstLine(b.Message)}")
        : $"{e.GetType().Name}: {Truncate(FirstLine(e.Message), 300)}";

    public static string Describe(JsonNode? node, int limit = 160)
    {
        try
        {
            return Truncate(Json(node), limit);
        }
        catch (Exception e)
        {
            return $"<ToJsonString failed: {e.GetType().Name}: {FirstLine(e.Message)}>";
        }
    }

    /// <summary>The .NET type a value came back as, with its wire tag or JSON kind.</summary>
    public static string BackType(JsonNode? node) => node switch
    {
        null => "null",
        JsonObject o when o.Count == 1 && o.First().Key.StartsWith('$') => $"JsonObject({o.First().Key})",
        JsonObject => "JsonObject",
        JsonArray => "JsonArray",
        JsonValue v => v.GetValueKind() switch
        {
            JsonValueKind.Number => IsFloatText(v.ToJsonString()) ? "JsonValue(Number, float)" : "JsonValue(Number, int)",
            var k => $"JsonValue({k})",
        },
        _ => node.GetType().Name,
    };

    static bool IsFloatText(string text) => text.IndexOfAny(['.', 'e', 'E']) >= 0;

    /// <summary>
    /// Equal as wire values: objects by key (any order), arrays in order, an
    /// integer only equal to an integer and a float to a float of the same
    /// bits (so -0.0 is not 0.0), strings exactly.
    /// </summary>
    public static bool Same(JsonNode? a, JsonNode? b)
    {
        if (a is null || b is null) return a is null && b is null;
        switch (a)
        {
            case JsonObject oa:
                if (b is not JsonObject ob || oa.Count != ob.Count) return false;
                foreach (var (k, v) in oa)
                {
                    if (!ob.TryGetPropertyValue(k, out var w) || !Same(v, w)) return false;
                }
                return true;
            case JsonArray xa:
                if (b is not JsonArray xb || xa.Count != xb.Count) return false;
                for (int i = 0; i < xa.Count; i++)
                {
                    if (!Same(xa[i], xb[i])) return false;
                }
                return true;
        }
        if (a is not JsonValue va || b is not JsonValue vb) return false;
        var ka = va.GetValueKind();
        if (ka != vb.GetValueKind()) return false;
        switch (ka)
        {
            case JsonValueKind.Number:
                var ta = va.ToJsonString();
                var tb = vb.ToJsonString();
                if (IsFloatText(ta) != IsFloatText(tb)) return false;
                if (!IsFloatText(ta)) return BigInteger.Parse(ta, CultureInfo.InvariantCulture) == BigInteger.Parse(tb, CultureInfo.InvariantCulture);
                var da = double.Parse(ta, CultureInfo.InvariantCulture);
                var db = double.Parse(tb, CultureInfo.InvariantCulture);
                return BitConverter.DoubleToInt64Bits(da) == BitConverter.DoubleToInt64Bits(db);
            case JsonValueKind.String:
                return string.Equals(va.GetValue<string>(), vb.GetValue<string>(), StringComparison.Ordinal);
            default:
                return true; // true, false, null
        }
    }

    public static double RssMb()
    {
        using var p = Process.GetCurrentProcess();
        p.Refresh();
        return Math.Round(p.WorkingSet64 / 1048576.0, 1);
    }
}

// ================================================================ round trips

static class Roundtrip
{
    /// <summary>A case: how to make the host value, the wire value it means (null: it has none in
    /// BioLang, so any success is "changed"), and BioLang source for that value.</summary>
    sealed record Case(string Id, Func<JsonNode?> Make, string? Expected, string? Literal = null);

    record Point(int X, int Y);

    static JsonNode? P(string wire) => JsonNode.Parse(wire);
    static JsonNode? V<T>(T value) => JsonValue.Create(value);
    static JsonNode?[] Row(params JsonNode?[] cells) => cells;

    static IEnumerable<Case> Cases()
    {
        var big = string.Concat(Enumerable.Repeat("ACGT", 250_000));
        var longStr = new string('x', 1_000_000);
        string S(string s) => JsonSerializer.Serialize(s);
        yield return new("int_0", () => V(0L), "0", "0");
        yield return new("int_neg1", () => V(-1L), "-1", "-1");
        yield return new("int_2p31", () => V(2147483648L), "2147483648", "2147483648");
        yield return new("int_2p53p1", () => V(9007199254740993L), "9007199254740993", "9007199254740993");
        yield return new("int_max64", () => V(long.MaxValue), "9223372036854775807", "9223372036854775807");
        yield return new("int_min64", () => V(long.MinValue), "-9223372036854775808");
        yield return new("int_2p64", () => P("18446744073709551616"), "18446744073709551616");
        // Floats as the wire spells them (JsonValue.Create(2.0) writes "2": see dotnet_double_*).
        yield return new("float_0.1", () => P("0.1"), "0.1", "0.1");
        yield return new("float_neg0", () => P("-0.0"), "-0.0", "-0.0");
        yield return new("float_1e308", () => P("1e308"), "1e308", "1e308");
        yield return new("float_5e-324", () => P("5e-324"), "5e-324", "5e-324");
        yield return new("float_nan", () => P("""{"$float":"NaN"}"""), """{"$float":"NaN"}""");
        yield return new("float_inf", () => P("""{"$float":"Infinity"}"""), """{"$float":"Infinity"}""");
        yield return new("float_neginf", () => P("""{"$float":"-Infinity"}"""), """{"$float":"-Infinity"}""");
        yield return new("float_whole", () => P("2.0"), "2.0", "2.0");
        yield return new("str_empty", () => V(""), "\"\"", "\"\"");
        yield return new("str_unicode", () => V("héllo wörld ñ"), S("héllo wörld ñ"), "\"héllo wörld ñ\"");
        yield return new("str_emoji", () => V("DNA 🧬 test"), S("DNA 🧬 test"), "\"DNA 🧬 test\"");
        yield return new("str_combining", () => V("é ä"), S("é ä"));
        yield return new("str_nul", () => V("a\0b"), S("a\0b"));
        yield return new("str_long", () => V(longStr), S(longStr));
        yield return new("bool_true", () => V(true), "true", "true");
        yield return new("bool_false", () => V(false), "false", "false");
        yield return new("null", () => null, "null", "nil");
        yield return new("list_empty", () => new JsonArray(), "[]", "[]");
        yield return new("list_nested", () => P("[[1,2],[3,[4,5]]]"), "[[1,2],[3,[4,5]]]", "[[1, 2], [3, [4, 5]]]");
        yield return new("list_mixed", () => P("""[1,2.5,"x",null,true]"""), """[1,2.5,"x",null,true]""", "[1, 2.5, \"x\", nil, true]");
        yield return new("map_nested", () => P("""{"a":{"b":{"c":1}}}"""), """{"a":{"b":{"c":1}}}""", "{a: {b: {c: 1}}}");
        yield return new("map_unicode_keys", () => new JsonObject { ["ключ"] = 1, ["名前"] = 2 }, """{"ключ":1,"名前":2}""");
        yield return new("map_nonident_keys", () => new JsonObject { ["a b"] = 1, ["1x"] = 2, [""] = 3, ["a-b"] = 4 },
            """{"a b":1,"1x":2,"":3,"a-b":4}""");
        yield return new("map_empty", () => new JsonObject(), "{}", "{}");
        yield return new("set", () => Wire.Set(1, 2, 3), """{"$set":[1,2,3]}""", "set([1, 2, 3])");
        yield return new("tuple", () => P("""{"$tuple":[1,"a"]}"""), """{"$tuple":[1,"a"]}""");
        yield return new("dna", () => Wire.Dna("ATGC"), """{"$dna":"ATGC"}""", "dna\"ATGC\"");
        yield return new("rna", () => Wire.Rna("AUGC"), """{"$rna":"AUGC"}""", "rna\"AUGC\"");
        yield return new("protein", () => Wire.Protein("MKV"), """{"$protein":"MKV"}""", "protein\"MKV\"");
        yield return new("dna_lower", () => Wire.Dna("atgc"), """{"$dna":"atgc"}""");
        yield return new("dna_invalid", () => Wire.Dna("ATGX"), """{"$dna":"ATGX"}""");
        yield return new("dna_1M", () => Wire.Dna(big), $$"""{"$dna":"{{big}}"}""");
        string[] mixedCols = ["i", "f", "s", "b"];
        yield return new("table_mixed",
            () => Wire.Table(mixedCols, Row(1, P("1.5"), "x", true), Row(2, P("2.5"), "y", false)),
            """{"$table":{"columns":["i","f","s","b"],"rows":[[1,1.5,"x",true],[2,2.5,"y",false]]}}""");
        yield return new("table_nulls",
            () => Wire.Table(mixedCols, Row(null, null, null, null), Row(1, P("1.5"), "x", true)),
            """{"$table":{"columns":["i","f","s","b"],"rows":[[null,null,null,null],[1,1.5,"x",true]]}}""");
        yield return new("table_0rows", () => Wire.Table(["a", "b"]), """{"$table":{"columns":["a","b"],"rows":[]}}""");
        yield return new("table_1col", () => Wire.Table(["only"], Row(1), Row(2)),
            """{"$table":{"columns":["only"],"rows":[[1],[2]]}}""");
        yield return new("table_unicode_cols", () => Wire.Table(["名前", "a b"], Row(1, 2)),
            """{"$table":{"columns":["名前","a b"],"rows":[[1,2]]}}""");

        // .NET-specific: what the natural constructions send.
        yield return new("dotnet_long", () => V(5L), "5");
        yield return new("dotnet_int", () => V(7), "7");
        yield return new("dotnet_int_max", () => V(int.MaxValue), "2147483647");
        yield return new("dotnet_short", () => V((short)-300), "-300");
        yield return new("dotnet_byte", () => V((byte)255), "255");
        yield return new("dotnet_uint_max", () => V(uint.MaxValue), "4294967295");
        yield return new("dotnet_ulong_2p63", () => V(9223372036854775808UL), "9223372036854775808");
        yield return new("dotnet_ulong_max", () => V(ulong.MaxValue), "18446744073709551615");
        yield return new("dotnet_double_2.0", () => V(2.0), "2.0");
        yield return new("dotnet_double_neg0", () => V(-0.0), "-0.0");
        yield return new("dotnet_double_0.1", () => V(0.1), "0.1");
        yield return new("dotnet_double_1e308", () => V(1e308), "1e308");
        yield return new("dotnet_double_5e-324", () => V(5e-324), "5e-324");
        yield return new("dotnet_double_1e20", () => V(1e20), "1e20");
        yield return new("dotnet_double_nan", () => V(double.NaN), """{"$float":"NaN"}""");
        yield return new("dotnet_double_inf", () => V(double.PositiveInfinity), """{"$float":"Infinity"}""");
        yield return new("dotnet_float_0.1", () => V(0.1f), "0.1");
        yield return new("dotnet_float_2", () => V(2f), "2.0");
        yield return new("dotnet_decimal_1.10", () => V(1.10m), "1.1");
        yield return new("dotnet_decimal_whole", () => V(3m), "3.0");
        yield return new("dotnet_decimal_max", () => V(decimal.MaxValue), "7.922816251426434e28");
        yield return new("dotnet_datetime", () => V(new DateTime(2024, 1, 2)), null);
        yield return new("dotnet_dateonly", () => V(new DateOnly(2024, 1, 2)), null);
        yield return new("dotnet_guid", () => V(Guid.Parse("12345678-1234-1234-1234-123456789abc")), null);
        yield return new("dotnet_char", () => V('x'), "\"x\"");
        yield return new("dotnet_enum", () => Wire.From(DayOfWeek.Monday), null);
        yield return new("dotnet_bytes", () => Wire.From(new byte[] { 1, 2, 3 }), "[1,2,3]");
        yield return new("dotnet_lone_surrogate", () => V("a\ud800b"), null);
        yield return new("dotnet_string_null", () => Wire.From<string?>(null), "null");
        yield return new("dotnet_wirefrom_record", () => Wire.From(new Point(1, 2)), """{"X":1,"Y":2}""");
        yield return new("dotnet_wirefrom_anonymous", () => Wire.From(new { gene = "TP53", count = 3, score = 0.5 }),
            """{"gene":"TP53","count":3,"score":0.5}""");
        yield return new("dotnet_wirefrom_list_double", () => Wire.From(new List<double> { 1.0, 2.5 }), "[1.0,2.5]");
        yield return new("dotnet_wirefrom_double_array", () => Wire.From(new[] { 0.0, 0.5, 1.0 }), "[0.0,0.5,1.0]");
        yield return new("dotnet_wirefrom_int_array", () => Wire.From(new[] { 1, 2, 3 }), "[1,2,3]");
        yield return new("dotnet_wirefrom_dictionary", () => Wire.From(new Dictionary<string, int> { ["a"] = 1, ["b"] = 2 }),
            """{"a":1,"b":2}""");
        yield return new("dotnet_wirefrom_dictionary_intkey", () => Wire.From(new Dictionary<int, string> { [1] = "a" }), null);
        yield return new("dotnet_wirefrom_hashset", () => Wire.From(new HashSet<int> { 1, 2, 3 }), """{"$set":[1,2,3]}""");
        yield return new("dotnet_wirefrom_valuetuple", () => Wire.From((1, "a")), """{"$tuple":[1,"a"]}""");
        yield return new("dotnet_wirefrom_nan", () => Wire.From(double.NaN), """{"$float":"NaN"}""");
        yield return new("dotnet_wirefrom_list_with_nan", () => Wire.From(new List<double> { 1.5, double.NaN }),
            """[1.5,{"$float":"NaN"}]""");
        yield return new("dotnet_wirefrom_nullable", () => Wire.From(new int?[] { 1, null }), "[1,null]");
        yield return new("dotnet_dollar_key", () => new JsonObject { ["$dna"] = "x", ["n"] = 1 },
            """{"$record":{"$dna":"x","n":1}}""");
        yield return new("dotnet_record_with_dollar_key_only", () => new JsonObject { ["$dna"] = "ACGT" },
            """{"$record":{"$dna":"ACGT"}}""");
        yield return new("dotnet_misspelt_tag", () => P("""{"$dan":"ACGT"}"""), null);
        yield return new("dotnet_wire_set_child_node", () =>
        {
            var one = V(1);
            _ = new JsonArray(one); // the node now has a parent, as a value read from another node does
            return Wire.Set(one);
        }, """{"$set":[1]}""");
        yield return new("dotnet_matrix", () => P("""{"$matrix":{"nrow":2,"ncol":2,"data":[1.0,2.0,3.0,4.0]}}"""),
            """{"$matrix":{"nrow":2,"ncol":2,"data":[1.0,2.0,3.0,4.0]}}""");
        yield return new("dotnet_matrix_int_data", () => P("""{"$matrix":{"nrow":1,"ncol":2,"data":[1,2]}}"""),
            """{"$matrix":{"nrow":1,"ncol":2,"data":[1.0,2.0]}}""");
    }

    public static void Run(string outPath)
    {
        using var s = new Session();
        s.Eval("fn id(x) { x }").ValueOrThrow();
        var results = new JsonArray();
        foreach (var c in Cases())
        {
            JsonNode? expected = c.Expected is null ? null : JsonNode.Parse(c.Expected);
            string input;
            JsonNode? value = null;
            Exception? makeError = null;
            try
            {
                value = c.Make();
                input = Program.Describe(value);
            }
            catch (Exception e)
            {
                makeError = e;
                input = $"<could not be made: {Program.ErrorText(e)}>";
            }
            foreach (var route in new[] { "set_get", "call_id" })
            {
                Console.Error.WriteLine($"case {c.Id} {route}");
                var rec = new JsonObject { ["id"] = c.Id, ["route"] = route, ["input"] = input };
                try
                {
                    if (makeError is not null) throw makeError;
                    JsonNode? back;
                    if (route == "set_get")
                    {
                        s.Set("v", value).ValueOrThrow();
                        back = s.Get("v").ValueOrThrow();
                    }
                    else
                    {
                        back = s.Call("id", value).ValueOrThrow();
                    }
                    Record(rec, back, expected, c.Expected is null);
                    if (route == "set_get")
                    {
                        var t = s.Eval("type(v)");
                        rec["bl_type"] = t.Ok ? t.Value?.GetValue<string>() : $"error {t.ErrorKind}";
                        var str = s.Eval("str(v)");
                        if (str.Ok) rec["bl_str"] = Program.Truncate(str.Value?.GetValue<string>() ?? "", 120);
                    }
                }
                catch (Exception e)
                {
                    rec["ok"] = false;
                    rec["verdict"] = "error";
                    rec["error"] = Program.ErrorText(e);
                    if (e is not BioLangException) rec["host_error"] = true;
                }
                results.Add(rec);
            }
            if (c.Literal is not null)
            {
                Console.Error.WriteLine($"case {c.Id} eval_literal");
                var rec = new JsonObject { ["id"] = c.Id, ["route"] = "eval_literal", ["input"] = c.Literal };
                try
                {
                    Record(rec, s.Eval(c.Literal).ValueOrThrow(), expected, false);
                }
                catch (Exception e)
                {
                    rec["ok"] = false;
                    rec["verdict"] = "error";
                    rec["error"] = Program.ErrorText(e);
                }
                results.Add(rec);
            }
        }
        Program.WriteReport(outPath, "roundtrip", results);
    }

    static void Record(JsonObject rec, JsonNode? back, JsonNode? expected, bool hostOnly)
    {
        rec["ok"] = true;
        rec["back_type"] = Program.BackType(back);
        rec["back"] = Program.Describe(back);
        rec["verdict"] = !hostOnly && Program.Same(expected, back) ? "exact" : "changed";
        if (!hostOnly && rec["verdict"]!.GetValue<string>() == "changed")
        {
            rec["expected"] = Program.Describe(expected);
        }
    }
}

// ================================================================ large data

static class Large
{
    const string BlTable = "let t = table({id: range(0, N), score: range(0, N) |> map(|i| i * 0.5), " +
        "name: range(0, N) |> map(|i| \"g\" + str(i)), flag: range(0, N) |> map(|i| i % 2 == 0), " +
        "maybe: range(0, N) |> map(|i| if i % 10 == 0 { nil } else { i * 0.25 })})";

    // The host table: one array per column.
    sealed record HostTable(long[] Id, double[] Score, string[] Name, bool[] Flag, double?[] Maybe);

    static HostTable MakeTable(int n)
    {
        var t = new HostTable(new long[n], new double[n], new string[n], new bool[n], new double?[n]);
        for (int i = 0; i < n; i++)
        {
            t.Id[i] = i;
            t.Score[i] = i * 0.5;
            t.Name[i] = "g" + i.ToString(CultureInfo.InvariantCulture);
            t.Flag[i] = i % 2 == 0;
            t.Maybe[i] = i % 10 == 0 ? null : i * 0.25;
        }
        return t;
    }

    // What a .NET user writes: Wire.Table with JsonValue cells.
    static JsonNode ToWire(HostTable t)
    {
        var rows = new JsonNode?[t.Id.Length][];
        for (int i = 0; i < rows.Length; i++)
        {
            rows[i] = [JsonValue.Create(t.Id[i]), JsonValue.Create(t.Score[i]), JsonValue.Create(t.Name[i]),
                JsonValue.Create(t.Flag[i]), t.Maybe[i] is double m ? JsonValue.Create(m) : null];
        }
        return Wire.Table(["id", "score", "name", "flag", "maybe"], rows);
    }

    public static void Run(string test, int n)
    {
        using var s = new Session();
        var rec = new JsonObject { ["sdk"] = "dotnet", ["test"] = test, ["size"] = n, ["ok"] = true };
        var clock = Stopwatch.StartNew();
        try
        {
            switch (test)
            {
                case "table_in":
                {
                    var data = MakeTable(n);
                    clock.Restart();
                    var wire = ToWire(data);
                    rec["wire_seconds"] = clock.Elapsed.TotalSeconds;
                    s.Set("t", wire).ValueOrThrow();
                    rec["seconds"] = clock.Elapsed.TotalSeconds;
                    rec["check"] = s.Eval("nrow(t)").ValueOrThrow();
                    break;
                }
                case "table_out":
                {
                    s.Eval(BlTable.Replace("N", n.ToString(CultureInfo.InvariantCulture))).ValueOrThrow();
                    clock.Restart();
                    var back = s.Get("t").ValueOrThrow()!;
                    rec["seconds"] = clock.Elapsed.TotalSeconds;
                    clock.Restart();
                    var table = back["$table"]!;
                    var columns = table["columns"]!.AsArray().Select(c => c!.GetValue<string>()).ToArray();
                    var rows = table["rows"]!.AsArray();
                    var id = new long[rows.Count];
                    var score = new double[rows.Count];
                    var name = new string[rows.Count];
                    var flag = new bool[rows.Count];
                    var maybe = new double?[rows.Count];
                    for (int i = 0; i < rows.Count; i++)
                    {
                        var row = rows[i]!.AsArray();
                        id[i] = row[0]!.GetValue<long>();
                        score[i] = row[1]!.GetValue<double>();
                        name[i] = row[2]!.GetValue<string>();
                        flag[i] = row[3]!.GetValue<bool>();
                        maybe[i] = row[4]?.GetValue<double>();
                    }
                    rec["convert_seconds"] = clock.Elapsed.TotalSeconds;
                    rec["check"] = rows.Count;
                    break;
                }
                case "list_in":
                {
                    var data = new double[n];
                    for (int i = 0; i < n; i++) data[i] = i * 0.5;
                    clock.Restart();
                    var wire = Wire.From(data);
                    rec["wire_seconds"] = clock.Elapsed.TotalSeconds;
                    s.Set("l", wire).ValueOrThrow();
                    rec["seconds"] = clock.Elapsed.TotalSeconds;
                    rec["check"] = s.Eval("len(l)").ValueOrThrow();
                    if (n > 2) rec["check_type"] = s.Eval("type(l[2])").ValueOrThrow();
                    break;
                }
                case "list_out":
                {
                    s.Eval($"let l = range(0, {n}) |> map(|i| i * 0.5)").ValueOrThrow();
                    clock.Restart();
                    var back = s.Get("l").ValueOrThrow()!.AsArray();
                    rec["seconds"] = clock.Elapsed.TotalSeconds;
                    clock.Restart();
                    var values = new double[back.Count];
                    for (int i = 0; i < values.Length; i++) values[i] = back[i]!.GetValue<double>();
                    rec["convert_seconds"] = clock.Elapsed.TotalSeconds;
                    rec["check"] = values.Length;
                    break;
                }
                case "dna_in":
                {
                    var data = new StringBuilder(n).Insert(0, "ACGT", n / 4).ToString();
                    clock.Restart();
                    s.Set("d", Wire.Dna(data)).ValueOrThrow();
                    rec["seconds"] = clock.Elapsed.TotalSeconds;
                    rec["check"] = s.Eval("len(d)").ValueOrThrow();
                    break;
                }
                case "dna_out":
                {
                    s.Eval($"let d = dna(str_repeat(\"ACGT\", {n / 4}))").ValueOrThrow();
                    clock.Restart();
                    var back = s.Get("d").ValueOrThrow()!;
                    rec["seconds"] = clock.Elapsed.TotalSeconds;
                    rec["check"] = back["$dna"]!.GetValue<string>().Length;
                    break;
                }
                case "calls":
                {
                    clock.Restart();
                    for (int i = 0; i < n; i++) s.Call("abs", JsonValue.Create(-1)).ValueOrThrow();
                    var secs = clock.Elapsed.TotalSeconds;
                    rec["seconds"] = secs;
                    rec["us_per_call"] = secs / n * 1e6;
                    rec["check"] = n;
                    break;
                }
                case "leak":
                {
                    var data = ToWire(MakeTable(n));
                    var rss = new JsonArray();
                    clock.Restart();
                    for (int i = 0; i < 50; i++)
                    {
                        s.Set("t", data).ValueOrThrow();
                        s.Get("t").ValueOrThrow();
                        rss.Add(Program.RssMb());
                    }
                    rec["seconds"] = clock.Elapsed.TotalSeconds;
                    rec["rss_mb_by_iteration"] = rss;
                    rec["check"] = 50;
                    break;
                }
                default:
                    throw new ArgumentException($"unknown test {test}");
            }
        }
        catch (Exception e)
        {
            rec["ok"] = false;
            rec["error"] = Program.Truncate(Program.ErrorText(e), 300);
            rec["seconds"] = clock.Elapsed.TotalSeconds;
        }
        rec["rss_mb"] = Program.RssMb();
        Console.Out.Write(Program.Json(rec) + "\n");
        Console.Out.Flush();
    }
}

// ================================================================ builtins

static class Builtins
{
    public static void Run(string casesPath, int start, string resultsPath, double timeout)
    {
        var cases = File.ReadLines(casesPath, Encoding.UTF8).Where(l => l.Trim().Length > 0)
            .Select(l => JsonNode.Parse(l)!.AsObject()).ToList();
        using var output = new StreamWriter(resultsPath, append: true, new UTF8Encoding(false));
        void Write(JsonObject o)
        {
            output.Write(Program.Json(o) + "\n");
            output.Flush();
        }
        foreach (var c in cases.Skip(start))
        {
            var id = c["id"]!.GetValue<string>();
            if (c["program"] is null)
            {
                Write(new JsonObject { ["id"] = id, ["status"] = "skip", ["reason"] = c["skip"]?.DeepClone() });
                continue;
            }
            Write(new JsonObject { ["id"] = id, ["status"] = "started" });
            // No case line on stderr: run_stress.py reads it only when a builtins run
            // ends, so a full pipe would block. The "started" line names the case.
            Write(RunCase(id, c["program"]!.GetValue<string>(), timeout));
        }
    }

    static JsonObject RunCase(string id, string program, double timeout)
    {
        var rec = new JsonObject { ["id"] = id };
        var clock = new Stopwatch();
        Session? s = null;
        try
        {
            s = new Session();
            clock.Start();
            using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(timeout));
            var r = s.EvalAsync(program, cts.Token).GetAwaiter().GetResult();
            if (r.Ok)
            {
                rec["status"] = "ok";
                rec["output"] = r.Output;
                var str = s.Eval("str(__r)");
                if (str.Ok) rec["str"] = str.Value?.DeepClone();
                else rec["str_error"] = $"{str.ErrorKind}: {Program.FirstLine(str.ErrorMessage ?? "")}";
                try
                {
                    var back = s.Get("__r").ValueOrThrow();
                    rec["conv"] = "ok";
                    rec["host_type"] = Program.BackType(back);
                }
                catch (Exception e)
                {
                    rec["conv"] = Program.Truncate(Program.ErrorText(e), 200);
                }
            }
            else
            {
                var kind = r.ErrorKind ?? "Error";
                var line = Program.FirstLine(r.ErrorMessage ?? "");
                if (line.StartsWith(kind + ": ", StringComparison.Ordinal)) line = line[(kind.Length + 2)..];
                rec["status"] = kind == "Interrupted" ? "timeout" : "error";
                rec["kind"] = kind;
                rec["message"] = line;
                rec["output"] = r.Output;
            }
        }
        catch (Exception e)
        {
            rec["status"] = "host_error";
            rec["kind"] = e.GetType().Name;
            rec["message"] = Program.Truncate(e.Message, 300);
        }
        rec["ms"] = clock.ElapsedMilliseconds;
        s?.Dispose();
        return rec;
    }
}

// ================================================================ lifecycle

static class Lifecycle
{
    const string LoopSource = "let i = 0\nwhile true { i = i + 1 }";
    const string BuiltinSource = "len(sort(range(0, 5000000) |> map(|i| (i * 7919) % 1000003)))";

    static string Kind(Result r) => r.Ok ? "finished" : r.ErrorKind ?? "Error";

    /// <summary>Runs source on another thread, calls stop after delay, waits up to wait.</summary>
    static (string result, double latency, bool returned) InterruptAfter(Session s, string source, int delayMs, int waitMs, Action stop)
    {
        string result = "still running";
        var thread = new Thread(() =>
        {
            try { result = Kind(s.Eval(source)); }
            catch (Exception e) { result = Program.ErrorText(e); }
        }) { IsBackground = true };
        thread.Start();
        Thread.Sleep(delayMs);
        var clock = Stopwatch.StartNew();
        stop();
        var returned = thread.Join(waitMs);
        return (returned ? result : "still running", clock.Elapsed.TotalSeconds, returned);
    }

    static string Inv(double x) => x.ToString("0.000", CultureInfo.InvariantCulture);

    public static void Run(string outPath)
    {
        var results = new JsonArray();
        void Check(string name, Func<(bool ok, string detail)> fn)
        {
            Console.Error.WriteLine($"case {name}");
            var clock = Stopwatch.StartNew();
            bool ok;
            string detail;
            try
            {
                (ok, detail) = fn();
            }
            catch (Exception e)
            {
                (ok, detail) = (false, $"raised {e.GetType().Name}: {Program.Truncate(e.Message, 300)}");
            }
            results.Add(new JsonObject
            {
                ["test"] = name, ["ok"] = ok, ["detail"] = detail,
                ["seconds"] = Math.Round(clock.Elapsed.TotalSeconds, 3),
            });
        }

        Check("two_sessions", () =>
        {
            using var a = new Session();
            using var b = new Session();
            a.Eval("let v = 1");
            b.Eval("let v = 2");
            var va = Program.Json(a.Eval("v").Value);
            var vb = Program.Json(b.Eval("v").Value);
            return (va == "1" && vb == "2", $"a={va} b={vb}");
        });

        Check("one_session_two_threads", () =>
        {
            using var s = new Session();
            var errors = new List<string>();
            var sums = new Dictionary<string, string>();
            var threads = new[] { "a", "b" }.Select(tag => new Thread(() =>
            {
                try
                {
                    s.Eval($"let n_{tag} = 0").ValueOrThrow();
                    for (int i = 0; i < 300; i++) s.Eval($"n_{tag} = n_{tag} + 1").ValueOrThrow();
                    var v = Program.Json(s.Eval($"n_{tag}").ValueOrThrow());
                    lock (sums) sums[tag] = v;
                }
                catch (Exception e)
                {
                    lock (errors) errors.Add(Program.ErrorText(e));
                }
            })).ToList();
            threads.ForEach(t => t.Start());
            threads.ForEach(t => t.Join());
            var ok = errors.Count == 0 && sums.GetValueOrDefault("a") == "300" && sums.GetValueOrDefault("b") == "300";
            return (ok, $"sums={{{string.Join(", ", sums.OrderBy(kv => kv.Key).Select(kv => $"{kv.Key}: {kv.Value}"))}}} errors=[{string.Join("; ", errors.Take(2))}]");
        });

        Check("close_twice", () =>
        {
            var s = new Session();
            s.Dispose();
            s.Dispose();
            return (true, "second Dispose did nothing");
        });

        Check("use_after_close", () =>
        {
            var s = new Session();
            s.Dispose();
            string Try(Func<object?> f)
            {
                try { f(); return "no error"; }
                catch (Exception e) { return Program.ErrorText(e); }
            }
            var eval = Try(() => s.Eval("1 + 1"));
            var get = Try(() => s.Get("x"));
            var interrupt = Try(() => { s.Interrupt(); return null; });
            var evalAsync = Try(() => s.EvalAsync("1 + 1").GetAwaiter().GetResult());
            return (eval != "no error", $"eval: {eval}; get: {get}; interrupt: {interrupt}; EvalAsync: {evalAsync}");
        });

        Check("interrupt_loop", () =>
        {
            var s = new Session();
            var (result, latency, returned) = InterruptAfter(s, LoopSource, 500, 10_000, s.Interrupt);
            string? after = null;
            if (returned)
            {
                after = Program.Json(s.Eval("1 + 1").Value);
                s.Dispose();
            }
            return (returned && result == "Interrupted" && after == "2",
                $"result={result} stop_latency={Inv(latency)}s usable_after={after ?? "None"}");
        });

        Check("interrupt_builtin", () =>
        {
            var s = new Session();
            var (result, latency, returned) = InterruptAfter(s, BuiltinSource, 500, 60_000, s.Interrupt);
            if (returned) s.Dispose();
            return (result == "Interrupted", $"result={result} stop_latency={Inv(latency)}s");
        });

        Check("interrupt_idle", () =>
        {
            using var s = new Session();
            s.Interrupt();
            var r = s.Eval("1 + 1");
            return (r.Ok && Program.Json(r.Value) == "2", $"eval after an idle interrupt: {(r.Ok ? Program.Json(r.Value) : r.ErrorKind)}");
        });

        Check("deep_recursion", () =>
        {
            using var s = new Session();
            var r = s.Eval("fn f(n) { f(n + 1) }\nf(0)");
            return r.Ok ? (false, "no error") : (true, Program.Truncate($"{r.ErrorKind}: {Program.FirstLine(r.ErrorMessage ?? "")}", 160));
        });

        Check("many_sessions", () =>
        {
            var before = Program.RssMb();
            for (int i = 0; i < 500; i++)
            {
                using var s = new Session();
                s.Eval("let x = [1, 2, 3]");
            }
            return (true, $"rss before={before} MB after 500 open/close={Program.RssMb()} MB");
        });

        Check("sessions_not_closed", () =>
        {
            var before = Program.RssMb();
            Open200();
            var unclosed = Program.RssMb();
            GC.Collect();
            GC.WaitForPendingFinalizers();
            GC.Collect();
            Thread.Sleep(200);
            return (true, $"rss before={before} MB with 200 unclosed sessions={unclosed} MB after GC and finalizers={Program.RssMb()} MB");
        });

        Check("eval_async_cancel", () =>
        {
            using var s = new Session();
            using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(0.5));
            var clock = Stopwatch.StartNew();
            var task = s.EvalAsync(LoopSource, cts.Token);
            if (!task.Wait(10_500)) return (false, "EvalAsync did not finish 10 s after its token was cancelled");
            var r = task.Result;
            var took = clock.Elapsed.TotalSeconds;
            var after = s.Eval("1 + 1");
            return (Kind(r) == "Interrupted" && after.Ok,
                $"result={Kind(r)} returned after {Inv(took)}s (cancelled at 0.5s) usable_after={(after.Ok ? Program.Json(after.Value) : after.ErrorKind)}");
        });

        Check("eval_async_cancelled_before", () =>
        {
            using var s = new Session();
            using var cts = new CancellationTokenSource();
            cts.Cancel();
            var r = s.EvalAsync("let ran = 1\n1 + 1", cts.Token).GetAwaiter().GetResult();
            var ran = s.Eval("ran");
            return (Kind(r) == "Interrupted" && !ran.Ok, $"result={Kind(r)}: {r.ErrorMessage}; the program ran: {ran.Ok}");
        });

        Check("eval_async_while_other_call_runs", () =>
        {
            // An EvalAsync waits behind a long Eval on another thread; its token is
            // cancelled while it waits. It must not interrupt the other call.
            using var s = new Session();
            Result? first = null;
            var thread = new Thread(() => first = s.Eval("let i = 0\nwhile i < 3000000 { i = i + 1 }\ni"));
            thread.Start();
            Thread.Sleep(100);
            using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(0.2));
            var second = s.EvalAsync("1 + 1", cts.Token).GetAwaiter().GetResult();
            if (!thread.Join(60_000)) return (false, "the first call did not finish");
            return (first!.Ok && Kind(second) == "Interrupted", $"long call: {Kind(first)}; waiting EvalAsync: {Kind(second)}");
        });

        Check("close_during_eval", () =>
        {
            var s = new Session();
            string result = "still running";
            var thread = new Thread(() =>
            {
                try { result = Kind(s.Eval(LoopSource)); }
                catch (Exception e) { result = Program.ErrorText(e); }
            }) { IsBackground = true };
            thread.Start();
            Thread.Sleep(500);
            var clock = Stopwatch.StartNew();
            var closer = new Thread(s.Dispose) { IsBackground = true };
            closer.Start();
            if (!closer.Join(10_000)) return (false, "Dispose did not return within 10 s while another thread was in Eval");
            var closeTook = clock.Elapsed.TotalSeconds;
            if (!thread.Join(10_000))
                return (false, $"Dispose returned after {Inv(closeTook)}s but the running Eval was still running 10 s later");
            return (true, $"Dispose returned after {Inv(closeTook)}s; the running Eval then returned {result} after {Inv(clock.Elapsed.TotalSeconds)}s");
        });

        Program.WriteReport(outPath, "lifecycle", results);
    }

    // Its own method, so no local keeps the sessions reachable.
    [System.Runtime.CompilerServices.MethodImpl(System.Runtime.CompilerServices.MethodImplOptions.NoInlining)]
    static void Open200()
    {
        for (int i = 0; i < 200; i++)
        {
            var s = new Session();
            s.Eval("let x = str_repeat(\"A\", 1000000)");
        }
    }
}
