// Single-cell quality control and normalisation on a small count matrix:
// per-cell and per-gene QC metrics, filtering, normalize_total + log1p,
// highly variable genes (Seurat's vst) and a pseudobulk by group and sample.
// The non-zero (cell, gene, count) entries become a BioLang sparse matrix,
// cells x genes. A sparse matrix stays in the engine: JavaScript holds a
// handle to it and passes the handle back to the builtins. QC tables and the
// pseudobulk come back as tables ({columns, rows}).
//
// Filters: cells with total counts >= 100 and percent mitochondrial < 15
// (both from the QC on all cells), then genes detected in >= 3 of the kept
// cells.
//
// read_lines is not in the WebAssembly build, so the gene list is
// lines(read_text(...)); read_tsv fails there, so the tables are read with
// read_csv and a tab separator.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });
const fmtList = (values) => `[${values.join(", ")}]`;
// A table's rows as objects keyed by column name.
const records = (table) => table.rows.map((r) => Object.fromEntries(table.columns.map((c, i) => [c, r[i]])));

const genes = bl.lines(bl.readText("data/sc_genes.txt"));
const cells = records(bl.readCsv("data/sc_cells.tsv", { sep: "\t" }));
const cellNames = cells.map((c) => c.cell);
const entries = records(bl.readCsv("data/sc_counts.tsv", { sep: "\t" })).map((e) => ({
  row: cellNames.indexOf(e.cell), col: genes.indexOf(e.gene), val: e.count,
}));
const counts = bl.sparseMatrix(cellNames.length, genes.length, entries);

// The sparse matrix itself.
const nCells = cellNames.length;
const nGenes = genes.length;
const nonzero = bl.nnz(counts);
const total = bl.sum(bl.sparseRowSums(counts));
console.log(`cells ${nCells} genes ${nGenes} nonzero ${nonzero} density ${fixed(nonzero / (nCells * nGenes), 4)} total ${Math.trunc(total)}`);
console.log(`dense ${cellNames[0]} ${fmtList(bl.row(bl.toDense(counts), 0))}`);

// Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one row per
// cell / gene, in matrix order; sparse_col_sums gives each gene's total.
const cqc = records(bl.cellQc(counts, genes, "MT-"));
console.log("cell qc: cell total genes pct_mt");
for (const r of cqc) {
  console.log(`${cellNames[r.cell_idx]} ${Math.trunc(r.total_counts)} ${r.n_genes} ${fixed(r.pct_mito, 4)}`);
}
const gqc = records(bl.geneQc(counts, genes));
const geneTotals = bl.sparseColSums(counts);
console.log("gene qc: gene total cells mean pct_dropout");
for (const r of gqc) {
  console.log(`${genes[r.gene_idx]} ${Math.trunc(geneTotals[r.gene_idx])} ${r.n_cells} ${fixed(r.mean_expression, 4)} ${fixed(r.pct_dropout, 4)}`);
}

// Filtering: cells first, then genes counted in the kept cells.
const keepCells = cqc.filter((r) => r.total_counts >= 100 && r.pct_mito < 15).map((r) => r.cell_idx);
const byCell = bl.selectRows(counts, keepCells);
const keepGenes = records(bl.geneQc(byCell)).filter((r) => r.n_cells >= 3).map((r) => r.gene_idx);
const kept = bl.selectCols(byCell, keepGenes);
const keptCells = keepCells.map((i) => cellNames[i]);
const keptGenes = keepGenes.map((j) => genes[j]);
const removedCells = cellNames.filter((_, i) => !keepCells.includes(i));
const removedGenes = genes.filter((_, j) => !keepGenes.includes(j));
console.log(`filter cells kept ${keepCells.length} of ${nCells} removed ${fmtList(removedCells)}`);
console.log(`filter genes kept ${keepGenes.length} of ${nGenes} removed ${fmtList(removedGenes)}`);
console.log(`filtered nonzero ${bl.nnz(kept)}`);

// normalize_total to 10,000 per cell, then natural log1p.
const normed = bl.normalizeTotal(kept, 10000.0);
const sums = bl.sparseRowSums(normed);
console.log(`normalized row sums min ${fixed(Math.min(...sums), 4)} max ${fixed(Math.max(...sums), 4)}`);
const logged = bl.log1pTransform(normed);
console.log("log1p mean per gene");
bl.sparseColSums(logged).forEach((s, j) => console.log(`${keptGenes[j]} ${fixed(s / keptCells.length, 4)}`));

// Highly variable genes, Seurat's vst on the filtered raw counts. The
// selected set is printed sorted by name.
const hvg = bl.highlyVariableGenes(kept, 10, "vst").map((j) => keptGenes[j]).sort();
console.log(`hvg top 10 ${fmtList(hvg)}`);

// Pseudobulk: summed raw counts per group and sample. pseudobulk_aggregate
// returns genes x groups, columns named group__sample in sorted order.
const groups = keepCells.map((i) => cells[i].group);
const samples = keepCells.map((i) => cells[i].sample);
const pb = bl.pseudobulkAggregate(kept, groups, samples);
const labels = bl.colnames(pb);
console.log(`pseudobulk gene ${labels.map((l) => l.replace("__", "/")).join(" ")}`);
records(pb).forEach((r, j) => console.log(`${keptGenes[j]} ${labels.map((l) => Math.trunc(r[l])).join(" ")}`));
