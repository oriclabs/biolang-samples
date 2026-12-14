// Two questions about genotypes: are they in Hardy-Weinberg proportions, and
// how far apart are two populations?
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/populations")]
public static class Populations
{
    public static void Run()
    {
        using var bl = new Session();

        // People with two, one and no reference alleles, at three places.
        (string Name, int Aa, int Ab, int Bb)[] places = [("rs1", 298, 489, 213), ("rs2", 1469, 138, 5), ("rs3", 120, 60, 20)];
        foreach (var (name, aa, ab, bb) in places)
        {
            var t = Rows(bl.HweTest(aa, ab, bb))[0];
            string F(string column, int decimals) => Fixed((double)t[column]!, decimals);
            Console.WriteLine($"{name} p={F("p_ref", 4)} expected {F("expected_aa", 2)} {F("expected_ab", 2)} {F("expected_bb", 2)} chi2={F("chi2", 4)} pvalue={Sci((double)t["pvalue"]!)}");
        }

        // Reference alleles and all alleles at five places, in each population.
        var north = Wire.From(new int[][] { [10, 40], [25, 40], [38, 40], [3, 40], [20, 38] });
        var south = Wire.From(new int[][] { [22, 36], [24, 36], [30, 36], [9, 34], [18, 36] });
        Console.WriteLine($"fst {Fixed(bl.FstWeirCockerham(north, south), 6)}");
        Console.WriteLine($"fst with itself {Fixed(bl.FstWeirCockerham(north, north), 6)}");
    }
}
