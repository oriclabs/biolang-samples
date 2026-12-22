# Pairwise alignment: global (Needleman-Wunsch) and local (Smith-Waterman),
# with a linear and an affine gap cost, a protein alignment on BLOSUM62, and
# the edit and Hamming distances. Each pair has a single optimal alignment, so
# the aligned strings cannot depend on how ties are broken.
#
# align(a, b, mode, match, mismatch, gap, gap_open, matrix): a gap of length L
# scores gap_open + L * gap. gap_open = 0 is a linear gap cost.

import biolang as bl

a = bl.DNA("ACACGTCAGCACGA")
b = bl.DNA("AACGTCATGCCTA")


def show(label, al):
    """align() returns a dict with score, aligned_a and aligned_b."""
    print(f"{label} score {al['score']}")
    print(f"{label} a {al['aligned_a']}")
    print(f"{label} b {al['aligned_b']}")


# match 1, mismatch -1, every gap position -2
show("global_linear", bl.align(a, b, "global", 1, -1, -2, 0))
# match 1, mismatch -1, a gap costs 4 to open plus 1 per position
show("global_affine", bl.align(a, b, "global", 1, -1, -1, -4))
# match 2, mismatch -1, every gap position -3
show("local_linear", bl.align(a, b, "local", 2, -1, -3, 0))

# BLOSUM62 scores the residue pairs; a gap costs 9 to open plus 1 per position
# (so a one-residue gap costs 10). match and mismatch are unused here.
show("local_blosum62", bl.align(bl.Protein("HEAGAWGHEE"), bl.Protein("PAWHEAE"),
                                "local", 0, 0, -1, -9, "blosum62"))

# Levenshtein distance: substitutions, insertions and deletions each count 1.
print(f"edit_distance {bl.edit_distance(a, b)}")
# Hamming distance needs sequences of equal length.
print(f"hamming_distance GATTACA GACTATA {bl.hamming_distance(bl.DNA('GATTACA'), bl.DNA('GACTATA'))}")
