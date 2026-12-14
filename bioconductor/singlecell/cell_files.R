# The same counts as two kinds of file: a folder that 10x Genomics' Cell Ranger
# writes, and an .h5ad file of AnnData, with what is known about each cell.
# With Matrix and rhdf5.
suppressPackageStartupMessages({
  library(Matrix)
  library(rhdf5)
})
counts <- readMM("data/sc_10x/matrix.mtx.gz")  # genes are rows here
colnames(counts) <- readLines("data/sc_10x/barcodes.tsv.gz")
cat(sprintf("10x folder: %d cells, %d genes\n", ncol(counts), nrow(counts)))
cat(sprintf("%s %.0f counts of %d genes\n", colnames(counts)[1:3], colSums(counts)[1:3], colSums(counts > 0)[1:3]), sep = "")

file <- "data/sc_cells.h5ad"
read <- function(name) h5read(file, name)
label <- function(column) read(paste0("obs/", column, "/categories"))[read(paste0("obs/", column, "/codes")) + 1]
cells <- read("obs/cell")
genes <- read("var/_index")
# The rows of X one after another: where each starts, the columns and the counts.
x <- sparseMatrix(p = read("X/indptr"), i = read("X/indices"), x = as.numeric(read("X/data")), index1 = FALSE,
                  dims = c(length(genes), length(cells)))
cat(sprintf("h5ad file: %d cells, %d genes, %d counts that are not 0\n", length(cells), length(genes), nnzero(x)))
cat(sprintf("%s sample %s group %s %.0f counts\n", cells[1:3], label("sample")[1:3], label("group")[1:3],
            colSums(x)[1:3]), sep = "")
cat("mitochondrial", genes[read("var/mitochondrial") == "TRUE"], fill = 1000)
cat("the same counts in both:", tolower(all(x == counts)), "\n")
