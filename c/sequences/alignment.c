/*
 * Pairwise alignment: global (Needleman-Wunsch) and local (Smith-Waterman),
 * with a linear and an affine gap cost, a protein alignment on BLOSUM62, and
 * the edit and Hamming distances. Each pair has a single optimal alignment, so
 * the aligned strings cannot depend on how ties are broken.
 *
 * align(a, b, mode, match, mismatch, gap, gap_open, matrix): a gap of length L
 * scores gap_open + L * gap. gap_open = 0 is a linear gap cost.
 */
#include <stdio.h>

#include "sample.h"

#define A "{\"$dna\":\"ACACGTCAGCACGA\"}"
#define B "{\"$dna\":\"AACGTCATGCCTA\"}"

/* Calls align with a JSON argument list and prints score and aligned rows. */
static void show(uint64_t bl, const char *label, const char *arguments) {
    Json *al = call(bl, "align", arguments);
    printf("%s score %lld\n", label, jint(jget(al, "score")));
    printf("%s a %s\n", label, jstr(jget(al, "aligned_a")));
    printf("%s b %s\n", label, jstr(jget(al, "aligned_b")));
    json_free(al);
}

int main(void) {
    uint64_t bl = open_session();

    /* match 1, mismatch -1, every gap position -2 */
    show(bl, "global_linear", "[" A ", " B ", \"global\", 1, -1, -2, 0]");
    /* match 1, mismatch -1, a gap costs 4 to open plus 1 per position */
    show(bl, "global_affine", "[" A ", " B ", \"global\", 1, -1, -1, -4]");
    /* match 2, mismatch -1, every gap position -3 */
    show(bl, "local_linear", "[" A ", " B ", \"local\", 2, -1, -3, 0]");

    /* BLOSUM62 scores the residue pairs; a gap costs 9 to open plus 1 per position
     * (so a one-residue gap costs 10). match and mismatch are unused here. */
    show(bl, "local_blosum62",
         "[{\"$protein\":\"HEAGAWGHEE\"}, {\"$protein\":\"PAWHEAE\"}, \"local\", 0, 0, -1, -9, \"blosum62\"]");

    /* Levenshtein distance: substitutions, insertions and deletions each count 1. */
    Json *v = call(bl, "edit_distance", "[" A ", " B "]");
    printf("edit_distance %lld\n", jint(v));
    json_free(v);
    /* Hamming distance needs sequences of equal length. */
    v = call(bl, "hamming_distance", "[{\"$dna\":\"GATTACA\"}, {\"$dna\":\"GACTATA\"}]");
    printf("hamming_distance GATTACA GACTATA %lld\n", jint(v));
    json_free(v);

    bl_session_close(bl);
    return 0;
}
