# Two steps of an RNA-seq analysis that decide what the list of genes looks
# like: how the samples are made comparable, and how far the changes of genes
# with few reads are pulled towards zero.
suppressPackageStartupMessages(library(biolang))

counts <- read.delim("data/rnaseq_counts.tsv")
samples <- read.delim("data/rnaseq_samples.tsv")

# Trimmed means of M values (Robinson & Oshlack 2010).
cat("tmm", sprintf("%.4f", bl$tmm_factors(counts)$factors), "\n")

# A model of the counts, and its changes with and without shrinking (Love et al. 2014).
design <- bl$model_matrix(samples, "~ batch + condition", list(rows = "sample"))
fit <- bl$nb_fit(counts, design)
shrunken <- bl$nb_shrink(fit, "conditiontreated", list(prior = "normal"))$results
first <- head(shrunken, 6)
cat(sprintf("%s log2 change %.2f, shrunken %.2f\n", first$gene, first$unshrunk, first$log2fc), sep = "")
