# Over-representation analysis: is each gene set over-represented in the
# query genes, against a background of every gene that could have been picked?
# p = P(X >= overlap) for X hypergeometric (upper tail, overlap included),
# then Benjamini-Hochberg across all sets, those with no overlap included.
suppressPackageStartupMessages(library(biolang))

background <- bl$read_lines("data/ora_background.txt")   # character vectors
query <- bl$read_lines("data/ora_query.txt")
sets <- bl$read_gmt("data/ora_sets.gmt")                  # a named list of character vectors

results <- bl$enrich(query, sets, length(background))      # a data.frame
results <- results[order(results$fdr, results$term, method = "radix"), ]

cat(sprintf("background %d query %d sets %d\n", length(background), length(query), length(sets)))
cat("term size overlap pvalue padj\n")
cat(sprintf("%s %d %d %.3e %.3e\n", results$term, lengths(sets[results$term]), results$overlap,
            results$p_value, results$fdr), sep = "")
