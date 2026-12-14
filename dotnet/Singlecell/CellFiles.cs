// The same counts as two kinds of file: a folder that 10x Genomics' Cell
// Ranger writes, and an .h5ad file of AnnData, with what is known about each
// cell. The sparse matrix of the .h5ad file stays in the session: .NET gets a
// handle to it, which goes back to each method as it is.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Singlecell;

[Sample("singlecell/cell_files")]
public static class CellFiles
{
    public static void Run()
    {
        using var bl = new Session();
        var tenx = bl.Read10x(Repo("data", "sc_10x"));
        var counts = tenx["matrix"]!.AsArray().Select(Numbers).ToList();
        Console.WriteLine($"10x folder: {tenx["n_cells"]} cells, {tenx["n_genes"]} genes");
        for (var i = 0; i < 3; i++)
            Console.WriteLine($"{tenx["barcodes"]![i]} {Fixed(counts[i].Sum(), 0)} counts of {counts[i].Count(n => n > 0)} genes");

        var h5ad = bl.ReadH5ad(Repo("data", "sc_cells.h5ad"));
        var matrix = h5ad["matrix"];
        Console.WriteLine($"h5ad file: {h5ad["n_cells"]} cells, {h5ad["n_genes"]} genes, {bl.Nnz(matrix)} counts that are not 0");
        var totals = Numbers(bl.SparseRowSums(matrix));
        var cells = Rows(h5ad["obs"]);
        for (var i = 0; i < 3; i++)
            Console.WriteLine($"{cells[i]["barcode"]} sample {cells[i]["sample"]} group {cells[i]["group"]} {Fixed(totals[i], 0)} counts");
        var mitochondrial = Rows(h5ad["var"]).Where(g => (bool)g["mitochondrial"]!).Select(g => (string)g["gene"]!);
        Console.WriteLine("mitochondrial " + string.Join(" ", mitochondrial));

        // A matrix comes back as {"$matrix": {nrow, ncol, data}}, row by row.
        var dense = Numbers(bl.ToDense(matrix)!["$matrix"]!["data"]);
        Console.WriteLine($"the same counts in both: {Bool(dense.SequenceEqual(counts.SelectMany(row => row)))}");
    }

    static List<double> Numbers(JsonNode? list) => list!.AsArray().Select(v => (double)v!).ToList();
}
