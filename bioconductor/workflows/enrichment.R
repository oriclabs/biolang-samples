# Over-representation analysis: is each gene set over-represented in the
# query genes, against a background of every gene that could have been picked?
# p = P(X >= overlap) for X hypergeometric (upper tail, overlap included:
# phyper(overlap - 1, ..., lower.tail = FALSE)), then Benjamini-Hochberg
# across all sets, those with no overlap included.

background <- readLines("data/ora_background.txt")
query <- readLines("data/ora_query.txt")
gmt <- strsplit(readLines("data/ora_sets.gmt"), "\t")
sets <- setNames(lapply(gmt, function(x) x[-(1:2)]), sapply(gmt, `[`, 1))

size <- lengths(sets)
overlap <- sapply(sets, function(genes) length(intersect(genes, query)))
# phyper(q, white balls, black balls, draws): white = genes in the set.
pvalue <- phyper(overlap - 1, size, length(background) - size, length(query), lower.tail = FALSE)
padj <- p.adjust(pvalue, method = "BH")
o <- order(padj, names(sets), method = "radix")

cat(sprintf("background %d query %d sets %d\n", length(background), length(query), length(sets)))
cat("term size overlap pvalue padj\n")
cat(sprintf("%s %d %d %.3e %.3e\n", names(sets)[o], size[o], overlap[o], pvalue[o], padj[o]), sep = "")
