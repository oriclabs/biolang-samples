// Ported from dotnet/Core/Streams.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Streams with the .NET SDK: read a FASTQ file record by record instead of
// loading it. fastq() returns a lazy stream, which stays in the session: .NET
// gets a handle to it and pulls records with StreamTake. Each step reads only
// the records it needs.
// Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
// The single pass at the end is about twice as fast in BioLang code: see
// "SDK methods or BioLang code?" in the README, and core/biolang_code.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Core;

[Sample("core/streams")]
public static class Streams
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var path = Repo("data", "many_reads.fastq");

        // Take a few records; the stream remembers where it stopped.
        var reads = bl.Fastq(path);
        printed.WriteLine($"first 3 {Ids(bl.StreamTake(reads, 3))}");
        printed.WriteLine($"next 2 {Ids(bl.StreamTake(reads, 2))}");

        // The last two reads: skip past the rest without keeping them.
        printed.WriteLine($"last 2 {Ids(bl.StreamTake(bl.StreamSkip(bl.Fastq(path), 19998), 2))}");

        // One pass over the whole file in batches of 5000 reads, one batch in memory
        // at a time. qc_report() takes a whole batch in one call; the running totals,
        // and the mean Phred score of each read (a character's code less 33), are
        // worked out here.
        var stream = bl.Fastq(path);
        long number = 0, count = 0, bases = 0, good = 0;
        double quality = 0, gc = 0;
        for (var batch = bl.StreamTake(stream, 5000); batch.Count > 0; batch = bl.StreamTake(stream, 5000))
        {
            var qc = bl.QcReport(batch);
            printed.WriteLine($"batch {++number} reads {batch.Count} mean_quality {Fixed((double)qc["mean_quality"]!, 4)} mean_gc {Fixed((double)qc["gc_mean"]!, 4)}");
            count += batch.Count;
            bases += (long)qc["total_bases"]!;
            quality += (double)qc["mean_quality"]! * batch.Count;
            gc += (double)qc["gc_mean"]! * batch.Count;
            good += batch.Count(r => ((string)r!["quality"]!).Average(c => c - 33) >= 32.0);
        }
        printed.WriteLine($"total reads {count} bases {bases}");
        printed.WriteLine($"mean_quality {Fixed(quality / count, 4)} mean_gc {Fixed(gc / count, 4)}");
        printed.WriteLine($"reads with mean quality >= 32: {good}");
        return printed.ToString();
    }

    static string Ids(JsonArray records) => ListText(records.Select(r => r!["id"]));
}
