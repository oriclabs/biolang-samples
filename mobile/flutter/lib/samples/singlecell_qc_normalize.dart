// Ported from dart/bin/singlecell/qc_normalize.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Single-cell quality control and normalisation on a small count matrix:
// per-cell and per-gene QC metrics, filtering, normalize_total + log1p,
// highly variable genes (Seurat's vst) and a pseudobulk by group and sample.
// The matrix is built from non-zero (cell, gene, count) entries into a
// sparse matrix, cells x genes.
//
// Filters: cells with total counts >= 100 and percent mitochondrial < 15
// (both from the QC on all cells), then genes detected in >= 3 of the kept
// cells.
//
// The sparse matrix stays in the session: Dart gets an Opaque, a handle to
// it, which goes back to each step as it is. The lists and tables those steps
// return are Dart values, and the filters and the printing are Dart code.
// Totals and sums of counts come back as doubles and are printed as integers.

import 'dart:io';

import '../support.dart';

var printed = StringBuffer();

String fmtList(Iterable<Object?> values) => '[${values.join(', ')}]';
int whole(Object? x) => (x as num).toInt();
List<Map<String, Object?>> rows(Object? table) => (table as BlTable).toRecords();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final genes = File(repo('data/sc_genes.txt')).readAsLinesSync();
  final cells = bl.readTsv(repo('data/sc_cells.tsv')) as BlTable;
  final cellNames = cells.column('cell').cast<String>();
  final entries = [
    for (final e in (bl.readTsv(repo('data/sc_counts.tsv')) as BlTable).toRecords())
      {'row': cellNames.indexOf(e['cell'] as String), 'col': genes.indexOf(e['gene'] as String), 'val': e['count']}
  ];
  final nCells = cellNames.length, nGenes = genes.length;
  final counts = bl.sparseMatrix(nCells, nGenes, entries);

  // The sparse matrix itself.
  final nonzero = bl.nnz(counts);
  final total = bl.sum(bl.sparseRowSums(counts));
  printed.writeln('cells $nCells genes $nGenes nonzero $nonzero '
      'density ${fixed(nonzero / (nCells * nGenes))} total ${whole(total)}');
  final dense = bl.row(bl.toDense(counts), 0);
  printed.writeln('dense ${cellNames[0]} ${fmtList(dense.map(whole))}');

  // Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one row per
  // cell / gene, in matrix order; sparse_col_sums gives each gene's total.
  final cqc = rows(bl.cellQc(counts, genes, 'MT-'));
  printed.writeln('cell qc: cell total genes pct_mt');
  for (final r in cqc) {
    printed.writeln('${cellNames[r['cell_idx'] as int]} ${whole(r['total_counts'])} ${r['n_genes']} ${fixed(r['pct_mito'])}');
  }
  final gqc = rows(bl.geneQc(counts, genes));
  final geneTotals = bl.sparseColSums(counts);
  printed.writeln('gene qc: gene total cells mean pct_dropout');
  for (final r in gqc) {
    final j = r['gene_idx'] as int;
    printed.writeln('${genes[j]} ${whole(geneTotals[j])} ${r['n_cells']} ${fixed(r['mean_expression'])} ${fixed(r['pct_dropout'])}');
  }

  // Filtering, in Dart: cells first, then genes counted in the kept cells.
  final keepCells = [
    for (final r in cqc)
      if ((r['total_counts'] as num) >= 100 && (r['pct_mito'] as num) < 15) r['cell_idx'] as int
  ];
  final byCell = bl.selectRows(counts, keepCells);
  final keepGenes = [
    for (final r in rows(bl.geneQc(byCell)))
      if ((r['n_cells'] as int) >= 3) r['gene_idx'] as int
  ];
  final kept = bl.selectCols(byCell, keepGenes);
  final removedCells = [for (var i = 0; i < nCells; i++) if (!keepCells.contains(i)) cellNames[i]];
  final removedGenes = [for (var j = 0; j < nGenes; j++) if (!keepGenes.contains(j)) genes[j]];
  final keptGenes = [for (final j in keepGenes) genes[j]];
  printed.writeln('filter cells kept ${keepCells.length} of $nCells removed ${fmtList(removedCells)}');
  printed.writeln('filter genes kept ${keepGenes.length} of $nGenes removed ${fmtList(removedGenes)}');
  printed.writeln('filtered nonzero ${bl.nnz(kept)}');

  // normalize_total to 10,000 per cell, then natural log1p.
  final normed = bl.normalizeTotal(kept, 10000.0);
  final sums = bl.sparseRowSums(normed);
  printed.writeln('normalized row sums min ${fixed(bl.min(sums))} max ${fixed(bl.max(sums))}');
  final logSums = bl.sparseColSums(bl.log1pTransform(normed));
  printed.writeln('log1p mean per gene');
  for (var j = 0; j < keptGenes.length; j++) {
    printed.writeln('${keptGenes[j]} ${fixed((logSums[j] as num) / keepCells.length)}');
  }

  // Highly variable genes, Seurat's vst on the filtered raw counts. The
  // selected set is printed sorted by name.
  final hvg = [for (final j in bl.highlyVariableGenes(kept, 10, 'vst')) keptGenes[j as int]]
    ..sort();
  printed.writeln('hvg top 10 ${fmtList(hvg)}');

  // Pseudobulk: summed raw counts per group and sample. pseudobulk_aggregate
  // returns genes x groups, columns named group__sample in sorted order.
  final groupOf = cells.column('group'), sampleOf = cells.column('sample');
  final groups = [for (final i in keepCells) groupOf[i]];
  final samples = [for (final i in keepCells) sampleOf[i]];
  final pb = bl.pseudobulkAggregate(kept, groups, samples);
  printed.writeln('pseudobulk gene ${pb.columns.map((l) => l.replaceAll('__', '/')).join(' ')}');
  final pbRows = pb.toRecords();
  for (var j = 0; j < keptGenes.length; j++) {
    printed.writeln('${keptGenes[j]} ${pb.columns.map((l) => whole(pbRows[j][l])).join(' ')}');
  }

  bl.close();
  return printed.toString();
}
