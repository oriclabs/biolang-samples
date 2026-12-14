// Which cells belong together? 200 cells of four kinds, described by ten
// numbers each, put into groups by the Leiden method and drawn in two
// dimensions by UMAP.
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Singlecell;

[Sample("singlecell/clusters")]
public static class Clusters
{
    public static void Run()
    {
        using var bl = new Session();
        var cells = Rows(bl.ReadTsv(Repo("data", "cell_embedding.tsv")));
        var kinds = cells.Select(c => (int)c["kind"]!).ToList();
        var points = Wire.From(cells.Select(c => Enumerable.Range(1, 10).Select(i => (double)c["PC" + i]!).ToArray()));

        var groups = bl.LeidenCluster(points, 15).Select(g => (int)g!).ToList();
        Console.WriteLine($"{groups.Max() + 1} groups");
        foreach (var group in groups.Distinct().Order())
        {
            var found = kinds.Where((_, i) => groups[i] == group).ToList();
            Console.WriteLine($"group of {found.Count} cells, all of kind {found[0]}: {Bool(found.Distinct().Count() == 1)}");
        }

        // UMAP starts at random, so no two programs draw the same picture. What
        // has to be the same: the nearest cell in the picture is one of the same
        // kind. The matrix comes back row by row: x and y of the first cell, then
        // of the second.
        var xy = bl.Umap(points, 2)!["$matrix"]!["data"]!.AsArray().Select(v => (double)v!).ToList();
        double Apart(int a, int b) => Math.Pow(xy[2 * a] - xy[2 * b], 2) + Math.Pow(xy[2 * a + 1] - xy[2 * b + 1], 2);
        var all = Enumerable.Range(0, cells.Count).ToList();
        var right = all.Count(i => kinds[all.Where(j => j != i).MinBy(j => Apart(i, j))] == kinds[i]);
        Console.WriteLine($"nearest in the picture is of the same kind: {right} of {cells.Count}");
    }
}
