# Pairwise alignment: global (Needleman-Wunsch) and local (Smith-Waterman),
# with a linear and an affine gap cost, a protein alignment on BLOSUM62, and
# the edit and Hamming distances. Each pair has a single optimal alignment, so
# the aligned strings cannot depend on how ties are broken.
#
# PairwiseAligner scores the first position of a gap open_gap_score and each
# further position extend_gap_score; open = extend is a linear gap cost.
from Bio import Align
from Bio.Align import substitution_matrices

a = "ACACGTCAGCACGA"
b = "AACGTCATGCCTA"


def aligner(mode, open_gap, extend_gap, match=None, mismatch=None, matrix=None):
    al = Align.PairwiseAligner(mode=mode, open_gap_score=open_gap, extend_gap_score=extend_gap)
    if matrix:
        al.substitution_matrix = substitution_matrices.load(matrix)
    else:
        al.match_score = match
        al.mismatch_score = mismatch
    return al


def show(label, al, x, y):
    best = al.align(x, y)[0]
    # For a local alignment, best[0] and best[1] hold only the aligned region.
    print(f"{label} score {int(best.score)}")
    print(f"{label} a {best[0]}")
    print(f"{label} b {best[1]}")


# match 1, mismatch -1, every gap position -2
show("global_linear", aligner("global", -2, -2, 1, -1), a, b)
# match 1, mismatch -1, a gap costs 4 to open plus 1 per position: -5 for its first position
show("global_affine", aligner("global", -5, -1, 1, -1), a, b)
# match 2, mismatch -1, every gap position -3
show("local_linear", aligner("local", -3, -3, 2, -1), a, b)
# BLOSUM62, a gap costs 9 to open plus 1 per position: -10 for its first position
show("local_blosum62", aligner("local", -10, -1, matrix="BLOSUM62"), "HEAGAWGHEE", "PAWHEAE")

# Levenshtein distance is the negated score of a global alignment that charges
# 1 for every mismatch and gap position and gives nothing for a match.
levenshtein = aligner("global", -1, -1, 0, -1)
print(f"edit_distance {-int(levenshtein.score(a, b))}")
# Hamming distance needs sequences of equal length.
x, y = "GATTACA", "GACTATA"
print(f"hamming_distance {x} {y} {sum(p != q for p, q in zip(x, y))}")
