// The airway study (Himes et al. 2014): which genes does the steroid
// dexamethasone switch on or off in human airway smooth muscle cells? Four cell
// lines, each untreated and treated, so the design is ~ cell + dex.
//
// A negative binomial model of the counts (nb_fit), and a linear model of their
// logarithms for each gene (gene_lm_fit). Significant means an adjusted p-value
// below 0.05.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/airway")]
public static class Airway
{
    public static void Run()
    {
        using var bl = new Session();
        var all = bl.ReadTsv(Repo("data", "airway_counts.tsv"));
        var samples = bl.ReadTsv(Repo("data", "airway_samples.tsv"));
        var design = bl.ModelMatrix(samples, "~ cell + dex",
            new JsonObject { ["rows"] = "sample", ["reference"] = new JsonObject { ["dex"] = "untrt" } });
        // The reads of one gene; column 0 is its name.
        long Reads(IEnumerable<JsonNode?> gene) => gene.Skip(1).Sum(x => (long)x!);
        Console.WriteLine($"genes {all.RowCount} samples {samples.RowCount} reads {all.Rows.Sum(Reads)}");

        // Genes with hardly any reads say nothing.
        var counts = new Table(all.Columns, all.Rows.Where(gene => Reads(gene) >= 10).Select(gene => gene.ToArray()));
        Console.WriteLine($"genes with at least 10 reads {counts.RowCount}");

        // The count model. Its size factors say how deeply each sample was sequenced.
        var fit = bl.NbFit(counts, design);
        var factors = fit["size_factors"]!.AsArray().Select(f => (double)f!).ToArray();
        Console.WriteLine("size factors " + string.Join(" ", factors.Select(f => Fixed(f, 4))));
        var counted = Results(bl.NbTest(fit, "dextrt"));

        // Logarithms of counts per million: a linear model for each gene, with the
        // variances drawn towards a common value. The totals are evened out with the
        // size factors: a few busy genes can make up a large part of a plain total.
        var depth = (double)counts.Rows.Sum(Reads) / factors.Length;
        var logcpm = new Table(counts.Columns, counts.Rows.Select(gene => gene.Select((x, c) =>
            c == 0 ? x : JsonValue.Create(Math.Log2((double)x! / (factors[c - 1] * depth) * 1e6 + 1))).ToArray()));
        var linear = bl.GeneLmFit(logcpm, design);
        Console.WriteLine($"linear model: prior variance {Fixed((double)linear["prior_variance"]!, 4)} "
            + $"with {Fixed((double)linear["prior_df"]!, 3)} degrees of freedom");
        var res = Results(bl.GeneLmTest(linear, "dextrt"));
        var hits = res.Values.Where(r => (double)r["padj"]! < 0.05).ToList();
        var up = hits.Count(r => (double)r["log2fc"]! > 0);
        Console.WriteLine($"significant {hits.Count}: up {up} down {hits.Count - up}");
        Console.WriteLine("gene log2fc t padj");
        foreach (var r in res.Values.OrderBy(r => (double)r["pvalue"]!).Take(8))
            Console.WriteLine($"{r["gene"]} {Fixed((double)r["log2fc"]!, 4)} {Fixed((double)r["stat"]!, 3)} {Sci((double)r["padj"]!)}");

        // Genes the paper names as answering to the steroid, by both models.
        var named = new[]
        {
            ("DUSP1", "ENSG00000120129"), ("KLF15", "ENSG00000163884"), ("PER1", "ENSG00000179094"),
            ("TSC22D3", "ENSG00000157514"), ("CRISPLD2", "ENSG00000103196"),
        };
        Console.WriteLine("gene log2fc by the linear model, by the count model");
        foreach (var (name, gene) in named)
            Console.WriteLine($"{name} {Fixed((double)res[gene]["log2fc"]!, 1)} {Fixed((double)counted[gene]["log2fc"]!, 1)}");
    }

    // A test's table, one row for each gene.
    static Dictionary<string, JsonObject> Results(JsonObject test) =>
        Rows(test["results"]).ToDictionary(r => (string)r["gene"]!);
}
