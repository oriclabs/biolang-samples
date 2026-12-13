# The airway study (Himes et al. 2014): which genes does the steroid
# dexamethasone switch on or off in human airway smooth muscle cells? Four cell
# lines, each untreated and treated, so the design is ~ cell + dex.
#
# A negative binomial model of the counts (nb_fit), and a linear model of their
# logarithms for each gene (gene_lm_fit). Significant means an adjusted p-value
# below 0.05.
suppressPackageStartupMessages(library(biolang))

counts <- read.delim("data/airway_counts.tsv")
samples <- read.delim("data/airway_samples.tsv")
design <- bl$model_matrix(samples, "~ cell + dex", list(rows = "sample", reference = list(dex = "untrt")))
cat(sprintf("genes %d samples %d reads %.0f\n", nrow(counts), nrow(samples), sum(counts[-1])))

# Genes with hardly any reads say nothing.
counts <- counts[rowSums(counts[-1]) >= 10, ]
cat(sprintf("genes with at least 10 reads %d\n", nrow(counts)))

# The count model. Its size factors say how deeply each sample was sequenced.
fit <- bl$nb_fit(counts, design)
cat("size factors ", paste(sprintf("%.4f", fit$size_factors), collapse = " "), "\n", sep = "")
counted <- bl$nb_test(fit, "dextrt")$results

# Logarithms of counts per million: a linear model for each gene, with the
# variances drawn towards a common value. The totals are evened out with the
# size factors: a few busy genes can make up a large part of a plain total.
totals <- fit$size_factors * mean(colSums(counts[-1]))
logcpm <- counts
logcpm[-1] <- Map(function(x, total) log2(x / total * 1e6 + 1), counts[-1], totals)
linear <- bl$gene_lm_fit(logcpm, design)
cat(sprintf("linear model: prior variance %.4f with %.3f degrees of freedom\n",
            linear$prior_variance, linear$prior_df))
res <- bl$gene_lm_test(linear, "dextrt")$results
hits <- subset(res, padj < 0.05)
cat(sprintf("significant %d: up %d down %d\n", nrow(hits), sum(hits$log2fc > 0), sum(hits$log2fc < 0)))
cat("gene log2fc t padj\n")
top <- head(res[order(res$pvalue), ], 8)
cat(sprintf("%s %.4f %.3f %.3e\n", top$gene, top$log2fc, top$stat, top$padj), sep = "")

# Genes the paper names as answering to the steroid, by both models.
named <- c(DUSP1 = "ENSG00000120129", KLF15 = "ENSG00000163884", PER1 = "ENSG00000179094",
           TSC22D3 = "ENSG00000157514", CRISPLD2 = "ENSG00000103196")
change <- function(table) table$log2fc[match(named, table$gene)]
cat("gene log2fc by the linear model, by the count model\n")
cat(sprintf("%s %.1f %.1f\n", names(named), change(res), change(counted)), sep = "")
