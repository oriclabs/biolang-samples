# Which gene sets sit at the top or at the bottom of a ranking? Gene set
# enrichment analysis (Subramanian et al. 2005) of 400 genes and five sets,
# with fgsea.
suppressPackageStartupMessages(library(fgsea))
ranking <- read.delim("data/gene_ranking.tsv")
sets <- gmtPathways("data/ranking_sets.gmt")

set.seed(1)
results <- suppressWarnings(fgseaSimple(sets, setNames(ranking$score, ranking$gene), nperm = 1000,
                                        BPPARAM = BiocParallel::SerialParam()))
results <- results[order(results$pathway), ]
# The p-value comes from shuffled scores, so it is not the same to the last
# digit everywhere; on which side of 0.05 it is does not change.
cat(sprintf("%s score %.4f, leading edge %d, %s\n", results$pathway, results$ES, lengths(results$leadingEdge),
            ifelse(results$pval < 0.05, "enriched", "not enriched")), sep = "")
