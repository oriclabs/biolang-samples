// Two steps of an RNA-seq analysis that decide what the list of genes looks
// like: how the samples are made comparable, and how far the changes of genes
// with few reads are pulled towards zero.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/shrunken_changes")]
public static class ShrunkenChanges
{
    public static void Run()
    {
        using var bl = new Session();
        var counts = bl.ReadTsv(Repo("data", "rnaseq_counts.tsv"));
        var samples = bl.ReadTsv(Repo("data", "rnaseq_samples.tsv"));

        // Trimmed means of M values (Robinson & Oshlack 2010).
        var factors = bl.TmmFactors(counts)["factors"]!.AsArray();
        Console.WriteLine("tmm " + string.Join(" ", factors.Select(f => Fixed((double)f!, 4))));

        // A model of the counts, and its changes with and without shrinking (Love et al. 2014).
        var design = bl.ModelMatrix(samples, "~ batch + condition", new JsonObject { ["rows"] = "sample" });
        var fit = bl.NbFit(counts, design);
        var shrunken = Rows(bl.NbShrink(fit, "conditiontreated", new JsonObject { ["prior"] = "normal" })["results"]);
        foreach (var gene in new[] { "gene001", "gene002", "gene003", "gene004", "gene005", "gene006" })
        {
            var row = shrunken.First(r => (string)r["gene"]! == gene);
            Console.WriteLine($"{gene} log2 change {Fixed((double)row["unshrunk"]!, 2)}, shrunken {Fixed((double)row["log2fc"]!, 2)}");
        }
    }
}
