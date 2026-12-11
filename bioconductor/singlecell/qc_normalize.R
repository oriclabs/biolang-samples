# Single-cell quality control and normalisation on a small count matrix,
# with SingleCellExperiment and scuttle: per-cell and per-gene QC metrics,
# filtering, library-size normalisation to 10,000 + natural log1p, highly
# variable genes (Seurat's vst, written out with base R's loess) and a
# pseudobulk by group and sample. The matrix is read as non-zero
# (cell, gene, count) entries into a sparse matrix; a SingleCellExperiment
# holds genes x cells.
#
# Filters: cells with total counts >= 100 and percent mitochondrial < 15
# (both from the QC on all cells), then genes detected in >= 3 of the kept
# cells.

suppressPackageStartupMessages({
  library(Matrix)
  library(SingleCellExperiment)
  library(scuttle)
})

genes <- readLines("data/sc_genes.txt")
cells <- read.delim("data/sc_cells.tsv", colClasses = "character")
entries <- read.delim("data/sc_counts.tsv", colClasses = c("character", "character", "numeric"))
counts <- sparseMatrix(
  i = match(entries$gene, genes), j = match(entries$cell, cells$cell),
  x = entries$count, dims = c(length(genes), nrow(cells)),
  dimnames = list(genes, cells$cell)
)
sce <- SingleCellExperiment(assays = list(counts = counts), colData = DataFrame(cells, row.names = cells$cell))

fmt_list <- function(values) paste0("[", paste(values, collapse = ", "), "]")

# The sparse matrix itself.
nz <- nnzero(counts)
cat(sprintf("cells %d genes %d nonzero %d density %.4f total %d\n",
            ncol(sce), nrow(sce), nz, nz / (ncol(sce) * nrow(sce)), as.integer(sum(counts))))
cat(sprintf("dense %s %s\n", colnames(sce)[1], fmt_list(as.integer(as.matrix(counts[, 1])))))

# Per-cell and per-gene QC on all cells.
is_mito <- startsWith(rownames(sce), "MT-")
cell_qc <- perCellQCMetrics(sce, subsets = list(Mito = is_mito))
gene_qc <- perFeatureQCMetrics(sce)
cat("cell qc: cell total genes pct_mt\n")
cat(sprintf("%s %d %d %.4f\n", colnames(sce), as.integer(cell_qc$sum), as.integer(cell_qc$detected),
            cell_qc$subsets_Mito_percent), sep = "")
cat("gene qc: gene total cells mean pct_dropout\n")
# perFeatureQCMetrics gives detected as a percentage of cells.
cat(sprintf("%s %d %d %.4f %.4f\n", rownames(sce), as.integer(rowSums(counts)),
            as.integer(round(gene_qc$detected * ncol(sce) / 100)), gene_qc$mean, 100 - gene_qc$detected), sep = "")

# Filtering.
keep_cells <- cell_qc$sum >= 100 & cell_qc$subsets_Mito_percent < 15
kept <- sce[, keep_cells]
keep_genes <- rowSums(counts(kept) > 0) >= 3
cat(sprintf("filter cells kept %d of %d removed %s\n", ncol(kept), ncol(sce), fmt_list(colnames(sce)[!keep_cells])))
cat(sprintf("filter genes kept %d of %d removed %s\n", sum(keep_genes), nrow(kept), fmt_list(rownames(kept)[!keep_genes])))
kept <- kept[keep_genes, ]
cat(sprintf("filtered nonzero %d\n", nnzero(counts(kept))))

# Library-size normalisation to 10,000 per cell (size factor = total / 1e4,
# not centred), then natural log1p, as scanpy's normalize_total + log1p.
size_factors <- colSums(counts(kept)) / 1e4
normed <- suppressWarnings(normalizeCounts(counts(kept), size.factors = size_factors,
                                            transform = "none", center.size.factors = FALSE))
sums <- colSums(normed)
cat(sprintf("normalized row sums min %.4f max %.4f\n", min(sums), max(sums)))
logcounts(kept) <- log1p(normed)
cat("log1p mean per gene\n")
cat(sprintf("%s %.4f\n", rownames(kept), rowMeans(logcounts(kept))), sep = "")

# Highly variable genes, Seurat's vst on the filtered raw counts: loess of
# log10(variance) on log10(mean) (span 0.3, degree 2), counts standardised by
# the fitted sd and clipped above at sqrt(n cells), genes ranked by the
# variance of the standardised counts (denominator n - 1, around the mean).
x <- as.matrix(counts(kept))
n <- ncol(x)
mu <- rowMeans(x)
v <- rowSums((x - mu)^2) / (n - 1)
not_const <- v > 0
fit <- loess(log10(v[not_const]) ~ log10(mu[not_const]), span = 0.3, degree = 2)
expected_sd <- rep(0, length(mu))
expected_sd[not_const] <- sqrt(10^fitted(fit))
z <- pmin((x - mu) / expected_sd, sqrt(n))
score <- ifelse(not_const, rowSums(z^2) / (n - 1), 0)
top <- order(-score)[1:10]
cat(sprintf("hvg top 10 %s\n", fmt_list(sort(rownames(kept)[top], method = "radix"))))

# Pseudobulk: summed raw counts per group and sample.
pb <- aggregateAcrossCells(kept, ids = DataFrame(group = kept$group, sample = kept$sample),
                           statistics = "sum", use.assay.type = "counts")
o <- order(pb$group, pb$sample, method = "radix")
pb_counts <- as.matrix(counts(pb))[, o]
cat(paste(c("pseudobulk gene", paste0(pb$group[o], "/", pb$sample[o])), collapse = " "), "\n", sep = "")
for (g in rownames(pb_counts)) {
  cat(paste(c(g, as.integer(pb_counts[g, ])), collapse = " "), "\n", sep = "")
}
