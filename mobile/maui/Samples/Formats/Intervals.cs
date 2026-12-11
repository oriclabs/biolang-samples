// Ported from dotnet/Formats/Intervals.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Intervals with the .NET SDK: overlaps between two BED files, merging,
// nearest feature and covered bases; then a GFF3 file: features per type,
// gene lengths, and the genes as BED intervals overlapped with the peaks.
// BED is 0-based and half-open: intervals that only touch do not overlap.
// GFF is 1-based with both ends included: the BED interval for a GFF feature
// is [start - 1, end). bed_merge joins intervals that overlap or touch.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/intervals")]
public static class Intervals
{
    record Gene(string Chrom, long Start, long End, string Name, long GffStart);

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var peaks = bl.ReadBed(Repo("data", "chip_peaks.bed"));
        var targets = bl.ReadBed(Repo("data", "target_regions.bed"));
        printed.WriteLine($"peaks: {Rows(peaks).Count}");
        printed.WriteLine($"targets: {Rows(targets).Count}");

        // bed_intersect() keeps A's columns and adds the overlap.
        var hits = Rows(bl.BedIntersect(peaks, targets));
        printed.WriteLine($"overlapping pairs: {hits.Count}");
        foreach (var h in hits)
            printed.WriteLine($"{h["name"]} {h["chrom"]}:{h["overlap_start"]}-{h["overlap_end"]} {h["overlap_length"]}bp");
        printed.WriteLine($"peaks overlapping a target: {hits.Select(h => (string)h["name"]!).Distinct().Count()}");

        var merged = bl.BedMerge(peaks);
        printed.WriteLine($"merged peaks: {Rows(merged).Count}");
        printed.WriteLine(string.Join(" ", Rows(merged).Select(m => $"{m["chrom"]}:{m["start"]}-{m["end"]}")));

        printed.WriteLine($"peak bases: {Width(Rows(peaks))}");
        printed.WriteLine($"peak bases after merge: {Width(Rows(merged))}");
        var depth = Rows(bl.Coverage(bl.IntervalTree(peaks)));
        printed.WriteLine($"max depth: {depth.Max(r => (long)r["depth"]!)}");
        printed.WriteLine($"bases at depth >= 2: {Width(depth.Where(r => (long)r["depth"]! >= 2))}");
        var inside = Rows(bl.BedIntersect(merged, bl.BedMerge(targets)));
        printed.WriteLine($"peak bases inside targets: {inside.Sum(r => (long)r["overlap_length"]!)}");

        // peak9 is on a chromosome with no targets: its nearest is nil (null here).
        printed.WriteLine("nearest target:");
        foreach (var c in Rows(bl.BedClosest(peaks, targets)))
            printed.WriteLine($"{c["name"]} {c["b_name"]?.ToString() ?? "NA"} {c["distance"]?.ToString() ?? "NA"}");

        var features = bl.ReadGff(Repo("data", "gene_models.gff3"));
        var types = bl.CountBy(features, "type")!.AsArray()
            .OrderBy(r => (string)r!["key"]!, StringComparer.Ordinal)
            .Select(r => $"{r!["key"]} {r["count"]}");
        printed.WriteLine($"features by type: {string.Join(", ", types)}");

        var genes = Rows(features)
            .Where(f => (string)f["type"]! == "gene")
            .Select(f => new Gene((string)f["seqid"]!, (long)f["start"]! - 1, (long)f["end"]!,
                (string)bl.ParseAttr(f["attributes"], "Name")!, (long)f["start"]!))
            .ToList();
        var bed = Wire.Table(["chrom", "start", "end", "name"],
            genes.Select(g => new JsonNode?[] { g.Chrom, g.Start, g.End, g.Name }).ToArray());
        var geneHits = Rows(bl.BedIntersect(bed, peaks));
        printed.WriteLine("genes (GFF 1-based closed -> BED 0-based half-open):");
        foreach (var g in genes)
        {
            var n = geneHits.Count(h => (string)h["name"]! == g.Name);
            printed.WriteLine($"{g.Name} gff={g.Chrom}:{g.GffStart}-{g.End} bed={g.Chrom}:{g.Start}-{g.End} length={g.End - g.Start} peaks={n}");
        }
        return printed.ToString();
    }

    // Bases covered by a list of intervals, overlaps counted twice.
    static long Width(IEnumerable<JsonObject> rows) => rows.Sum(r => (long)r["end"]! - (long)r["start"]!);
}
