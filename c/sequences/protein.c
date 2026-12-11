/*
 * Protein sequences: length, amino acid composition, and peptide masses on the
 * integer residue-mass table used in cyclopeptide sequencing (G 57, A 71, ...
 * W 186). peptide_mass() sums that table; it is not a monoisotopic or average
 * molecular weight, and BioLang has no builtin for those or for pI.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

/* Calls a builtin on one protein and prints "label <value>". */
static void show(uint64_t bl, const char *label, const char *builtin, const char *protein) {
    Json *v = callf(bl, builtin, "[{\"$protein\":\"%s\"}]", protein);
    printf("%s ", label);
    if (v->type == J_ARRAY) print_list(v);
    else printf("%lld", jint(v));
    printf("\n");
    json_free(v);
}

int main(void) {
    uint64_t bl = open_session();

    const char *prot = "MQIFVKTLTGKTITLEVEPSDTIENVKAKI";
    printf("protein %s\n", prot);
    Json *v = callf(bl, "is_protein", "[{\"$protein\":\"%s\"}]", prot);
    printf("is_protein %s\n", jbool(v) ? "true" : "false");
    json_free(v);
    v = callf(bl, "seq_len", "[{\"$protein\":\"%s\"}]", prot);
    long long n = jint(v);
    printf("length %lld\n", n);
    json_free(v);

    /* Composition: residues present, alphabetically, with count and fraction.
     * frequencies() of the letters returns a record, residue -> count. */
    Json *letters = callf(bl, "chars", "[\"%s\"]", prot);
    Text t = {0};
    text_printf(&t, "[");
    for (size_t i = 0; i < jlen(letters); i++) {
        if (i) text_printf(&t, ",");
        text_string(&t, jstr(jat(letters, i)));
    }
    text_printf(&t, "]");
    Json *composition = callf(bl, "frequencies", "[%s]", t.data);
    const char *residues[32];
    const Json *fields = jfields(composition);
    size_t distinct = fields->count < 32 ? fields->count : 32;
    for (size_t i = 0; i < distinct; i++) residues[i] = fields->keys[i];
    sort_strings(residues, distinct);
    for (size_t i = 0; i < distinct; i++) {
        long long count = jint(jget(composition, residues[i]));
        printf("composition %s %lld %.4f\n", residues[i], count, (double)count / (double)n);
    }

    /* The 18 distinct integer residue masses (I/L share 113, K/Q share 128). */
    v = call(bl, "amino_acid_masses", "[]");
    printf("amino_acid_masses ");
    print_list(v);
    printf("\n");
    json_free(v);

    char label[64];
    snprintf(label, sizeof label, "peptide_mass %s", prot);
    show(bl, label, "peptide_mass", prot);
    show(bl, "peptide_mass SKADYEK", "peptide_mass", "SKADYEK");

    /* Masses of every contiguous piece of a peptide (sorted, with 0 for the empty
     * piece); the cyclic spectrum adds the pieces that wrap around the end. */
    show(bl, "linear_spectrum NQEL", "linear_spectrum", "NQEL");
    show(bl, "cyclic_spectrum NQEL", "cyclic_spectrum", "NQEL");

    json_free(composition);
    json_free(letters);
    free(t.data);
    bl_session_close(bl);
    return 0;
}
