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
// A SparseMatrix has no Dart form (it comes out as an Opaque, which cannot
// be sent back), so the matrices stay in the session; Dart builds the
// entries, chooses the cells and genes to keep, and prints. Totals and sums
// of counts come back as doubles and are printed as integers.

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
  bl['entries'] = entries;
  bl['genes'] = genes;
  bl.eval('let counts = sparse_matrix($nCells, $nGenes, entries)');

  // The sparse matrix itself.
  final nonzero = bl.eval('nnz(counts)') as int;
  final total = bl.eval('sum(sparse_row_sums(counts))');
  printed.writeln('cells $nCells genes $nGenes nonzero $nonzero '
      'density ${fixed(nonzero / (nCells * nGenes))} total ${whole(total)}');
  final dense = bl.eval('row(to_dense(counts), 0)') as List;
  printed.writeln('dense ${cellNames[0]} ${fmtList(dense.map(whole))}');

  // Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one row per
  // cell / gene, in matrix order; sparse_col_sums gives each gene's total.
  final cqc = rows(bl.eval('cell_qc(counts, genes, "MT-")'));
  printed.writeln('cell qc: cell total genes pct_mt');
  for (final r in cqc) {
    printed.writeln('${cellNames[r['cell_idx'] as int]} ${whole(r['total_counts'])} ${r['n_genes']} ${fixed(r['pct_mito'])}');
  }
  final gqc = rows(bl.eval('gene_qc(counts, genes)'));
  final geneTotals = bl.eval('sparse_col_sums(counts)') as List;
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
  bl['keep_cells'] = keepCells;
  bl.eval('let by_cell = select_rows(counts, keep_cells)');
  final keepGenes = [
    for (final r in rows(bl.eval('gene_qc(by_cell)')))
      if ((r['n_cells'] as int) >= 3) r['gene_idx'] as int
  ];
  bl['keep_genes'] = keepGenes;
  bl.eval('let kept = select_cols(by_cell, keep_genes)');
  final removedCells = [for (var i = 0; i < nCells; i++) if (!keepCells.contains(i)) cellNames[i]];
  final removedGenes = [for (var j = 0; j < nGenes; j++) if (!keepGenes.contains(j)) genes[j]];
  final keptGenes = [for (final j in keepGenes) genes[j]];
  printed.writeln('filter cells kept ${keepCells.length} of $nCells removed ${fmtList(removedCells)}');
  printed.writeln('filter genes kept ${keepGenes.length} of $nGenes removed ${fmtList(removedGenes)}');
  printed.writeln('filtered nonzero ${bl.eval('nnz(kept)')}');

  // normalize_total to 10,000 per cell, then natural log1p.
  bl.eval('let normed = normalize_total(kept, 10000.0)');
  final sums = bl.eval('sparse_row_sums(normed)');
  printed.writeln('normalized row sums min ${fixed(bl.min(sums))} max ${fixed(bl.max(sums))}');
  final logSums = bl.eval('sparse_col_sums(log1p_transform(normed))') as List;
  printed.writeln('log1p mean per gene');
  for (var j = 0; j < keptGenes.length; j++) {
    printed.writeln('${keptGenes[j]} ${fixed((logSums[j] as num) / keepCells.length)}');
  }

  // Highly variable genes, Seurat's vst on the filtered raw counts. The
  // selected set is printed sorted by name.
  final hvg = [for (final j in bl.eval('highly_variable_genes(kept, 10, "vst")') as List) keptGenes[j as int]]
    ..sort();
  printed.writeln('hvg top 10 ${fmtList(hvg)}');

  // Pseudobulk: summed raw counts per group and sample. pseudobulk_aggregate
  // returns genes x groups, columns named group__sample in sorted order.
  final groupOf = cells.column('group'), sampleOf = cells.column('sample');
  bl['groups'] = [for (final i in keepCells) groupOf[i]];
  bl['samples'] = [for (final i in keepCells) sampleOf[i]];
  final pb = bl.eval('pseudobulk_aggregate(kept, groups, samples)') as BlTable;
  printed.writeln('pseudobulk gene ${pb.columns.map((l) => l.replaceAll('__', '/')).join(' ')}');
  final pbRows = pb.toRecords();
  for (var j = 0; j < keptGenes.length; j++) {
    printed.writeln('${keptGenes[j]} ${pb.columns.map((l) => whole(pbRows[j][l])).join(' ')}');
  }

  bl.close();
  return printed.toString();
}
