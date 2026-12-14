// How long did leukaemia stay away? Weeks in remission of 42 children, half on
// 6-mercaptopurine and half on a placebo (Freireich et al. 1963, Blood 21:699).
// An event of 0 means that the child was still in remission when last seen.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/survival")]
public static class Survival
{
    public static void Run()
    {
        int[] drugWeeks = [6, 6, 6, 6, 7, 9, 10, 10, 11, 13, 16, 17, 19, 20, 22, 23, 25, 32, 32, 34, 35];
        int[] drugEvents = [1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0];
        int[] placeboWeeks = [1, 1, 2, 2, 3, 4, 4, 5, 5, 8, 8, 8, 8, 11, 11, 12, 12, 15, 17, 22, 23];
        var placeboEvents = placeboWeeks.Select(_ => 1).ToArray();

        using var bl = new Session();

        // The share still in remission after each relapse on the drug.
        var k = bl.KaplanMeier(Wire.From(drugWeeks), Wire.From(drugEvents))!;
        for (var i = 0; i < k["times"]!.AsArray().Count; i++)
            Console.WriteLine($"week {Fixed((double)k["times"]![i]!, 0)}: {Fixed((double)k["survival"]![i]!, 4)} of {k["at_risk"]![i]}");

        // Are the two curves the same?
        var test = bl.LogRankTest(Wire.From(drugWeeks), Wire.From(drugEvents), Wire.From(placeboWeeks), Wire.From(placeboEvents));
        Console.WriteLine($"log-rank chi2={Fixed((double)test["chi2"]!, 4)} p={Sci((double)test["p_value"]!)}");

        // By how much does the drug lower the risk? Many relapses fall in the
        // same week, so how ties are treated matters.
        int[] weeks = [.. drugWeeks, .. placeboWeeks];
        int[] events = [.. drugEvents, .. placeboEvents];
        int[] onDrug = [.. drugWeeks.Select(_ => 1), .. placeboWeeks.Select(_ => 0)];
        foreach (var ties in new[] { "efron", "breslow" })
        {
            var cox = bl.CoxPh(Wire.From(weeks), Wire.From(events), Wire.From(onDrug), new JsonObject { ["ties"] = ties });
            double First(string field) => (double)cox[field]![0]!;
            Console.WriteLine($"{ties} hazard ratio {Fixed(First("hazard_ratios"), 4)} ({Fixed(First("hazard_ratio_lower"), 4)} to {Fixed(First("hazard_ratio_upper"), 4)}) "
                + $"p={Sci(First("pvalues"))} concordance {Fixed((double)cox["concordance"]!, 4)}");
        }
    }
}
