# VCF: read a small call set, count SNPs, indels and multi-allelic sites,
# filter on QUAL and the INFO field DP, and compute the transition /
# transversion ratio.
#
# SNPs and indels are counted at biallelic sites; a site with two ALT
# alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
# is a single-base change counts once, so the A>C,G site adds one
# transversion and one transition. QUAL "." means the caller gave none.
suppressPackageStartupMessages(library(biolang))

# "key count, key count" from count_by()'s list of {key, count} records.
key_counts <- function(counts) {
  keys <- vapply(counts, function(r) r$key, character(1))
  n <- vapply(counts, function(r) r$count, integer(1))
  o <- order(keys, method = "radix")
  paste(keys[o], n[o], collapse = ", ")
}

# read_vcf() returns a list of Variant values. R cannot look inside them, but
# they go back to BioLang unchanged; to_table() gives a data.frame of the
# fixed columns.
calls <- bl$read_vcf("data/sample_calls.vcf")
table <- bl$to_table(calls)
cat(sprintf("records: %d\n", length(calls)))
cat(sprintf("filter values: %s\n", key_counts(bl$count_by(calls, "filter"))))
cat(sprintf("missing QUAL: %d\n", sum(is.na(table$qual))))

multiallelic <- vapply(calls, bl$is_multiallelic, logical(1))
biallelic <- calls[!multiallelic]
cat(sprintf("snps: %d\n", sum(vapply(biallelic, bl$is_snp, logical(1)))))
cat(sprintf("indels: %d\n", sum(vapply(biallelic, bl$is_indel, logical(1)))))
multi <- calls[multiallelic]
cat(sprintf("multi-allelic: %d\n", length(multi)))

# INFO fields are read in BioLang, with a lambda, and come back as records.
sites <- bl_eval("multi |> map(|v| {chrom: v.chrom, pos: v.pos, ref: v.ref, alt: v.alt, af: v.info.AF})",
                 bindings = list(multi = multi))
for (v in sites) {
  cat(sprintf("%s:%d %s>%s AF=[%s]\n", v$chrom, v$pos, v$ref, v$alt,
              paste(sprintf("%.2f", v$af), collapse = ", ")))
}

kept <- bl_eval("calls |> filter(|v| v.qual >= 30 && v.info.DP >= 10)",
                bindings = list(calls = calls))
kept_table <- bl$to_table(kept)
cat(sprintf("QUAL >= 30 and DP >= 10: %d\n", length(kept)))
cat(sprintf("kept: %s\n", paste0(kept_table$chrom, ":", kept_table$pos, collapse = " ")))
cat(sprintf("kept per chromosome: %s\n", key_counts(bl$count_by(kept, "chrom"))))

stats <- bl$variant_stats(kept_table)
cat(sprintf("kept transitions: %d\n", stats$transitions))
cat(sprintf("kept transversions: %d\n", stats$transversions))
cat(sprintf("kept ti/tv: %.4f\n", bl$tstv_ratio(kept)))
cat(sprintf("all records ti/tv: %.4f\n", bl$tstv_ratio(calls)))
