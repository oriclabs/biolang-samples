/*
 * The table verbs on a small gene table: filter, mutate, group_by +
 * summarize, arrange / sort_by and select. Each verb takes a table and
 * returns a new one. The table starts as a C array of structs, written as a
 * wire table. group_by, arrange and select are called by name. filter, mutate
 * and summarize take a BioLang function, which a C function is not, so those
 * steps are C loops here; the same verbs as one BioLang pipeline are in
 * core/biolang_code.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

typedef struct {
    const char *gene, *tissue;
    long long count;
    double length_kb;
} Gene;

static const Gene genes[] = {
    {"TP53", "tumor", 120, 2.5}, {"MYC", "normal", 45, 1.5},     {"EGFR", "tumor", 300, 4.0},
    {"KRAS", "normal", 80, 1.2}, {"BRCA1", "tumor", 15, 7.1},
};

int main(void) {
    uint64_t bl = open_session();

    /* {"$table": {"columns": [...], "rows": [[...], ...]}}; length_kb is
     * written with a decimal point (4.0), so it stays a Float. */
    Text t = {0};
    text_printf(&t, "{\"$table\":{\"columns\":[\"gene\",\"tissue\",\"count\",\"length_kb\"],\"rows\":[");
    for (size_t i = 0; i < sizeof genes / sizeof *genes; i++) {
        text_printf(&t, "%s[", i ? "," : "");
        text_string(&t, genes[i].gene);
        text_printf(&t, ",");
        text_string(&t, genes[i].tissue);
        text_printf(&t, ",%lld,", genes[i].count);
        text_float(&t, genes[i].length_kb);
        text_printf(&t, "]");
    }
    text_printf(&t, "]}}");

    Json *rows = callf(bl, "nrow", "[%s]", t.data);
    printf("rows %lld columns ", jint(rows));
    Json *columns = callf(bl, "colnames", "[%s]", t.data);
    print_list(columns);
    printf("\n");

    /* filter and mutate: the genes with count > 50, and a computed column. */
    printf("filter count > 50, mutate per_kb = count / length_kb\n");
    for (size_t i = 0; i < sizeof genes / sizeof *genes; i++)
        if (genes[i].count > 50)
            printf("%s %s %lld %.4f\n", genes[i].gene, genes[i].tissue, genes[i].count,
                   (double)genes[i].count / genes[i].length_kb);

    /* group_by gives {"$map": {tissue: that tissue's rows, ...}}; one line per
     * group is the summarize step. */
    printf("group_by tissue, summarize\n");
    Json *groups = callf(bl, "group_by", "[%s, \"tissue\"]", t.data);
    const Json *by_tissue = jfields(groups);
    const char *tissues[8];
    size_t n_tissues = by_tissue->count < 8 ? by_tissue->count : 8;
    for (size_t i = 0; i < n_tissues; i++) tissues[i] = by_tissue->keys[i];
    sort_strings(tissues, n_tissues);
    for (size_t i = 0; i < n_tissues; i++) {
        const Json *rows_in = jget(groups, tissues[i]);
        Json *counts = call_on(bl, "col", rows_in, ", \"count\"");
        Json *lengths = call_on(bl, "col", rows_in, ", \"length_kb\"");
        Json *total = call_on(bl, "sum", counts, ""), *mean = call_on(bl, "mean", lengths, "");
        printf("%s %zu %lld %.4f\n", tissues[i], jlen(rows_in), jint(total), jnum(mean));
        json_free(counts);
        json_free(lengths);
        json_free(total);
        json_free(mean);
    }

    /* arrange sorts by columns; a leading - sorts that column descending. */
    printf("arrange by tissue, then count descending\n");
    Json *arranged = callf(bl, "arrange", "[%s, \"tissue\", \"-count\"]", t.data);
    for (size_t i = 0; i < jlen(arranged); i++)
        printf("%s %s %lld\n", jstr(jcell(arranged, i, "tissue")), jstr(jcell(arranged, i, "gene")),
               jint(jcell(arranged, i, "count")));

    /* Sorting by one column is arrange again; select keeps columns. */
    Json *sorted = callf(bl, "arrange", "[%s, \"length_kb\"]", t.data);
    char *sorted_wire = to_wire(sorted);
    Json *shortest = callf(bl, "select", "[%s, \"gene\", \"length_kb\"]", sorted_wire);
    char *shortest_wire = to_wire(shortest);
    Json *selected = callf(bl, "colnames", "[%s]", shortest_wire);
    printf("sort_by length_kb, select gene and length_kb: columns ");
    print_list(selected);
    printf("\n");
    for (size_t i = 0; i < jlen(shortest); i++)
        printf("%s %.1f\n", jstr(jcell(shortest, i, "gene")), jnum(jcell(shortest, i, "length_kb")));

    free(sorted_wire);
    free(shortest_wire);
    json_free(selected);
    free(t.data);
    json_free(shortest);
    json_free(sorted);
    json_free(arranged);
    json_free(groups);
    json_free(columns);
    json_free(rows);
    bl_session_close(bl);
    return 0;
}
