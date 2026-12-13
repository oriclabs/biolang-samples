/*
 * The airway study (Himes et al. 2014): which genes does the steroid
 * dexamethasone switch on or off in human airway smooth muscle cells? Four cell
 * lines, each untreated and treated, so the design is ~ cell + dex.
 *
 * A negative binomial model of the counts (nb_fit), and a linear model of their
 * logarithms for each gene (gene_lm_fit). Significant means an adjusted p-value
 * below 0.05.
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

#define SAMPLES 8

typedef struct {
    const char *name;
    double reads[SAMPLES], total;
} Gene;

typedef struct {
    const char *gene;
    double log2fc, stat, pvalue, padj;
} Result;

static Json *read_tsv(uint64_t bl, const char *file) {
    Text path = {0};
    text_string(&path, repo(file));
    Json *table = callf(bl, "read_tsv", "[%s]", path.data);
    free(path.data);
    return table;
}

/* The genes as a table in JSON text, a column for each sample: the counts, or
 * log2(counts per million + 1) when each sample's total is given. Free it. */
static char *to_table(const Gene *genes, size_t n, const Json *samples, const double *totals) {
    Text t = {0};
    text_printf(&t, "{\"$table\": {\"columns\": [\"gene\"");
    for (size_t s = 0; s < SAMPLES; s++) {
        text_printf(&t, ", ");
        text_string(&t, jstr(jcell(samples, s, "sample")));
    }
    text_printf(&t, "], \"rows\": [");
    for (size_t g = 0; g < n; g++) {
        text_printf(&t, "%s[", g ? ", " : "");
        text_string(&t, genes[g].name);
        for (size_t s = 0; s < SAMPLES; s++) {
            text_printf(&t, ", ");
            if (totals) text_float(&t, log2(genes[g].reads[s] / totals[s] * 1e6 + 1));
            else text_printf(&t, "%.0f", genes[g].reads[s]);
        }
        text_printf(&t, "]");
    }
    text_printf(&t, "]}}");
    return t.data;
}

static double number(const Json *value) { return jnil(value) ? NAN : jnum(value); }

/* The table of nb_test() or gene_lm_test(), a Result for each gene; the names
 * belong to `test`. */
static Result *results(const Json *test, size_t *n) {
    const Json *table = jget(test, "results");
    *n = jlen(table);
    Result *out = malloc(*n * sizeof *out);
    for (size_t i = 0; i < *n; i++)
        out[i] = (Result){jstr(jcell(table, i, "gene")), number(jcell(table, i, "log2fc")),
                          number(jcell(table, i, "stat")), number(jcell(table, i, "pvalue")),
                          number(jcell(table, i, "padj"))};
    return out;
}

static int by_pvalue(const void *a, const void *b) {
    double x = ((const Result *)a)->pvalue, y = ((const Result *)b)->pvalue;
    return (x > y) - (x < y);
}

static double change(const Result *table, size_t n, const char *gene) {
    for (size_t i = 0; i < n; i++)
        if (strcmp(table[i].gene, gene) == 0) return table[i].log2fc;
    return NAN;
}

int main(void) {
    uint64_t bl = open_session();
    Json *all = read_tsv(bl, "data/airway_counts.tsv");
    Json *samples = read_tsv(bl, "data/airway_samples.tsv");
    Json *design = call_on(bl, "model_matrix", samples,
                           ", \"~ cell + dex\", {\"rows\": \"sample\", \"reference\": {\"dex\": \"untrt\"}}");
    char *design_text = to_wire(design);

    /* Genes with hardly any reads say nothing. */
    Gene *genes = malloc(jlen(all) * sizeof *genes);
    size_t n = 0;
    double reads = 0, used = 0;
    for (size_t g = 0; g < jlen(all); g++) {
        Gene gene = {jstr(jcell(all, g, "gene")), {0}, 0};
        for (size_t s = 0; s < SAMPLES; s++) {
            gene.reads[s] = jnum(jcell(all, g, jstr(jcell(samples, s, "sample"))));
            gene.total += gene.reads[s];
        }
        reads += gene.total;
        if (gene.total < 10) continue;
        used += gene.total;
        genes[n++] = gene;
    }
    printf("genes %zu samples %zu reads %.0f\n", jlen(all), jlen(samples), reads);
    printf("genes with at least 10 reads %zu\n", n);

    /* The count model. Its size factors say how deeply each sample was sequenced. */
    char *counts = to_table(genes, n, samples, NULL);
    Json *fit = callf(bl, "nb_fit", "[%s, %s]", counts, design_text);
    const Json *factors = jget(fit, "size_factors");
    printf("size factors");
    for (size_t s = 0; s < SAMPLES; s++) printf(" %.4f", jnum(jat(factors, s)));
    printf("\n");
    Json *nb = call_on(bl, "nb_test", fit, ", \"dextrt\"");
    size_t counted_n;
    Result *counted = results(nb, &counted_n);

    /* Logarithms of counts per million: a linear model for each gene, with the
     * variances drawn towards a common value. The totals are evened out with the
     * size factors: a few busy genes can make up a large part of a plain total. */
    double totals[SAMPLES];
    for (size_t s = 0; s < SAMPLES; s++) totals[s] = jnum(jat(factors, s)) * used / SAMPLES;
    char *logs = to_table(genes, n, samples, totals);
    Json *linear = callf(bl, "gene_lm_fit", "[%s, %s]", logs, design_text);
    printf("linear model: prior variance %.4f with %.3f degrees of freedom\n",
           jnum(jget(linear, "prior_variance")), jnum(jget(linear, "prior_df")));
    Json *lm = call_on(bl, "gene_lm_test", linear, ", \"dextrt\"");
    size_t res_n;
    Result *res = results(lm, &res_n);
    qsort(res, res_n, sizeof *res, by_pvalue);
    int up = 0, down = 0;
    for (size_t i = 0; i < res_n; i++)
        if (res[i].padj < 0.05) res[i].log2fc > 0 ? up++ : down++;
    printf("significant %d: up %d down %d\n", up + down, up, down);
    printf("gene log2fc t padj\n");
    for (size_t i = 0; i < 8; i++)
        printf("%s %.4f %.3f %s\n", res[i].gene, res[i].log2fc, res[i].stat, sci(res[i].padj));

    /* Genes the paper names as answering to the steroid, by both models. */
    static const char *const named[][2] = {{"DUSP1", "ENSG00000120129"}, {"KLF15", "ENSG00000163884"},
                                           {"PER1", "ENSG00000179094"}, {"TSC22D3", "ENSG00000157514"},
                                           {"CRISPLD2", "ENSG00000103196"}};
    printf("gene log2fc by the linear model, by the count model\n");
    for (size_t i = 0; i < sizeof named / sizeof *named; i++)
        printf("%s %.1f %.1f\n", named[i][0], change(res, res_n, named[i][1]), change(counted, counted_n, named[i][1]));

    free(res);
    json_free(lm);
    json_free(linear);
    free(logs);
    free(counted);
    json_free(nb);
    json_free(fit);
    free(counts);
    free(genes);
    free(design_text);
    json_free(design);
    json_free(samples);
    json_free(all);
    bl_session_close(bl);
    return 0;
}
