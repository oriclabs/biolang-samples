# Translation in detail: stopping at the first stop codon, translating
# through stop codons, the six reading frames, codon usage, and what happens
# to a TTG start codon. translate() uses the standard genetic code only.
suppressPackageStartupMessages(library(biolang))

seq <- bl_dna("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC")
cat(sprintf("sequence %s\n", seq))

# translate() ends at the first stop codon and leaves the stop out.
cat(sprintf("translation_to_stop %s\n", bl$translate(seq)))

# There is no option to read on past a stop, so translate codon by codon:
# a stop codon translates to an empty protein, written here as "*".
# The last, incomplete codon is dropped.
codons <- bl$chunk(seq, 3L)                   # a list of bl_dna pieces
codons <- Filter(function(c) bl$seq_len(c) == 3L, codons)
aas <- vapply(codons, function(c) {
  aa <- as.character(bl$translate(c))
  if (aa == "") "*" else aa
}, character(1))
cat(sprintf("translation_through_stops %s\n", paste(aas, collapse = "")))

# six_frame_translate() gives frames +1..+3 on the sequence and -1..-3 on
# its reverse complement, each translated up to its first stop codon.
for (f in bl$six_frame_translate(seq)) {
  cat(sprintf("frame %s %s\n", f$frame, f$protein))
}

# codon_usage() counts the codons of frame +1, stop codons included; it comes
# back as a named list.
usage <- bl$codon_usage(seq)
for (codon in sort(names(usage))) {
  cat(sprintf("codon %s %d\n", codon, usage[[codon]]))
}

# TTG can start translation in many organisms, but translate() reads it with
# the standard table as leucine; there is no start-codon or table option.
cat(sprintf("ttg_start %s\n", bl$translate(bl_dna("TTGAAACTGTAA"))))
