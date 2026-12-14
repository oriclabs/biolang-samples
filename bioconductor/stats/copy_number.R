# Where does a chromosome's copy number change? Log2 ratios of tumour to
# normal, cut into segments with DNAcopy.
suppressPackageStartupMessages(library(DNAcopy))
ratios <- scan("data/log2_ratios.txt", quiet = TRUE)
cat(length(ratios), "bins\n")
set.seed(1)
profile <- CNA(ratios, rep(1, length(ratios)), seq_along(ratios))
segments <- segment(profile, verbose = 0)$output
# DNAcopy rounds its means, so they are taken again.
for (i in seq_len(nrow(segments))) {
  s <- segments[i, ]
  average <- mean(ratios[s$loc.start:s$loc.end])
  cat(sprintf("bins %d to %d: mean %.3f, copies %d\n", s$loc.start, s$loc.end, average, round(2 * 2^average)))
}
