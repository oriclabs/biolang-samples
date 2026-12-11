# Pairwise alignment: global (Needleman-Wunsch) and local (Smith-Waterman),
# with a linear and an affine gap cost, a protein alignment on BLOSUM62, and
# the edit and Hamming distances. Each pair has a single optimal alignment, so
# the aligned strings cannot depend on how ties are broken.
#
# pwalign charges a gap of length L gapOpening + L * gapExtension (both given
# as positive penalties); gapOpening = 0 is a linear gap cost.
suppressPackageStartupMessages({
  library(Biostrings)
  library(pwalign)
})

a <- DNAString("ACACGTCAGCACGA")
b <- DNAString("AACGTCATGCCTA")

show <- function(label, al) {
  # For a local alignment the aligned pattern and subject hold only the aligned region.
  cat(label, " score ", score(al), "\n", sep = "")
  cat(label, " a ", as.character(alignedPattern(al)), "\n", sep = "")
  cat(label, " b ", as.character(alignedSubject(al)), "\n", sep = "")
}

dna_scores <- function(match, mismatch) {
  nucleotideSubstitutionMatrix(match = match, mismatch = mismatch, baseOnly = TRUE)
}

# match 1, mismatch -1, every gap position -2
show("global_linear", pairwiseAlignment(a, b, type = "global", substitutionMatrix = dna_scores(1, -1),
                                        gapOpening = 0, gapExtension = 2))
# match 1, mismatch -1, a gap costs 4 to open plus 1 per position
show("global_affine", pairwiseAlignment(a, b, type = "global", substitutionMatrix = dna_scores(1, -1),
                                        gapOpening = 4, gapExtension = 1))
# match 2, mismatch -1, every gap position -3
show("local_linear", pairwiseAlignment(a, b, type = "local", substitutionMatrix = dna_scores(2, -1),
                                       gapOpening = 0, gapExtension = 3))
# BLOSUM62, a gap costs 9 to open plus 1 per position
show("local_blosum62", pairwiseAlignment(AAString("HEAGAWGHEE"), AAString("PAWHEAE"), type = "local",
                                         substitutionMatrix = "BLOSUM62",
                                         gapOpening = 9, gapExtension = 1))

# Levenshtein distance: substitutions, insertions and deletions each count 1.
cat("edit_distance ", stringDist(DNAStringSet(list(a, b)), method = "levenshtein")[1], "\n", sep = "")
# Hamming distance needs sequences of equal length.
pair <- DNAStringSet(c("GATTACA", "GACTATA"))
cat("hamming_distance GATTACA GACTATA ", stringDist(pair, method = "hamming")[1], "\n", sep = "")
