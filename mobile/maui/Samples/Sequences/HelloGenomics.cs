// Ported from dotnet/Sequences/HelloGenomics.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Hello Genomics: the ten steps of the first BioLang tutorial, from C#.
// https://biolang.dev/docs/tutorials/hello-genomics.html
using System.Globalization;
using System.Text.Json.Nodes;
using BioLang;

namespace BioLangSamples.Sequences;

[Sample("sequences/hello_genomics")]
public static class HelloGenomics
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();

        // A value of no fixed kind comes back as JSON; a DNA sequence is {"$dna": "ATG"}.
        string Bases(JsonNode? dna) => (string)dna!["$dna"]!;
        string Fixed(double x, int digits) => x.ToString("F" + digits, CultureInfo.InvariantCulture);
        string Bool(bool b) => b ? "true" : "false";

        // Step 1: a DNA sequence
        var seq = new Dna("ATGCGATCGATCGATCG");
        printed.WriteLine($"sequence {seq}");
        printed.WriteLine($"length {bl.Len(seq)}");
        printed.WriteLine($"type {bl.Type(seq)}");

        // Step 2: base composition and GC content
        var counts = bl.BaseCounts(seq);
        printed.WriteLine($"base_counts A {counts["A"]} C {counts["C"]} G {counts["G"]} T {counts["T"]}");
        var gc = bl.GcContent(seq);
        printed.WriteLine($"gc_content {Fixed(gc, 4)}");
        printed.WriteLine($"at_content {Fixed(1 - gc, 4)}");

        // Step 3: reverse complement, and back again
        var forward = new Dna("ATGCGATCG");
        var revcomp = bl.ReverseComplement(forward);
        printed.WriteLine($"reverse_complement {Bases(revcomp)}");
        printed.WriteLine($"round_trip {Bool(Bases(bl.ReverseComplement(revcomp)) == forward.Seq)}");

        // Step 4: transcription, DNA to RNA
        var rna = bl.Transcribe(forward);
        printed.WriteLine($"transcription {rna}");
        printed.WriteLine($"type {bl.Type(rna)}");

        // Step 5: translation, up to the first stop codon
        var shortProtein = bl.Translate(bl.Transcribe(new Dna("ATGGCTAGCAAATGA")));
        printed.WriteLine($"translation {shortProtein}");
        printed.WriteLine($"type {bl.Type(shortProtein)}");

        // Step 6: slices, counted from 0, the end left out
        printed.WriteLine($"first_five {Bases(bl.Slice(seq, 0, 5))}");
        printed.WriteLine($"rest {Bases(bl.Slice(seq, 5, bl.Len(seq)))}");
        printed.WriteLine($"first_codon {Bases(bl.Slice(seq, 0, 3))}");

        // Step 7: classifying
        gc = bl.GcContent(forward);
        var gcClass = gc > 0.6 ? "high GC" : gc > 0.4 ? "medium GC" : "low GC";
        printed.WriteLine($"class {gcClass}");
        bool StartsWithAtg(Dna s) => Bases(bl.Slice(s, 0, 3)) == "ATG";
        printed.WriteLine($"starts_with_ATG {Bool(StartsWithAtg(forward))}");

        // Step 8: a small report
        var gene = new Dna("ATGGCTAGCAAATTTCCCGGGATCGATCGATCGATGA");
        var protein = bl.Translate(bl.Transcribe(gene));
        var starts = bl.FindMotif(gene, new Dna("ATG"));
        printed.WriteLine($"report length {bl.Len(gene)} bp");
        printed.WriteLine($"report GC {Fixed(bl.GcContent(gene) * 100, 2)}%");
        printed.WriteLine($"report protein {protein} ({bl.Len(protein)} aa)");
        printed.WriteLine($"report ATG sites [{string.Join(", ", starts)}]");
        counts = bl.BaseCounts(gene);
        foreach (var b in new[] { "A", "T", "G", "C" })
            printed.WriteLine($"{b} {new string('#', (int)counts[b]!)} ({counts[b]})");

        // Step 9: joining sequences
        JsonNode? result = new Dna("ATG");
        foreach (var codon in new[] { "GCT", "TAA" })
            result = bl.Concat(result, new Dna(codon));
        printed.WriteLine($"joined {Bases(result)}");

        // Step 10: a function of your own
        string ClassifyGc(Dna s) => bl.GcContent(s) switch
        {
            >= 0.6 => "high",
            >= 0.4 => "medium",
            _ => "low",
        };
        foreach (var letters in new[] { "ATGCCCGGGAAATTT", "GGCGCGCGCGCGCGC", "AAATTTAAATTTAAAT" })
        {
            var s = new Dna(letters);
            printed.WriteLine($"summary length {bl.Len(s)} GC {ClassifyGc(s)} start {Bool(StartsWithAtg(s))}");
        }
        return printed.ToString();
    }
}
