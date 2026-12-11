/*
 * Sequence basics: a DNA value, validation, length, base counts, GC content,
 * complement, reverse complement, transcription and translation.
 * translate() stops at the first stop codon and leaves the stop out.
 *
 * A DNA value crosses as the wire value {"$dna": "ACGT"}.
 */
#include <stdio.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();

    const char *letters = "ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG";
    char seq[128];
    snprintf(seq, sizeof seq, "[{\"$dna\":\"%s\"}]", letters); /* the argument list */

    printf("sequence %s\n", letters);
    Json *v = call(bl, "seq_len", seq);
    printf("length %lld\n", jint(v));
    json_free(v);
    v = call(bl, "validate_seq", seq);
    printf("valid %s\n", jbool(v) ? "true" : "false");
    json_free(v);

    /* dna() checks every letter against the IUPAC DNA codes and fails for
     * anything else; a {"$dna": ...} value is checked the same way. */
    v = try_call(bl, "dna", "[\"ACGTX\"]", NULL);
    printf("invalid ACGTX: %s\n", v ? "accepted" : "rejected");
    json_free(v);

    Json *counts = call(bl, "base_counts", seq);
    printf("base_counts A %lld C %lld G %lld T %lld\n", jint(jget(counts, "A")), jint(jget(counts, "C")),
           jint(jget(counts, "G")), jint(jget(counts, "T")));
    json_free(counts);
    v = call(bl, "gc_content", seq);
    printf("gc_content %.4f\n", jnum(v));
    json_free(v);

    /* N has no known GC state, so gc_content() leaves it out of the denominator. */
    v = call(bl, "gc_content", "[{\"$dna\":\"GATTACANNGC\"}]");
    printf("gc_content GATTACANNGC %.4f\n", jnum(v));
    json_free(v);

    const char *steps[][2] = {{"complement", "complement"},
                              {"reverse_complement", "reverse_complement"},
                              {"transcription", "transcribe"},
                              {"translation", "translate"}};
    for (int i = 0; i < 4; i++) {
        v = call(bl, steps[i][1], seq);
        printf("%s %s\n", steps[i][0], jstr(v));
        json_free(v);
    }

    bl_session_close(bl);
    return 0;
}
