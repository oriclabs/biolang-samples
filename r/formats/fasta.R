# FASTA: read a multi-record file, report length, GC and N bases per record,
# file totals and N50, keep the long GC-rich records, write them out and read
# the written file back.
#
# GC is G+C over the bases whose GC state is known, so the N run in contig05
# is left out of its denominator. read_fasta uppercases soft-masked
# (lowercase) bases as it reads.
suppressPackageStartupMessages(library(biolang))

# read_fasta() returns a data.frame: id, description, seq (a list column of
# bl_dna values) and length.
contigs <- bl$read_fasta("data/assembly_contigs.fa")
cat(sprintf("records: %d\n", nrow(contigs)))
gc <- vapply(contigs$seq, bl$gc_content, numeric(1))
for (i in seq_len(nrow(contigs))) {
  n <- bl$base_counts(contigs$seq[[i]])$N
  cat(sprintf("%s length=%d gc=%.4f n=%d\n", contigs$id[i], contigs$length[i], gc[i], n))
}

stats <- bl$fasta_stats("data/assembly_contigs.fa")
cat(sprintf("total_bp: %d\n", stats$total_bp))
cat(sprintf("min_length: %d\n", stats$min_length))
cat(sprintf("max_length: %d\n", stats$max_length))
cat(sprintf("mean_length: %.4f\n", stats$mean_length))
cat(sprintf("median_length: %.4f\n", stats$median_length))
cat(sprintf("n50: %d\n", bl$n50(contigs$length)))
cat(sprintf("mean_gc: %.4f\n", stats$mean_gc))

kept <- contigs[contigs$length >= 300 & gc >= 0.45, ]
cat("filter: length >= 300 and gc >= 0.45\n")
cat(sprintf("kept: %d [%s]\n", nrow(kept), paste(kept$id, collapse = ", ")))

# The data.frame goes back to BioLang as a table, which write_fasta() takes.
dir.create("out/r/formats", recursive = TRUE, showWarnings = FALSE)
invisible(bl$write_fasta(kept, "out/r/formats/filtered.fa"))
cat(sprintf("read back: %d\n", nrow(bl$read_fasta("out/r/formats/filtered.fa"))))
