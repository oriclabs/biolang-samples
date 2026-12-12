/*
 * Translation in detail: stopping at the first stop codon, translating
 * through stop codons, the six reading frames, codon usage, and what happens
 * to a TTG start codon.
 */
#include <stdio.h>
#include <string.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();

    const char *letters = "ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC";
    char seq[128];
    snprintf(seq, sizeof seq, "[{\"$dna\":\"%s\"}]", letters);
    printf("sequence %s\n", letters);

    /* translate() ends at the first stop codon and leaves the stop out. */
    Json *v = call(bl, "translate", seq);
    printf("translation_to_stop %s\n", jstr(v));
    json_free(v);

    /* With to_stop off it reads on: a stop codon is written as "*", and the
     * last, incomplete codon is dropped. */
    v = callf(bl, "translate", "[{\"$dna\":\"%s\"}, {\"to_stop\": false}]", letters);
    printf("translation_through_stops %s\n", jstr(v));
    json_free(v);

    /* six_frame_translate() gives frames +1..+3 on the sequence and -1..-3 on
     * its reverse complement, each translated up to its first stop codon. */
    Json *frames = call(bl, "six_frame_translate", seq);
    for (size_t i = 0; i < jlen(frames); i++) {
        const Json *f = jat(frames, i);
        printf("frame %s %s\n", jstr(jget(f, "frame")), jstr(jget(f, "protein")));
    }
    json_free(frames);

    /* codon_usage() counts the codons of frame +1, stop codons included. It
     * returns a record, codon -> count; sort the codons before printing. */
    Json *usage = call(bl, "codon_usage", seq);
    const char *codons[64];
    const Json *fields = jfields(usage);
    size_t n = fields->count < 64 ? fields->count : 64;
    for (size_t i = 0; i < n; i++) codons[i] = fields->keys[i];
    sort_strings(codons, n);
    for (size_t i = 0; i < n; i++) printf("codon %s %lld\n", codons[i], jint(jget(usage, codons[i])));
    json_free(usage);

    /* TTG can start translation in many organisms, but translate() reads it with
     * the standard table as leucine. With cds: true it checks a whole coding
     * sequence and reads its start codon as M. */
    v = call(bl, "translate", "[{\"$dna\":\"TTGAAACTGTAA\"}]");
    printf("ttg_start %s\n", jstr(v));
    json_free(v);

    bl_session_close(bl);
    return 0;
}
