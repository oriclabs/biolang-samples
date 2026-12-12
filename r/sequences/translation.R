# Translation in detail: stopping at the first stop codon, translating
# through stop codons, the six reading frames, codon usage, and what happens
# to a TTG start codon.
suppressPackageStartupMessages(library(biolang))

seq <- bl_dna("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC")
cat(sprintf("sequence %s\n", seq))

# translate() ends at the first stop codon and leaves the stop out.
cat(sprintf("translation_to_stop %s\n", bl$translate(seq)))

# With to_stop off it reads on: a stop codon is written as "*", and the last,
# incomplete codon is dropped.
cat(sprintf("translation_through_stops %s\n", bl$translate(seq, list(to_stop = FALSE))))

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
# the standard table as leucine. With cds: true it checks a whole coding
# sequence and reads its start codon as M.
cat(sprintf("ttg_start %s\n", bl$translate(bl_dna("TTGAAACTGTAA"))))
