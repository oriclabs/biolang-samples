/*
 * Differential expression with a batch in the design: negative binomial models
 * of the counts (nb_fit) and moderated linear models of their logarithms
 * (gene_lm_fit), both for ~ batch + condition.
 *
 * The two methods see the same 300 genes; 65 of them were simulated with a
 * change. Significant means an adjusted p-value below 0.05.
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

static Json *read_tsv(uint64_t bl, const char *file) {
    Text path = {0};
    text_string(&path, repo(file));
    Json *table = callf(bl, "read_tsv", "[%s]", path.data);
    free(path.data);
    return table;
}

typedef struct {
    const char *gene;
    double log2fc, se, stat, pvalue, padj;
} Result;

typedef struct {
    Json *test;
    Result *genes; /* the smallest p-value first */
    size_t count;
} Test;

/* A gene without a p-value has nil, read as 1. */
static double pvalue(const Json *value) { return jnil(value) ? 1.0 : jnum(value); }

static int by_pvalue(const void *a, const void *b) {
    double x = ((const Result *)a)->pvalue, y = ((const Result *)b)->pvalue;
    return (x > y) - (x < y);
}

/* nb_test() or gene_lm_test() of one coefficient of a fit. */
static Test test(uint64_t bl, const char *builtin, const Json *fit, const char *coefficient) {
    Text more = {0};
    text_printf(&more, ", \"%s\"", coefficient);
    Test t = {call_on(bl, builtin, fit, more.data), NULL, 0};
    free(more.data);
    const Json *table = jget(t.test, "results");
    t.count = jlen(table);
    t.genes = malloc(t.count * sizeof *t.genes);
    for (size_t i = 0; i < t.count; i++) {
        const Json *se = jcell(table, i, "se"), *stat = jcell(table, i, "stat");
        t.genes[i] = (Result){jstr(jcell(table, i, "gene")), jnum(jcell(table, i, "log2fc")),
                              jnil(se) ? NAN : jnum(se), jnil(stat) ? NAN : jnum(stat),
                              pvalue(jcell(table, i, "pvalue")), pvalue(jcell(table, i, "padj"))};
    }
    qsort(t.genes, t.count, sizeof *t.genes, by_pvalue);
    return t;
}

static void free_test(Test *t) {
    free(t->genes);
    json_free(t->test);
}

/* Whether a test found the gene significant. */
static int found(const Test *t, const char *gene) {
    for (size_t i = 0; i < t->count; i++)
        if (strcmp(t->genes[i].gene, gene) == 0) return t->genes[i].padj < 0.05;
    return 0;
}

/* Each count as log2(counts per million + 1), as JSON text; column 0 is the
 * gene. Free the result. */
static char *log_cpm(const Json *counts) {
    const Json *columns = jget(jget(counts, "$table"), "columns");
    Text t = {0};
    text_printf(&t, "{\"$table\": {\"columns\": ");
    text_json(&t, columns);
    text_printf(&t, ", \"rows\": [");
    double *totals = calloc(jlen(columns), sizeof *totals);
    for (size_t c = 1; c < jlen(columns); c++)
        for (size_t g = 0; g < jlen(counts); g++) totals[c] += jnum(jcell(counts, g, jstr(jat(columns, c))));
    for (size_t g = 0; g < jlen(counts); g++) {
        text_printf(&t, "%s[", g ? ", " : "");
        text_string(&t, jstr(jcell(counts, g, "gene")));
        for (size_t c = 1; c < jlen(columns); c++) {
            text_printf(&t, ", ");
            text_float(&t, log2(jnum(jcell(counts, g, jstr(jat(columns, c)))) / totals[c] * 1e6 + 1));
        }
        text_printf(&t, "]");
    }
    text_printf(&t, "]}}");
    free(totals);
    return t.data;
}

/* The mean of a gene's values over the samples of one condition; matrix is
 * the body of {"$matrix": {nrow, ncol, data, row_names, col_names}}. */
