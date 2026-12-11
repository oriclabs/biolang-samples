// Ported from dotnet/Formats/Sam.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// SAM with the .NET SDK: read a small alignment file, count mapped and
// unmapped records, decode the FLAG bits, filter on MAPQ, and count
// alignments per chromosome.
// read_sam() gives a plain table, which .NET can hold; flagstat() and the
// is_mapped / is_primary / interval fields need AlignedRead values, which
// have no wire form. So the table goes back into the session with Set, the
// AlignedRead steps run there with Eval, and plain values come out.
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

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var path = Repo("data", "small_alignments.sam");
        JsonNode? Eval(string code) => bl.Eval(code).ValueOrThrow();

        // sam_header gives a list of records, though its metadata says Table, so
        // the typed SamHeader method refuses the result; Call returns it as it is.
        var sq = bl.Call("sam_header", path).ValueOrThrow()!.AsArray()
            .Where(h => (string)h!["tag"]! == "SQ")
            .Select(h => $"{h!["fields"]!["SN"]} {h["fields"]!["LN"]}");
        printed.WriteLine($"reference sequences: {string.Join(", ", sq)}");

        var records = bl.ReadSam(path);
        bl.Set("records", records).ValueOrThrow();
        Eval("let reads = records |> map(|r| aligned_read(r))");
        Eval("let primary = reads |> filter(|r| r.is_primary)");
        var all = Eval("flagstat(reads)")!;
        var pairs = Eval("flagstat(primary)")!;
        printed.WriteLine($"records: {all["total"]}");
        printed.WriteLine($"mapped: {all["mapped"]}");
        printed.WriteLine($"unmapped: {(long)all["total"]! - (long)all["mapped"]!}");
        printed.WriteLine($"primary: {Eval("len(primary)")}");
        printed.WriteLine($"secondary: {all["secondary"]}");
        printed.WriteLine($"supplementary: {all["supplementary"]}");
        printed.WriteLine($"duplicates: {all["duplicates"]}");
        printed.WriteLine($"qc fail: {Eval("reads |> filter(|r| (r.flag & 512) != 0) |> len()")}");
        printed.WriteLine($"paired (primary): {pairs["paired"]}");
        printed.WriteLine($"properly paired (primary): {pairs["proper_pair"]}");
        printed.WriteLine($"read1 (primary): {pairs["read1"]}");
        printed.WriteLine($"read2 (primary): {pairs["read2"]}");

        // An unmapped read can carry its mate's RNAME, so count mapped reads only.
        var mapped = Eval("reads |> filter(|r| r.is_mapped) |> map(|r| {chrom: r.rname}) |> table()");
        var perChrom = bl.CountBy(mapped, "chrom")!.AsArray()
            .OrderBy(r => (string)r!["key"]!, StringComparer.Ordinal)
            .Select(r => $"{r!["key"]} {r["count"]}");
        printed.WriteLine($"mapped per chromosome: {string.Join(", ", perChrom)}");
        Eval("let good = primary |> filter(|r| r.is_mapped && r.mapq >= 30)");
        printed.WriteLine($"primary mapped, MAPQ >= 30: {Eval("len(good)")}");
        printed.WriteLine($"primary mapped, MAPQ >= 30, not duplicate: {Eval("good |> filter(|r| !r.is_duplicate) |> len()")}");

        var first = Eval("""
            let r = reads[0]
            {qname: r.qname, pos: r.pos, cigar: r.cigar, chrom: r.interval.chrom, start: r.interval.start, end: r.interval.end}
            """)!;
        printed.WriteLine($"{first["qname"]} SAM POS {first["pos"]} CIGAR {first["cigar"]} -> BED {first["chrom"]}:{first["start"]}-{first["end"]}");

        // The FLAG bits, decoded in .NET from the plain table.
        printed.WriteLine("flags:");
        var flags = Rows(records).Select(r => (long)r["flag"]!).Distinct().Order();
        foreach (var flag in flags)
        {
            var set = Enumerable.Range(0, 12).Where(bit => (flag & (1L << bit)) != 0).Select(bit => FlagNames[bit]);
            printed.WriteLine($"{flag} {string.Join(",", set)}");
        }
        return printed.ToString();
    }
}
