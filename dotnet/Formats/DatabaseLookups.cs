// Three questions to public databases: a record by its number, a gene by its
// Ensembl name, and what a data set at GEO is about. It needs the internet.
using BioLang;

namespace BioLangSamples.Formats;

[Sample("formats/database_lookups")]
public static class DatabaseLookups
{
    public static void Run()
    {
        using var bl = new Session();

        // NCBI: the messenger RNA of human beta-globin, as FASTA text.
        var lines = bl.NcbiFetch("NM_000518.5", "nucleotide").Trim().Split('\n');
        var bases = string.Concat(lines.Skip(1));
        Console.WriteLine(lines[0][1..]);
        Console.WriteLine($"{bases.Length} bases, starting {bases[..30]}");

        // Ensembl: where the gene is.
        var gene = bl.EnsemblGene("ENSG00000244734");
        Console.WriteLine($"{gene["symbol"]} {gene["biotype"]} on chromosome {gene["chromosome"]}, strand {gene["strand"]}, {gene["canonical_transcript"]}");

        // GEO: the data set behind the airway samples.
        var series = bl.GeoSeries("GSE52778");
        Console.WriteLine($"{series["accession"]} {series["organism"]}, {series["n_samples"]} samples on {series["platform"]}");
        Console.WriteLine(series["title"]);
    }
}
