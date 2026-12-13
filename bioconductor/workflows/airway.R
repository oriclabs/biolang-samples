# The airway study (Himes et al. 2014): which genes does the steroid
# dexamethasone switch on or off in human airway smooth muscle cells? Four cell
# lines, each untreated and treated, so the design is ~ cell + dex.
#
# A negative binomial model of the counts (DESeq2), and a linear model of their
# logarithms for each gene (limma). Significant means an
# adjusted p-value below 0.05.

suppressPackageStartupMessages({
  library(DESeq2)
  library(limma)
})

counts <- as.matrix(read.delim("data/airway_counts.tsv", row.names = "gene"))
samples <- read.delim("data/airway_samples.tsv", row.names = "sample", stringsAsFactors = TRUE)
samples$dex <- relevel(samples$dex, "untrt")
cat(sprintf("genes %d samples %d reads %.0f\n", nrow(counts), ncol(counts), sum(counts)))

# Genes with hardly any reads say nothing.
counts <- counts[rowSums(counts) >= 10, ]
cat(sprintf("genes with at least 10 reads %d\n", nrow(counts)))

# The count model. Its size factors say how deeply each sample was sequenced.
fit <- DESeq(DESeqDataSetFromMatrix(counts, samples, ~ cell + dex), quiet = TRUE)
cat("size factors ", paste(sprintf("%.4f", sizeFactors(fit)), collapse = " "), "\n", sep = "")
counted <- results(fit, name = "dex_trt_vs_untrt")

# Logarithms of counts per million: a linear model for each gene, with the
# variances drawn towards a common value. The totals are evened out with the
# size factors: a few busy genes can make up a large part of a plain total.
totals <- sizeFactors(fit) * mean(colSums(counts))
logcpm <- log2(sweep(counts, 2, totals, "/") * 1e6 + 1)
linear <- eBayes(lmFit(logcpm, model.matrix(~ cell + dex, samples)))
cat(sprintf("linear model: prior variance %.4f with %.3f degrees of freedom\n",
            linear$s2.prior, linear$df.prior))
res <- topTable(linear, coef = "dextrt", number = Inf, sort.by = "P")
hits <- res[res$adj.P.Val < 0.05, ]
cat(sprintf("significant %d: up %d down %d\n", nrow(hits), sum(hits$logFC > 0), sum(hits$logFC < 0)))
cat("gene log2fc t padj\n")
top <- head(res, 8)
cat(sprintf("%s %.4f %.3f %.3e\n", rownames(top), top$logFC, top$t, top$adj.P.Val), sep = "")

# Genes the paper names as answering to the steroid, by both models.
named <- c(DUSP1 = "ENSG00000120129", KLF15 = "ENSG00000163884", PER1 = "ENSG00000179094",
           TSC22D3 = "ENSG00000157514", CRISPLD2 = "ENSG00000103196")
cat("gene log2fc by the linear model, by the count model\n")
cat(sprintf("%s %.1f %.1f\n", names(named), res[named, "logFC"], counted[named, "log2FoldChange"]), sep = "")
