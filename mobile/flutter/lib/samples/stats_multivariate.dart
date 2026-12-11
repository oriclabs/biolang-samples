// Ported from dart/bin/stats/multivariate.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Matrices and multivariate methods: transpose, product, determinant,
// inverse and a linear solve; PCA; k-means; a sparse matrix.
// PCA centres each column and does not scale it (R prcomp(scale. = FALSE));
// a component's sign is arbitrary, so each is flipped to make its largest
// absolute loading positive. k-means runs on two well-separated groups, where
// every start finds the same clusters; clusters are numbered by centroid.

import '../support.dart';

var printed = StringBuffer();

String fmtRow(Iterable<Object?> xs) => xs.map((v) => fixed(v)).join(' ');

List<double> row(Matrix m, int i) => [for (var j = 0; j < m.ncol; j++) m.at(i, j)];

void printMatrix(String label, Object? value) {
  final m = value as Matrix;
  printed.writeln('$label ${m.nrow}x${m.ncol}');
  for (var i = 0; i < m.nrow; i++) {
    printed.writeln(fmtRow(row(m, i)));
  }
}

String run() {
  printed = StringBuffer();
  final bl = openSession();

  // A Dart Matrix crosses as a BioLang Matrix; data is row by row.
  final a = Matrix(3, 3, [2.0, 1.0, 0.5, 1.0, 3.0, 1.0, 0.5, 1.0, 4.0]);
  final b = Matrix(3, 2, [1.0, 2.0, 0.0, 1.0, 3.0, -1.0]);
  printMatrix('transpose(b)', bl.transpose(b));
  printMatrix('product(a, b)', bl.matMul(a, b));
  printed.writeln('det(a) ${fixed(bl.determinant(a))}');
  printed.writeln('trace(a) ${fixed(bl.trace(a))}');
  printMatrix('inverse(a)', bl.inverse(a));
  printed.writeln('solve(a, [1, 2, 3]) ${fmtRow(bl.solve(a, [1.0, 2.0, 3.0]) as List)}');

  // Six samples (rows) by three genes (columns).
  final expr = Matrix(6, 3, [
    2.5, 2.4, 1.0, //
    0.5, 0.7, 2.1,
    2.2, 2.9, 0.8,
    1.9, 2.2, 1.5,
    3.1, 3.0, 0.4,
    2.3, 2.7, 1.1,
  ]);
  final pc = bl.pca(expr, 2) as Map<String, Object?>;
  printed.writeln('pca explained_variance_ratio ${fmtRow(pc['explained_variance_ratio'] as List)}');
  // components: one row of loadings per component; transformed: sample scores.
  final components = pc['components'] as Matrix;
  final transformed = pc['transformed'] as Matrix;
  final signs = [
    for (var k = 0; k < 2; k++)
      row(components, k).reduce((x, y) => y.abs() > x.abs() ? y : x) < 0 ? -1.0 : 1.0
  ];
  for (var k = 0; k < 2; k++) {
    printed.writeln('PC${k + 1} loadings ${fmtRow(row(components, k).map((v) => v * signs[k]))}');
  }
  for (var i = 0; i < transformed.nrow; i++) {
    printed.writeln('sample ${i + 1} scores '
        '${fmtRow([transformed.at(i, 0) * signs[0], transformed.at(i, 1) * signs[1]])}');
  }

  const points = [
    [1.0, 1.2], [0.8, 1.5], [1.3, 0.9], [1.1, 1.1], //
    [5.0, 5.2], [5.4, 4.8], [4.7, 5.1], [5.2, 5.5],
  ];
  final km = bl.kmeans(points, 2) as Map<String, Object?>;
  final centroids = (km['centroids'] as BlTable).toRecords();
  final clusters = (km['clusters'] as List).cast<int>();
  // Number the clusters 1, 2 in order of the centroid's first coordinate.
  final order = [0, 1]
    ..sort((x, y) => (centroids[x]['dim_1'] as double).compareTo(centroids[y]['dim_1'] as double));
  for (final c in order) {
    final size = clusters.where((x) => x == c).length;
    printed.writeln('kmeans cluster ${order.indexOf(c) + 1} size $size '
        'centroid ${fmtRow([centroids[c]['dim_1'], centroids[c]['dim_2']])}');
  }
  printed.writeln('kmeans assignments ${clusters.map((c) => order.indexOf(c) + 1).join(' ')}');
  printed.writeln('kmeans within_ss ${fixed(km['inertia'])}');

  // A 3x4 sparse matrix from (row, col, value) entries, counted from 0. A
  // SparseMatrix has no Dart form (it comes out as an Opaque, which cannot
  // be sent back), so it stays in the session as `s`.
  bl['entries'] = [
    {'row': 0, 'col': 1, 'val': 5.0},
    {'row': 1, 'col': 0, 'val': 1.5},
    {'row': 2, 'col': 0, 'val': 4.0},
    {'row': 2, 'col': 3, 'val': 2.0},
  ];
  bl.eval('let s = sparse_matrix(3, 4, entries)');
  printed.writeln('sparse nnz ${bl.eval('nnz(s)')} row_sums ${fmtRow(bl.eval('sparse_row_sums(s)') as List)} '
      'col_sums ${fmtRow(bl.eval('sparse_col_sums(s)') as List)}');
  printMatrix('sparse as dense', bl.eval('to_dense(s)'));

  bl.close();
  return printed.toString();
}
