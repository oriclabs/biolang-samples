// Ported from dotnet/Visualization/Plots.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// A histogram, box plots, a scatter plot with a fitted line, and a heatmap,
// with the .NET SDK. The plot builtins return SVG text, which save_svg()
// writes to out/dotnet/visualization/; what is printed is the data each
// picture shows, so it can be compared with other languages.
//   histogram: breaks 60, 65, ..., 100; bins are [left, right), except the
//              last, which also holds 100.
//   box plot:  type 7 quartiles, whiskers at the most extreme values within
//              1.5 IQR of the box, outliers beyond.
//   scatter:   least-squares line, response ~ dose.
//   heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Visualization;

[Sample("visualization/plots")]
public static class Plots
{
    record Point(string Group, double Dose, double Response);

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var output = Repo("out", "dotnet", "visualization");
        Directory.CreateDirectory(output);

        // Histogram of read lengths.
        var lengths = Wire.From(Rows(bl.ReadFastq(Repo("data", "reads.fastq"))).Select(r => (long)r["length"]!).ToList());
        var breaks = Wire.From(Enumerable.Range(0, 9).Select(i => 60 + 5 * i).ToList());
        var hist = bl.HistogramData(lengths, new JsonObject { ["breaks"] = breaks, ["closed"] = "left" })!;
        printed.WriteLine($"histogram read length n {hist["n_included"]}");
        // bins, groups and outliers are tables.
        foreach (var b in Rows(hist["bins"]))
            printed.WriteLine($"bin {(long)(double)b["left"]!} {(long)(double)b["right"]!} {b["count"]}");
        bl.SaveSvg(bl.Histogram(lengths, new JsonObject { ["breaks"] = breaks.DeepClone(), ["title"] = "Read length" }), $"{output}/histogram.svg");

        // Box plots of response by group.
        var table = bl.ReadTsv(Repo("data", "plot_points.tsv"));
        var points = Rows(table).Select(r => new Point((string)r["group"]!, (double)r["dose"]!, (double)r["response"]!)).ToList();
        foreach (var g in points.Select(p => p.Group).Distinct().Order(StringComparer.Ordinal))
        {
            var values = Wire.From(points.Where(p => p.Group == g).Select(p => p.Response).ToList());
            var box = bl.BoxplotData(values, new JsonObject { ["method"] = "type7", ["coef"] = 1.5 })!;
            var s = Rows(box["groups"])[0];
            var outliers = Rows(box["outliers"]).Select(o => Fixed((double)o["value"]!, 4));
            printed.WriteLine($"box {g} n {s["n"]} q1 {F(s["q1"])} median {F(s["median"])} q3 {F(s["q3"])} whiskers {F(s["whisker_low"])} {F(s["whisker_high"])} outliers {ListText(outliers)}");
        }
        var layers = new JsonArray(new JsonObject { ["geom"] = "boxplot" });
        bl.SaveSvg(bl.LayeredPlot(table, new JsonObject { ["x"] = "group", ["y"] = "response", ["layers"] = layers }), $"{output}/boxplot.svg");

        // Scatter plot with a least-squares line.
        var dose = Wire.From(points.Select(p => p.Dose).ToList());
        var response = Wire.From(points.Select(p => p.Response).ToList());
        var fit = bl.Lm(dose, response)!;
        printed.WriteLine($"fit response ~ dose slope {F(fit["slope"])} intercept {F(fit["intercept"])} r_squared {F(fit["r_squared"])}");
        var scatterOptions = new JsonObject
        {
            ["fit"] = true, ["title"] = "Response by dose", ["x_label"] = "dose", ["y_label"] = "response", ["note"] = false,
        };
        bl.SaveSvg(bl.StatsRelationshipPlot(dose, response, scatterOptions), $"{output}/scatter.svg");

        // Heatmap of row z-scores of log2(CPM + 1). The CPM step is a reduce
        // with lambdas, run as BioLang code with Eval.
        var counts = bl.ReadTsv(Repo("data", "de_counts.tsv"));
        var samples = bl.Colnames(counts)!.AsArray().Select(c => (string)c!).Where(c => c != "gene").ToList();
        bl.Set("counts", counts).ValueOrThrow();
        bl.Set("samples", Wire.From(samples)).ValueOrThrow();
        var cpm = Rows(bl.Eval("""
            samples |> reduce(counts, |t, s| {
                let total = sum(col(t, s))
                t |> mutate(s, |r| r[s] / total * 1000000.0)
            })
            """).ValueOrThrow());
        var genes = cpm.Select(r => (string)r["gene"]!).ToList();
        var z = cpm.Select(r =>
        {
            var logged = samples.Select(s => (double)bl.Log2((double)r[s]! + 1.0)!).ToList();
            return bl.Normalize(Wire.From(logged), "zscore")!.AsArray().Select(v => (double)v!).ToList();
        }).ToList();
        printed.WriteLine("heatmap " + string.Join(" ", samples));
        for (var i = 0; i < genes.Count; i++)
            printed.WriteLine(genes[i] + " " + string.Join(" ", z[i].Select(v => Fixed(v, 4))));
        var heatmapOptions = new JsonObject
        {
            ["row_labels"] = Wire.From(genes), ["col_labels"] = Wire.From(samples), ["title"] = "log2(CPM + 1), row z-scores",
        };
        bl.SaveSvg(bl.Heatmap(Wire.From(z), heatmapOptions), $"{output}/heatmap.svg");
        return printed.ToString();
    }

    static string F(JsonNode? v) => Fixed((double)v!, 4);
}
