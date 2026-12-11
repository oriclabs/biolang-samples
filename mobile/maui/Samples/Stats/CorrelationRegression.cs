// Ported from dotnet/Stats/CorrelationRegression.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Correlation and linear regression with the .NET SDK on ten samples held as
// double[]: response against dose, with patient age as a second predictor.
// Pearson's p-value is the t test on n - 2 degrees of freedom, computed here
// from cor() and pt(); Spearman's and Kendall's p-values are BioLang's
// large-sample approximations.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/correlation_regression")]
public static class CorrelationRegression
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        double[] dose = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0];
        double[] age = [34.0, 51.0, 29.0, 62.0, 45.0, 38.0, 57.0, 41.0, 66.0, 49.0];
        double[] response = [2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9];
        var n = dose.Length;

        using var bl = new Session();
        string F(JsonNode? v) => Fixed((double)v!, 4);
        string P(JsonNode? v) => Sci((double)v!);

        // cor gives the coefficient; its test statistic is r * sqrt((n - 2) / (1 - r^2)).
        var r = (double)bl.Cor(Wire.From(dose), Wire.From(response))!;
        var t = r * Math.Sqrt((n - 2) / (1 - r * r));
        var pPearson = 2 * (double)bl.Pt(-Math.Abs(t), n - 2)!;
        printed.WriteLine($"pearson r={Fixed(r, 4)} t={Fixed(t, 4)} p={Sci(pPearson)}");

        var rho = bl.Spearman(Wire.From(dose), Wire.From(response))!;
        printed.WriteLine($"spearman rho={F(rho["coefficient"])} p={P(rho["p_value"])}");
        var tau = bl.Kendall(Wire.From(dose), Wire.From(response))!;
        printed.WriteLine($"kendall tau={F(tau["coefficient"])} p={P(tau["p_value"])}");
        printed.WriteLine($"pearson age r={F(bl.Cor(Wire.From(age), Wire.From(response)))}");

        // Simple linear regression: lm(x, y).
        var fit = bl.Lm(Wire.From(dose), Wire.From(response))!;
        printed.WriteLine($"lm response ~ dose slope={F(fit["slope"])} intercept={F(fit["intercept"])} r2={F(fit["r_squared"])} se_slope={F(fit["std_error"])} p_slope={P(fit["p_value"])}");

        // Multiple regression: a formula over a table, coefficients in formula order.
        var samples = Wire.Table(["dose", "age", "response"],
            Enumerable.Range(0, n).Select(i => new JsonNode?[] { dose[i], age[i], response[i] }).ToArray());
        var multi = bl.Lm("response ~ dose + age", samples)!;
        string[] terms = ["(Intercept)", "dose", "age"];
        for (var i = 0; i < terms.Length; i++)
            printed.WriteLine($"lm response ~ dose + age {terms[i]} estimate={F(multi["coefficients"]![i])} se={F(multi["std_errors"]![i])} p={P(multi["p_values"]![i])}");
        printed.WriteLine($"lm response ~ dose + age r2={F(multi["r_squared"])} adj_r2={F(multi["adj_r_squared"])} F={F(multi["f_statistic"])} p={P(multi["f_p_value"])}");
        return printed.ToString();
    }
}
