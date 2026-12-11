# VCF: read a small call set, count SNPs, indels and multi-allelic sites,
# filter on QUAL and the INFO field DP, and compute the transition /
# transversion ratio.
#
# isSNV() and isIndel() count only biallelic sites by default
# (singleAltOnly = TRUE); a site with two ALT alleles is counted only as
# multi-allelic. For Ti/Tv, expand() gives each ALT allele its own row, so
# the A>C,G site adds one transversion and one transition. QUAL "." reads
# as NA.

suppressPackageStartupMessages(library(VariantAnnotation))

counts <- function(x) {
  tab <- table(x)
  keys <- sort(names(tab), method = "radix")
  paste(keys, as.vector(tab[keys]), collapse = ", ")
}

ti_tv <- function(v) {
  ex <- expand(v)
  snv <- isSNV(ex)
  c(ti = sum(snv & isTransition(ex)), tv = sum(snv & !isTransition(ex)))
}

calls <- readVcf("data/sample_calls.vcf")
qual <- fixed(calls)$QUAL
dp <- info(calls)$DP
chrom <- as.character(seqnames(calls))
pos <- start(calls)
n_alt <- lengths(alt(calls))

cat("records: ", length(calls), "\n", sep = "")
cat("filter values: ", counts(fixed(calls)$FILTER), "\n", sep = "")
cat("missing QUAL: ", sum(is.na(qual)), "\n", sep = "")

cat("snps: ", sum(isSNV(calls)), "\n", sep = "")
cat("indels: ", sum(isIndel(calls)), "\n", sep = "")
multi <- calls[n_alt > 1]
cat("multi-allelic: ", length(multi), "\n", sep = "")
for (i in seq_along(multi)) {
  alts <- paste(as.character(alt(multi)[[i]]), collapse = ",")
  af <- paste(sprintf("%.2f", info(multi)$AF[[i]]), collapse = ", ")
  cat(as.character(seqnames(multi))[i], ":", start(multi)[i], " ",
      as.character(ref(multi)[i]), ">", alts, " AF=[", af, "]\n", sep = "")
}

keep <- !is.na(qual) & qual >= 30 & dp >= 10
kept <- calls[keep]
cat("QUAL >= 30 and DP >= 10: ", sum(keep), "\n", sep = "")
cat("kept: ", paste0(chrom[keep], ":", pos[keep], collapse = " "), "\n", sep = "")
cat("kept per chromosome: ", counts(chrom[keep]), "\n", sep = "")

kept_counts <- ti_tv(kept)
all_counts <- ti_tv(calls)
cat("kept transitions: ", kept_counts[["ti"]], "\n", sep = "")
cat("kept transversions: ", kept_counts[["tv"]], "\n", sep = "")
cat(sprintf("kept ti/tv: %.4f\n", kept_counts[["ti"]] / kept_counts[["tv"]]))
cat(sprintf("all records ti/tv: %.4f\n", all_counts[["ti"]] / all_counts[["tv"]]))
