// Ported from dotnet/Stats/Tests.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Hypothesis tests with the .NET SDK on small samples held as double[]:
// Welch and Student t tests and the paired t test; Mann-Whitney (normal
// approximation with tie and continuity correction, and exact); the exact
// Wilcoxon signed-rank test; chi-square goodness of fit and independence
// (2x2 with and without Yates' correction, 2x3); Fisher's exact test;
// p-value adjustment; and some distribution functions (lower tail).
// Options records go in as a JsonObject.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/tests")]
public static class Tests
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        var control = Wire.From(new[] { 5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2 });
        var treated = Wire.From(new[] { 6.2, 6.8, 7.1, 6.9, 7.4, 6.0 });
        var before = Wire.From(new[] { 12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7 });
        var after = Wire.From(new[] { 11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1 });
        var low = Wire.From(new[] { 1.8, 2.4, 3.1, 2.9, 2.2 });
        var high = Wire.From(new[] { 3.5, 2.7, 4.2, 3.9, 4.8, 3.3 });

        using var bl = new Session();
        string F(JsonNode? v, int d = 4) => Fixed((double)v!, d);
        string P(JsonNode? v) => Sci((double)v!);

        var welch = bl.Ttest(control, treated)!;
        printed.WriteLine($"welch_t t={F(welch["statistic"])} df={F(welch["df"])} p={P(welch["p_value"])}");
        var student = bl.Ttest(control, treated, new JsonObject { ["variance"] = "pooled" })!;
        printed.WriteLine($"student_t t={F(student["statistic"])} df={F(student["df"])} p={P(student["p_value"])}");
        var paired = bl.TtestPaired(before, after)!;
        printed.WriteLine($"paired_t t={F(paired["statistic"])} df={F(paired["df"])} p={P(paired["p_value"])}");

        var mwNormal = bl.Wilcoxon(control, treated, new JsonObject { ["method"] = "normal", ["continuity"] = true })!;
        printed.WriteLine($"mann_whitney normal+continuity U={F(mwNormal["u_statistic"], 1)} p={P(mwNormal["p_value"])}");
        var mwExact = bl.Wilcoxon(low, high, new JsonObject { ["method"] = "exact" })!;
        printed.WriteLine($"mann_whitney exact U={F(mwExact["u_statistic"], 1)} p={P(mwExact["p_value"])}");
        var signedRank = bl.WilcoxonPaired(before, after, new JsonObject { ["method"] = "exact" })!;
        printed.WriteLine($"signed_rank exact V={F(signedRank["v_statistic"], 1)} p={P(signedRank["p_value"])}");

        // Goodness of fit: observed counts against expected counts with the same total.
        var gof = bl.ChiSquare(Wire.From(new[] { 18, 55, 27 }), Wire.From(new[] { 25, 50, 25 }))!;
        printed.WriteLine($"chi_square_gof chi2={F(gof["chi2"])} df={gof["df"]} p={P(gof["p_value"])}");
        // Rows: mutation yes / no; columns: responder yes / no.
        var table2 = Wire.From(new[] { new[] { 12, 5 }, new[] { 7, 15 } });
        var yates = bl.ChiSquareContingency(table2)!;
        printed.WriteLine($"chi_square_2x2 yates chi2={F(yates["chi2"])} df={yates["df"]} p={P(yates["p_value"])}");
        var plain = bl.ChiSquareContingency(table2, new JsonObject { ["correct"] = false })!;
        printed.WriteLine($"chi_square_2x2 no_correction chi2={F(plain["chi2"])} df={plain["df"]} p={P(plain["p_value"])}");
        var wide = bl.ChiSquareContingency(Wire.From(new[] { new[] { 12, 5, 9 }, new[] { 7, 15, 4 } }))!;
        printed.WriteLine($"chi_square_2x3 chi2={F(wide["chi2"])} df={wide["df"]} p={P(wide["p_value"])}");

        var fisher = bl.FisherExact(12, 5, 7, 15)!;
        printed.WriteLine($"fisher_exact p={P(fisher["p_value"])} sample_or={F(fisher["odds_ratio"])} conditional_or={F(fisher["conditional_odds_ratio"])}");

        // Adjusted p-values keep the input order.
        var pvalues = Wire.From(new[] { 0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205 });
        foreach (var method in new[] { "bonferroni", "holm", "BH" })
        {
            var adjusted = bl.PAdjust(pvalues, method)!.AsArray().Select(P);
            printed.WriteLine($"p_adjust {method} {ListText(adjusted)}");
        }

        printed.WriteLine($"pnorm(1.5) {F(bl.Pnorm(1.5))} qnorm(0.975) {F(bl.Qnorm(0.975))}");
        printed.WriteLine($"pt(2.1, 9) {F(bl.Pt(2.1, 9))} qt(0.975, 9) {F(bl.Qt(0.975, 9))}");
        printed.WriteLine($"pchisq(5.2, 2) {F(bl.Pchisq(5.2, 2))} qchisq(0.95, 3) {F(bl.Qchisq(0.95, 3))}");
        printed.WriteLine($"pbinom(3, 10, 0.2) {F(bl.Pbinom(3, 10, 0.2))} dbinom(3, 10, 0.2) {F(bl.Dbinom(3, 10, 0.2))}");
        printed.WriteLine($"ppois(2, 4.5) {F(bl.Ppois(2, 4.5))} pf(3.1, 2, 12) {F(bl.Pf(3.1, 2, 12))}");
        return printed.ToString();
    }
}
