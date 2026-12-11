// Ported from dotnet/Core/Streams.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Streams with the .NET SDK: read a FASTQ file record by record instead of
// loading it. fastq() returns a lazy stream, which has no wire form: it stays
// in the session, and each step that pulls records runs there with Eval.
// Only the results (ids, batch summaries, totals) come out to .NET.
// Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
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
        bl.Set("path", Repo("data", "many_reads.fastq")).ValueOrThrow();
        JsonNode? Eval(string code) => bl.Eval(code).ValueOrThrow();

        // Take a few records; the stream remembers where it stopped.
        Eval("let reads = fastq(path)");
        printed.WriteLine($"first 3 {ListText(Eval("stream_take(reads, 3) |> map(|r| r.id)")!.AsArray())}");
        printed.WriteLine($"next 2 {ListText(Eval("stream_take(reads, 2) |> map(|r| r.id)")!.AsArray())}");

        // The last two reads: skip past the rest without keeping them.
        var last = Eval("fastq(path) |> stream_skip(19998) |> stream_take(2) |> map(|r| r.id)")!.AsArray();
        printed.WriteLine($"last 2 {ListText(last)}");

        // Batches of 5000 reads, one batch in memory at a time.
        var batches = Eval("""
            stream_batch(fastq(path), 5000, |batch| {
                reads: len(batch),
                quality: batch |> map(|r| mean_phred(r.quality)) |> mean(),
                gc: batch |> map(|r| gc_content(r.seq)) |> mean()
            })
            """)!.AsArray();
        for (var i = 0; i < batches.Count; i++)
        {
            var b = batches[i]!;
            printed.WriteLine($"batch {i + 1} reads {b["reads"]} mean_quality {Fixed((double)b["quality"]!, 4)} mean_gc {Fixed((double)b["gc"]!, 4)}");
        }

        // One pass over the whole file, keeping running totals only.
        var totals = Eval("""
            fastq(path) |> reduce({reads: 0, bases: 0, quality: 0.0, gc: 0.0, good: 0}, |t, r| {
                let q = mean_phred(r.quality)
                {
                    reads: t.reads + 1,
                    bases: t.bases + r.length,
                    quality: t.quality + q,
                    gc: t.gc + gc_content(r.seq),
                    good: t.good + if q >= 32.0 { 1 } else { 0 }
                }
            })
            """)!;
        var reads = (long)totals["reads"]!;
        printed.WriteLine($"total reads {reads} bases {totals["bases"]}");
        printed.WriteLine($"mean_quality {Fixed((double)totals["quality"]! / reads, 4)} mean_gc {Fixed((double)totals["gc"]! / reads, 4)}");
        printed.WriteLine($"reads with mean quality >= 32: {totals["good"]}");
        return printed.ToString();
    }
}
