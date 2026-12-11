using System.Globalization;
using System.Text.Json.Nodes;

namespace BioLangSamples;

/// <summary>What the samples share: the repository's paths and the two number formats the expected output uses.</summary>
public static class Common
{
    /// <summary>The repository root: the first folder at or above the working directory holding data/ and expected/.</summary>
    public static string Root
    {
        get
        {
            var dir = new DirectoryInfo(Directory.GetCurrentDirectory());
            while (dir is not null)
            {
                if (Directory.Exists(Path.Combine(dir.FullName, "data")) && Directory.Exists(Path.Combine(dir.FullName, "expected")))
                    return dir.FullName;
                dir = dir.Parent;
            }
            throw new InvalidOperationException("run the samples from inside the biolang-samples repository");
        }
    }

    /// <summary>A path under the repository root, with forward slashes so it can go into BioLang code.</summary>
    public static string Repo(params string[] parts) => Path.Combine([Root, .. parts]).Replace('\\', '/');

    /// <summary>Fixed(0.56410, 4) is "0.5641".</summary>
    public static string Fixed(double x, int decimals) => x.ToString("F" + decimals, CultureInfo.InvariantCulture);

    /// <summary>A p-value as the samples print it: Sci(1.2345e-5) is "1.235e-05".</summary>
    public static string Sci(double x)
    {
        var text = x.ToString("0.000e+00", CultureInfo.InvariantCulture);
        return text;
    }

    /// <summary>The letters of a sequence value: Letters({"$dna": "ACGT"}) is "ACGT".</summary>
    public static string Letters(JsonNode? seq) =>
        seq is JsonObject { Count: 1 } o && o.First().Value is JsonValue v
            ? v.GetValue<string>()
            : throw new ArgumentException("not a sequence: " + seq?.ToJsonString());

    /// <summary>The rows of a table value ({"$table": {columns, rows}}), each as an object keyed by column name.</summary>
    public static List<JsonObject> Rows(JsonNode? table)
    {
        var t = table?["$table"] ?? throw new ArgumentException("not a table: " + table?.ToJsonString());
        var columns = t["columns"]!.AsArray().Select(c => (string)c!).ToArray();
        return t["rows"]!.AsArray().Select(row =>
        {
            var record = new JsonObject();
            for (var i = 0; i < columns.Length; i++) record[columns[i]] = row![i]?.DeepClone();
            return record;
        }).ToList();
    }

    /// <summary>A boolean as BioLang and the references print it: true or false.</summary>
    public static string Bool(bool b) => b ? "true" : "false";

    /// <summary>A list as the samples print it: [a, b, c].</summary>
    public static string ListText<T>(IEnumerable<T> items) => "[" + string.Join(", ", items) + "]";
}
