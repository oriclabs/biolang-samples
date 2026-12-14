// The same counts as two kinds of file: a folder that 10x Genomics' Cell
// Ranger writes, and an .h5ad file of AnnData, with what is known about each
// cell. The sparse matrix of the .h5ad file stays in the session: Dart gets an
// Opaque, a handle to it, which goes back to each method as it is.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  // One row of counts for each cell.
  final tenx = bl.read10x(repo('data/sc_10x'));
  final counts = [for (final row in tenx['matrix'] as List) (row as List).cast<double>()];
  final barcodes = tenx['barcodes'] as List;
  print('10x folder: ${tenx['n_cells']} cells, ${tenx['n_genes']} genes');
  for (var i = 0; i < 3; i++) {
    final total = counts[i].reduce((a, b) => a + b);
    print('${barcodes[i]} ${fixed(total, 0)} counts of ${counts[i].where((n) => n > 0).length} genes');
  }

  final h5ad = bl.readH5ad(repo('data/sc_cells.h5ad'));
  final matrix = h5ad['matrix'];
  print('h5ad file: ${h5ad['n_cells']} cells, ${h5ad['n_genes']} genes, ${bl.nnz(matrix)} counts that are not 0');
  final totals = bl.sparseRowSums(matrix);
  final cells = (h5ad['obs'] as BlTable).toRecords();
  for (var i = 0; i < 3; i++) {
    final cell = cells[i];
    print('${cell['barcode']} sample ${cell['sample']} group ${cell['group']} ${fixed(totals[i], 0)} counts');
  }
  final mitochondrial = [
    for (final g in (h5ad['var'] as BlTable).toRecords())
      if (g['mitochondrial'] == true) g['gene']
  ];
  print('mitochondrial ${mitochondrial.join(' ')}');

  final dense = bl.toDense(matrix) as Matrix;
  var same = dense.nrow == counts.length;
  for (var i = 0; i < dense.nrow; i++) {
    for (var j = 0; j < dense.ncol; j++) {
      same = same && dense.at(i, j) == counts[i][j];
    }
  }
  print('the same counts in both: $same');

  bl.close();
}
