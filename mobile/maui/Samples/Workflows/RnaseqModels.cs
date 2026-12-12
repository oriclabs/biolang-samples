// Ported from dotnet/Workflows/RnaseqModels.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Differential expression with a batch in the design, with the .NET SDK:
// negative binomial models of the counts (nb_fit) and moderated linear models of
// their logarithms (gene_lm_fit), both for ~ batch + condition. The two methods
// see the same 300 genes; 65 of them were simulated with a change. Significant
// means an adjusted p-value below 0.05.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/rnaseq_models")]
public static class RnaseqModels
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var counts = bl.ReadTsv(Repo("data", "rnaseq_counts.tsv"));
        var samples = bl.ReadTsv(Repo("data", "rnaseq_samples.tsv"));
        var design = bl.ModelMatrix(samples, "~ batch + condition", new JsonObject { ["rows"] = "sample" });
        printed.WriteLine($"genes {counts.RowCount} samples {samples.RowCount}");

        // Counts: size factors, dispersions, and a Wald test of the treatment.
        var fit = bl.NbFit(counts, design);
        printed.WriteLine("size factors " + string.Join(" ", fit["size_factors"]!.AsArray().Select(s => Fixed((double)s!, 4))));
        var res = Genes(bl.NbTest(fit, "conditiontreated"));
        var hits = Significant(res);
        var up = hits.Count(r => Number(r, "log2fc") > 0);
        printed.WriteLine($"negative binomial: up {up} down {hits.Count - up}");
        printed.WriteLine("gene log2fc se");
        foreach (var r in res.Take(8))
            printed.WriteLine($"{r["gene"]} {Fixed(Number(r, "log2fc"), 2)} {Fixed(Number(r, "se"), 2)}");

        // Variance-stabilised counts, on a log2 scale, for plots and clustering:
        // a matrix, {"$matrix": {nrow, ncol, data, row_names, col_names}}.
        var top = (string)res[0]["gene"]!;
        var stable = bl.Vst(fit)!["$matrix"]!;
        var row = stable["row_names"]!.AsArray().Select(g => (string)g!).ToList().IndexOf(top);
        var conditions = samples.Column("condition").Select(c => (string)c!).ToList();
        double Mean(string condition) => Enumerable.Range(0, conditions.Count).Where(i => conditions[i] == condition)
            .Average(i => (double)stable["data"]![row * conditions.Count + i]!);
        printed.WriteLine($"{top} stabilised: control {Fixed(Mean("control"), 1)} treated {Fixed(Mean("treated"), 1)}");

        // Logarithms of counts per million: a linear model for each gene, with
        // the variances drawn towards a common value.
        var linear = bl.GeneLmFit(LogCpm(counts), design);
        printed.WriteLine($"linear model: prior variance {Fixed((double)linear["prior_variance"]!, 4)} "
            + $"with {Fixed((double)linear["prior_df"]!, 3)} degrees of freedom");
        var moderated = Genes(bl.GeneLmTest(linear, "conditiontreated"));
        var found = Significant(moderated).Select(r => (string)r["gene"]!).ToList();
        var both = found.Intersect(hits.Select(r => (string)r["gene"]!)).Count();
        printed.WriteLine($"significant {found.Count}, also by the count model {both}");
        printed.WriteLine("gene log2fc t padj");
        foreach (var r in moderated.Take(5))
            printed.WriteLine($"{r["gene"]} {Fixed(Number(r, "log2fc"), 4)} {Fixed(Number(r, "stat"), 3)} {Sci(Number(r, "padj"))}");
        var batch = Significant(Genes(bl.GeneLmTest(linear, "batchb")));
        printed.WriteLine($"genes that differ between the batches {batch.Count}");
        return printed.ToString();
    }

    // A number of a row; nil (no p-value for the gene) is NaN.
    static double Number(JsonObject row, string column) => row[column] is JsonValue v ? (double)v : double.NaN;

    // A test's table of genes, the smallest p-value first (NaN last).
    static List<JsonObject> Genes(JsonObject test) =>
        Rows(test["results"]).OrderBy(r => double.IsNaN(Number(r, "pvalue"))).ThenBy(r => Number(r, "pvalue")).ToList();

    static List<JsonObject> Significant(List<JsonObject> genes) => genes.Where(r => Number(r, "padj") < 0.05).ToList();

    // Each count as log2(counts per million + 1). Column 0 is the gene.
    static Table LogCpm(Table counts)
    {
        var totals = counts.Columns.Select((name, c) => c == 0 ? 0 : counts.Column(name).Sum(x => (double)x!)).ToArray();
        return new Table(counts.Columns, counts.Rows.Select(row =>
            row.Select((x, c) => c == 0 ? x : JsonValue.Create(Math.Log2((double)x! / totals[c] * 1e6 + 1))).ToArray()));
    }
}
