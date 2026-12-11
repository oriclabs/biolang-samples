// Ported from dotnet/Sequences/Protein.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Protein sequences with the .NET SDK: length, amino acid composition, and
// peptide masses on the integer residue-mass table of cyclopeptide sequencing
// (G 57, A 71, ... W 186). peptide_mass() sums that table; it is not a
// monoisotopic or average molecular weight.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Sequences;

[Sample("sequences/protein")]
public static class Protein
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var prot = Wire.Protein("MQIFVKTLTGKTITLEVEPSDTIENVKAKI");
        printed.WriteLine($"protein {Letters(prot)}");
        printed.WriteLine($"is_protein {Bool(bl.IsProtein(prot))}");
        var n = (long)bl.SeqLen(prot)!;
        printed.WriteLine($"length {n}");

        // Composition: residues present, alphabetically, with count and fraction.
        var composition = bl.Frequencies(bl.Chars(Letters(prot)))!.AsObject();
        foreach (var (aa, count) in composition.OrderBy(kv => kv.Key, StringComparer.Ordinal))
            printed.WriteLine($"composition {aa} {count} {Fixed((double)count! / n, 4)}");

        // The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
        printed.WriteLine($"amino_acid_masses {ListText(bl.AminoAcidMasses()!.AsArray())}");

        printed.WriteLine($"peptide_mass {Letters(prot)} {bl.PeptideMass(prot)}");
        printed.WriteLine($"peptide_mass SKADYEK {bl.PeptideMass(Wire.Protein("SKADYEK"))}");

        // Masses of every contiguous piece of a peptide; the cyclic spectrum
        // adds the pieces that wrap around the end.
        var nqel = Wire.Protein("NQEL");
        printed.WriteLine($"linear_spectrum NQEL {ListText(bl.LinearSpectrum(nqel)!.AsArray())}");
        printed.WriteLine($"cyclic_spectrum NQEL {ListText(bl.CyclicSpectrum(nqel)!.AsArray())}");
        return printed.ToString();
    }
}