static double mean_of(const Json *matrix, const char *gene, const Json *samples, const char *condition) {
    const Json *genes = jget(matrix, "row_names");
    size_t row = 0, n = jlen(samples);
    while (strcmp(jstr(jat(genes, row)), gene) != 0) row++;
    double total = 0;
    int used = 0;
    for (size_t i = 0; i < n; i++) {
        if (strcmp(jstr(jcell(samples, i, "condition")), condition) != 0) continue;
        total += jnum(jat(jget(matrix, "data"), row * n + i));
        used++;
    }
    return total / used;
}

int main(void) {
    uint64_t bl = open_session();
    Json *counts = read_tsv(bl, "data/rnaseq_counts.tsv");
    Json *samples = read_tsv(bl, "data/rnaseq_samples.tsv");
    Json *design = call_on(bl, "model_matrix", samples, ", \"~ batch + condition\", {\"rows\": \"sample\"}");
    char *design_text = to_wire(design);
    printf("genes %zu samples %zu\n", jlen(counts), jlen(samples));

    /* Counts: size factors, dispersions, and a Wald test of the treatment. */
    char *counts_text = to_wire(counts);
    Json *fit = callf(bl, "nb_fit", "[%s, %s]", counts_text, design_text);
    const Json *factors = jget(fit, "size_factors");
    printf("size factors");
    for (size_t i = 0; i < jlen(factors); i++) printf(" %.4f", jnum(jat(factors, i)));
    Test nb = test(bl, "nb_test", fit, "conditiontreated");
    int up = 0, down = 0;
    for (size_t i = 0; i < nb.count; i++)
        if (nb.genes[i].padj < 0.05) nb.genes[i].log2fc > 0 ? up++ : down++;
    printf("\nnegative binomial: up %d down %d\n", up, down);
    printf("gene log2fc se\n");
    for (size_t i = 0; i < 8; i++)
        printf("%s %.2f %.2f\n", nb.genes[i].gene, nb.genes[i].log2fc, nb.genes[i].se);

    /* Variance-stabilised counts, on a log2 scale, for plots and clustering. */
    const char *top = nb.genes[0].gene;
    Json *stable = call_on(bl, "vst", fit, "");
    const Json *values = jget(stable, "$matrix");
    printf("%s stabilised: control %.1f treated %.1f\n", top, mean_of(values, top, samples, "control"),
           mean_of(values, top, samples, "treated"));

    /* Logarithms of counts per million: a linear model for each gene, with the
     * variances drawn towards a common value. */
    char *logs = log_cpm(counts);
    Json *linear = callf(bl, "gene_lm_fit", "[%s, %s]", logs, design_text);
    printf("linear model: prior variance %.4f with %.3f degrees of freedom\n",
           jnum(jget(linear, "prior_variance")), jnum(jget(linear, "prior_df")));
    Test moderated = test(bl, "gene_lm_test", linear, "conditiontreated");
    int significant = 0, both = 0;
    for (size_t i = 0; i < moderated.count; i++) {
        if (moderated.genes[i].padj >= 0.05) continue;
        significant++;
        both += found(&nb, moderated.genes[i].gene);
    }
    printf("significant %d, also by the count model %d\n", significant, both);
    printf("gene log2fc t padj\n");
    for (size_t i = 0; i < 5; i++)
        printf("%s %.4f %.3f %s\n", moderated.genes[i].gene, moderated.genes[i].log2fc, moderated.genes[i].stat,
               sci(moderated.genes[i].padj));
    Test batch = test(bl, "gene_lm_test", linear, "batchb");
    int differ = 0;
    for (size_t i = 0; i < batch.count; i++) differ += batch.genes[i].padj < 0.05;
    printf("genes that differ between the batches %d\n", differ);

    free_test(&batch);
    free_test(&moderated);
    free_test(&nb);
    json_free(linear);
    free(logs);
    json_free(stable);
    json_free(fit);
    free(counts_text);
    free(design_text);
    json_free(design);
    json_free(samples);
    json_free(counts);
    bl_session_close(bl);
    return 0;
}
