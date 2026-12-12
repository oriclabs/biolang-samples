/*
 * GenBank and alignment files: the features of a yeast gene record and the
 * proteins of its coding sequences, then an RNA family's alignment. Each file
 * is written in another format (EMBL, Clustal) and read back.
 *
 * Records and alignments are JSON objects. Positions are 1-based with both ends
 * included, as in the GenBank file.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

#define MAX_CDS 16

/* A quoted path under the repository root, for the arguments; free it. */
static char *quoted(const char *relative) {
    Text t = {0};
    text_string(&t, repo(relative));
    return t.data;
}

/* The CDS features of a record, in the order of the file. */
static size_t coding(const Json *record, const Json **features) {
    const Json *all = jget(record, "features");
    size_t n = 0;
    for (size_t i = 0; i < jlen(all) && n < MAX_CDS; i++)
        if (strcmp(jstr(jget(jat(all, i), "type")), "CDS") == 0) features[n++] = jat(all, i);
    return n;
}

/* Calls builtin(value, argument), the argument being JSON text; free the result. */
static Json *with(uint64_t bl, const char *builtin, const Json *value, const char *argument) {
    char *text = to_wire(value);
    Json *result = callf(bl, builtin, "[%s, %s]", text, argument);
    free(text);
    return result;
}

/* feature_seq() or feature_translate() of one feature; free the result.
 * feature_translate() starts at /codon_start. */
static Json *of_feature(uint64_t bl, const char *builtin, const Json *record, const Json *feature) {
    char *text = to_wire(feature);
    Json *result = with(bl, builtin, record, text);
    free(text);
    return result;
}

static const char *qualifier(const Json *feature, const char *name) {
    return jstr(jat(jget(jget(feature, "qualifiers"), name), 0));
}

/* 1 when two values have the same JSON. */
static int equal(const Json *a, const Json *b) {
    char *x = to_wire(a), *y = to_wire(b);
    int same = strcmp(x, y) == 0;
    free(x);
    free(y);
    return same;
}

static size_t count(const char *text, char c) {
    size_t n = 0;
    for (; *text; text++) n += *text == c;
    return n;
}

int main(void) {
    uint64_t bl = open_session();

    char *path = quoted("data/yeast_axl2.gb");
    Json *records = callf(bl, "read_genbank", "[%s]", path);
    free(path);
    const Json *record = jat(records, 0), *features = jget(record, "features");
    printf("record %s %lld bases of %s\n", jstr(jget(record, "id")), jint(jget(record, "length")),
           jstr(jget(record, "organism")));
    const char *types[64];
    size_t n = 0;
    for (; n < jlen(features) && n < 64; n++) types[n] = jstr(jget(jat(features, n), "type"));
    sort_strings(types, n);
    printf("features");
    for (size_t i = 0, next; i < n; i = next) {
        for (next = i; next < n && strcmp(types[i], types[next]) == 0;) next++;
        printf("%s %s %zu", i ? "," : "", types[i], next - i);
    }
    printf("\n");

    const Json *cds[MAX_CDS], *cds_back[MAX_CDS];
    Json *proteins[MAX_CDS];
    size_t ncds = coding(record, cds);
    for (size_t i = 0; i < ncds; i++) {
        Json *bases = of_feature(bl, "feature_seq", record, cds[i]);
        proteins[i] = of_feature(bl, "feature_translate", record, cds[i]);
        const char *protein = jstr(proteins[i]);
        printf("CDS %s %lld..%lld %s %zu bases %zu residues %.10s as the file says: %s\n",
               qualifier(cds[i], "product"), jint(jget(cds[i], "start")), jint(jget(cds[i], "end")),
               jstr(jget(cds[i], "strand")), strlen(jstr(bases)), strlen(protein), protein,
               strcmp(protein, qualifier(cds[i], "translation")) == 0 ? "true" : "false");
        json_free(bases);
    }

    make_dirs(repo("out/c/formats"));
    path = quoted("out/c/formats/yeast_axl2.embl");
    json_free(with(bl, "write_genbank", record, path));
    Json *again = callf(bl, "read_genbank", "[%s]", path);
    free(path);
    const Json *back = jat(again, 0);
    printf("read back from EMBL: %s %zu features\n", jstr(jget(back, "id")), jlen(jget(back, "features")));
    int same = equal(jget(back, "seq"), jget(record, "seq")) && coding(back, cds_back) == ncds;
    for (size_t i = 0; i < ncds; i++) {
        if (same) {
            Json *protein = of_feature(bl, "feature_translate", back, cds_back[i]);
            same = equal(protein, proteins[i]);
            json_free(protein);
        }
        json_free(proteins[i]);
    }
    printf("same sequence and proteins: %s\n", same ? "true" : "false");
    json_free(again);
    json_free(records);

    path = quoted("data/tcv_hairpin.sto");
    Json *aln = callf(bl, "read_alignment", "[%s]", path);
    free(path);
    const Json *names = jget(aln, "names"), *rows = jget(aln, "sequences");
    printf("alignment %lld sequences %lld columns\n", jint(jget(aln, "n_seqs")), jint(jget(aln, "length")));
    for (size_t i = 0; i < jlen(names); i++) {
        const char *row = jstr(jat(rows, i));
        printf("%s %zu bases\n", jstr(jat(names, i)), strlen(row) - count(row, '-'));
    }
    Json *scores = call_on(bl, "conservation_scores", aln, "");
    int alike = 0;
    for (size_t i = 0; i < jlen(scores); i++) alike += jnum(jat(scores, i)) == 1.0;
    printf("columns where every base is the same: %d\n", alike);
    json_free(scores);
    printf("base pairs in the consensus structure: %zu\n",
           count(jstr(jget(jget(aln, "column_annotations"), "SS_cons")), '<'));

    path = quoted("out/c/formats/tcv_hairpin.aln");
    json_free(with(bl, "write_alignment", aln, path));
    again = callf(bl, "read_alignment", "[%s]", path);
    free(path);
    same = equal(jget(again, "names"), names) && equal(jget(again, "sequences"), rows);
    printf("read back from Clustal, the same: %s\n", same ? "true" : "false");

    json_free(again);
    json_free(aln);
    bl_session_close(bl);
    return 0;
}
