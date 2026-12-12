// SAM with the .NET SDK: read a small alignment file, count mapped and
// unmapped records, decode the FLAG bits, filter on MAPQ, and count
// alignments per chromosome.
// aligned_read() makes an AlignedRead from a row of read_sam()'s table. It
// stays in the session: .NET gets a handle, whose "fields" can be read here
// and which goes back to flagstat() as it is.
// As samtools flagstat does, the pair counts are over primary records only.
// SAM POS is 1-based; the BED interval of an alignment is
// [POS - 1, POS - 1 + aligned length).
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/sam")]
public static class Sam
{
    static readonly string[] FlagNames =
    [
        "PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
        "READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY",
    ];

    public static void Run()
    {
        using var bl = new Session();
        var path = Repo("data", "small_alignments.sam");

        // sam_header gives a list of {tag, fields} records.
        var sq = bl.SamHeader(path)
            .Where(h => (string)h!["tag"]! == "SQ")
            .Select(h => $"{h!["fields"]!["SN"]} {h["fields"]!["LN"]}");
        Console.WriteLine($"reference sequences: {string.Join(", ", sq)}");

        var reads = Rows(bl.ReadSam(path)).Select(r => bl.AlignedRead(r)!).ToList();
        var primary = reads.Where(r => Is(r, "is_primary")).ToList();
        var all = bl.Flagstat(Wire.From(reads));
        var pairs = bl.Flagstat(Wire.From(primary));
        Console.WriteLine($"records: {all["total"]}");
        Console.WriteLine($"mapped: {all["mapped"]}");
        Console.WriteLine($"unmapped: {(long)all["total"]! - (long)all["mapped"]!}");
        Console.WriteLine($"primary: {primary.Count}");
        Console.WriteLine($"secondary: {all["secondary"]}");
        Console.WriteLine($"supplementary: {all["supplementary"]}");
        Console.WriteLine($"duplicates: {all["duplicates"]}");
        Console.WriteLine($"qc fail: {reads.Count(r => ((long)r["fields"]!["flag"]! & 512) != 0)}");
        Console.WriteLine($"paired (primary): {pairs["paired"]}");
        Console.WriteLine($"properly paired (primary): {pairs["proper_pair"]}");
        Console.WriteLine($"read1 (primary): {pairs["read1"]}");
        Console.WriteLine($"read2 (primary): {pairs["read2"]}");

        // An unmapped read can carry its mate's RNAME, so count mapped reads only.
        var mapped = reads.Where(r => Is(r, "is_mapped")).Select(r => new Dictionary<string, string> { ["chrom"] = (string)r["fields"]!["rname"]! });
        var perChrom = bl.CountBy(Wire.From(mapped), "chrom")!.AsArray()
            .OrderBy(r => (string)r!["key"]!, StringComparer.Ordinal)
            .Select(r => $"{r!["key"]} {r["count"]}");
        Console.WriteLine($"mapped per chromosome: {string.Join(", ", perChrom)}");
        var good = primary.Where(r => Is(r, "is_mapped") && (long)r["fields"]!["mapq"]! >= 30).ToList();
        Console.WriteLine($"primary mapped, MAPQ >= 30: {good.Count}");
        Console.WriteLine($"primary mapped, MAPQ >= 30, not duplicate: {good.Count(r => !Is(r, "is_duplicate"))}");

        var first = reads[0]["fields"]!;
        var bed = first["interval"]!;
        Console.WriteLine($"{first["qname"]} SAM POS {first["pos"]} CIGAR {first["cigar"]} -> BED {bed["chrom"]}:{bed["start"]}-{bed["end"]}");

        // The FLAG bits, decoded in .NET.
        Console.WriteLine("flags:");
        var flags = reads.Select(r => (long)r["fields"]!["flag"]!).Distinct().Order();
        foreach (var flag in flags)
        {
            var set = Enumerable.Range(0, 12).Where(bit => (flag & (1L << bit)) != 0).Select(bit => FlagNames[bit]);
            Console.WriteLine($"{flag} {string.Join(",", set)}");
        }
    }

    static bool Is(JsonNode read, string field) => (bool)read["fields"]![field]!;
}
