// Sequencing reads that were placed on a genome, from a BAM and a CRAM file,
// and how many reads lie over each base, from a bigWig file.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/alignment_files")]
public static class AlignmentFiles
{
    public static void Run()
    {
        using var bl = new Session();

        void Describe(string name, Table table)
        {
            var reads = Rows(table);
            Console.WriteLine($"{name}: {reads.Count} reads");
            foreach (var chrom in new[] { "chr1", "chr2" })
            {
                // 16 in the flag: the read is on the other strand.
                var here = reads.Where(r => (string)r["rname"]! == chrom).ToList();
                var reverse = here.Count(r => ((int)r["flag"]! & 16) != 0);
                var quality = (double)bl.Mean(Wire.From(here.Select(r => (int)r["mapq"]!)))!;
                Console.WriteLine($"{chrom} {here.Count} reads, {reverse} on the reverse strand, mean quality {Fixed(quality, 3)}");
            }
            foreach (var r in reads.Take(3))
                Console.WriteLine($"{r["qname"]} {r["flag"]} {r["rname"]}:{r["pos"]} {r["mapq"]} {r["cigar"]} {r["seq"]} {r["qual"]}");
        }

        Describe("BAM", bl.ReadBam(Repo("data", "small_reads.bam")));
        // CRAM files are smaller, as they leave out what the genome already says.
        Describe("CRAM", bl.ReadCram(Repo("data", "small_reads.cram"),
            new JsonObject { ["reference"] = Repo("data", "small_reference.fa") }));

        // Only the reads over a place: the index says where in the file they are.
        var over = bl.ReadBam(Repo("data", "small_reads.bam"), "chr1:1500-1520");
        Console.WriteLine("over chr1:1500-1520 " + string.Join(" ", over.Column<string>("qname")));

        // Each step is a stretch of bases with as many reads. The first and the
        // last one reach over the ends of the region.
        var steps = bl.ReadBigwig(Repo("data", "small_coverage.bw"), "chr1:1501-1600");
        var bases = Rows(steps).Sum(s => (Math.Min((int)s["end"]!, 1600) - Math.Max((int)s["start"]!, 1500)) * (double)s["value"]!);
        Console.WriteLine($"coverage of chr1:1501-1600 {Fixed(bases / 100, 2)}, at most {Fixed(steps.Column<double>("value").Max(), 0)}");
    }
}
