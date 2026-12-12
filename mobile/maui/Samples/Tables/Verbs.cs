// Ported from dotnet/Tables/Verbs.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// The table verbs with the .NET SDK on a small gene table held as .NET
// records: filter, mutate, group_by + summarize, arrange, sort_by and select.
// The records become a BioLang table with Wire.Table; group_by, arrange and
// select are SDK methods. filter, mutate and summarize take a BioLang
// function, which a .NET lambda is not, so those steps are LINQ here; the
// same verbs as one BioLang pipeline are in core/biolang_code.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Tables;

[Sample("tables/verbs")]
public static class Verbs
{
    record Gene(string Name, string Tissue, long Count, double LengthKb);

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        var genes = new List<Gene>
        {
            new("TP53", "tumor", 120, 2.5),
            new("MYC", "normal", 45, 1.5),
            new("EGFR", "tumor", 300, 4.0),
            new("KRAS", "normal", 80, 1.2),
            new("BRCA1", "tumor", 15, 7.1),
        };

        using var bl = new Session();
        var table = ToTable(genes);
        printed.WriteLine($"rows {bl.Nrow(table)} columns {ListText(bl.Colnames(table)!.AsArray())}");

        // filter and mutate: the genes with count > 50, and a computed column.
        var expressed = genes.Where(g => g.Count > 50).Select(g => (Gene: g, PerKb: g.Count / g.LengthKb));
        printed.WriteLine("filter count > 50, mutate per_kb = count / length_kb");
        foreach (var (g, perKb) in expressed)
            printed.WriteLine($"{g.Name} {g.Tissue} {g.Count} {Fixed(perKb, 4)}");

        // group_by gives a Map from tissue to that tissue's rows; one line per
        // group is the summarize step.
        printed.WriteLine("group_by tissue, summarize");
        var groups = bl.GroupBy(table, "tissue")!["$map"]!.AsObject();
        foreach (var (tissue, rows) in groups.OrderBy(g => g.Key, StringComparer.Ordinal))
            printed.WriteLine($"{tissue} {bl.Nrow(rows)} {bl.Sum(bl.Col(rows, "count"))} {Fixed((double)bl.Mean(bl.Col(rows, "length_kb"))!, 4)}");

        // arrange sorts by columns; a leading - sorts that column descending.
        printed.WriteLine("arrange by tissue, then count descending");
        foreach (var r in Rows(bl.Arrange(table, "tissue", "-count")))
            printed.WriteLine($"{r["tissue"]} {r["gene"]} {r["count"]}");

        // Sorting by one column is arrange again; select keeps columns.
        var shortest = bl.Select(bl.Arrange(table, "length_kb"), "gene", "length_kb");
        printed.WriteLine($"sort_by length_kb, select gene and length_kb: columns {ListText(bl.Colnames(shortest)!.AsArray())}");
        foreach (var r in Rows(shortest))
            printed.WriteLine($"{r["gene"]} {Fixed((double)r["length_kb"]!, 1)}");
        return printed.ToString();
    }

    static JsonNode ToTable(IEnumerable<Gene> genes) => Wire.Table(
        ["gene", "tissue", "count", "length_kb"],
        genes.Select(g => new JsonNode?[] { g.Name, g.Tissue, g.Count, g.LengthKb }).ToArray());
}
