/*
 * Joins, reshaping and missing values on two small tables: expression in
 * long form (one row per gene and sample, one value missing, one row
 * absent) and a gene annotation. Missing values print as NA; in the wire
 * JSON a missing value is null, which is BioLang's nil.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

typedef struct {
    const char *gene, *sample;
    int has_tpm;
    double tpm;
} Expr;

static const Expr expr[] = {
    {"TP53", "S1", 1, 12.5}, {"TP53", "S2", 0, 0.0}, {"MYC", "S1", 1, 30.1},
    {"MYC", "S2", 1, 28.4},  {"EGFR", "S1", 1, 7.2},
};

/* Prints a number with one decimal, or NA for nil. */
static void na1(const Json *x) {
    if (jnil(x)) printf("NA");
    else printf("%.1f", jnum(x));
}

static const char *na(const Json *x) { return jnil(x) ? "NA" : jstr(x); }

int main(void) {
    uint64_t bl = open_session();

    Text e = {0};
    text_printf(&e, "{\"$table\":{\"columns\":[\"gene\",\"sample\",\"tpm\"],\"rows\":[");
    for (size_t i = 0; i < sizeof expr / sizeof *expr; i++) {
        text_printf(&e, "%s[", i ? "," : "");
        text_string(&e, expr[i].gene);
        text_printf(&e, ",");
        text_string(&e, expr[i].sample);
        text_printf(&e, ",");
        if (expr[i].has_tpm) text_float(&e, expr[i].tpm);
        else text_printf(&e, "null");
        text_printf(&e, "]");
    }
    text_printf(&e, "]}}");
    const char *annotation = "{\"$table\":{\"columns\":[\"gene\",\"chrom\"],\"rows\":["
                             "[\"TP53\",\"chr17\"],[\"MYC\",\"chr8\"],[\"KRAS\",\"chr12\"]]}}";

    /* Joins match rows on the key column; sort the result to print it. */
    printf("inner_join on gene\n");
    Json *joined = callf(bl, "inner_join", "[%s, %s, \"gene\"]", e.data, annotation);
    Json *t = call_on(bl, "arrange", joined, ", \"gene\", \"sample\"");
    for (size_t i = 0; i < jlen(t); i++) {
        printf("%s %s ", jstr(jcell(t, i, "gene")), jstr(jcell(t, i, "sample")));
        na1(jcell(t, i, "tpm"));
        printf(" %s\n", jstr(jcell(t, i, "chrom")));
    }
    json_free(joined);
    json_free(t);

    printf("left_join on gene\n");
    joined = callf(bl, "left_join", "[%s, %s, \"gene\"]", e.data, annotation);
    t = call_on(bl, "arrange", joined, ", \"gene\", \"sample\"");
    for (size_t i = 0; i < jlen(t); i++) {
        printf("%s %s ", jstr(jcell(t, i, "gene")), jstr(jcell(t, i, "sample")));
        na1(jcell(t, i, "tpm"));
        printf(" %s\n", na(jcell(t, i, "chrom")));
    }
    json_free(joined);
    json_free(t);

    printf("anti_join: annotated genes with no expression rows\n");
    t = callf(bl, "anti_join", "[%s, %s, \"gene\"]", annotation, e.data);
    for (size_t i = 0; i < jlen(t); i++) printf("%s %s\n", jstr(jcell(t, i, "gene")), jstr(jcell(t, i, "chrom")));
    json_free(t);

    /* Long to wide: one column per sample. EGFR has no S2 row, so it gets NA. */
    Json *pivot = callf(bl, "pivot_wider", "[%s, \"sample\", \"tpm\"]", e.data);
    Json *wide = call_on(bl, "arrange", pivot, ", \"gene\"");
    Json *columns = call_on(bl, "colnames", wide, "");
    printf("pivot_wider sample/tpm: columns ");
    print_list(columns);
    printf("\n");
    for (size_t i = 0; i < jlen(wide); i++) {
        printf("%s ", jstr(jcell(wide, i, "gene")));
        na1(jcell(wide, i, "S1"));
        printf(" ");
        na1(jcell(wide, i, "S2"));
        printf("\n");
    }

    /* Wide back to long: every gene now has a row for every sample. */
    Json *longer = call_on(bl, "pivot_longer", wide, ", [\"S1\", \"S2\"], \"sample\", \"tpm\"");
    Json *lng = call_on(bl, "arrange", longer, ", \"gene\", \"sample\"");
    Json *nrow = call_on(bl, "nrow", lng, "");
    printf("pivot_longer S1, S2: rows %lld\n", jint(nrow));
    int missing = 0;
    for (size_t i = 0; i < jlen(lng); i++) {
        printf("%s %s ", jstr(jcell(lng, i, "gene")), jstr(jcell(lng, i, "sample")));
        na1(jcell(lng, i, "tpm"));
        printf("\n");
        missing += jnil(jcell(lng, i, "tpm"));
    }

    /* Missing values: count them, drop the rows that have them, or fill them. */
    printf("missing tpm %d of %lld\n", missing, jint(nrow));
    Json *mean = call_on(bl, "col_mean", lng, ", \"tpm\"");
    printf("mean tpm without missing %.4f\n", jnum(mean));
    Json *dropped = call_on(bl, "drop_null", lng, "");
    printf("drop_null rows %zu\n", jlen(dropped));
    Json *filled = call_on(bl, "fill_null", lng, ", 0.0");
    double sum = 0;
    int still_missing = 0;
    for (size_t i = 0; i < jlen(filled); i++) {
        const Json *x = jcell(filled, i, "tpm");
        if (jnil(x)) still_missing++;
        else sum += jnum(x);
    }
    printf("fill_null 0: sum tpm %.4f missing %d\n", sum, still_missing);

    /* distinct keeps the first row of each gene; count_by counts rows per gene
     * as a list of {key, count} records, most frequent first. */
    Json *distinct = callf(bl, "distinct", "[%s, \"gene\"]", e.data);
    printf("distinct genes %zu\n", jlen(distinct));
    printf("rows per gene\n");
    Json *per_gene = callf(bl, "count_by", "[%s, \"gene\"]", e.data);
    const Json *sorted[16];
    size_t n = sorted_records(per_gene, "key", sorted, 16);
    for (size_t i = 0; i < n; i++) printf("%s %lld\n", jstr(jget(sorted[i], "key")), jint(jget(sorted[i], "count")));

    json_free(per_gene);
    json_free(distinct);
    json_free(filled);
    json_free(dropped);
    json_free(mean);
    json_free(nrow);
    json_free(lng);
    json_free(longer);
    json_free(columns);
    json_free(wide);
    json_free(pivot);
    free(e.data);
    bl_session_close(bl);
    return 0;
}
