// Ported from dotnet/Sequences/Translation.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Translation in detail with the .NET SDK: stopping at the first stop codon,
// translating through stop codons, the six reading frames, codon usage, and
// a TTG start codon.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Sequences;

[Sample("sequences/translation")]
public static class Translation
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var seq = Wire.Dna("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC");
        printed.WriteLine($"sequence {Letters(seq)}");

        // translate() ends at the first stop codon and leaves the stop out.
        printed.WriteLine($"translation_to_stop {Letters(bl.Translate(seq))}");

        // With to_stop off it reads on: a stop codon is written as "*", and the
        // last, incomplete codon is dropped.
        printed.WriteLine($"translation_through_stops {Letters(bl.Translate(seq, new JsonObject { ["to_stop"] = false }))}");

        // Frames +1..+3 on the sequence and -1..-3 on its reverse complement,
        // each translated up to its first stop codon.
        foreach (var frame in bl.SixFrameTranslate(seq)!.AsArray())
            printed.WriteLine($"frame {frame!["frame"]} {Letters(frame["protein"])}");

        // codon_usage() counts the codons of frame +1, stop codons included.
        var usage = bl.CodonUsage(seq)!.AsObject();
        foreach (var (codon, count) in usage.OrderBy(kv => kv.Key, StringComparer.Ordinal))
            printed.WriteLine($"codon {codon} {count}");

        // translate() reads TTG with the standard table as leucine.
        printed.WriteLine($"ttg_start {Letters(bl.Translate(Wire.Dna("TTGAAACTGTAA")))}");
        return printed.ToString();
    }
}
