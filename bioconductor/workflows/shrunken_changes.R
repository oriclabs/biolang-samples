# Two steps of an RNA-seq analysis that decide what the list of genes looks
# like: how the samples are made comparable, and how far the changes of genes
# with few reads are pulled towards zero. With edgeR and DESeq2.
suppressPackageStartupMessages({
  library(edgeR)
  library(DESeq2)
})
counts <- as.matrix(read.delim("data/rnaseq_counts.tsv", row.names = 1))
samples <- read.delim("data/rnaseq_samples.tsv", stringsAsFactors = TRUE)

# Trimmed means of M values (Robinson & Oshlack 2010).
factors <- normLibSizes(DGEList(counts))$samples$norm.factors
cat("tmm ", paste(sprintf("%.4f", factors), collapse = " "), "\n", sep = "")

# A model of the counts, and its changes with and without shrinking (Love et al. 2014).
# minReplicatesForReplace: no counts are replaced.
fit <- DESeq(DESeqDataSetFromMatrix(counts, samples, ~ batch + condition), quiet = TRUE, minReplicatesForReplace = Inf)
plain <- results(fit, name = "condition_treated_vs_control")
# The prior is as wide as in the paper: its 97.5% point is the 95% point of the
# sizes of the changes. lfcShrink() now weights the genes when it looks for that.
sizes <- abs(plain$log2FoldChange)
width <- quantile(sizes[sizes < 10], 0.95, na.rm = TRUE) / qnorm(0.975)
shrunken <- results(nbinomWaldTest(fit, betaPrior = TRUE, betaPriorVar = c(1e6, 1e6, unname(width)^2),
                                   modelMatrixType = "standard", quiet = TRUE),
                    name = "condition_treated_vs_control")
genes <- sprintf("gene%03d", 1:6)
cat(sprintf("%s log2 change %.2f, shrunken %.2f\n", genes, plain[genes, ]$log2FoldChange,
            shrunken[genes, ]$log2FoldChange), sep = "")
