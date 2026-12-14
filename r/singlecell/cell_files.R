# The same counts as two kinds of file: a folder that 10x Genomics' Cell Ranger
# writes, and an .h5ad file of AnnData, with what is known about each cell.
suppressPackageStartupMessages(library(biolang))

tenx <- bl$read_10x("data/sc_10x")
counts <- do.call(rbind, tenx$matrix) # one row per cell
cat(sprintf("10x folder: %d cells, %d genes\n", tenx$n_cells, tenx$n_genes))
for (i in 1:3) {
  cat(sprintf("%s %.0f counts of %d genes\n", tenx$barcodes[i], sum(counts[i, ]), sum(counts[i, ] > 0)))
}

h5ad <- bl$read_h5ad("data/sc_cells.h5ad") # here the matrix is sparse: only counts that are not 0
cat(sprintf("h5ad file: %d cells, %d genes, %d counts that are not 0\n", h5ad$n_cells,
            h5ad$n_genes, bl$nnz(h5ad$matrix)))
totals <- bl$sparse_row_sums(h5ad$matrix)
cat(sprintf("%s sample %s group %s %.0f counts\n", h5ad$obs$barcode, h5ad$obs$sample,
            h5ad$obs$group, totals)[1:3], sep = "")
cat("mitochondrial", h5ad$var$gene[h5ad$var$mitochondrial], "\n")

dense <- bl$to_dense(h5ad$matrix)
same <- all(dense == counts)
cat(sprintf("the same counts in both: %s\n", if (same) "true" else "false"))
