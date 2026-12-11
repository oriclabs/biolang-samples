// K-mer counts, motif positions, restriction sites and open reading frames
// with the .NET SDK. Positions are 0-based and ends exclusive. BioLang does
// the counting and searching; the program ranks and prints the results.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Sequences;

[Sample("sequences/kmers_motifs")]
public static class KmersMotifs
{
    record KmerCount(string Kmer, long Count);
    record Orf(long Start, long End, string Strand, string Protein);

    public static void Run()
    {
        using var bl = new Session();
        var seq = Wire.Dna("CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG");
        var n = (long)bl.SeqLen(seq)!;
        Console.WriteLine($"length {n}");

        // Every overlapping 3-mer of this strand, counted; top 5 by count, then k-mer.
        var counts = bl.Frequencies(bl.Kmers(seq, 3))!.AsObject();
        var ranked = Ranked(counts.Select(kv => new KmerCount(kv.Key, (long)kv.Value!)));
        Console.WriteLine($"kmers_distinct {ranked.Count}");
        foreach (var r in ranked.Take(5)) Console.WriteLine($"kmer {r.Kmer} {r.Count}");

        // kmer_count() counts canonical k-mers (a k-mer and its reverse
        // complement together), as a table of kmer and count.
        var canonical = Ranked(Rows(bl.KmerCount(seq, 3)).Select(r => new KmerCount((string)r["kmer"]!, (long)r["count"]!)));
        Console.WriteLine($"canonical_distinct {canonical.Count}");
        foreach (var r in canonical.Take(5)) Console.WriteLine($"canonical {r.Kmer} {r.Count}");

        // Overlapping matches on this strand only; motif_find() reads IUPAC codes.
        Console.WriteLine($"motif GATC {ListText(bl.FindMotif(seq, "GATC")!.AsArray())}");
        var iupac = bl.MotifFind(seq, "CTGNAA")!.AsArray().Select(m => m!["start"]);
        Console.WriteLine($"motif CTGNAA {ListText(iupac)}");

        // Where each recognition site starts.
        foreach (var enzyme in new[] { "EcoRI", "BamHI" })
        {
            var sites = bl.RestrictionSites(seq, enzyme)!.AsArray();
            Console.WriteLine($"restriction {enzyme} {sites[0]!["site"]} {ListText(sites.Select(s => s!["pos"]))}");
        }

        // ORFs of at least 30 nt, ATG to the first in-frame stop. find_orfs()
        // reads the strand it is given, so the reverse strand is its reverse
        // complement, mapped back to forward coordinates.
        var forward = bl.FindOrfs(seq, 30)!.AsArray()
            .Select(o => new Orf((long)o!["start"]!, (long)o["end"]!, "+", Letters(o["protein"])));
        var reverse = bl.FindOrfs(bl.ReverseComplement(seq), 30)!.AsArray()
            .Select(o => new Orf(n - (long)o!["end"]!, n - (long)o["start"]!, "-", Letters(o["protein"])));
        foreach (var o in forward.Concat(reverse).OrderBy(o => o.Start).ThenBy(o => o.Strand, StringComparer.Ordinal))
            Console.WriteLine($"orf {o.Strand} {o.Start} {o.End} {o.Protein}");
    }

    static List<KmerCount> Ranked(IEnumerable<KmerCount> counts) =>
        counts.OrderByDescending(r => r.Count).ThenBy(r => r.Kmer, StringComparer.Ordinal).ToList();
}
