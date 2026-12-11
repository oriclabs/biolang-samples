# Matrices and multivariate methods: transpose, product, determinant,
# inverse and a linear solve; PCA; k-means; a sparse matrix.
# R matrices go in as BioLang matrices and come back as R matrices.
# PCA centres each column and does not scale it (R prcomp(scale. = FALSE));
# a component's sign is arbitrary, so each is flipped to make its largest
# absolute loading positive. k-means runs on two well-separated groups, where
# every start finds the same clusters; clusters are numbered by centroid.
suppressPackageStartupMessages(library(biolang))

fmt_row <- function(xs) paste(sprintf("%.4f", xs), collapse = " ")
print_matrix <- function(label, m) {
  cat(sprintf("%s %dx%d\n", label, nrow(m), ncol(m)))
  for (i in seq_len(nrow(m))) cat(fmt_row(m[i, ]), "\n", sep = "")
}

a <- matrix(c(2.0, 1.0, 0.5,
              1.0, 3.0, 1.0,
              0.5, 1.0, 4.0), nrow = 3, byrow = TRUE)
b <- matrix(c(1.0, 2.0,
              0.0, 1.0,
              3.0, -1.0), nrow = 3, byrow = TRUE)
print_matrix("transpose(b)", bl$transpose(b))
print_matrix("product(a, b)", bl$mat_mul(a, b))
cat(sprintf("det(a) %.4f\n", bl$determinant(a)))
cat(sprintf("trace(a) %.4f\n", bl$trace(a)))
print_matrix("inverse(a)", bl$inverse(a))
cat(sprintf("solve(a, [1, 2, 3]) %s\n", fmt_row(bl$solve(a, c(1.0, 2.0, 3.0)))))

# Six samples (rows) by three genes (columns).
expr <- matrix(c(2.5, 2.4, 1.0,
                 0.5, 0.7, 2.1,
                 2.2, 2.9, 0.8,
                 1.9, 2.2, 1.5,
                 3.1, 3.0, 0.4,
                 2.3, 2.7, 1.1), ncol = 3, byrow = TRUE)
pc <- bl$pca(expr, 2L)
cat(sprintf("pca explained_variance_ratio %s\n", fmt_row(pc$explained_variance_ratio)))
# components: one row of loadings per component; transformed: sample scores.
signs <- apply(pc$components, 1, function(loadings) {
  if (loadings[which.max(abs(loadings))] < 0) -1 else 1
})
for (k in 1:2) cat(sprintf("PC%d loadings %s\n", k, fmt_row(pc$components[k, ] * signs[k])))
for (i in seq_len(nrow(pc$transformed))) {
  cat(sprintf("sample %d scores %s\n", i, fmt_row(pc$transformed[i, ] * signs)))
}

points <- matrix(c(1.0, 1.2, 0.8, 1.5, 1.3, 0.9, 1.1, 1.1,
                   5.0, 5.2, 5.4, 4.8, 4.7, 5.1, 5.2, 5.5), ncol = 2, byrow = TRUE)
km <- bl$kmeans(points, 2L)
# clusters are 0-based labels; centroids is a data.frame (dim_1, dim_2).
# Number the clusters 1, 2 in order of the centroid's first coordinate.
centroids <- km$centroids
ord <- order(centroids$dim_1)              # ord[n] is the row of cluster n
label <- match(km$clusters + 1L, ord)      # BioLang label -> 1 or 2
for (n in seq_along(ord)) {
  c <- ord[n]
  cat(sprintf("kmeans cluster %d size %d centroid %s\n", n, sum(label == n),
              fmt_row(c(centroids$dim_1[c], centroids$dim_2[c]))))
}
cat(sprintf("kmeans assignments %s\n", paste(label, collapse = " ")))
cat(sprintf("kmeans within_ss %.4f\n", km$inertia))

# A 3x4 sparse matrix from (row, col, value) entries, counted from 0. The
# entries are a list of named lists (records); sparse_matrix() does not take
# a data.frame of them. The sparse matrix itself stays a BioLang value.
entry <- function(row, col, val) list(row = row, col = col, val = val)
s <- bl$sparse_matrix(3L, 4L, list(entry(0L, 1L, 5.0), entry(1L, 0L, 1.5),
                                   entry(2L, 0L, 4.0), entry(2L, 3L, 2.0)))
cat(sprintf("sparse nnz %d row_sums %s col_sums %s\n", bl$nnz(s),
            fmt_row(bl$sparse_row_sums(s)), fmt_row(bl$sparse_col_sums(s))))
print_matrix("sparse as dense", bl$to_dense(s))
