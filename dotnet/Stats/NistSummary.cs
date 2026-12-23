// Mean and standard deviation of NIST's NumAcc4: 1001 numbers near ten million
// that differ only in the first decimal. NIST certifies the exact answers.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/numacc4/

using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/nist_summary")]
public static class NistSummary
{
    public static void Run()
    {
        using var bl = new Session();
        var y = bl.Col(bl.ReadCsv(Repo("data", "nist_numacc4.csv")), "y")!;

        Console.WriteLine($"values {y.AsArray().Count}");
        Console.WriteLine($"mean {Fixed((double)bl.Mean(y)!, 4)} NIST 10000000.2");
        Console.WriteLine($"standard deviation {Fixed((double)bl.Stdev(y)!, 8)} NIST 0.1");
    }
}
