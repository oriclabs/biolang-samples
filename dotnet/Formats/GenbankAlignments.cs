// GenBank and alignment files with the .NET SDK: the features of a yeast gene
// record and the proteins of its coding sequences, then an RNA family's
// alignment. Each file is written in another format (EMBL, Clustal) and read
// back. Records and alignments come as JsonObjects. Positions are 1-based with
// both ends included, as in the GenBank file.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/genbank_alignments")]
public static class GenbankAlignments
{
    public static void Run()
    {
        using var bl = new Session();
        var record = bl.ReadGenbank(Repo("data", "yeast_axl2.gb"))[0]!;
        Console.WriteLine($"record {record["id"]} {record["length"]} bases of {record["organism"]}");
        var types = record["features"]!.AsArray().GroupBy(f => (string)f!["type"]!).OrderBy(g => g.Key, StringComparer.Ordinal);
        Console.WriteLine("features " + string.Join(", ", types.Select(g => $"{g.Key} {g.Count()}")));
        var proteins = Proteins(bl, record);
        foreach (var (f, protein) in Coding(record).Zip(proteins))
        {
            var bases = Letters(bl.FeatureSeq(record, f)).Length;
            var known = (string)f["qualifiers"]!["translation"]![0]!;
            Console.WriteLine($"CDS {f["qualifiers"]!["product"]![0]} {f["start"]}..{f["end"]} {f["strand"]} {bases} bases "
                + $"{protein.Length} residues {protein[..10]} as the file says: {Bool(protein == known)}");
        }

        Directory.CreateDirectory(Repo("out", "dotnet", "formats"));
        var embl = Repo("out", "dotnet", "formats", "yeast_axl2.embl");
        bl.WriteGenbank(record, embl);
        var back = bl.ReadGenbank(embl)[0]!;
        Console.WriteLine($"read back from EMBL: {back["id"]} {back["features"]!.AsArray().Count} features");
        var same = JsonNode.DeepEquals(back["seq"], record["seq"]) && Proteins(bl, back).SequenceEqual(proteins);
        Console.WriteLine($"same sequence and proteins: {Bool(same)}");

        var aln = bl.ReadAlignment(Repo("data", "tcv_hairpin.sto"));
        Console.WriteLine($"alignment {aln["n_seqs"]} sequences {aln["length"]} columns");
        foreach (var (name, row) in aln["names"]!.AsArray().Zip(aln["sequences"]!.AsArray()))
            Console.WriteLine($"{name} {((string)row!).Replace("-", "").Length} bases");
        var alike = bl.ConservationScores(aln).Count(score => (double)score! == 1);
        Console.WriteLine($"columns where every base is the same: {alike}");
        var pairs = (string)aln["column_annotations"]!["SS_cons"]!;
        Console.WriteLine($"base pairs in the consensus structure: {pairs.Count(c => c == '<')}");

        var clustal = Repo("out", "dotnet", "formats", "tcv_hairpin.aln");
        bl.WriteAlignment(aln, clustal);
        var again = bl.ReadAlignment(clustal);
        same = JsonNode.DeepEquals(again["names"], aln["names"]) && JsonNode.DeepEquals(again["sequences"], aln["sequences"]);
        Console.WriteLine($"read back from Clustal, the same: {Bool(same)}");
    }

    static List<JsonNode> Coding(JsonNode record) =>
        record["features"]!.AsArray().Where(f => (string)f!["type"]! == "CDS").Select(f => f!).ToList();

    // The protein of each CDS. FeatureTranslate starts at /codon_start.
    static List<string> Proteins(Session bl, JsonNode record) =>
        Coding(record).Select(f => bl.FeatureTranslate(record, f).Seq).ToList();
}
