# Differential expression, gene by gene: counts per million, then a Welch
# t-test per gene with Benjamini-Hochberg adjustment (diff_expr).
# log2 fold change = log2((mean treated CPM + 1) / (mean control CPM + 1)).
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")

# read_tsv() returns a data.frame: gene, then one integer column per sample.
counts <- bl$read_tsv("data/de_counts.tsv")
samples <- setdiff(names(counts), "gene")

# Counts per million: each count over its sample's total, times one million.
cpm <- counts
for (s in samples) cpm[[s]] <- counts[[s]] / sum(counts[[s]]) * 1e6

# Groups: 0 = control, 1 = treated, one label per sample column.
groups <- as.integer(startsWith(samples, "treat"))
results <- bl$diff_expr(cpm, groups)
results <- results[order(results$padj, results$gene, method = "radix"), ]

cat("gene log2fc pvalue padj\n")
cat(sprintf("%s %.4f %.3e %.3e\n", results$gene, results$log2fc, results$pvalue, results$padj),
    sep = "")
hits <- results$gene[results$padj < 0.05]
cat(sprintf("significant at padj < 0.05: %d %s\n", length(hits), show(hits)))
