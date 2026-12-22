// Ported from javascript/singlecell/qc_normalize.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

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

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const fmtList = (values) => `[${values.join(", ")}]`;
  // A table's rows as objects keyed by column name.
  const records = (table) => table.rows.map((r) => Object.fromEntries(table.columns.map((c, i) => [c, r[i]])));

  const genes = bl.readLines(repo("data/sc_genes.txt"));
  const cells = records(bl.readTsv(repo("data/sc_cells.tsv")));
  const cellNames = cells.map((c) => c.cell);
  const entries = records(bl.readTsv(repo("data/sc_counts.tsv"))).map((e) => ({
    row: cellNames.indexOf(e.cell), col: genes.indexOf(e.gene), val: e.count,
  }));
  const counts = bl.sparseMatrix(cellNames.length, genes.length, entries);

  // The sparse matrix itself.
  const nCells = cellNames.length;
  const nGenes = genes.length;
  const nonzero = bl.nnz(counts);
  const total = bl.sum(bl.sparseRowSums(counts));
  print(`cells ${nCells} genes ${nGenes} nonzero ${nonzero} density ${fixed(nonzero / (nCells * nGenes), 4)} total ${Math.trunc(total)}`);
  print(`dense ${cellNames[0]} ${fmtList(bl.row(bl.toDense(counts), 0))}`);

  // Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one row per
  // cell / gene, in matrix order; sparse_col_sums gives each gene's total.
  const cqc = records(bl.cellQc(counts, genes, "MT-"));
  print("cell qc: cell total genes pct_mt");
  for (const r of cqc) {
    print(`${cellNames[r.cell_idx]} ${Math.trunc(r.total_counts)} ${r.n_genes} ${fixed(r.pct_mito, 4)}`);
  }
  const gqc = records(bl.geneQc(counts, genes));
  const geneTotals = bl.sparseColSums(counts);
  print("gene qc: gene total cells mean pct_dropout");
  for (const r of gqc) {
    print(`${genes[r.gene_idx]} ${Math.trunc(geneTotals[r.gene_idx])} ${r.n_cells} ${fixed(r.mean_expression, 4)} ${fixed(r.pct_dropout, 4)}`);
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
  print(`filter cells kept ${keepCells.length} of ${nCells} removed ${fmtList(removedCells)}`);
  print(`filter genes kept ${keepGenes.length} of ${nGenes} removed ${fmtList(removedGenes)}`);
  print(`filtered nonzero ${bl.nnz(kept)}`);

  // normalize_total to 10,000 per cell, then natural log1p.
  const normed = bl.normalizeTotal(kept, 10000.0);
  const sums = bl.sparseRowSums(normed);
  print(`normalized row sums min ${fixed(Math.min(...sums), 4)} max ${fixed(Math.max(...sums), 4)}`);
  const logged = bl.log1pTransform(normed);
  print("log1p mean per gene");
  bl.sparseColSums(logged).forEach((s, j) => print(`${keptGenes[j]} ${fixed(s / keptCells.length, 4)}`));

  // Highly variable genes, Seurat's vst on the filtered raw counts. The
  // selected set is printed sorted by name.
  const hvg = bl.highlyVariableGenes(kept, 10, "vst").map((j) => keptGenes[j]).sort();
  print(`hvg top 10 ${fmtList(hvg)}`);

  // Pseudobulk: summed raw counts per group and sample. pseudobulk_aggregate
  // returns genes x groups, columns named group__sample in sorted order.
  const groups = keepCells.map((i) => cells[i].group);
  const samples = keepCells.map((i) => cells[i].sample);
  const pb = bl.pseudobulkAggregate(kept, groups, samples);
  const labels = bl.colnames(pb);
  print(`pseudobulk gene ${labels.map((l) => l.replace("__", "/")).join(" ")}`);
  records(pb).forEach((r, j) => print(`${keptGenes[j]} ${labels.map((l) => Math.trunc(r[l])).join(" ")}`));

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
