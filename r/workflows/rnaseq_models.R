# Differential expression with a batch in the design: negative binomial models
# of the counts (nb_fit) and moderated linear models of their logarithms
# (gene_lm_fit), both for ~ batch + condition.
#
# The two methods see the same 300 genes; 65 of them were simulated with a
# change. Significant means an adjusted p-value below 0.05.
suppressPackageStartupMessages(library(biolang))

counts <- read.delim("data/rnaseq_counts.tsv")
samples <- read.delim("data/rnaseq_samples.tsv")
design <- bl$model_matrix(samples, "~ batch + condition", list(rows = "sample"))
cat(sprintf("genes %d samples %d\n", nrow(counts), nrow(samples)))

# A test's table of genes, the smallest p-value first.
genes <- function(test) test$results[order(test$results$pvalue), ]

# Counts: size factors, dispersions, and a Wald test of the treatment.
fit <- bl$nb_fit(counts, design)
cat("size factors ", paste(sprintf("%.4f", fit$size_factors), collapse = " "), "\n", sep = "")
res <- genes(bl$nb_test(fit, "conditiontreated"))
hits <- subset(res, padj < 0.05)
cat(sprintf("negative binomial: up %d down %d\n", sum(hits$log2fc > 0), sum(hits$log2fc < 0)))
cat("gene log2fc se\n")
top <- head(res, 8)
cat(sprintf("%s %.2f %.2f\n", top$gene, top$log2fc, top$se), sep = "")

# Variance-stabilised counts, on a log2 scale, for plots and clustering.
stable <- bl$vst(fit)[top$gene[1], ]
by_condition <- tapply(stable, samples$condition, mean)
cat(sprintf("%s stabilised: control %.1f treated %.1f\n", top$gene[1],
            by_condition["control"], by_condition["treated"]))

# Logarithms of counts per million: a linear model for each gene, with the
# variances drawn towards a common value.
logcpm <- counts
logcpm[-1] <- lapply(counts[-1], function(x) log2(x / sum(x) * 1e6 + 1))
linear <- bl$gene_lm_fit(logcpm, design)
cat(sprintf("linear model: prior variance %.4f with %.3f degrees of freedom\n",
            linear$prior_variance, linear$prior_df))
moderated <- genes(bl$gene_lm_test(linear, "conditiontreated"))
found <- moderated$gene[moderated$padj < 0.05]
cat(sprintf("significant %d, also by the count model %d\n", length(found), sum(found %in% hits$gene)))
cat("gene log2fc t padj\n")
top <- head(moderated, 5)
cat(sprintf("%s %.4f %.3f %.3e\n", top$gene, top$log2fc, top$stat, top$padj), sep = "")
batch <- genes(bl$gene_lm_test(linear, "batchb"))
cat(sprintf("genes that differ between the batches %d\n", sum(batch$padj < 0.05)))
