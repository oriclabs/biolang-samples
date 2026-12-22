// Ported from javascript/stats/multivariate.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Matrices and multivariate methods: transpose, product, determinant,
// inverse and a linear solve; PCA; k-means; a sparse matrix.
// PCA centres each column and does not scale it (R prcomp(scale. = FALSE));
// a component's sign is arbitrary, so each is flipped to make its largest
// absolute loading positive. k-means runs on two well-separated groups, where
// every start finds the same clusters; clusters are numbered by centroid.
//
// Matrices come back as BioMatrixValue (nrow, ncol, a row-major Float64Array);
// row() gives one row as an array. A sparse matrix stays in the engine as a
// handle, which is passed back to the sparse builtins as is.

import { BioLang } from '@biolang/react-native';
import { fixed } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const fmtRow = (xs) => Array.from(xs, (v) => fixed(v, 4)).join(" ");
  function printMatrix(label, m) {
    const [nrow, ncol] = bl.dim(m);
    print(`${label} ${nrow}x${ncol}`);
    for (let i = 0; i < nrow; i++) print(fmtRow(bl.row(m, i)));
  }

  const a = bl.matrix([[2.0, 1.0, 0.5], [1.0, 3.0, 1.0], [0.5, 1.0, 4.0]]);
  const b = bl.matrix([[1.0, 2.0], [0.0, 1.0], [3.0, -1.0]]);
  printMatrix("transpose(b)", bl.transpose(b));
  printMatrix("product(a, b)", bl.matMul(a, b));
  print(`det(a) ${fixed(bl.determinant(a), 4)}`);
  print(`trace(a) ${fixed(bl.trace(a), 4)}`);
  printMatrix("inverse(a)", bl.inverse(a));
  print(`solve(a, [1, 2, 3]) ${fmtRow(bl.solve(a, [1.0, 2.0, 3.0]))}`);

  // Six samples (rows) by three genes (columns).
  const expr = bl.matrix([
    [2.5, 2.4, 1.0],
    [0.5, 0.7, 2.1],
    [2.2, 2.9, 0.8],
    [1.9, 2.2, 1.5],
    [3.1, 3.0, 0.4],
    [2.3, 2.7, 1.1],
  ]);
  const pc = bl.pca(expr, 2);
  print(`pca explained_variance_ratio ${fmtRow(pc.explained_variance_ratio)}`);
  // components: one row of loadings per component; transformed: sample scores.
  const signs = [0, 1].map((k) => {
    const loadings = Array.from(bl.row(pc.components, k));
    return loadings[bl.argmax(loadings.map(Math.abs))] < 0 ? -1 : 1;
  });
  [0, 1].forEach((k) => {
    print(`PC${k + 1} loadings ${fmtRow(Array.from(bl.row(pc.components, k), (v) => v * signs[k]))}`);
  });
  for (let i = 0; i < bl.dim(pc.transformed)[0]; i++) {
    const scores = bl.row(pc.transformed, i);
    print(`sample ${i + 1} scores ${fmtRow([scores[0] * signs[0], scores[1] * signs[1]])}`);
  }

  const points = [[1.0, 1.2], [0.8, 1.5], [1.3, 0.9], [1.1, 1.1], [5.0, 5.2], [5.4, 4.8], [4.7, 5.1], [5.2, 5.5]];
  const km = bl.kmeans(points, 2);
  const centroids = bl.toRecords(km.centroids);
  // Number the clusters 1, 2 in order of the centroid's first coordinate.
  const order = [0, 1].sort((p, q) => centroids[p].dim_1 - centroids[q].dim_1);
  order.forEach((c, i) => {
    const size = km.clusters.filter((x) => x === c).length;
    print(`kmeans cluster ${i + 1} size ${size} centroid ${fmtRow([centroids[c].dim_1, centroids[c].dim_2])}`);
  });
  print(`kmeans assignments ${km.clusters.map((c) => order.indexOf(c) + 1).join(" ")}`);
  print(`kmeans within_ss ${fixed(km.inertia, 4)}`);

  // A 3x4 sparse matrix from (row, col, value) entries, counted from 0.
  const s = bl.sparseMatrix(3, 4, [
    { row: 0, col: 1, val: 5.0 },
    { row: 1, col: 0, val: 1.5 },
    { row: 2, col: 0, val: 4.0 },
    { row: 2, col: 3, val: 2.0 },
  ]);
  print(`sparse nnz ${bl.nnz(s)} row_sums ${fmtRow(bl.sparseRowSums(s))} col_sums ${fmtRow(bl.sparseColSums(s))}`);
  printMatrix("sparse as dense", bl.toDense(s));

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
