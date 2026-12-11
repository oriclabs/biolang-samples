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
    public static void Run()
    {
        double[] values = [7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95];

        using var bl = new Session();
        var x = Wire.From(values);
        string F(JsonNode? v) => Fixed((double)v!, 4);

        Console.WriteLine($"n {values.Length}");
        Console.WriteLine($"mean {F(bl.Mean(x))}");
        Console.WriteLine($"median {F(bl.Median(x))}");
        Console.WriteLine($"sd {F(bl.Stdev(x))}");
        Console.WriteLine($"variance {F(bl.Variance(x))}");
        Console.WriteLine($"min {F(bl.Min(x))} max {F(bl.Max(x))}");
        foreach (var q in new[] { 0.1, 0.25, 0.75, 0.9 })
            Console.WriteLine($"quantile {Fixed(q, 2)} {F(bl.Quantile(x, q))}");
        Console.WriteLine($"iqr {F(bl.Iqr(x))}");
        Console.WriteLine($"mad {F(bl.Mad(x))}");
        Console.WriteLine($"trimmed_mean 0.1 {F(bl.TrimmedMean(x, 0.1))}");
        Console.WriteLine($"skewness {F(bl.Skewness(x))}");
        Console.WriteLine($"kurtosis {F(bl.Kurtosis(x))}");

        // summary collects the usual numbers in one record.
        var s = bl.Summary(x)!;
        Console.WriteLine($"summary count {s["count"]} min {F(s["min"])} median {F(s["median"])} mean {F(s["mean"])} max {F(s["max"])} sd {F(s["sd"])}");
    }
}
