# Two questions about genotypes: are they in Hardy-Weinberg proportions, and
# how far apart are two populations?
suppressPackageStartupMessages(library(biolang))

# People with two, one and no reference alleles, at three places.
places <- list(rs1 = c(298L, 489L, 213L), rs2 = c(1469L, 138L, 5L), rs3 = c(120L, 60L, 20L))
for (name in names(places)) {
  n <- places[[name]]
  t <- bl$hwe_test(n[1], n[2], n[3])
  cat(sprintf("%s p=%.4f expected %.2f %.2f %.2f chi2=%.4f pvalue=%.4e\n", name, t$p_ref,
              t$expected_aa, t$expected_ab, t$expected_bb, t$chi2, t$pvalue))
}

# Reference alleles and all alleles at five places, in each population.
north <- data.frame(ref = c(10L, 25L, 38L, 3L, 20L), all = c(40L, 40L, 40L, 40L, 38L))
south <- data.frame(ref = c(22L, 24L, 30L, 9L, 18L), all = c(36L, 36L, 36L, 34L, 36L))
cat(sprintf("fst %.6f\n", bl$fst_weir_cockerham(north, south)))
cat(sprintf("fst with itself %.6f\n", bl$fst_weir_cockerham(north, north)))
