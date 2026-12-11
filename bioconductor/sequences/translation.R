# Translation in detail: stopping at the first stop codon, translating
# through stop codons, the six reading frames, codon usage, and what happens
# to a TTG start codon. Standard genetic code throughout.
suppressPackageStartupMessages(library(Biostrings))

seq <- DNAString("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC")
cat("sequence ", as.character(seq), "\n", sep = "")

# translate() reads every whole codon, stops included, and would warn about
# the incomplete last one, so that is dropped first. no.init.codon = TRUE
# translates the first codon by the table: the standard code lists TTG and
# CTG as alternative starts, and by default Biostrings would turn them into M.
translate_all <- function(x) {
  x <- subseq(x, 1, length(x) %/% 3 * 3)
  as.character(translate(x, no.init.codon = TRUE))
}
to_stop <- function(protein) sub("\\*.*$", "", protein)

cat("translation_to_stop ", to_stop(translate_all(seq)), "\n", sep = "")
cat("translation_through_stops ", translate_all(seq), "\n", sep = "")

# Frames +1..+3 on the sequence and -1..-3 on its reverse complement, each
# translated up to its first stop codon, as BioLang's six_frame_translate() does.
strands <- list("+" = seq, "-" = reverseComplement(seq))
for (sign in names(strands)) {
  for (offset in 0:2) {
    frame <- subseq(strands[[sign]], offset + 1)
    cat("frame ", sign, offset + 1, " ", to_stop(translate_all(frame)), "\n", sep = "")
  }
}

# The codons of frame +1, stop codons included: trinucleotides read in steps of 3.
codons <- trinucleotideFrequency(seq, step = 3)
codons <- codons[codons > 0]
for (codon in sort(names(codons))) {
  cat("codon ", codon, " ", codons[[codon]], "\n", sep = "")
}

# With the standard table TTG is leucine; with no.init.codon = FALSE (the
# default) Biostrings would read this first codon as M. BioLang has no such option.
cat("ttg_start ", to_stop(translate_all(DNAString("TTGAAACTGTAA"))), "\n", sep = "")
