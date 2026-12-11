# FASTA: read a multi-record file, report length, GC and N bases per record,
# file totals and N50, keep the long GC-rich records, write them out and read
# the written file back.
#
# letterFrequency(x, "GC", as.prob = TRUE) divides by the full width, N
# included. Dividing by the A/C/G/T count instead leaves the N run in
# contig05 out of the denominator, as gc_fraction and BioLang do.
# readDNAStringSet uppercases soft-masked (lowercase) bases as it reads.

suppressPackageStartupMessages(library(Biostrings))

n50 <- function(lengths) {
  sorted <- sort(lengths, decreasing = TRUE)
  sorted[which(2 * cumsum(sorted) >= sum(sorted))[1]]
}

contigs <- readDNAStringSet("data/assembly_contigs.fa")
ids <- sub(" .*", "", names(contigs))
lengths <- width(contigs)
gc <- as.vector(letterFrequency(contigs, "GC") / letterFrequency(contigs, "ACGT"))
n <- as.vector(letterFrequency(contigs, "N"))

cat("records: ", length(contigs), "\n", sep = "")
cat(sprintf("%s length=%d gc=%.4f n=%d\n", ids, lengths, gc, n), sep = "")

cat("total_bp: ", sum(lengths), "\n", sep = "")
cat("min_length: ", min(lengths), "\n", sep = "")
cat("max_length: ", max(lengths), "\n", sep = "")
cat(sprintf("mean_length: %.4f\n", mean(lengths)))
cat(sprintf("median_length: %.4f\n", median(lengths)))
cat("n50: ", n50(lengths), "\n", sep = "")
cat(sprintf("mean_gc: %.4f\n", mean(gc)))

keep <- lengths >= 300 & gc >= 0.45
kept <- contigs[keep]
cat("filter: length >= 300 and gc >= 0.45\n")
cat("kept: ", sum(keep), " [", paste(ids[keep], collapse = ", "), "]\n", sep = "")

dir.create("out/bioconductor/formats", recursive = TRUE, showWarnings = FALSE)
writeXStringSet(kept, "out/bioconductor/formats/filtered.fa")
cat("read back: ", length(readDNAStringSet("out/bioconductor/formats/filtered.fa")), "\n", sep = "")
