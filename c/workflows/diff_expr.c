/*
 * Differential expression, gene by gene: counts per million, then a Welch
 * t-test per gene with Benjamini-Hochberg adjustment (diff_expr).
 * log2 fold change = log2((mean treated CPM + 1) / (mean control CPM + 1)).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

typedef struct {
    const char *gene;
    double log2fc, pvalue, padj;
} Result;

static int by_padj(const void *a, const void *b) {
    const Result *x = a, *y = b;
    if (x->padj != y->padj) return x->padj < y->padj ? -1 : 1;
    return strcmp(x->gene, y->gene);
}

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/de_counts.tsv"));
    Json *counts = callf(bl, "read_tsv", "[%s]", path.data);
    const Json *columns = jget(jget(counts, "$table"), "columns");
    size_t ncols = jlen(columns), ngenes = jlen(counts);

    /* Counts per million, in C: each count over its sample's total, times
     * one million. Column 0 is the gene. */
    double *totals = calloc(ncols, sizeof *totals);
    for (size_t c = 1; c < ncols; c++)
        for (size_t g = 0; g < ngenes; g++) totals[c] += (double)jint(jcell(counts, g, jstr(jat(columns, c))));
    Text cpm = {0};
    text_printf(&cpm, "{\"$table\":{\"columns\":");
    text_json(&cpm, columns);
    text_printf(&cpm, ",\"rows\":[");
    for (size_t g = 0; g < ngenes; g++) {
        text_printf(&cpm, "%s[", g ? "," : "");
        text_string(&cpm, jstr(jcell(counts, g, "gene")));
        for (size_t c = 1; c < ncols; c++) {
            text_printf(&cpm, ",");
            text_float(&cpm, (double)jint(jcell(counts, g, jstr(jat(columns, c)))) / totals[c] * 1000000.0);
        }
        text_printf(&cpm, "]");
    }
    text_printf(&cpm, "]}}");

    /* Groups: 0 = control, 1 = treated, one label per sample column. */
    Text groups = {0};
    text_printf(&groups, "[");
    for (size_t c = 1; c < ncols; c++)
        text_printf(&groups, "%s%d", c > 1 ? "," : "", strncmp(jstr(jat(columns, c)), "treat", 5) == 0);
    text_printf(&groups, "]");

    Json *table = callf(bl, "diff_expr", "[%s, %s]", cpm.data, groups.data);
    size_t n = jlen(table);
    Result *results = malloc(n * sizeof *results);
    for (size_t i = 0; i < n; i++)
        results[i] = (Result){jstr(jcell(table, i, "gene")), jnum(jcell(table, i, "log2fc")),
                              jnum(jcell(table, i, "pvalue")), jnum(jcell(table, i, "padj"))};
    qsort(results, n, sizeof *results, by_padj);

    printf("gene log2fc pvalue padj\n");
    for (size_t i = 0; i < n; i++)
        printf("%s %.4f %s %s\n", results[i].gene, results[i].log2fc, sci(results[i].pvalue), sci(results[i].padj));
    size_t hits = 0;
    for (size_t i = 0; i < n; i++) hits += results[i].padj < 0.05;
    printf("significant at padj < 0.05: %zu [", hits);
    for (size_t i = 0, shown = 0; i < n; i++)
        if (results[i].padj < 0.05) printf("%s%s", shown++ ? ", " : "", results[i].gene);
    printf("]\n");

    free(results);
    free(totals);
    free(cpm.data);
    free(groups.data);
    free(path.data);
    json_free(table);
    json_free(counts);
    bl_session_close(bl);
    return 0;
}
