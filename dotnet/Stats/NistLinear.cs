// Linear regression of NIST's Longley data: employment in the United States from
// 1947 to 1962, explained by six measurements that rise and fall together.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/longley/

using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/nist_linear")]
public static class NistLinear
{
    public static void Run()
    {
        using var bl = new Session();
        string F(JsonNode? x, int decimals = 6) => Fixed((double)x!, decimals);

        var data = bl.ReadCsv(Repo("data", "nist_longley.csv"));
        var fit = bl.Lm("employed ~ deflator + gnp + unemployed + armed_forces + population + year", data)!;

        string[] terms = ["(Intercept)", "deflator", "gnp", "unemployed", "armed_forces", "population", "year"];
        double[] estimates = [
            -3482258.63459582, 15.0618722713733, -0.0358191792925910, -2.02022980381683,
            -1.03322686717359, -0.0511041056535807, 1829.15146461355
        ];
        double[] errors = [
            890420.383607373, 84.9149257747669, 0.0334910077722432, 0.488399681651699,
            0.214274163161675, 0.226073200069370, 455.478499142212
        ];
        for (var i = 0; i < terms.Length; i++)
        {
            var estimate = $"{F(fit["coefficients"]![i])} NIST {Fixed(estimates[i], 6)}";
            Console.WriteLine($"{terms[i]} {estimate} error {F(fit["std_errors"]![i])} NIST {Fixed(errors[i], 6)}");
        }
        Console.WriteLine($"R squared {F(fit["r_squared"], 10)} NIST 0.995479004577296");
        Console.WriteLine($"F {F(fit["f_statistic"])} NIST 330.285339234588");
    }
}
