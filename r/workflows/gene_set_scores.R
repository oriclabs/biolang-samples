# Which gene sets sit at the top or at the bottom of a ranking? Gene set
# enrichment analysis (Subramanian et al. 2005) of 400 genes and five sets.
suppressPackageStartupMessages(library(biolang))

ranking <- read.delim("data/gene_ranking.tsv") # columns gene and score
sets <- bl$read_gmt("data/ranking_sets.gmt") # a named list: the genes of each set

results <- bl$gsea(ranking, sets)
results <- results[order(results$term, method = "radix"), ]
edge <- lengths(strsplit(results$leading_edge, ","))
# The p-value comes from shuffled scores, so it is not the same to the last
# digit everywhere; on which side of 0.05 it is does not change.
verdict <- ifelse(results$p_value < 0.05, "enriched", "not enriched")
cat(sprintf("%s score %.4f, leading edge %d, %s\n", results$term, results$es, edge, verdict), sep = "")
