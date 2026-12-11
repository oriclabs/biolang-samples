// Ported from dotnet/Formats/Fastq.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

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

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var path = Repo("data", "reads.fastq");
        var reads = Rows(bl.ReadFastq(path))
            .Select(r => new Read((string)r["id"]!, Letters(r["seq"]), (string)r["quality"]!, (long)r["length"]!))
            .ToList();
        printed.WriteLine($"reads: {reads.Count}");

        var first = reads[0];
        var scores = bl.ParseQual(first.Quality)!.AsArray();
        printed.WriteLine($"{first.Id} length: {first.Length}");
        printed.WriteLine($"{first.Id} first 10 phred: {ListText(scores.Take(10))}");
        printed.WriteLine($"{first.Id} mean={Fixed((double)bl.MeanPhred(first.Quality)!, 4)} min={bl.MinPhred(first.Quality)} max={bl.MaxPhred(first.Quality)}");

        var means = reads.Select(r => (double)bl.MeanPhred(r.Quality)!).ToList();
        printed.WriteLine("mean phred, first 5 reads:");
        for (var i = 0; i < 5; i++) printed.WriteLine($"{reads[i].Id} {Fixed(means[i], 4)}");

        var keptLengths = reads.Select(r => ((string)bl.TrimQuality(r.Quality, 20)!).Length).ToList();
        var removed = reads.Select((r, i) => r.Length - keptLengths[i]).ToList();
        printed.WriteLine("trim: 5-base window mean >= 20, from the 3' end");
        printed.WriteLine($"read005 length {reads[4].Length} -> {keptLengths[4]}");
        printed.WriteLine($"reads trimmed: {removed.Count(n => n > 0)}");
        printed.WriteLine($"reads trimmed to nothing: {keptLengths.Count(n => n == 0)}");
        printed.WriteLine($"bases removed: {removed.Sum()}");

        var passing = reads.Where((r, i) => means[i] >= 25).ToList();
        printed.WriteLine($"filter mean phred >= 25: {passing.Count} of {reads.Count}");
        printed.WriteLine($"passing bases: {passing.Sum(r => r.Length)}");

        // fastq_stats() takes the FASTQ text, not a path.
        var stats = bl.FastqStats(File.ReadAllText(path))!;
        printed.WriteLine($"total_bases: {stats["total_bases"]}");
        printed.WriteLine($"mean_length: {Fixed((double)stats["mean_length"]!, 4)}");
        printed.WriteLine($"mean phred over all bases: {Fixed((double)stats["mean_quality"]!, 4)}");
        printed.WriteLine($"mean of per-read means: {Fixed((double)bl.Mean(Wire.From(means))!, 4)}");
        return printed.ToString();
    }
}
