// Joins, reshaping and missing values with the .NET SDK, on two small tables
// held as .NET records: expression in long form (one row per gene and
// sample, one value missing as null, one row absent) and a gene annotation.
// A null double? becomes BioLang's nil, and nil comes back as null; missing
// values print as NA.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Tables;

[Sample("tables/joins_pivot_missing")]
public static class JoinsPivotMissing
{
    record Expression(string Gene, string Sample, double? Tpm);
    record Annotation(string Gene, string Chrom);

    public static void Run()
    {
        var expression = new List<Expression>
        {
            new("TP53", "S1", 12.5),
            new("TP53", "S2", null),
            new("MYC", "S1", 30.1),
            new("MYC", "S2", 28.4),
            new("EGFR", "S1", 7.2),
        };
        var annotation = new List<Annotation> { new("TP53", "chr17"), new("MYC", "chr8"), new("KRAS", "chr12") };

        using var bl = new Session();
        var expr = Wire.Table(["gene", "sample", "tpm"],
            expression.Select(e => new JsonNode?[] { e.Gene, e.Sample, e.Tpm }).ToArray());
        var annot = Wire.Table(["gene", "chrom"],
            annotation.Select(a => new JsonNode?[] { a.Gene, a.Chrom }).ToArray());

        // Joins match rows on the key column; sort the result to print it.
        Console.WriteLine("inner_join on gene");
        foreach (var r in Rows(bl.Arrange(bl.InnerJoin(expr, annot, "gene"), "gene", "sample")))
            Console.WriteLine($"{r["gene"]} {r["sample"]} {Na1(r["tpm"])} {r["chrom"]}");
        Console.WriteLine("left_join on gene");
        foreach (var r in Rows(bl.Arrange(bl.LeftJoin(expr, annot, "gene"), "gene", "sample")))
            Console.WriteLine($"{r["gene"]} {r["sample"]} {Na1(r["tpm"])} {r["chrom"]?.ToString() ?? "NA"}");
        Console.WriteLine("anti_join: annotated genes with no expression rows");
        foreach (var r in Rows(bl.AntiJoin(annot, expr, "gene")))
            Console.WriteLine($"{r["gene"]} {r["chrom"]}");

        // Long to wide: one column per sample. EGFR has no S2 row, so it gets NA.
        var wide = bl.Arrange(bl.PivotWider(expr, "sample", "tpm"), "gene");
        Console.WriteLine($"pivot_wider sample/tpm: columns {ListText(bl.Colnames(wide)!.AsArray())}");
        foreach (var r in Rows(wide)) Console.WriteLine($"{r["gene"]} {Na1(r["S1"])} {Na1(r["S2"])}");

        // Wide back to long: every gene now has a row for every sample.
        var longer = bl.Arrange(bl.PivotLonger(wide, new JsonArray("S1", "S2"), "sample", "tpm"), "gene", "sample");
        var rows = Rows(longer);
        Console.WriteLine($"pivot_longer S1, S2: rows {rows.Count}");
        foreach (var r in rows) Console.WriteLine($"{r["gene"]} {r["sample"]} {Na1(r["tpm"])}");

        // Missing values: count them, drop the rows that have them, or fill them.
        Console.WriteLine($"missing tpm {rows.Count(r => r["tpm"] is null)} of {rows.Count}");
        Console.WriteLine($"mean tpm without missing {Fixed((double)bl.ColMean(longer, "tpm")!, 4)}");
        Console.WriteLine($"drop_null rows {bl.Nrow(bl.DropNull(longer))}");
        // System.Text.Json writes 0.0 as 0, so BioLang fills with the Int 0
        // where bl/ fills with 0.0; the sum below is the same either way.
        var filled = bl.FillNull(longer, 0.0);
        var stillMissing = Rows(filled).Count(r => r["tpm"] is null);
        Console.WriteLine($"fill_null 0: sum tpm {Fixed((double)bl.Sum(bl.Col(filled, "tpm"))!, 4)} missing {stillMissing}");

        // distinct keeps the first row of each gene; count_by counts rows per
        // gene as {key, count} records, most frequent first.
        Console.WriteLine($"distinct genes {bl.Nrow(bl.Distinct(expr, "gene"))}");
        Console.WriteLine("rows per gene");
        foreach (var r in bl.CountBy(expr, "gene")!.AsArray().OrderBy(r => (string)r!["key"]!, StringComparer.Ordinal))
            Console.WriteLine($"{r!["key"]} {r["count"]}");
    }

    static string Na1(JsonNode? x) => x is null ? "NA" : Fixed((double)x, 1);
}
