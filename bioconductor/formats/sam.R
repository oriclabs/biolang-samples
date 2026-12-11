# SAM: read a small alignment file, count mapped and unmapped records,
# decode the FLAG bits, filter on MAPQ, and count alignments per chromosome.
#
# Rsamtools reads BAM, so asBam() converts the SAM file first (it also sorts
# the records by position). Every line is a record: secondary (flag 256) and
# supplementary (2048) alignments are extra records for a read already
# counted. As samtools flagstat does, the pair counts are over primary
# records only. An unmapped read can still carry its mate's RNAME and POS,
# so per-chromosome counts use mapped records only. SAM POS is 1-based; the
# BED interval of an alignment is [POS - 1, POS - 1 + aligned length).

suppressPackageStartupMessages({
  library(Rsamtools)
  library(cigarillo)
})

names12 <- c("PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
             "READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY")

dir.create("out/bioconductor/formats", recursive = TRUE, showWarnings = FALSE)
bam <- asBam("data/small_alignments.sam", "out/bioconductor/formats/small_alignments",
             overwrite = TRUE, indexDestination = FALSE)

lens <- scanBamHeader(bam)[[1]]$targets
cat("reference sequences: ", paste(names(lens), lens, collapse = ", "), "\n", sep = "")

r <- scanBam(bam, param = ScanBamParam(what = c("qname", "flag", "rname", "pos", "mapq", "cigar")))[[1]]
bits <- bamFlagAsBitMatrix(r$flag)
colnames(bits) <- names12
primary <- bits[, "SECONDARY"] == 0 & bits[, "SUPPLEMENTARY"] == 0
mapped <- bits[, "UNMAP"] == 0

cat("records: ", length(r$flag), "\n", sep = "")
cat("mapped: ", sum(mapped), "\n", sep = "")
cat("unmapped: ", sum(!mapped), "\n", sep = "")
cat("primary: ", sum(primary), "\n", sep = "")
cat("secondary: ", sum(bits[, "SECONDARY"]), "\n", sep = "")
cat("supplementary: ", sum(bits[, "SUPPLEMENTARY"]), "\n", sep = "")
cat("duplicates: ", sum(bits[, "DUP"]), "\n", sep = "")
cat("qc fail: ", sum(bits[, "QCFAIL"]), "\n", sep = "")
cat("paired (primary): ", sum(bits[primary, "PAIRED"]), "\n", sep = "")
cat("properly paired (primary): ", sum(bits[primary, "PROPER_PAIR"]), "\n", sep = "")
cat("read1 (primary): ", sum(bits[primary, "READ1"]), "\n", sep = "")
cat("read2 (primary): ", sum(bits[primary, "READ2"]), "\n", sep = "")

per_chrom <- table(as.character(r$rname[mapped]))
keys <- sort(names(per_chrom), method = "radix")
cat("mapped per chromosome: ", paste(keys, per_chrom[keys], collapse = ", "), "\n", sep = "")
good <- primary & mapped & r$mapq >= 30
cat("primary mapped, MAPQ >= 30: ", sum(good), "\n", sep = "")
cat("primary mapped, MAPQ >= 30, not duplicate: ", sum(good & bits[, "DUP"] == 0), "\n", sep = "")

# The first record of the SAM file: r001, first in pair
i <- which(r$qname == "r001" & bits[, "READ1"] == 1 & primary)
start <- r$pos[i] - 1L
width <- cigar_extent_along_ref(r$cigar[i])
cat(sprintf("r001 SAM POS %d CIGAR %s -> BED %s:%d-%d\n", r$pos[i], r$cigar[i],
            as.character(r$rname[i]), start, start + width))

cat("flags:\n")
for (flag in sort(unique(r$flag))) {
  set <- names12[bitwAnd(flag, bitwShiftL(1L, 0:11)) != 0]
  cat(flag, " ", paste(set, collapse = ","), "\n", sep = "")
}
