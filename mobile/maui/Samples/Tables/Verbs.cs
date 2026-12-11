// Ported from dotnet/Tables/Verbs.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// The table verbs with the .NET SDK on a small gene table held as .NET
// records: filter, mutate, group_by + summarize, arrange, sort_by and select.
// The records become a BioLang table with Wire.Table. Verbs that take a
// lambda run as BioLang code with Eval on the table put in the session with
// Set; arrange and select are plain methods.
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
        bl.Set("genes", table).ValueOrThrow();

        // filter keeps the rows the lambda accepts; mutate adds a computed column.
        var expressed = bl.Eval("""
            genes
                |> filter(|r| r.count > 50)
                |> mutate("per_kb", |r| r.count / r.length_kb)
            """).ValueOrThrow();
        printed.WriteLine("filter count > 50, mutate per_kb = count / length_kb");
        foreach (var r in Rows(expressed))
            printed.WriteLine($"{r["gene"]} {r["tissue"]} {r["count"]} {Fixed((double)r["per_kb"]!, 4)}");

        // group_by makes one group per tissue; summarize turns each into one row.
        var byTissue = bl.Eval("""
            genes
                |> group_by("tissue")
                |> summarize(|tissue, rows| {
                    tissue: tissue,
                    n_genes: nrow(rows),
                    total_count: sum(col(rows, "count")),
                    mean_length_kb: mean(col(rows, "length_kb")),
                })
                |> arrange("tissue")
            """).ValueOrThrow();
        printed.WriteLine("group_by tissue, summarize");
        foreach (var r in Rows(byTissue))
            printed.WriteLine($"{r["tissue"]} {r["n_genes"]} {r["total_count"]} {Fixed((double)r["mean_length_kb"]!, 4)}");

        // arrange sorts by columns; a leading - sorts that column descending.
        printed.WriteLine("arrange by tissue, then count descending");
        foreach (var r in Rows(bl.Arrange(table, "tissue", "-count")))
            printed.WriteLine($"{r["tissue"]} {r["gene"]} {r["count"]}");

        // sort_by sorts by a key computed from each row; select keeps columns.
        var shortest = bl.Select(bl.Eval("genes |> sort_by(|r| r.length_kb)").ValueOrThrow(), "gene", "length_kb");
        printed.WriteLine($"sort_by length_kb, select gene and length_kb: columns {ListText(bl.Colnames(shortest)!.AsArray())}");
        foreach (var r in Rows(shortest))
            printed.WriteLine($"{r["gene"]} {Fixed((double)r["length_kb"]!, 1)}");
        return printed.ToString();
    }

    static JsonNode ToTable(IEnumerable<Gene> genes) => Wire.Table(
        ["gene", "tissue", "count", "length_kb"],
        genes.Select(g => new JsonNode?[] { g.Name, g.Tissue, g.Count, g.LengthKb }).ToArray());
}
