// Which gene sets sit at the top or at the bottom of a ranking? Gene set
// enrichment analysis (Subramanian et al. 2005) of 400 genes and five sets.
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/gene_set_scores")]
public static class GeneSetScores
{
    public static void Run()
    {
        using var bl = new Session();
        var ranking = bl.ReadTsv(Repo("data", "gene_ranking.tsv"));
        var sets = bl.ReadGmt(Repo("data", "ranking_sets.gmt"));

        foreach (var row in Rows(bl.Gsea(ranking, sets)).OrderBy(r => (string)r["term"]!, StringComparer.Ordinal))
        {
            var edge = ((string)row["leading_edge"]!).Split(',');
            // The p-value comes from shuffled scores, so it is not the same to
            // the last digit everywhere; on which side of 0.05 it is does not
            // change.
            var found = (double)row["p_value"]! < 0.05 ? "enriched" : "not enriched";
            Console.WriteLine($"{row["term"]} score {Fixed((double)row["es"]!, 4)}, leading edge {edge.Length}, {found}");
        }
    }
}
