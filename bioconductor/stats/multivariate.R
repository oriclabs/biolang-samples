# Matrices and multivariate methods in R: t, %*%, det, solve; prcomp; kmeans;
# a sparse matrix from the Matrix package (what Bioconductor's single-cell
# containers hold). prcomp centres each column and does not scale it
# (scale. = FALSE); each component's sign is flipped to make its largest
# absolute loading positive. k-means runs on two well-separated groups, where
# every start finds the same clusters; clusters are numbered by centroid.

suppressPackageStartupMessages(library(Matrix))

fmt_row <- function(xs) paste(sprintf("%.4f", xs), collapse = " ")
print_matrix <- function(label, m) {
  cat(sprintf("%s %dx%d\n", label, nrow(m), ncol(m)))
  for (i in seq_len(nrow(m))) cat(fmt_row(m[i, ]), "\n", sep = "")
}

a <- matrix(c(2, 1, 0.5, 1, 3, 1, 0.5, 1, 4), nrow = 3, byrow = TRUE)
b <- matrix(c(1, 2, 0, 1, 3, -1), nrow = 3, byrow = TRUE)
print_matrix("transpose(b)", t(b))
print_matrix("product(a, b)", a %*% b)
cat(sprintf("det(a) %.4f\n", det(a)))
cat(sprintf("trace(a) %.4f\n", sum(diag(a))))
print_matrix("inverse(a)", solve(a))
cat(sprintf("solve(a, [1, 2, 3]) %s\n", fmt_row(solve(a, c(1, 2, 3)))))

# Six samples (rows) by three genes (columns).
expr <- matrix(c(2.5, 2.4, 1.0,
                 0.5, 0.7, 2.1,
                 2.2, 2.9, 0.8,
                 1.9, 2.2, 1.5,
                 3.1, 3.0, 0.4,
                 2.3, 2.7, 1.1), ncol = 3, byrow = TRUE)
pc <- prcomp(expr, center = TRUE, scale. = FALSE)
ratio <- pc$sdev^2 / sum(pc$sdev^2)
cat(sprintf("pca explained_variance_ratio %s\n", fmt_row(ratio[1:2])))
# rotation: one column of loadings per component; x: sample scores.
signs <- sapply(1:2, function(k) sign(pc$rotation[which.max(abs(pc$rotation[, k])), k]))
for (k in 1:2) cat(sprintf("PC%d loadings %s\n", k, fmt_row(pc$rotation[, k] * signs[k])))
scores <- sweep(pc$x[, 1:2], 2, signs, "*")
for (i in seq_len(nrow(scores))) cat(sprintf("sample %d scores %s\n", i, fmt_row(scores[i, ])))

points <- matrix(c(1.0, 1.2, 0.8, 1.5, 1.3, 0.9, 1.1, 1.1,
                   5.0, 5.2, 5.4, 4.8, 4.7, 5.1, 5.2, 5.5), ncol = 2, byrow = TRUE)
set.seed(1)
km <- kmeans(points, centers = 2, nstart = 10)
order_c <- order(km$centers[, 1])
for (n in seq_along(order_c)) {
  c <- order_c[n]
  cat(sprintf("kmeans cluster %d size %d centroid %s\n", n, km$size[c], fmt_row(km$centers[c, ])))
}
cat(sprintf("kmeans assignments %s\n", paste(match(km$cluster, order_c), collapse = " ")))
cat(sprintf("kmeans within_ss %.4f\n", km$tot.withinss))

# A 3x4 sparse matrix from (row, col, value) entries, counted from 0.
s <- sparseMatrix(i = c(0, 1, 2, 2), j = c(1, 0, 0, 3), x = c(5.0, 1.5, 4.0, 2.0),
                  dims = c(3, 4), index1 = FALSE)
cat(sprintf("sparse nnz %d row_sums %s col_sums %s\n", nnzero(s), fmt_row(rowSums(s)), fmt_row(colSums(s))))
print_matrix("sparse as dense", as.matrix(s))
