// Over-representation analysis with the .NET SDK: is each gene set
// over-represented in the query genes, against a background of every gene
// that could have been picked? p = P(X >= overlap) for X hypergeometric
// (upper tail, overlap included), then Benjamini-Hochberg across all sets.
// The gene lists are read by .NET; read_gmt() reads the sets.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/enrichment")]
public static class Enrichment
{
    public static void Run()
    {
        var background = File.ReadAllLines(Repo("data", "ora_background.txt")).Where(l => l != "").ToList();
        var query = File.ReadAllLines(Repo("data", "ora_query.txt")).Where(l => l != "").ToList();

        using var bl = new Session();
        // read_gmt() gives a Map (term -> genes), which the wire format tags
        // as {"$map": {...}}; the same value goes back in to enrich().
        var sets = bl.ReadGmt(Repo("data", "ora_sets.gmt"))!;
        var genesOf = sets["$map"]!.AsObject();
        var results = Rows(bl.Enrich(Wire.From(query), sets, background.Count))
            .OrderBy(r => (double)r["fdr"]!).ThenBy(r => (string)r["term"]!, StringComparer.Ordinal);

        Console.WriteLine($"background {background.Count} query {query.Count} sets {genesOf.Count}");
        Console.WriteLine("term size overlap pvalue padj");
        foreach (var r in results)
        {
            var size = genesOf[(string)r["term"]!]!.AsArray().Count;
            Console.WriteLine($"{r["term"]} {size} {r["overlap"]} {Sci((double)r["p_value"]!)} {Sci((double)r["fdr"]!)}");
        }
    }
}
