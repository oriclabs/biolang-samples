"""Matrices and multivariate methods with numpy, scikit-learn and scipy:
transpose, product, determinant, inverse and a linear solve; PCA; k-means; a
sparse matrix. PCA centres each column and does not scale it; each
component's sign is flipped to make its largest absolute loading positive.
k-means runs on two well-separated groups, where every start finds the same
clusters; clusters are numbered by centroid."""

import numpy as np
from scipy import sparse
from sklearn.cluster import KMeans
from sklearn.decomposition import PCA


def fmt_row(xs):
    return " ".join(f"{v:.4f}" for v in xs)


def print_matrix(label, m):
    print(f"{label} {m.shape[0]}x{m.shape[1]}")
    for r in m:
        print(fmt_row(r))


a = np.array([[2.0, 1.0, 0.5], [1.0, 3.0, 1.0], [0.5, 1.0, 4.0]])
b = np.array([[1.0, 2.0], [0.0, 1.0], [3.0, -1.0]])
print_matrix("transpose(b)", b.T)
print_matrix("product(a, b)", a @ b)
print(f"det(a) {np.linalg.det(a):.4f}")
print(f"trace(a) {np.trace(a):.4f}")
print_matrix("inverse(a)", np.linalg.inv(a))
print(f"solve(a, [1, 2, 3]) {fmt_row(np.linalg.solve(a, [1.0, 2.0, 3.0]))}")

# Six samples (rows) by three genes (columns).
expr = np.array([
    [2.5, 2.4, 1.0],
    [0.5, 0.7, 2.1],
    [2.2, 2.9, 0.8],
    [1.9, 2.2, 1.5],
    [3.1, 3.0, 0.4],
    [2.3, 2.7, 1.1],
])
pca = PCA(n_components=2)  # centres, does not scale
scores = pca.fit_transform(expr)
print(f"pca explained_variance_ratio {fmt_row(pca.explained_variance_ratio_)}")
loadings = pca.components_  # one row per component
signs = np.sign(loadings[np.arange(2), np.abs(loadings).argmax(axis=1)])
for k in range(2):
    print(f"PC{k + 1} loadings {fmt_row(loadings[k] * signs[k])}")
for i, s in enumerate(scores * signs):
    print(f"sample {i + 1} scores {fmt_row(s)}")

points = np.array([[1.0, 1.2], [0.8, 1.5], [1.3, 0.9], [1.1, 1.1],
                   [5.0, 5.2], [5.4, 4.8], [4.7, 5.1], [5.2, 5.5]])
km = KMeans(n_clusters=2, n_init=10, random_state=0).fit(points)
order = list(np.argsort(km.cluster_centers_[:, 0], kind="stable"))
for number, c in enumerate(order, start=1):
    size = int((km.labels_ == c).sum())
    print(f"kmeans cluster {number} size {size} centroid {fmt_row(km.cluster_centers_[c])}")
print(f"kmeans assignments {' '.join(str(order.index(c) + 1) for c in km.labels_)}")
print(f"kmeans within_ss {km.inertia_:.4f}")

# A 3x4 sparse matrix from (row, col, value) entries, counted from 0.
s = sparse.csr_matrix(([5.0, 1.5, 4.0, 2.0], ([0, 1, 2, 2], [1, 0, 0, 3])), shape=(3, 4))
print(f"sparse nnz {s.nnz} row_sums {fmt_row(np.asarray(s.sum(axis=1)).ravel())} "
      f"col_sums {fmt_row(np.asarray(s.sum(axis=0)).ravel())}")
print_matrix("sparse as dense", s.toarray())
