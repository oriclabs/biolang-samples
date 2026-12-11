# Single-cell quality control and normalisation on a small count matrix:
# per-cell and per-gene QC metrics, filtering, normalize_total + log1p,
# highly variable genes (Seurat's vst) and a pseudobulk by group and sample.
# The inputs are read with base R; the non-zero (cell, gene, count) entries
# become a BioLang sparse matrix, cells x genes. A sparse matrix has no R
# form: it stays a bl_value handle, which the bl$ functions take back. QC
# tables and the pseudobulk come back as data.frames. BioLang counts rows
# and columns from 0, R from 1.
#
# Filters: cells with total counts >= 100 and percent mitochondrial < 15
# (both from the QC on all cells), then genes detected in >= 3 of the kept
# cells.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")

genes <- readLines("data/sc_genes.txt")
cells <- read.delim("data/sc_cells.tsv")
entries <- read.delim("data/sc_counts.tsv")
# One record per entry: a list of named lists.
entries <- Map(function(cell, gene, count) list(row = match(cell, cells$cell) - 1L,
                                                col = match(gene, genes) - 1L, val = count),
               entries$cell, entries$gene, entries$count, USE.NAMES = FALSE)
counts <- bl$sparse_matrix(nrow(cells), length(genes), entries)

# The sparse matrix itself.
n_cells <- nrow(cells)
n_genes <- length(genes)
nonzero <- bl$nnz(counts)
total <- sum(bl$sparse_row_sums(counts))
cat(sprintf("cells %d genes %d nonzero %d density %.4f total %d\n", n_cells, n_genes, nonzero,
            nonzero / (n_cells * n_genes), as.integer(total)))
cat(sprintf("dense %s %s\n", cells$cell[1], show(as.integer(bl$row(bl$to_dense(counts), 0L)))))

# Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one row per
# cell / gene, in matrix order; sparse_col_sums gives each gene's total.
cqc <- bl$cell_qc(counts, genes, "MT-")
cat("cell qc: cell total genes pct_mt\n")
cat(sprintf("%s %d %d %.4f\n", cells$cell[cqc$cell_idx + 1L], as.integer(cqc$total_counts),
            cqc$n_genes, cqc$pct_mito), sep = "")
gqc <- bl$gene_qc(counts, genes)
gene_totals <- bl$sparse_col_sums(counts)
cat("gene qc: gene total cells mean pct_dropout\n")
cat(sprintf("%s %d %d %.4f %.4f\n", genes[gqc$gene_idx + 1L], as.integer(gene_totals[gqc$gene_idx + 1L]),
            gqc$n_cells, gqc$mean_expression, gqc$pct_dropout), sep = "")

# Filtering: cells first, then genes counted in the kept cells.
keep_cells <- cqc$cell_idx[cqc$total_counts >= 100 & cqc$pct_mito < 15]
by_cell <- bl$select_rows(counts, keep_cells)
by_cell_qc <- bl$gene_qc(by_cell)
keep_genes <- by_cell_qc$gene_idx[by_cell_qc$n_cells >= 3]
kept <- bl$select_cols(by_cell, keep_genes)
kept_cells <- cells$cell[keep_cells + 1L]
kept_genes <- genes[keep_genes + 1L]
cat(sprintf("filter cells kept %d of %d removed %s\n", length(keep_cells), n_cells,
            show(setdiff(cells$cell, kept_cells))))
cat(sprintf("filter genes kept %d of %d removed %s\n", length(keep_genes), n_genes,
            show(setdiff(genes, kept_genes))))
cat(sprintf("filtered nonzero %d\n", bl$nnz(kept)))

# normalize_total to 10,000 per cell, then natural log1p.
normed <- bl$normalize_total(kept, 10000)
sums <- bl$sparse_row_sums(normed)
cat(sprintf("normalized row sums min %.4f max %.4f\n", min(sums), max(sums)))
logged <- bl$log1p_transform(normed)
cat("log1p mean per gene\n")
cat(sprintf("%s %.4f\n", kept_genes, bl$sparse_col_sums(logged) / length(kept_cells)), sep = "")

# Highly variable genes, Seurat's vst on the filtered raw counts. The
# selected set is printed sorted by name.
hvg <- sort(kept_genes[bl$highly_variable_genes(kept, 10L, "vst") + 1L], method = "radix")
cat(sprintf("hvg top 10 %s\n", show(hvg)))

# Pseudobulk: summed raw counts per group and sample. pseudobulk_aggregate
# returns genes x groups, columns named group__sample in sorted order.
groups <- cells$group[keep_cells + 1L]
samples <- cells$sample[keep_cells + 1L]
pb <- bl$pseudobulk_aggregate(kept, groups, samples)
labels <- bl$colnames(pb)
cat("pseudobulk gene ", paste(gsub("__", "/", labels, fixed = TRUE), collapse = " "), "\n", sep = "")
sums_text <- apply(pb[, labels], 1, function(r) paste(as.integer(r), collapse = " "))
cat(sprintf("%s %s\n", kept_genes, sums_text), sep = "")
