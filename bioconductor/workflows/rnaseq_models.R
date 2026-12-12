# Differential expression with a batch in the design: negative binomial models
# of the counts (DESeq2) and moderated linear models of their logarithms
# (limma), both for ~ batch + condition.
#
# The two methods see the same 300 genes; 65 of them were simulated with a
# change. Significant means an adjusted p-value below 0.05.

suppressPackageStartupMessages({
  library(DESeq2)
  library(limma)
})

counts <- as.matrix(read.delim("data/rnaseq_counts.tsv", row.names = "gene"))
samples <- read.delim("data/rnaseq_samples.tsv", row.names = "sample", stringsAsFactors = TRUE)
design <- model.matrix(~ batch + condition, samples)
cat(sprintf("genes %d samples %d\n", nrow(counts), ncol(counts)))

# Counts: size factors, dispersions, and a Wald test of the treatment.
fit <- DESeq(DESeqDataSetFromMatrix(counts, samples, ~ batch + condition), quiet = TRUE)
cat("size factors ", paste(sprintf("%.4f", sizeFactors(fit)), collapse = " "), "\n", sep = "")
res <- results(fit, name = "condition_treated_vs_control")
res <- res[order(res$pvalue), ]
up <- which(res$padj < 0.05 & res$log2FoldChange > 0)
down <- which(res$padj < 0.05 & res$log2FoldChange < 0)
cat(sprintf("negative binomial: up %d down %d\n", length(up), length(down)))
cat("gene log2fc se\n")
top <- head(res, 8)
cat(sprintf("%s %.2f %.2f\n", rownames(top), top$log2FoldChange, top$lfcSE), sep = "")

# Variance-stabilised counts, on a log2 scale, for plots and clustering.
stable <- assay(varianceStabilizingTransformation(fit, blind = FALSE))[rownames(top)[1], ]
by_condition <- tapply(stable, samples$condition, mean)
cat(sprintf("%s stabilised: control %.1f treated %.1f\n", rownames(top)[1],
            by_condition["control"], by_condition["treated"]))

# Logarithms of counts per million: a linear model for each gene, with the
# variances drawn towards a common value.
logcpm <- log2(sweep(counts, 2, colSums(counts), "/") * 1e6 + 1)
linear <- eBayes(lmFit(logcpm, design))
cat(sprintf("linear model: prior variance %.4f with %.3f degrees of freedom\n",
            linear$s2.prior, linear$df.prior))
moderated <- topTable(linear, coef = "conditiontreated", number = Inf)
found <- rownames(moderated)[moderated$adj.P.Val < 0.05]
cat(sprintf("significant %d, also by the count model %d\n", length(found),
            length(intersect(found, rownames(res)[c(up, down)]))))
cat("gene log2fc t padj\n")
top <- head(moderated, 5)
cat(sprintf("%s %.4f %.3f %.3e\n", rownames(top), top$logFC, top$t, top$adj.P.Val), sep = "")
batch <- topTable(linear, coef = "batchb", number = Inf)
cat(sprintf("genes that differ between the batches %d\n", sum(batch$adj.P.Val < 0.05)))
