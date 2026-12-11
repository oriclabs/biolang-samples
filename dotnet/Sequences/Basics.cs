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
    public static void Run()
    {
        using var bl = new Session();
        var seq = Wire.Dna("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG");
        Console.WriteLine($"sequence {Letters(seq)}");
        Console.WriteLine($"length {bl.SeqLen(seq)}");
        Console.WriteLine($"valid {Bool(bl.ValidateSeq(seq))}");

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
        Console.WriteLine($"invalid ACGTX: {verdict}");

        var counts = bl.BaseCounts(seq)!;
        Console.WriteLine($"base_counts A {counts["A"]} C {counts["C"]} G {counts["G"]} T {counts["T"]}");
        Console.WriteLine($"gc_content {Fixed((double)bl.GcContent(seq)!, 4)}");

        // N has no known GC state, so gc_content() leaves it out of the denominator.
        Console.WriteLine($"gc_content GATTACANNGC {Fixed((double)bl.GcContent(Wire.Dna("GATTACANNGC"))!, 4)}");

        Console.WriteLine($"complement {Letters(bl.Complement(seq))}");
        Console.WriteLine($"reverse_complement {Letters(bl.ReverseComplement(seq))}");
        Console.WriteLine($"transcription {Letters(bl.Transcribe(seq))}");
        // translate() stops at the first stop codon and leaves the stop out.
        Console.WriteLine($"translation {Letters(bl.Translate(seq))}");
    }
}
