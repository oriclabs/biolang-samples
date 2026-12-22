# Pairwise alignment: global (Needleman-Wunsch) and local (Smith-Waterman),
# with a linear and an affine gap cost, a protein alignment on BLOSUM62, and
# the edit and Hamming distances. Each pair has a single optimal alignment, so
# the aligned strings cannot depend on how ties are broken.
#
# align(a, b, mode, match, mismatch, gap, gap_open, matrix): a gap of length L
# scores gap_open + L * gap. gap_open = 0 is a linear gap cost. The scores are
# R integers (1L), which BioLang receives as Int.
suppressPackageStartupMessages(library(biolang))

a <- bl_dna("ACACGTCAGCACGA")
b <- bl_dna("AACGTCATGCCTA")

show_alignment <- function(label, al) {     # al is a named list
  cat(sprintf("%s score %d\n", label, al$score))
  cat(sprintf("%s a %s\n", label, al$aligned_a))
  cat(sprintf("%s b %s\n", label, al$aligned_b))
}

# match 1, mismatch -1, every gap position -2
show_alignment("global_linear", bl$align(a, b, "global", 1L, -1L, -2L, 0L))
# match 1, mismatch -1, a gap costs 4 to open plus 1 per position
show_alignment("global_affine", bl$align(a, b, "global", 1L, -1L, -1L, -4L))
# match 2, mismatch -1, every gap position -3
show_alignment("local_linear", bl$align(a, b, "local", 2L, -1L, -3L, 0L))

# BLOSUM62 scores the residue pairs; a gap costs 9 to open plus 1 per position
# (so a one-residue gap costs 10). match and mismatch are unused here.
show_alignment("local_blosum62", bl$align(bl_protein("HEAGAWGHEE"), bl_protein("PAWHEAE"),
                                          "local", 0L, 0L, -1L, -9L, "blosum62"))

# Levenshtein distance: substitutions, insertions and deletions each count 1.
cat(sprintf("edit_distance %d\n", bl$edit_distance(a, b)))
# Hamming distance needs sequences of equal length.
cat(sprintf("hamming_distance GATTACA GACTATA %d\n",
            bl$hamming_distance(bl_dna("GATTACA"), bl_dna("GACTATA"))))
