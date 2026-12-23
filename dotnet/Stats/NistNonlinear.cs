// Nonlinear regression of NIST's Misra1a: fits y = b1 * (1 - exp(-b2 * x)) from
// the two starting points NIST gives, one far from the answer and one near it.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/misra1a/

using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/nist_nonlinear")]
public static class NistNonlinear
{
    public static void Run()
    {
        using var bl = new Session();
        string F(JsonNode? x, int decimals) => Fixed((double)x!, decimals);

        var data = bl.ReadCsv(Repo("data", "nist_misra1a.csv"));
        var x = bl.Col(data, "x");
        var y = bl.Col(data, "y");
        // The model is written in BioLang: the engine calls it for every point.
        var model = bl.Eval("|x, b| b[0] * (1 - exp(-b[1] * x))").ValueOrThrow();

        double[][] starts = [[500, 0.0001], [250, 0.0005]];
        foreach (var start in starts)
        {
            var fit = bl.Nls(x, y, model, Wire.From(start))!;
            Console.WriteLine($"start {Fixed(start[0], 0)} {Fixed(start[1], 4)}");
            Console.WriteLine($"b1 {F(fit["params"]![0], 4)} NIST 238.94212918");
            Console.WriteLine($"b2 {F(fit["params"]![1], 10)} NIST 0.00055015643181");
            Console.WriteLine($"b1 error {F(fit["std_errors"]![0], 6)} NIST 2.7070075241");
            Console.WriteLine($"b2 error {F(fit["std_errors"]![1], 12)} NIST 0.0000072668688436");
            Console.WriteLine($"sum of squares {F(fit["rss"], 8)} NIST 0.12455138894");
        }
    }
}
