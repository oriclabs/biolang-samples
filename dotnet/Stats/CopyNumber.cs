// Where does a chromosome's copy number change? Log2 ratios of tumour to
// normal, cut into segments by circular binary segmentation.
using System.Globalization;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/copy_number")]
public static class CopyNumber
{
    public static void Run()
    {
        using var bl = new Session();
        var ratios = File.ReadLines(Repo("data", "log2_ratios.txt"))
            .Select(line => double.Parse(line, CultureInfo.InvariantCulture)).ToArray();
        Console.WriteLine($"{ratios.Length} bins");
        var segments = bl.CbsSegment(Wire.From(ratios));
        foreach (var s in Rows(bl.CnCall(segments, 2)))
            Console.WriteLine($"bins {(int)s["start"]! + 1} to {s["end"]}: mean {Fixed((double)s["mean_ratio"]!, 3)}, copies {s["copy_number"]}");
    }
}
