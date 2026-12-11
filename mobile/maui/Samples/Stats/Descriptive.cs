// Ported from dotnet/Stats/Descriptive.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Descriptive statistics with the .NET SDK, on a double[] of log2 expression
// values. Variance and sd divide by n - 1; quantiles are R type 7; mad is
// scaled by 1.4826; the trimmed mean drops 10% from each end; skewness and
// excess kurtosis are the bias-adjusted type 2 estimators.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/descriptive")]
public static class Descriptive
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        double[] values = [7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95];

        using var bl = new Session();
        var x = Wire.From(values);
        string F(JsonNode? v) => Fixed((double)v!, 4);

        printed.WriteLine($"n {values.Length}");
        printed.WriteLine($"mean {F(bl.Mean(x))}");
        printed.WriteLine($"median {F(bl.Median(x))}");
        printed.WriteLine($"sd {F(bl.Stdev(x))}");
        printed.WriteLine($"variance {F(bl.Variance(x))}");
        printed.WriteLine($"min {F(bl.Min(x))} max {F(bl.Max(x))}");
        foreach (var q in new[] { 0.1, 0.25, 0.75, 0.9 })
            printed.WriteLine($"quantile {Fixed(q, 2)} {F(bl.Quantile(x, q))}");
        printed.WriteLine($"iqr {F(bl.Iqr(x))}");
        printed.WriteLine($"mad {F(bl.Mad(x))}");
        printed.WriteLine($"trimmed_mean 0.1 {F(bl.TrimmedMean(x, 0.1))}");
        printed.WriteLine($"skewness {F(bl.Skewness(x))}");
        printed.WriteLine($"kurtosis {F(bl.Kurtosis(x))}");

        // summary collects the usual numbers in one record.
        var s = bl.Summary(x)!;
        printed.WriteLine($"summary count {s["count"]} min {F(s["min"])} median {F(s["median"])} mean {F(s["mean"])} max {F(s["max"])} sd {F(s["sd"])}");
        return printed.ToString();
    }
}
