/*
 * K-mer counts, motif positions, restriction sites and open reading frames.
 * Positions are 0-based; an end is exclusive (Python slice convention).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

typedef struct {
    const char *kmer;
    long long count;
} Count;

/* By count, highest first, then by k-mer. */
static int by_count(const void *a, const void *b) {
    const Count *x = a, *y = b;
    if (x->count != y->count) return x->count < y->count ? 1 : -1;
    return strcmp(x->kmer, y->kmer);
}

typedef struct {
    long long start, end;
    char strand;
    char protein[128];
} Orf;

static int by_start(const void *a, const void *b) {
    const Orf *x = a, *y = b;
    if (x->start != y->start) return x->start < y->start ? -1 : 1;
    return x->strand - y->strand;
}

int main(void) {
    uint64_t bl = open_session();

    const char *letters =
        "CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG";
    char seq[256];
    snprintf(seq, sizeof seq, "{\"$dna\":\"%s\"}", letters);
    Json *v = callf(bl, "seq_len", "[%s]", seq);
    long long n = jint(v);
    printf("length %lld\n", n);
    json_free(v);

    /* Every overlapping 3-mer read off this strand, counted; top 5 by count, then k-mer.
     * frequencies() returns a record, k-mer -> count. */
    Json *kmers = callf(bl, "kmers", "[%s, 3]", seq);
    Text t = {0};
    text_printf(&t, "[[");
    for (size_t i = 0; i < jlen(kmers); i++) {
        if (i) text_printf(&t, ",");
        text_string(&t, jstr(jat(kmers, i)));
    }
    text_printf(&t, "]]");
    Json *counts = call(bl, "frequencies", t.data);
    Count ranked[128];
    const Json *fields = jfields(counts);
    size_t distinct = fields->count < 128 ? fields->count : 128;
    for (size_t i = 0; i < distinct; i++) ranked[i] = (Count){fields->keys[i], jint(fields->items[i])};
    qsort(ranked, distinct, sizeof *ranked, by_count);
    printf("kmers_distinct %zu\n", distinct);
    for (size_t i = 0; i < 5; i++) printf("kmer %s %lld\n", ranked[i].kmer, ranked[i].count);

    /* kmer_count() counts canonical k-mers: a k-mer and its reverse complement are
     * one k-mer, named by whichever sorts first. It returns a table. */
    Json *canonical = callf(bl, "kmer_count", "[%s, 3]", seq);
    size_t rows = jlen(canonical);
    Count top[128];
    for (size_t i = 0; i < rows && i < 128; i++)
        top[i] = (Count){jstr(jcell(canonical, i, "kmer")), jint(jcell(canonical, i, "count"))};
    qsort(top, rows, sizeof *top, by_count);
    printf("canonical_distinct %zu\n", rows);
    for (size_t i = 0; i < 5; i++) printf("canonical %s %lld\n", top[i].kmer, top[i].count);

    /* Overlapping matches on this strand only. */
    v = callf(bl, "find_motif", "[%s, \"GATC\"]", seq);
    printf("motif GATC ");
    print_list(v);
    printf("\n");
    json_free(v);
    v = callf(bl, "motif_find", "[%s, \"CTGNAA\"]", seq);
    printf("motif CTGNAA [");
    for (size_t i = 0; i < jlen(v); i++) printf(i ? ", %lld" : "%lld", jint(jget(jat(v, i), "start")));
    printf("]\n");
    json_free(v);

    /* Where each recognition site starts. Both sites are palindromes, so the
     * reverse strand gives the same positions. */
    const char *enzymes[] = {"EcoRI", "BamHI"};
    for (int e = 0; e < 2; e++) {
        Json *sites = callf(bl, "restriction_sites", "[%s, \"%s\"]", seq, enzymes[e]);
        printf("restriction %s %s [", enzymes[e], jstr(jget(jat(sites, 0), "site")));
        for (size_t i = 0; i < jlen(sites); i++) printf(i ? ", %lld" : "%lld", jint(jget(jat(sites, i), "pos")));
        printf("]\n");
        json_free(sites);
    }

    /* ORFs: ATG to the first in-frame stop (TAA, TAG, TGA), stop included, at least
     * 30 nt. find_orfs() reads the three frames of the strand it is given, so the
     * reverse strand is its reverse complement, mapped back to forward coordinates. */
    Orf orfs[32];
    size_t count = 0;
    Json *forward = callf(bl, "find_orfs", "[%s, 30]", seq);
    for (size_t i = 0; i < jlen(forward) && count < 32; i++, count++) {
        const Json *o = jat(forward, i);
        orfs[count] = (Orf){jint(jget(o, "start")), jint(jget(o, "end")), '+', ""};
        snprintf(orfs[count].protein, sizeof orfs[count].protein, "%s", jstr(jget(o, "protein")));
    }
    Json *rc = callf(bl, "reverse_complement", "[%s]", seq);
    Json *reverse = callf(bl, "find_orfs", "[{\"$dna\":\"%s\"}, 30]", jstr(rc));
    for (size_t i = 0; i < jlen(reverse) && count < 32; i++, count++) {
        const Json *o = jat(reverse, i);
        orfs[count] = (Orf){n - jint(jget(o, "end")), n - jint(jget(o, "start")), '-', ""};
        snprintf(orfs[count].protein, sizeof orfs[count].protein, "%s", jstr(jget(o, "protein")));
    }
    qsort(orfs, count, sizeof *orfs, by_start);
    for (size_t i = 0; i < count; i++)
        printf("orf %c %lld %lld %s\n", orfs[i].strand, orfs[i].start, orfs[i].end, orfs[i].protein);

    json_free(forward);
    json_free(rc);
    json_free(reverse);
    json_free(canonical);
    json_free(counts);
    json_free(kmers);
    free(t.data);
    bl_session_close(bl);
    return 0;
}
