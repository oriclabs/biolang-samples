// FASTQ quality with the .NET SDK: decode one read's Phred+33 scores, mean
// quality per read, 3' quality trimming, a mean-quality filter and a file
// summary. Trimming keeps a read up to the end of the rightmost 5-base window
// whose mean quality is at least 20; trim_quality() takes the quality string
// and returns the part kept.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/fastq")]
public static class Fastq
{
    record Read(string Id, string Seq, string Quality, long Length);

    public static void Run()
    {
        using var bl = new Session();
        var path = Repo("data", "reads.fastq");
        var reads = Rows(bl.ReadFastq(path))
            .Select(r => new Read((string)r["id"]!, Letters(r["seq"]), (string)r["quality"]!, (long)r["length"]!))
            .ToList();
        Console.WriteLine($"reads: {reads.Count}");

        var first = reads[0];
        var scores = bl.ParseQual(first.Quality)!.AsArray();
        Console.WriteLine($"{first.Id} length: {first.Length}");
        Console.WriteLine($"{first.Id} first 10 phred: {ListText(scores.Take(10))}");
        Console.WriteLine($"{first.Id} mean={Fixed((double)bl.MeanPhred(first.Quality)!, 4)} min={bl.MinPhred(first.Quality)} max={bl.MaxPhred(first.Quality)}");

        var means = reads.Select(r => (double)bl.MeanPhred(r.Quality)!).ToList();
        Console.WriteLine("mean phred, first 5 reads:");
        for (var i = 0; i < 5; i++) Console.WriteLine($"{reads[i].Id} {Fixed(means[i], 4)}");

        var keptLengths = reads.Select(r => ((string)bl.TrimQuality(r.Quality, 20)!).Length).ToList();
        var removed = reads.Select((r, i) => r.Length - keptLengths[i]).ToList();
        Console.WriteLine("trim: 5-base window mean >= 20, from the 3' end");
        Console.WriteLine($"read005 length {reads[4].Length} -> {keptLengths[4]}");
        Console.WriteLine($"reads trimmed: {removed.Count(n => n > 0)}");
        Console.WriteLine($"reads trimmed to nothing: {keptLengths.Count(n => n == 0)}");
        Console.WriteLine($"bases removed: {removed.Sum()}");

        var passing = reads.Where((r, i) => means[i] >= 25).ToList();
        Console.WriteLine($"filter mean phred >= 25: {passing.Count} of {reads.Count}");
        Console.WriteLine($"passing bases: {passing.Sum(r => r.Length)}");

        // fastq_stats() takes the FASTQ text, not a path.
        var stats = bl.FastqStats(File.ReadAllText(path))!;
        Console.WriteLine($"total_bases: {stats["total_bases"]}");
        Console.WriteLine($"mean_length: {Fixed((double)stats["mean_length"]!, 4)}");
        Console.WriteLine($"mean phred over all bases: {Fixed((double)stats["mean_quality"]!, 4)}");
        Console.WriteLine($"mean of per-read means: {Fixed((double)bl.Mean(Wire.From(means))!, 4)}");
    }
}
