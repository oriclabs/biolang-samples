# Joins, reshaping and missing values on two small R data.frames: expression
# in long form (one row per gene and sample, one value missing as NA, one row
# absent) and a gene annotation. NA goes to BioLang as nil and comes back as
# NA, which sprintf() prints as NA.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")

expr <- data.frame(
  gene = c("TP53", "TP53", "MYC", "MYC", "EGFR"),
  sample = c("S1", "S2", "S1", "S2", "S1"),
  tpm = c(12.5, NA, 30.1, 28.4, 7.2)
)
annotation <- data.frame(
  gene = c("TP53", "MYC", "KRAS"),
  chrom = c("chr17", "chr8", "chr12")
)

# Joins match rows on the key column; sort the result to print it.
cat("inner_join on gene\n")
j <- bl$arrange(bl$inner_join(expr, annotation, "gene"), "gene", "sample")
cat(sprintf("%s %s %.1f %s\n", j$gene, j$sample, j$tpm, j$chrom), sep = "")
cat("left_join on gene\n")
j <- bl$arrange(bl$left_join(expr, annotation, "gene"), "gene", "sample")
cat(sprintf("%s %s %.1f %s\n", j$gene, j$sample, j$tpm, j$chrom), sep = "")
cat("anti_join: annotated genes with no expression rows\n")
j <- bl$anti_join(annotation, expr, "gene")
cat(sprintf("%s %s\n", j$gene, j$chrom), sep = "")

# Long to wide: one column per sample. EGFR has no S2 row, so it gets NA.
wide <- bl$arrange(bl$pivot_wider(expr, "sample", "tpm"), "gene")
cat(sprintf("pivot_wider sample/tpm: columns %s\n", show(names(wide))))
cat(sprintf("%s %.1f %.1f\n", wide$gene, wide$S1, wide$S2), sep = "")

# Wide back to long: every gene now has a row for every sample.
long <- bl$arrange(bl$pivot_longer(wide, c("S1", "S2"), "sample", "tpm"), "gene", "sample")
cat(sprintf("pivot_longer S1, S2: rows %d\n", nrow(long)))
cat(sprintf("%s %s %.1f\n", long$gene, long$sample, long$tpm), sep = "")

# Missing values: count them, drop the rows that have them, or fill them.
cat(sprintf("missing tpm %d of %d\n", sum(is.na(long$tpm)), nrow(long)))
cat(sprintf("mean tpm without missing %.4f\n", bl$col_mean(long, "tpm")))
cat(sprintf("drop_null rows %d\n", nrow(bl$drop_null(long))))
filled <- bl$fill_null(long, 0.0)
cat(sprintf("fill_null 0: sum tpm %.4f missing %d\n", bl$sum(filled$tpm), sum(is.na(filled$tpm))))

# distinct keeps the first row of each gene; count_by counts rows per gene
# as a list of {key, count} records, most frequent first.
cat(sprintf("distinct genes %d\n", nrow(bl$distinct(expr, "gene"))))
cat("rows per gene\n")
counts <- bl$count_by(expr, "gene")
keys <- vapply(counts, function(r) r$key, character(1))
n <- vapply(counts, function(r) r$count, integer(1))
o <- order(keys, method = "radix")
cat(sprintf("%s %d\n", keys[o], n[o]), sep = "")
