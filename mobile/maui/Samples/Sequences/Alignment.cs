// Ported from dotnet/Sequences/Alignment.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Pairwise alignment with the .NET SDK: global and local, linear and affine
// gap costs, a protein alignment on BLOSUM62, and the edit and Hamming
// distances. align(a, b, mode, match, mismatch, gap, gap_open, matrix): a gap
// of length L scores gap_open + L * gap; gap_open = 0 is a linear gap cost.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Sequences;

[Sample("sequences/alignment")]
public static class Alignment
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var a = Wire.Dna("ACACGTCAGCACGA");
        var b = Wire.Dna("AACGTCATGCCTA");

        // match 1, mismatch -1, every gap position -2
        Show("global_linear", bl.Align(a, b, "global", 1, -1, -2, 0));
        // match 1, mismatch -1, a gap costs 4 to open plus 1 per position
        Show("global_affine", bl.Align(a, b, "global", 1, -1, -1, -4));
        // match 2, mismatch -1, every gap position -3
        Show("local_linear", bl.Align(a, b, "local", 2, -1, -3, 0));
        // BLOSUM62 scores the residue pairs; a gap costs 9 to open plus 1 per
        // position. match and mismatch are unused here.
        Show("local_blosum62", bl.Align(Wire.Protein("HEAGAWGHEE"), Wire.Protein("PAWHEAE"), "local", 0, 0, -1, -9, "blosum62"));

        printed.WriteLine($"edit_distance {bl.EditDistance(a, b)}");
        printed.WriteLine($"hamming_distance GATTACA GACTATA {bl.HammingDistance(Wire.Dna("GATTACA"), Wire.Dna("GACTATA"))}");
        return printed.ToString();
    }

    static void Show(string label, JsonNode? al)
    {
        printed.WriteLine($"{label} score {al!["score"]}");
        printed.WriteLine($"{label} a {al["aligned_a"]}");
        printed.WriteLine($"{label} b {al["aligned_b"]}");
    }
}
