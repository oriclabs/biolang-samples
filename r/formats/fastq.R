# FASTQ quality: decode one read's Phred+33 scores, mean quality per read,
# 3' quality trimming, a mean-quality filter and a file summary.
#
# Trimming keeps a read up to the end of the rightmost 5-base window whose
# mean quality is at least 20; a read with no such window is trimmed to
# nothing. trim_quality takes the quality string and returns the part kept.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")

# read_fastq() returns a data.frame: id, description, seq, length, quality.
reads <- bl$read_fastq("data/reads.fastq")
cat(sprintf("reads: %d\n", nrow(reads)))

id <- reads$id[1]
quality <- reads$quality[1]
scores <- bl$parse_qual(quality)               # an integer vector
cat(sprintf("%s length: %d\n", id, reads$length[1]))
cat(sprintf("%s first 10 phred: %s\n", id, show(head(scores, 10))))
cat(sprintf("%s mean=%.4f min=%d max=%d\n", id, bl$mean_phred(quality),
            bl$min_phred(quality), bl$max_phred(quality)))

mean_q <- vapply(reads$quality, bl$mean_phred, numeric(1), USE.NAMES = FALSE)
cat("mean phred, first 5 reads:\n")
cat(sprintf("%s %.4f\n", head(reads$id, 5), head(mean_q, 5)), sep = "")

kept_lengths <- vapply(reads$quality, function(q) nchar(bl$trim_quality(q, 20L)),
                       integer(1), USE.NAMES = FALSE)
removed <- reads$length - kept_lengths
cat("trim: 5-base window mean >= 20, from the 3' end\n")
cat(sprintf("read005 length %d -> %d\n", reads$length[5], kept_lengths[5]))
cat(sprintf("reads trimmed: %d\n", sum(removed > 0)))
cat(sprintf("reads trimmed to nothing: %d\n", sum(kept_lengths == 0)))
cat(sprintf("bases removed: %d\n", sum(removed)))

passing <- reads[mean_q >= 25, ]
cat(sprintf("filter mean phred >= 25: %d of %d\n", nrow(passing), nrow(reads)))
cat(sprintf("passing bases: %d\n", sum(passing$length)))

# fastq_stats() takes FASTQ text, not a path.
stats <- bl$fastq_stats(bl$read_text("data/reads.fastq"))
cat(sprintf("total_bases: %d\n", stats$total_bases))
cat(sprintf("mean_length: %.4f\n", stats$mean_length))
cat(sprintf("mean phred over all bases: %.4f\n", stats$mean_quality))
cat(sprintf("mean of per-read means: %.4f\n", bl$mean(mean_q)))
