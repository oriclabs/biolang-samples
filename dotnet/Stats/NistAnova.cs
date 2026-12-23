// One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
// measured five times on each of five instruments. Do the instruments agree?
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/

using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/nist_anova")]
public static class NistAnova
{
    public static void Run()
    {
        using var bl = new Session();
        string F(JsonNode? x, int decimals) => Fixed((double)x!, decimals);

        var data = bl.ReadCsv(Repo("data", "nist_sirstv.csv"));
        string[] instruments = ["instrument1", "instrument2", "instrument3", "instrument4", "instrument5"];
        var result = bl.Anova(new JsonArray([.. instruments.Select(name => bl.Col(data, name)?.DeepClone())]))!;

        Console.WriteLine($"degrees of freedom {F(result["df_between"], 0)} and {F(result["df_within"], 0)} NIST 4 and 20");
        Console.WriteLine($"sum of squares between {F(result["ss_between"], 10)} NIST 0.0511462616");
        Console.WriteLine($"sum of squares within {F(result["ss_within"], 10)} NIST 0.21663656");
        Console.WriteLine($"F {F(result["f_statistic"], 8)} NIST 1.18046237440255");
        Console.WriteLine($"R squared {F(result["eta_squared"], 8)} NIST 0.190999039051129");
        // NIST gives no p-value. A large one means the instruments agree.
        Console.WriteLine($"p {F(result["p_value"], 4)}");
    }
}
