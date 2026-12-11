// Ported from dotnet/Workflows/DiffExpr.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Differential expression with the .NET SDK, gene by gene: counts per
// million, then a Welch t-test per gene with Benjamini-Hochberg adjustment
// (diff_expr). log2 fold change = log2((mean treated CPM + 1) / (mean control
// CPM + 1)). The CPM step is a reduce with lambdas, so it runs as BioLang code
// with Eval; the group labels and the ranking of the results are .NET code.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/diff_expr")]
public static class DiffExpr
{
    record Result(string Gene, double Log2Fc, double PValue, double Padj);

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var counts = bl.ReadTsv(Repo("data", "de_counts.tsv"));
        var samples = bl.Colnames(counts)!.AsArray().Select(c => (string)c!).Where(c => c != "gene").ToList();

        // Counts per million: each count over its sample's total, times one million.
        bl.Set("counts", counts).ValueOrThrow();
        bl.Set("samples", Wire.From(samples)).ValueOrThrow();
        var cpm = bl.Eval("""
            samples |> reduce(counts, |t, s| {
                let total = sum(col(t, s))
                t |> mutate(s, |r| r[s] / total * 1000000.0)
            })
            """).ValueOrThrow();

        // Groups: 0 = control, 1 = treated, one label per sample column.
        var groups = samples.Select(s => s.StartsWith("treat") ? 1 : 0).ToList();
        var results = Rows(bl.DiffExpr(cpm, Wire.From(groups)))
            .Select(r => new Result((string)r["gene"]!, (double)r["log2fc"]!, (double)r["pvalue"]!, (double)r["padj"]!))
            .OrderBy(r => r.Padj).ThenBy(r => r.Gene, StringComparer.Ordinal)
            .ToList();

        printed.WriteLine("gene log2fc pvalue padj");
        foreach (var r in results)
            printed.WriteLine($"{r.Gene} {Fixed(r.Log2Fc, 4)} {Sci(r.PValue)} {Sci(r.Padj)}");
        var hits = results.Where(r => r.Padj < 0.05).Select(r => r.Gene).ToList();
        printed.WriteLine($"significant at padj < 0.05: {hits.Count} {ListText(hits)}");
        return printed.ToString();
    }
}
