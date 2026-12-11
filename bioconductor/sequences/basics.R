# Sequence basics: a DNA sequence, validation, length, base counts, GC content,
# complement, reverse complement, transcription and translation.
# Biostrings' translate() goes on past a stop codon; the sample cuts at the
# first "*" so it answers what BioLang's translate() answers.
suppressPackageStartupMessages(library(Biostrings))

seq <- DNAString("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG")
cat("sequence ", as.character(seq), "\n", sep = "")
cat("length ", length(seq), "\n", sep = "")
# BioLang's validate_seq() accepts A, C, G, T and N only.
valid <- all(strsplit(as.character(seq), "")[[1]] %in% c("A", "C", "G", "T", "N"))
cat("valid ", tolower(valid), "\n", sep = "")

# DNAString() checks every letter against the IUPAC DNA codes.
verdict <- tryCatch({
  DNAString("ACGTX")
  "accepted"
}, error = function(e) "rejected")
cat("invalid ACGTX: ", verdict, "\n", sep = "")

counts <- alphabetFrequency(seq)
cat(sprintf("base_counts A %d C %d G %d T %d\n",
            counts[["A"]], counts[["C"]], counts[["G"]], counts[["T"]]))

# letterFrequency(x, "GC", as.prob = TRUE) divides by the full length, N
# included; dividing by the A/C/G/T count leaves N out, as BioLang does.
gc_known <- function(x) letterFrequency(x, "GC") / letterFrequency(x, "ACGT")
cat(sprintf("gc_content %.4f\n", gc_known(seq)))
cat(sprintf("gc_content GATTACANNGC %.4f\n", gc_known(DNAString("GATTACANNGC"))))

cat("complement ", as.character(complement(seq)), "\n", sep = "")
cat("reverse_complement ", as.character(reverseComplement(seq)), "\n", sep = "")
cat("transcription ", as.character(RNAString(seq)), "\n", sep = "")
# no.init.codon = TRUE: translate the first codon by the table, never as a
# start-codon M (the standard code lists TTG and CTG as alternative starts).
protein <- as.character(translate(seq, no.init.codon = TRUE))
cat("translation ", sub("\\*.*$", "", protein), "\n", sep = "")
