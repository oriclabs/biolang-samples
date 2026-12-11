# Differential expression, gene by gene: counts per million, then a Welch
# t-test per gene with Benjamini-Hochberg adjustment (t.test + p.adjust).
# log2 fold change = log2((mean treated CPM + 1) / (mean control CPM + 1)).
# edgeR/DESeq2 model counts differently; this is the plain per-gene test.

counts <- as.matrix(read.delim("data/de_counts.tsv", row.names = "gene"))

# Counts per million: each count over its sample's total, times one million.
cpm <- sweep(counts, 2, colSums(counts), "/") * 1e6

treated <- startsWith(colnames(cpm), "treat")
pvalue <- apply(cpm, 1, function(x) t.test(x[treated], x[!treated])$p.value)
results <- data.frame(
  gene = rownames(cpm),
  log2fc = log2((rowMeans(cpm[, treated]) + 1) / (rowMeans(cpm[, !treated]) + 1)),
  pvalue = pvalue,
  padj = p.adjust(pvalue, method = "BH")
)
results <- results[order(results$padj, results$gene, method = "radix"), ]

cat("gene log2fc pvalue padj\n")
cat(sprintf("%s %.4f %.3e %.3e\n", results$gene, results$log2fc, results$pvalue, results$padj), sep = "")
hits <- results$gene[results$padj < 0.05]
cat(sprintf("significant at padj < 0.05: %d [%s]\n", length(hits), paste(hits, collapse = ", ")))
