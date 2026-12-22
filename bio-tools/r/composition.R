# The length and GC content of each sequence in a FASTA file.
suppressPackageStartupMessages(library(biolang))

sequences <- bl$read_fasta("sequences.fasta")
gc <- vapply(sequences$seq, bl$gc_content, numeric(1))

cat("id length gc\n")
cat(sprintf("%s %d %.4f\n", sequences$id, sequences$length, gc), sep = "")
