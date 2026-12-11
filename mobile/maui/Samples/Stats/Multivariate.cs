// Ported from dotnet/Stats/Multivariate.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Matrices and multivariate methods with the .NET SDK: transpose, product,
// determinant, inverse and a linear solve; PCA; k-means; a sparse matrix.
// Matrices go in as double[][] through matrix() and come back as
// {"$matrix": {nrow, ncol, data}}, which ToRows() reads.
// PCA centres each column and does not scale it; a component's sign is
// arbitrary, so each is flipped to make its largest absolute loading
// positive. k-means clusters are numbered by their centroid.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/multivariate")]
public static class Multivariate
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var a = bl.Matrix(Wire.From(new[] { new[] { 2.0, 1.0, 0.5 }, new[] { 1.0, 3.0, 1.0 }, new[] { 0.5, 1.0, 4.0 } }));
        var b = bl.Matrix(Wire.From(new[] { new[] { 1.0, 2.0 }, new[] { 0.0, 1.0 }, new[] { 3.0, -1.0 } }));
        PrintMatrix("transpose(b)", bl.Transpose(b));
        PrintMatrix("product(a, b)", bl.MatMul(a, b));
        printed.WriteLine($"det(a) {Fixed((double)bl.Determinant(a)!, 4)}");
        printed.WriteLine($"trace(a) {Fixed((double)bl.Trace(a)!, 4)}");
        PrintMatrix("inverse(a)", bl.Inverse(a));
        var solved = bl.Solve(a, Wire.From(new[] { 1.0, 2.0, 3.0 }))!.AsArray().Select(v => (double)v!);
        printed.WriteLine($"solve(a, [1, 2, 3]) {Row(solved)}");

        // Six samples (rows) by three genes (columns).
        var expr = bl.Matrix(Wire.From(new[]
        {
            new[] { 2.5, 2.4, 1.0 },
            new[] { 0.5, 0.7, 2.1 },
            new[] { 2.2, 2.9, 0.8 },
            new[] { 1.9, 2.2, 1.5 },
            new[] { 3.1, 3.0, 0.4 },
            new[] { 2.3, 2.7, 1.1 },
        }));
        var pc = bl.Pca(expr, 2)!;
        printed.WriteLine($"pca explained_variance_ratio {Row(pc["explained_variance_ratio"]!.AsArray().Select(v => (double)v!))}");
        // components: one row of loadings per component; transformed: sample scores.
        var components = ToRows(pc["components"]);
        var signs = components.Select(l => l[Array.IndexOf(l, l.MaxBy(Math.Abs))] < 0 ? -1.0 : 1.0).ToArray();
        for (var k = 0; k < 2; k++)
            printed.WriteLine($"PC{k + 1} loadings {Row(components[k].Select(v => v * signs[k]))}");
        var scores = ToRows(pc["transformed"]);
        for (var i = 0; i < scores.Length; i++)
            printed.WriteLine($"sample {i + 1} scores {Row([scores[i][0] * signs[0], scores[i][1] * signs[1]])}");

        var points = new[]
        {
            new[] { 1.0, 1.2 }, new[] { 0.8, 1.5 }, new[] { 1.3, 0.9 }, new[] { 1.1, 1.1 },
            new[] { 5.0, 5.2 }, new[] { 5.4, 4.8 }, new[] { 4.7, 5.1 }, new[] { 5.2, 5.5 },
        };
        var km = bl.Kmeans(Wire.From(points), 2)!;
        var centroids = Rows(km["centroids"]).Select(c => (X: (double)c["dim_1"]!, Y: (double)c["dim_2"]!)).ToArray();
        var clusters = km["clusters"]!.AsArray().Select(c => (int)c!).ToArray();
        // Number the clusters 1, 2 in order of the centroid's first coordinate.
        var order = Enumerable.Range(0, centroids.Length).OrderBy(c => centroids[c].X).ToList();
        foreach (var c in order)
            printed.WriteLine($"kmeans cluster {order.IndexOf(c) + 1} size {clusters.Count(x => x == c)} centroid {Row([centroids[c].X, centroids[c].Y])}");
        printed.WriteLine($"kmeans assignments {string.Join(" ", clusters.Select(c => order.IndexOf(c) + 1))}");
        printed.WriteLine($"kmeans within_ss {Fixed((double)km["inertia"]!, 4)}");

        // A 3x4 sparse matrix from (row, col, value) entries, counted from 0.
        // The sparse matrix itself has no wire form, so it stays in the session.
        var entries = new JsonArray(
            Entry(0, 1, 5.0), Entry(1, 0, 1.5), Entry(2, 0, 4.0), Entry(2, 3, 2.0));
        bl.Set("entries", entries).ValueOrThrow();
        var sparse = bl.Eval("""
            let s = sparse_matrix(3, 4, entries)
            {nnz: nnz(s), row_sums: sparse_row_sums(s), col_sums: sparse_col_sums(s), dense: to_dense(s)}
            """).ValueOrThrow()!;
        var rowSums = sparse["row_sums"]!.AsArray().Select(v => (double)v!);
        var colSums = sparse["col_sums"]!.AsArray().Select(v => (double)v!);
        printed.WriteLine($"sparse nnz {sparse["nnz"]} row_sums {Row(rowSums)} col_sums {Row(colSums)}");
        PrintMatrix("sparse as dense", sparse["dense"]);
        return printed.ToString();
    }

    static JsonObject Entry(int row, int col, double val) => new() { ["row"] = row, ["col"] = col, ["val"] = val };

    static string Row(IEnumerable<double> xs) => string.Join(" ", xs.Select(v => Fixed(v, 4)));

    // A {"$matrix": ...} value as rows of doubles.
    static double[][] ToRows(JsonNode? matrix)
    {
        var m = matrix!["$matrix"]!;
        var ncol = (int)m["ncol"]!;
        var data = m["data"]!.AsArray().Select(v => (double)v!).ToArray();
        return data.Chunk(ncol).ToArray();
    }

    static void PrintMatrix(string label, JsonNode? matrix)
    {
        var rows = ToRows(matrix);
        printed.WriteLine($"{label} {rows.Length}x{rows[0].Length}");
        foreach (var row in rows) printed.WriteLine(Row(row));
    }
}
