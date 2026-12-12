// Ported from dotnet/Formats/BlastProtein.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// BLAST results, a protein's properties and primer melting temperatures with
// the .NET SDK. The search is blastn's, of two pieces of phage phiX174, saved
// as XML. Each row is one alignment (HSP); the best of a query is the one with
// the highest bit score. Positions are 1-based with both ends included, and
// BLAST gives the subject's start after its end on the minus strand. Melting
// temperatures are by the nearest-neighbour model (SantaLucia & Hicks 2004
// values) at 50 mM sodium, 1.5 mM magnesium, 0.2 mM dNTPs and 250 nM of each
// strand.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/blast_protein")]
public static class BlastProtein
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var hits = Rows(bl.ReadBlast(Repo("data", "phage_blastn.xml")));
        printed.WriteLine("query length hsps best_hit identity aligned covered evalue bits strand");
        foreach (var hsps in hits.GroupBy(h => (string)h["qseqid"]!))
        {
            var best = hsps.MaxBy(h => (double)h["bitscore"]!)!;
            long start = (long)best["sstart"]!, end = (long)best["send"]!, length = (long)best["qlen"]!;
            var covered = 100.0 * ((long)best["qend"]! - (long)best["qstart"]! + 1) / length;
            var subject = ((string)best["sseqid"]!).Split('|')[3];
            printed.WriteLine($"{hsps.Key} {length} {hsps.Count()} {subject}:{Math.Min(start, end)}-{Math.Max(start, end)} "
                + $"{Fixed((double)best["pident"]!, 2)} {best["length"]} {Fixed(covered, 1)} {Sci((double)best["evalue"]!)} "
                + $"{Fixed((double)best["bitscore"]!, 1)} {(start < end ? "+" : "-")}");
        }

        var proteins = new[]
        {
            (Name: "ubiquitin", Seq: "MQIFVKTLTGKTITLEVEPSDTIENVKAKIQDKEGIPPDQQRLIFAGKQLEDGRTLSDYNIQKESTLHLVLRLRGG"),
            (Name: "lysozyme", Seq: "KVFGRCELAAAMKRHGLDNYRGYSLGNWVCAAKFESNFNTQATNRNTDGSTDYGILQINSRWWCNDGRTPGSRNLCNIPC"
                + "SALLSSDITASVNCAKKIVSDGNGMNAWVAWRNRCKGTDVQAWIRGCRL"),
        };
        printed.WriteLine("protein residues daltons pI charge_pH7 gravy instability extinction");
        foreach (var (name, seq) in proteins)
        {
            var p = bl.ProteinProperties(new Protein(seq));
            string Show(string property, int decimals) => Fixed((double)p[property]!, decimals);
            printed.WriteLine($"{name} {p["length"]} {Show("molecular_weight", 1)} {Show("isoelectric_point", 2)} "
                + $"{Show("charge", 2)} {Show("gravy", 3)} {Show("instability_index", 2)} {p["extinction_cystines"]}");
        }

        var primers = new[] { (Name: "M13 forward", Seq: "GTAAAACGACGGCCAGT"), (Name: "M13 reverse", Seq: "CAGGAAACAGCTATGAC") };
        var conditions = new JsonObject
        {
            ["method"] = "nn", ["table"] = "santalucia_2004", ["conc"] = 250, ["template_conc"] = 250,
            ["mg"] = 1.5, ["dntps"] = 0.2,
        };
        printed.WriteLine("primer bases wallace nearest_neighbour");
        foreach (var (name, seq) in primers)
        {
            var wallace = bl.Tm(new Dna(seq), new JsonObject { ["method"] = "wallace" });
            printed.WriteLine($"{name} {seq.Length} {Fixed(wallace, 0)} {Fixed(bl.Tm(new Dna(seq), conditions), 2)}");
        }
        return printed.ToString();
    }
}
