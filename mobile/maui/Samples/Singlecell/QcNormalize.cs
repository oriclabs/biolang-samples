// Ported from dotnet/Singlecell/QcNormalize.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Single-cell quality control and normalisation with the .NET SDK, on a small
// count matrix: per-cell and per-gene QC metrics, filtering, normalize_total
// + log1p, highly variable genes (Seurat's vst) and a pseudobulk by group and
// sample. The non-zero (cell, gene, count) entries become a sparse matrix,
// cells x genes. It stays in the session: .NET gets a handle to it, which
// goes back to each step as it is. The lists and tables those steps return
// are .NET values, and the filters and the printing are .NET code.
//
// Filters: cells with total counts >= 100 and percent mitochondrial < 15
// (both from the QC on all cells), then genes detected in >= 3 of the kept
// cells.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Singlecell;

[Sample("singlecell/qc_normalize")]
public static class QcNormalize
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var genes = Strings(bl.ReadLines(Repo("data", "sc_genes.txt")));
        var cells = Rows(bl.ReadTsv(Repo("data", "sc_cells.tsv")));
        var cellNames = cells.Select(c => (string)c["cell"]!).ToList();
        var entries = Rows(bl.ReadTsv(Repo("data", "sc_counts.tsv"))).Select(e => new JsonObject
        {
            ["row"] = cellNames.IndexOf((string)e["cell"]!),
            ["col"] = genes.IndexOf((string)e["gene"]!),
            ["val"] = (long)e["count"]!,
        });
        var nCells = cellNames.Count;
        var nGenes = genes.Count;
        var counts = bl.SparseMatrix(nCells, nGenes, new JsonArray([.. entries]));
        var geneNames = Wire.From(genes);

        // The sparse matrix itself.
        var nonzero = bl.Nnz(counts);
        var total = (double)bl.Sum(bl.SparseRowSums(counts))!;
        printed.WriteLine($"cells {nCells} genes {nGenes} nonzero {nonzero} density {Fixed((double)nonzero / (nCells * nGenes), 4)} total {(long)total}");
        var firstRow = Doubles(bl.Row(bl.ToDense(counts), 0)).Select(v => (long)v);
        printed.WriteLine($"dense {cellNames[0]} {ListText(firstRow)}");

        // Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one
        // row per cell / gene, in matrix order; sparse_col_sums gives each
        // gene's total.
        var cqc = Rows(bl.CellQc(counts, geneNames, "MT-"));
        printed.WriteLine("cell qc: cell total genes pct_mt");
        foreach (var r in cqc)
            printed.WriteLine($"{cellNames[(int)r["cell_idx"]!]} {(long)(double)r["total_counts"]!} {r["n_genes"]} {Fixed((double)r["pct_mito"]!, 4)}");
        var gqc = Rows(bl.GeneQc(counts, geneNames));
        var geneTotals = Doubles(bl.SparseColSums(counts));
        printed.WriteLine("gene qc: gene total cells mean pct_dropout");
        foreach (var r in gqc)
        {
            var j = (int)r["gene_idx"]!;
            printed.WriteLine($"{genes[j]} {(long)geneTotals[j]} {r["n_cells"]} {Fixed((double)r["mean_expression"]!, 4)} {Fixed((double)r["pct_dropout"]!, 4)}");
        }

        // Filtering: cells first, then genes counted in the kept cells.
        var keepCells = cqc.Where(r => (double)r["total_counts"]! >= 100 && (double)r["pct_mito"]! < 15)
            .Select(r => (int)r["cell_idx"]!).ToList();
        var byCell = bl.SelectRows(counts, Wire.From(keepCells));
        var keepGenes = Rows(bl.GeneQc(byCell))
            .Where(r => (long)r["n_cells"]! >= 3).Select(r => (int)r["gene_idx"]!).ToList();
        var kept = bl.SelectCols(byCell, Wire.From(keepGenes));
        var keptCells = keepCells.Select(i => cellNames[i]).ToList();
        var keptGenes = keepGenes.Select(j => genes[j]).ToList();
        printed.WriteLine($"filter cells kept {keepCells.Count} of {nCells} removed {ListText(cellNames.Except(keptCells))}");
        printed.WriteLine($"filter genes kept {keepGenes.Count} of {nGenes} removed {ListText(genes.Except(keptGenes))}");
        printed.WriteLine($"filtered nonzero {bl.Nnz(kept)}");

        // normalize_total to 10,000 per cell, then natural log1p.
        var normed = bl.NormalizeTotal(kept, 10000.0);
        var sums = bl.SparseRowSums(normed);
        printed.WriteLine($"normalized row sums min {Fixed((double)bl.Min(sums)!, 4)} max {Fixed((double)bl.Max(sums)!, 4)}");
        var logSums = Doubles(bl.SparseColSums(bl.Log1pTransform(normed)));
        printed.WriteLine("log1p mean per gene");
        for (var j = 0; j < keptGenes.Count; j++)
            printed.WriteLine($"{keptGenes[j]} {Fixed(logSums[j] / keptCells.Count, 4)}");

        // Highly variable genes, Seurat's vst on the filtered raw counts. The
        // selected set is printed sorted by name.
        var hvg = bl.HighlyVariableGenes(kept, 10, "vst").Select(j => keptGenes[(int)j!]);
        printed.WriteLine($"hvg top 10 {ListText(Strings(bl.Sort(Wire.From(hvg))))}");

        // Pseudobulk: summed raw counts per group and sample.
        // pseudobulk_aggregate returns genes x groups, columns named
        // group__sample in sorted order.
        var groups = Wire.From(keepCells.Select(i => (string)cells[i]["group"]!));
        var samples = Wire.From(keepCells.Select(i => (string)cells[i]["sample"]!));
        var pb = bl.PseudobulkAggregate(kept, groups, samples);
        var labels = Strings(bl.Colnames(pb));
        printed.WriteLine("pseudobulk gene " + string.Join(" ", labels.Select(l => l.Replace("__", "/"))));
        var rows = Rows(pb);
        for (var j = 0; j < keptGenes.Count; j++)
            printed.WriteLine(keptGenes[j] + " " + string.Join(" ", labels.Select(l => (long)(double)rows[j][l]!)));
        return printed.ToString();
    }

    static List<string> Strings(JsonNode? list) => list!.AsArray().Select(v => (string)v!).ToList();

    static List<double> Doubles(JsonNode? list) => list!.AsArray().Select(v => (double)v!).ToList();
}
