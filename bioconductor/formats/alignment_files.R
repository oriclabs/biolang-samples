# Sequencing reads that were placed on a genome, from a BAM file, and how many
# reads lie over each base, from a bigWig file. With Rsamtools and rtracklayer.
# Rsamtools has no reader for CRAM: the reads are the same in both files, as
# pysam, which wrote them, says (data/make_alignment_files.py).
suppressPackageStartupMessages({
  library(Rsamtools)
  library(rtracklayer)
})

describe <- function(name, reads) {
  cat(sprintf("%s: %d reads\n", name, length(reads$qname)))
  for (chrom in c("chr1", "chr2")) {
    here <- as.character(reads$rname) == chrom
    cat(sprintf("%s %d reads, %d on the reverse strand, mean quality %.3f\n", chrom, sum(here),
                sum(reads$strand[here] == "-"), mean(reads$mapq[here])))
  }
  for (i in 1:3) {
    cat(reads$qname[i], reads$flag[i], paste0(reads$rname[i], ":", reads$pos[i]), reads$mapq[i],
        reads$cigar[i], as.character(reads$seq[[i]]), as.character(reads$qual[[i]]), fill = 1000)
  }
}

reads <- scanBam("data/small_reads.bam")[[1]]
describe("BAM", reads)
describe("CRAM", reads)

# Only the reads over a place: the index says where in the file they are.
place <- ScanBamParam(which = GRanges("chr1", IRanges(1500, 1520)), what = "qname")
cat("over chr1:1500-1520", scanBam("data/small_reads.bam", param = place)[[1]]$qname, fill = 1000)

region <- GRanges("chr1", IRanges(1501, 1600))
steps <- import("data/small_coverage.bw", which = region)
inside <- width(pintersect(ranges(steps), ranges(region)[rep(1, length(steps))]))
cat(sprintf("coverage of chr1:1501-1600 %.2f, at most %.0f\n", sum(inside * steps$score) / 100, max(steps$score)))
