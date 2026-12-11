// Ported from dotnet/Sequences/Basics.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Sequence basics with the .NET SDK: validation, length, base counts, GC
// content, complement, reverse complement, transcription and translation.
// Each builtin is a method of Session; a DNA sequence goes in as Wire.Dna and
// comes back as {"$dna": "..."}, which Letters() reads.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Sequences;

[Sample("sequences/basics")]
public static class Basics
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var seq = Wire.Dna("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG");
        printed.WriteLine($"sequence {Letters(seq)}");
        printed.WriteLine($"length {bl.SeqLen(seq)}");
        printed.WriteLine($"valid {Bool(bl.ValidateSeq(seq))}");

        // dna() checks every letter against the IUPAC DNA codes; a failed
        // call throws a BioLangException.
        string verdict;
        try
        {
            bl.Dna("ACGTX");
            verdict = "accepted";
        }
        catch (BioLangException)
        {
            verdict = "rejected";
        }
        printed.WriteLine($"invalid ACGTX: {verdict}");

        var counts = bl.BaseCounts(seq)!;
        printed.WriteLine($"base_counts A {counts["A"]} C {counts["C"]} G {counts["G"]} T {counts["T"]}");
        printed.WriteLine($"gc_content {Fixed((double)bl.GcContent(seq)!, 4)}");

        // N has no known GC state, so gc_content() leaves it out of the denominator.
        printed.WriteLine($"gc_content GATTACANNGC {Fixed((double)bl.GcContent(Wire.Dna("GATTACANNGC"))!, 4)}");

        printed.WriteLine($"complement {Letters(bl.Complement(seq))}");
        printed.WriteLine($"reverse_complement {Letters(bl.ReverseComplement(seq))}");
        printed.WriteLine($"transcription {Letters(bl.Transcribe(seq))}");
        // translate() stops at the first stop codon and leaves the stop out.
        printed.WriteLine($"translation {Letters(bl.Translate(seq))}");
        return printed.ToString();
    }
}
