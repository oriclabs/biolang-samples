# Two questions about genotypes: are they in Hardy-Weinberg proportions, and
# how far apart are two populations? With chisq.test and hierfstat.
suppressPackageStartupMessages(library(hierfstat))

# People with two, one and no reference alleles, at three places.
places <- list(rs1 = c(298, 489, 213), rs2 = c(1469, 138, 5), rs3 = c(120, 60, 20))
for (name in names(places)) {
  seen <- places[[name]]
  p <- (2 * seen[1] + seen[2]) / (2 * sum(seen))
  shares <- c(p^2, 2 * p * (1 - p), (1 - p)^2)
  # chisq.test takes the frequencies as given; one was estimated from the data.
  test <- suppressWarnings(chisq.test(seen, p = shares))
  pvalue <- pchisq(test$statistic, df = 1, lower.tail = FALSE)
  cat(sprintf("%s p=%.4f expected %.2f %.2f %.2f chi2=%.4f pvalue=%.4e\n",
              name, p, test$expected[1], test$expected[2], test$expected[3], test$statistic, pvalue))
}

# Reference alleles and all alleles at five places, in each population.
north <- rbind(c(10, 40), c(25, 40), c(38, 40), c(3, 40), c(20, 38))
south <- rbind(c(22, 36), c(24, 36), c(30, 36), c(9, 34), c(18, 36))
# hierfstat takes one row for each chromosome, and NA where one was not read.
chromosomes <- function(counts) {
  apply(counts, 1, \(n) c(rep(1, n[1]), rep(2, n[2] - n[1]), rep(NA, 40 - n[2])))
}
fst <- function(a, b) {
  alleles <- data.frame(population = rep(1:2, each = 40), rbind(chromosomes(a), chromosomes(b)))
  wc(alleles, diploid = FALSE)$FST
}
cat(sprintf("fst %.6f\n", fst(north, south)))
cat(sprintf("fst with itself %.6f\n", fst(north, north)))
