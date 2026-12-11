/*
 * The table verbs on a small gene table: filter, mutate, group_by +
 * summarize, arrange / sort_by and select. Each verb takes a table and
 * returns a new one, so they chain with |>. The table starts as a C array of
 * structs, written as a wire table; the steps that take a lambda run as
 * BioLang code in the session.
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
    set(bl, "genes", t.data);

    Json *rows = callf(bl, "nrow", "[%s]", t.data);
    printf("rows %lld columns ", jint(rows));
    Json *columns = callf(bl, "colnames", "[%s]", t.data);
    print_list(columns);
    printf("\n");

    /* filter keeps the rows the lambda accepts; mutate adds a computed column. */
    Json *expressed = eval(bl, "genes |> filter(|r| r.count > 50) |> mutate(\"per_kb\", |r| r.count / r.length_kb)");
    printf("filter count > 50, mutate per_kb = count / length_kb\n");
    for (size_t i = 0; i < jlen(expressed); i++)
        printf("%s %s %lld %.4f\n", jstr(jcell(expressed, i, "gene")), jstr(jcell(expressed, i, "tissue")),
               jint(jcell(expressed, i, "count")), jnum(jcell(expressed, i, "per_kb")));

    /* group_by makes one group per tissue; summarize turns each into one row.
     * Groups come back keyed by tissue, so sort them before printing. */
    Json *by_tissue = eval(bl, "genes\n"
                               "  |> group_by(\"tissue\")\n"
                               "  |> summarize(|tissue, rows| {\n"
                               "      tissue: tissue,\n"
                               "      n_genes: nrow(rows),\n"
                               "      total_count: sum(col(rows, \"count\")),\n"
                               "      mean_length_kb: mean(col(rows, \"length_kb\")),\n"
                               "  })\n"
                               "  |> arrange(\"tissue\")");
    printf("group_by tissue, summarize\n");
    for (size_t i = 0; i < jlen(by_tissue); i++)
        printf("%s %lld %lld %.4f\n", jstr(jcell(by_tissue, i, "tissue")), jint(jcell(by_tissue, i, "n_genes")),
               jint(jcell(by_tissue, i, "total_count")), jnum(jcell(by_tissue, i, "mean_length_kb")));

    /* arrange sorts by columns; a leading - sorts that column descending. */
    printf("arrange by tissue, then count descending\n");
    Json *arranged = callf(bl, "arrange", "[%s, \"tissue\", \"-count\"]", t.data);
    for (size_t i = 0; i < jlen(arranged); i++)
        printf("%s %s %lld\n", jstr(jcell(arranged, i, "tissue")), jstr(jcell(arranged, i, "gene")),
               jint(jcell(arranged, i, "count")));

    /* sort_by sorts by a key computed from each row; select keeps columns. */
    Json *sorted = eval(bl, "genes |> sort_by(|r| r.length_kb)");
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
    json_free(by_tissue);
    json_free(expressed);
    json_free(columns);
    json_free(rows);
    bl_session_close(bl);
    return 0;
}
