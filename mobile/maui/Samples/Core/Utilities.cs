// Ported from dotnet/Core/Utilities.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// The small builtins with the .NET SDK, one or two lines each: strings,
// regular expressions, hashes, base64, dates, JSON, records, type checks,
// maths, lists, sets, genomic coordinate systems and ICD-10 codes.
// Each is a method of Session; the few that take a lambda (map, filter,
// reduce, sort_by) run as BioLang code with Eval. Dates are fixed.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Core;

[Sample("core/utilities")]
public static class Utilities
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        JsonNode? Eval(string code) => bl.Eval(code).ValueOrThrow();

        // Strings
        printed.WriteLine($"upper {bl.Upper(bl.Trim("  brca1 exon 11  "))}");
        printed.WriteLine($"pad {bl.PadLeft("42", 6, "0")} {bl.PadRight("ab", 5, ".")}");
        printed.WriteLine($"replace {bl.StrReplace("chr1:100:200", ":", "_")}");
        printed.WriteLine($"split {Show(bl.Split("chr1:100-200", ":"))}");
        printed.WriteLine($"substr {bl.Substr("ATGCGTAC", 2, 3)}");

        // Regular expressions
        var region = "^chr[0-9XY]+:[0-9]+-[0-9]+$";
        printed.WriteLine($"regex match {bl.RegexMatch("chr12:1500-2600", region)} {bl.RegexMatch("chr12:1500", region)}");
        printed.WriteLine($"regex find_all {Show(bl.RegexFindAll("rs123 and rs4567, rs89", "rs[0-9]+"))}");
        printed.WriteLine($"regex replace {bl.RegexReplace("a1b22c333", "[0-9]+", "#")}");
        var parts = bl.RegexCaptures("chr12:1500-2600", "^(chr[0-9XY]+):([0-9]+)-([0-9]+)$")!;
        printed.WriteLine($"regex captures {parts[1]} {parts[2]} {parts[3]}");

        // Hashes and base64 of the UTF-8 bytes of a string
        printed.WriteLine($"md5 {bl.Md5("ACGTACGT")}");
        printed.WriteLine($"sha256 {bl.Sha256("ACGTACGT")}");
        printed.WriteLine($"base64 {bl.Base64Encode("BioLang")} {bl.Base64Decode("QmlvTGFuZw==")}");

        // Dates
        var day = bl.DateParse("11/03/2026", "%d/%m/%Y");
        var later = bl.DateAdd(day, 30, "days");
        printed.WriteLine($"date {bl.DateFormat(day, "%Y-%m-%d")} plus 30 days {bl.DateFormat(later, "%Y-%m-%d")}");
        printed.WriteLine($"date days to 2026-12-25 {bl.DateDiff("2026-12-25", day, "days")}");
        printed.WriteLine($"date weekday {bl.Weekday(day)} format {bl.DateFormat(day, "%d %B %Y")}");

        // JSON
        var text = """{"gene": "TP53", "chrom": "chr17", "exons": [1, 2, 3], "score": 0.5, "ok": true}""";
        var record = bl.JsonParse(text)!;
        printed.WriteLine($"json keys {Show(bl.Sort(bl.Keys(record)))}");
        printed.WriteLine($"json gene {record["gene"]} exons {Show(record["exons"])} score {Fixed((double)record["score"]!, 4)} ok {record["ok"]}");
        printed.WriteLine(bl.JsonStringify(new JsonObject { ["chrom"] = "chr17", ["gene"] = "TP53", ["start"] = 7668402 }));

        // Records
        var gene = new JsonObject { ["gene"] = "TP53", ["chrom"] = "chr17" };
        var placed = bl.Merge(gene, new JsonObject { ["chrom"] = "17", ["start"] = 7668402 })!;
        printed.WriteLine($"record merge {Show(bl.Sort(bl.Keys(placed)))} chrom {placed["chrom"]} start {placed["start"]}");
        printed.WriteLine($"record has_key gene {bl.HasKey(gene, "gene")} start {bl.HasKey(gene, "start")}");

        // Type checks
        JsonNode?[] values = [42, 4.2, "x", true, null, new JsonArray(1), new JsonObject { ["a"] = 1 }];
        printed.WriteLine($"types {ListText(values.Select(v => Kind(bl, v)))}");

        // Maths
        printed.WriteLine($"math floor {bl.Floor(2.7)} ceil {bl.Ceil(2.1)} floor {bl.Floor(-2.5)} ceil {bl.Ceil(-2.5)}");
        printed.WriteLine($"math log {F(bl.Log(10.0))} log10 {F(bl.Log10(1000.0))} log2 {F(bl.Log2(8.0))} exp {F(bl.Exp(1.0))} sqrt {F(bl.Sqrt(2.0))}");
        printed.WriteLine($"math round {F(bl.Round(3.14159, 2), 2)} {F(bl.Round(-2.71828, 1), 1)} {F(bl.Round(1234.5678, 2), 2)}");

        // Lists and higher-order functions
        bl.Set("xs", Wire.From(new[] { 5, 3, 8, 1, 9, 2 })).ValueOrThrow();
        printed.WriteLine($"list map {Show(Eval("xs |> map(|x| x * 2)"))} filter {Show(Eval("xs |> filter(|x| x % 2 == 1)"))} reduce {Eval("xs |> reduce(0, |a, b| a + b)")}");
        var letters = Wire.From(new[] { "a", "b", "c" });
        printed.WriteLine($"list zip {Show(bl.Zip(letters, Wire.From(new[] { 1, 2, 3 })))} enumerate {Show(bl.Enumerate(letters))}");
        var nested = Wire.From(new[] { new[] { 1, 2 }, new[] { 3 }, Array.Empty<int>(), new[] { 4, 5 } });
        printed.WriteLine($"list flatten {Show(bl.Flatten(nested))} unique {Show(bl.Unique(Wire.From(new[] { 3, 1, 3, 2, 1 })))}");
        bl.Set("fruit", Wire.From(new[] { "kiwi", "fig", "banana" })).ValueOrThrow();
        printed.WriteLine($"list sort {Show(bl.Sort(Eval("xs")))} sort_by length {Show(Eval("fruit |> sort_by(|s| len(s))"))}");

        // Sets, printed sorted: a set has no order. collect() makes a set a list.
        var a = bl.SetBuiltin(Wire.From(new[] { "TP53", "BRCA1", "EGFR" }));
        var b = bl.SetBuiltin(Wire.From(new[] { "EGFR", "MYC", "TP53" }));
        string Sorted(JsonNode? set) => Show(bl.Sort(bl.Collect(set)));
        printed.WriteLine($"set union {Sorted(bl.Union(a, b))} intersection {Sorted(bl.Intersection(a, b))} difference {Sorted(bl.Difference(a, b))}");

        // Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed.
        var bed = bl.CoordConvert(bl.CoordGff(new JsonObject { ["chrom"] = "chr1", ["start"] = 1001, ["end"] = 2000 }), "bed")!;
        var gff = bl.CoordConvert(bl.CoordBed(new JsonObject { ["chrom"] = "chr1", ["start"] = 1000, ["end"] = 2000 }), "gff")!;
        var site = bl.CoordConvert(bl.CoordVcf(new JsonObject { ["chrom"] = "chr1", ["pos"] = 1001 }), "bed")!;
        printed.WriteLine($"coord gff 1001-2000 to bed {bed["start"]}-{bed["end"]}");
        printed.WriteLine($"coord bed 1000-2000 to gff {gff["start"]}-{gff["end"]}");
        printed.WriteLine($"coord vcf pos 1001 to bed {site["start"]}-{site["end"]}");

        // ICD-10 codes: the chapter a code falls in, and a cleaned-up code.
        foreach (var code in new[] { "E11.9", "I21.0", "J45.9", "Z00.0" })
        {
            var chapter = bl.IcdChapter(code)!;
            printed.WriteLine($"icd {code} chapter {chapter["chapter"]} {chapter["roman"]}");
        }
        printed.WriteLine($"icd normalize e119 {bl.IcdNormalize("e119")}");
        return printed.ToString();
    }

    static string F(JsonNode? v, int decimals = 4) => Fixed((double)v!, decimals);

    // A value as the samples print it: lists as [a, b, c], strings bare.
    static string Show(JsonNode? v) => v switch
    {
        JsonArray items => ListText(items.Select(Show)),
        null => "nil",
        _ => v.ToString(),
    };

    static string Kind(Session bl, JsonNode? v) =>
        (bool)bl.IsBool(v)! ? "bool" :
        (bool)bl.IsInt(v)! ? "int" :
        (bool)bl.IsFloat(v)! ? "float" :
        (bool)bl.IsStr(v)! ? "str" :
        (bool)bl.IsNil(v)! ? "nil" :
        (bool)bl.IsList(v)! ? "list" :
        (bool)bl.IsRecord(v)! ? "record" : "other";
}
