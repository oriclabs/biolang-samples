# Matrices and multivariate methods: transpose, product, determinant,
# inverse and a linear solve; PCA; k-means; a sparse matrix.
# Matrices go in as NumPy 2-D arrays (they become BioLang matrices) and come
# back as bl.Matrix, read with .to_numpy().
# PCA centres each column and does not scale it (R prcomp(scale. = FALSE));
# a component's sign is arbitrary, so each is flipped to make its largest
# absolute loading positive. k-means runs on two well-separated groups, where
# every start finds the same clusters; clusters are numbered by centroid.

import numpy as np

import biolang as bl


def fmt_row(xs):
    return " ".join(f"{v:.4f}" for v in xs)


def print_matrix(label, m):
    values = m.to_numpy()
    rows, cols = values.shape
    print(f"{label} {rows}x{cols}")
    for row in values:
        print(fmt_row(row))


a = np.array([[2.0, 1.0, 0.5], [1.0, 3.0, 1.0], [0.5, 1.0, 4.0]])
b = np.array([[1.0, 2.0], [0.0, 1.0], [3.0, -1.0]])
print_matrix("transpose(b)", bl.transpose(b))
print_matrix("product(a, b)", bl.mat_mul(a, b))
print(f"det(a) {bl.determinant(a):.4f}")
print(f"trace(a) {bl.trace(a):.4f}")
print_matrix("inverse(a)", bl.inverse(a))
print(f"solve(a, [1, 2, 3]) {fmt_row(bl.solve(a, [1.0, 2.0, 3.0]))}")

# Six samples (rows) by three genes (columns).
expr = np.array([
    [2.5, 2.4, 1.0],
    [0.5, 0.7, 2.1],
    [2.2, 2.9, 0.8],
    [1.9, 2.2, 1.5],
    [3.1, 3.0, 0.4],
    [2.3, 2.7, 1.1],
])
pc = bl.pca(expr, 2)
print(f"pca explained_variance_ratio {fmt_row(pc['explained_variance_ratio'])}")
# components: one row of loadings per component; transformed: sample scores.
components = pc["components"].to_numpy()
signs = [-1.0 if c[np.argmax(np.abs(c))] < 0 else 1.0 for c in components]
for k in range(2):
    print(f"PC{k + 1} loadings {fmt_row(components[k] * signs[k])}")
for i, scores in enumerate(pc["transformed"].to_numpy()):
    print(f"sample {i + 1} scores {fmt_row([scores[0] * signs[0], scores[1] * signs[1]])}")

points = [[1.0, 1.2], [0.8, 1.5], [1.3, 0.9], [1.1, 1.1], [5.0, 5.2], [5.4, 4.8], [4.7, 5.1], [5.2, 5.5]]
km = bl.kmeans(points, 2)  # clusters (list), centroids (bl.Table), inertia
centroids = km["centroids"].to_dicts()
# Number the clusters 1, 2 in order of the centroid's first coordinate.
order = sorted(range(2), key=lambda c: centroids[c]["dim_1"])
label = {c: i + 1 for i, c in enumerate(order)}
for c in order:
    size = km["clusters"].count(c)
    print(f"kmeans cluster {label[c]} size {size} "
          f"centroid {fmt_row([centroids[c]['dim_1'], centroids[c]['dim_2']])}")
print(f"kmeans assignments {' '.join(str(label[c]) for c in km['clusters'])}")
print(f"kmeans within_ss {km['inertia']:.4f}")

# A 3x4 sparse matrix from (row, col, value) entries, counted from 0. The
# sparse matrix stays in BioLang (an opaque bl.Value) and goes back to the
# sparse builtins unchanged.
s = bl.sparse_matrix(3, 4, [
    {"row": 0, "col": 1, "val": 5.0},
    {"row": 1, "col": 0, "val": 1.5},
    {"row": 2, "col": 0, "val": 4.0},
    {"row": 2, "col": 3, "val": 2.0},
])
print(f"sparse nnz {bl.nnz(s)} row_sums {fmt_row(bl.sparse_row_sums(s))} "
      f"col_sums {fmt_row(bl.sparse_col_sums(s))}")
print_matrix("sparse as dense", bl.to_dense(s))
