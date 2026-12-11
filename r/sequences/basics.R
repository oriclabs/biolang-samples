# Sequence basics from R: a DNA string, validation, length, base counts, GC
# content, complement, reverse complement, transcription and translation.
# translate() stops at the first stop codon and leaves the stop out.
suppressPackageStartupMessages(library(biolang))

seq <- bl_dna("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG")
cat(sprintf("sequence %s\n", seq))
cat(sprintf("length %d\n", bl$seq_len(seq)))
cat(sprintf("valid %s\n", tolower(bl$validate_seq(seq))))

# dna() checks every letter against the IUPAC DNA codes; an error comes back
# to R as a condition of class biolang_error.
verdict <- tryCatch({
  bl$dna("ACGTX")
  "accepted"
}, biolang_error = function(e) "rejected")
cat(sprintf("invalid ACGTX: %s\n", verdict))

counts <- bl$base_counts(seq)                 # a named list
cat(sprintf("base_counts A %d C %d G %d T %d\n", counts$A, counts$C, counts$G, counts$T))
cat(sprintf("gc_content %.4f\n", bl$gc_content(seq)))

# N has no known GC state, so gc_content() leaves it out of the denominator.
cat(sprintf("gc_content GATTACANNGC %.4f\n", bl$gc_content(bl_dna("GATTACANNGC"))))

# Sequences come back as strings with a class (bl_dna, bl_rna, bl_protein).
cat(sprintf("complement %s\n", bl$complement(seq)))
cat(sprintf("reverse_complement %s\n", bl$reverse_complement(seq)))
cat(sprintf("transcription %s\n", bl$transcribe(seq)))
cat(sprintf("translation %s\n", bl$translate(seq)))
