# Joins, reshaping and missing values in R: dplyr joins, base reshape() for
# wide and long forms (tidyr's pivot_wider / pivot_longer do the same), and
# is.na / na.omit / replacement for missing values. Missing values print as NA.

suppressPackageStartupMessages(library(dplyr))

expr <- data.frame(
  gene = c("TP53", "TP53", "MYC", "MYC", "EGFR"),
  sample = c("S1", "S2", "S1", "S2", "S1"),
  tpm = c(12.5, NA, 30.1, 28.4, 7.2)
)
annotation <- data.frame(gene = c("TP53", "MYC", "KRAS"), chrom = c("chr17", "chr8", "chr12"))

na1 <- function(x) ifelse(is.na(x), "NA", sprintf("%.1f", x))
na <- function(x) ifelse(is.na(x), "NA", as.character(x))

cat("inner_join on gene\n")
j <- inner_join(expr, annotation, by = "gene") |> arrange(gene, sample)
cat(sprintf("%s %s %s %s\n", j$gene, j$sample, na1(j$tpm), j$chrom), sep = "")
cat("left_join on gene\n")
j <- left_join(expr, annotation, by = "gene") |> arrange(gene, sample)
cat(sprintf("%s %s %s %s\n", j$gene, j$sample, na1(j$tpm), na(j$chrom)), sep = "")
cat("anti_join: annotated genes with no expression rows\n")
j <- anti_join(annotation, expr, by = "gene")
cat(sprintf("%s %s\n", j$gene, j$chrom), sep = "")

# Long to wide: one column per sample. EGFR has no S2 row, so it gets NA.
wide <- reshape(expr, idvar = "gene", timevar = "sample", direction = "wide", sep = "_")
names(wide) <- sub("^tpm_", "", names(wide))
wide <- wide[order(wide$gene, method = "radix"), ]
cat(sprintf("pivot_wider sample/tpm: columns [%s]\n", paste(names(wide), collapse = ", ")))
cat(sprintf("%s %s %s\n", wide$gene, na1(wide$S1), na1(wide$S2)), sep = "")

# Wide back to long: every gene now has a row for every sample.
long <- reshape(wide, direction = "long", varying = c("S1", "S2"), v.names = "tpm",
                timevar = "sample", times = c("S1", "S2"), idvar = "gene")
long <- long[order(long$gene, long$sample, method = "radix"), ]
cat(sprintf("pivot_longer S1, S2: rows %d\n", nrow(long)))
cat(sprintf("%s %s %s\n", long$gene, long$sample, na1(long$tpm)), sep = "")

cat(sprintf("missing tpm %d of %d\n", sum(is.na(long$tpm)), nrow(long)))
cat(sprintf("mean tpm without missing %.4f\n", mean(long$tpm, na.rm = TRUE)))
cat(sprintf("drop_null rows %d\n", nrow(na.omit(long))))
filled <- long
filled$tpm[is.na(filled$tpm)] <- 0
cat(sprintf("fill_null 0: sum tpm %.4f missing %d\n", sum(filled$tpm), sum(is.na(filled$tpm))))

cat(sprintf("distinct genes %d\n", nrow(distinct(expr, gene, .keep_all = TRUE))))
cat("rows per gene\n")
counts <- count(expr, gene) |> arrange(gene)
cat(sprintf("%s %d\n", counts$gene, counts$n), sep = "")
