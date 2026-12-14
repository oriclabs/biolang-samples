# Sequencing reads that were placed on a genome, from a BAM and a CRAM file, and
# how many reads lie over each base, from a bigWig file.
suppressPackageStartupMessages(library(biolang))

describe <- function(name, reads) {
  cat(sprintf("%s: %d reads\n", name, nrow(reads)))
  for (chrom in c("chr1", "chr2")) {
    here <- reads[reads$rname == chrom, ]
    cat(sprintf("%s %d reads, %d on the reverse strand, mean quality %.3f\n", chrom, nrow(here),
                sum(here$is_reverse), bl$mean(here$mapq)))
  }
  r <- head(reads, 3)
  cat(sprintf("%s %d %s:%d %d %s %s %s\n", r$qname, r$flag, r$rname, r$pos, r$mapq, r$cigar,
              r$seq, r$qual), sep = "")
}

describe("BAM", bl$read_bam("data/small_reads.bam"))
# CRAM files are smaller, as they leave out what the genome already says.
describe("CRAM", bl$read_cram("data/small_reads.cram", list(reference = "data/small_reference.fa")))

# Only the reads over a place: the index says where in the file they are.
over <- bl$read_bam("data/small_reads.bam", "chr1:1500-1520")
cat("over chr1:1500-1520", over$qname, "\n")

# Each step is a stretch of bases with as many reads. The first and the last one
# reach over the ends of the region.
steps <- bl$read_bigwig("data/small_coverage.bw", "chr1:1501-1600")
bases <- pmin(steps$end, 1600) - pmax(steps$start, 1500)
cat(sprintf("coverage of chr1:1501-1600 %.2f, at most %.0f\n", sum(bases * steps$value) / 100,
            max(steps$value)))
