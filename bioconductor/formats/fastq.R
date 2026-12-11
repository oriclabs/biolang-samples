# FASTQ quality: decode one read's Phred+33 scores, mean quality per read,
# 3' quality trimming, a mean-quality filter and a file summary.
#
# Trimming keeps a read up to the end of the rightmost 5-base window whose
# mean quality is at least 20; a read with no such window is trimmed to
# nothing. ShortRead's trimTailw uses a different rule (a count of low bases
# in a window), so the rule is written out here.

suppressPackageStartupMessages(library(Biostrings))

trim_end <- function(q, threshold, window = 5) {
  window <- min(window, length(q))
  for (end in rev(seq(window, length(q)))) {
    if (mean(q[(end - window + 1):end]) >= threshold) return(end)
  }
  0L
}

reads <- readQualityScaledDNAStringSet("data/reads.fastq")
ids <- sub(" .*", "", names(reads))
quals <- as(quality(reads), "IntegerList")
cat("reads: ", length(reads), "\n", sep = "")

scores <- quals[[1]]
cat(ids[1], " length: ", width(reads)[1], "\n", sep = "")
cat(ids[1], " first 10 phred: [", paste(head(scores, 10), collapse = ", "), "]\n", sep = "")
cat(sprintf("%s mean=%.4f min=%d max=%d\n", ids[1], mean(scores), min(scores), max(scores)))

read_means <- mean(quals)
cat("mean phred, first 5 reads:\n")
cat(sprintf("%s %.4f\n", ids[1:5], read_means[1:5]), sep = "")

kept_lengths <- vapply(as.list(quals), trim_end, integer(1), threshold = 20)
removed <- width(reads) - kept_lengths
cat("trim: 5-base window mean >= 20, from the 3' end\n")
cat("read005 length ", width(reads)[5], " -> ", kept_lengths[5], "\n", sep = "")
cat("reads trimmed: ", sum(removed > 0), "\n", sep = "")
cat("reads trimmed to nothing: ", sum(kept_lengths == 0), "\n", sep = "")
cat("bases removed: ", sum(removed), "\n", sep = "")

passing <- reads[read_means >= 25]
cat("filter mean phred >= 25: ", length(passing), " of ", length(reads), "\n", sep = "")
cat("passing bases: ", sum(width(passing)), "\n", sep = "")

all_scores <- unlist(quals)
cat("total_bases: ", length(all_scores), "\n", sep = "")
cat(sprintf("mean_length: %.4f\n", mean(width(reads))))
cat(sprintf("mean phred over all bases: %.4f\n", mean(all_scores)))
cat(sprintf("mean of per-read means: %.4f\n", mean(read_means)))
