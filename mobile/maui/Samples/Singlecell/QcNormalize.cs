// Ported from dotnet/Singlecell/QcNormalize.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Single-cell quality control and normalisation with the .NET SDK, on a small
// count matrix: per-cell and per-gene QC metrics, filtering, normalize_total
// + log1p, highly variable genes (Seurat's vst) and a pseudobulk by group and
// sample. The non-zero (cell, gene, count) entries become a sparse matrix,
// cells x genes. A sparse matrix has no wire form, so it stays in the session
// and the steps that take it run there with Eval; what they return (lists,
// QC tables, the pseudobulk table) comes out to .NET, where the filters and
// the printing are done.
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
        JsonNode? Eval(string code) => bl.Eval(code).ValueOrThrow();
        void Set(string name, JsonNode? value) => bl.Set(name, value).ValueOrThrow();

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
        Set("entries", new JsonArray([.. entries]));
        Set("genes", Wire.From(genes));
        Set("n_cells", nCells);
        Set("n_genes", nGenes);
        Eval("let counts = sparse_matrix(n_cells, n_genes, entries)");

        // The sparse matrix itself.
        var nonzero = (long)Eval("nnz(counts)")!;
        var total = (double)bl.Sum(Eval("sparse_row_sums(counts)"))!;
        printed.WriteLine($"cells {nCells} genes {nGenes} nonzero {nonzero} density {Fixed((double)nonzero / (nCells * nGenes), 4)} total {(long)total}");
        var firstRow = Doubles(bl.Row(Eval("to_dense(counts)"), 0)).Select(v => (long)v);
        printed.WriteLine($"dense {cellNames[0]} {ListText(firstRow)}");

        // Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one
        // row per cell / gene, in matrix order; sparse_col_sums gives each
        // gene's total.
        var cqc = Rows(Eval("""cell_qc(counts, genes, "MT-")"""));
        printed.WriteLine("cell qc: cell total genes pct_mt");
        foreach (var r in cqc)
            printed.WriteLine($"{cellNames[(int)r["cell_idx"]!]} {(long)(double)r["total_counts"]!} {r["n_genes"]} {Fixed((double)r["pct_mito"]!, 4)}");
        var gqc = Rows(Eval("gene_qc(counts, genes)"));
        var geneTotals = Doubles(Eval("sparse_col_sums(counts)"));
        printed.WriteLine("gene qc: gene total cells mean pct_dropout");
        foreach (var r in gqc)
        {
            var j = (int)r["gene_idx"]!;
            printed.WriteLine($"{genes[j]} {(long)geneTotals[j]} {r["n_cells"]} {Fixed((double)r["mean_expression"]!, 4)} {Fixed((double)r["pct_dropout"]!, 4)}");
        }

        // Filtering: cells first, then genes counted in the kept cells.
        var keepCells = cqc.Where(r => (double)r["total_counts"]! >= 100 && (double)r["pct_mito"]! < 15)
            .Select(r => (int)r["cell_idx"]!).ToList();
        Set("keep_cells", Wire.From(keepCells));
        var keepGenes = Rows(Eval("let by_cell = select_rows(counts, keep_cells)\ngene_qc(by_cell)"))
            .Where(r => (long)r["n_cells"]! >= 3).Select(r => (int)r["gene_idx"]!).ToList();
        Set("keep_genes", Wire.From(keepGenes));
        Eval("let kept = select_cols(by_cell, keep_genes)");
        var keptCells = keepCells.Select(i => cellNames[i]).ToList();
        var keptGenes = keepGenes.Select(j => genes[j]).ToList();
        printed.WriteLine($"filter cells kept {keepCells.Count} of {nCells} removed {ListText(cellNames.Except(keptCells))}");
        printed.WriteLine($"filter genes kept {keepGenes.Count} of {nGenes} removed {ListText(genes.Except(keptGenes))}");
        printed.WriteLine($"filtered nonzero {Eval("nnz(kept)")}");

        // normalize_total to 10,000 per cell, then natural log1p.
        var sums = Eval("""
            let normed = normalize_total(kept, 10000.0)
            sparse_row_sums(normed)
            """);
        printed.WriteLine($"normalized row sums min {Fixed((double)bl.Min(sums)!, 4)} max {Fixed((double)bl.Max(sums)!, 4)}");
        var logSums = Doubles(Eval("sparse_col_sums(log1p_transform(normed))"));
        printed.WriteLine("log1p mean per gene");
        for (var j = 0; j < keptGenes.Count; j++)
            printed.WriteLine($"{keptGenes[j]} {Fixed(logSums[j] / keptCells.Count, 4)}");

        // Highly variable genes, Seurat's vst on the filtered raw counts. The
        // selected set is printed sorted by name.
        var hvg = Eval("""highly_variable_genes(kept, 10, "vst")""")!.AsArray().Select(j => keptGenes[(int)j!]);
        printed.WriteLine($"hvg top 10 {ListText(Strings(bl.Sort(Wire.From(hvg))))}");

        // Pseudobulk: summed raw counts per group and sample.
        // pseudobulk_aggregate returns genes x groups, columns named
        // group__sample in sorted order.
        Set("groups", Wire.From(keepCells.Select(i => (string)cells[i]["group"]!)));
        Set("samples", Wire.From(keepCells.Select(i => (string)cells[i]["sample"]!)));
        var pb = Eval("pseudobulk_aggregate(kept, groups, samples)");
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
