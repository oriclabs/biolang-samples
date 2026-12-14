/*
 * Two steps of an RNA-seq analysis that decide what the list of genes looks
 * like: how the samples are made comparable, and how far the changes of genes
 * with few reads are pulled towards zero.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

static Json *read_tsv(uint64_t bl, const char *file) {
    Text path = {0};
    text_string(&path, repo(file));
    Json *table = callf(bl, "read_tsv", "[%s]", path.data);
    free(path.data);
    return table;
}

int main(void) {
    uint64_t bl = open_session();
    Json *counts = read_tsv(bl, "data/rnaseq_counts.tsv");
    Json *samples = read_tsv(bl, "data/rnaseq_samples.tsv");

    /* Trimmed means of M values (Robinson & Oshlack 2010). */
    Json *tmm = call_on(bl, "tmm_factors", counts, "");
    const Json *factors = jget(tmm, "factors");
    printf("tmm");
    for (size_t i = 0; i < jlen(factors); i++) printf(" %.4f", jnum(jat(factors, i)));
    printf("\n");

    /* A model of the counts, and its changes with and without shrinking (Love et al. 2014). */
    Json *design = call_on(bl, "model_matrix", samples, ", \"~ batch + condition\", {\"rows\": \"sample\"}");
    Text more = {0};
    text_printf(&more, ", ");
    text_json(&more, design);
    Json *fit = call_on(bl, "nb_fit", counts, more.data);
    Json *shrunken = call_on(bl, "nb_shrink", fit, ", \"conditiontreated\", {\"prior\": \"normal\"}");
    /* The table has the genes in the order of the counts. */
    const Json *genes = jget(shrunken, "results");
    for (size_t i = 0; i < 6; i++)
        printf("%s log2 change %.2f, shrunken %.2f\n", jstr(jcell(genes, i, "gene")), jnum(jcell(genes, i, "unshrunk")),
               jnum(jcell(genes, i, "log2fc")));

    json_free(shrunken);
    json_free(fit);
    json_free(design);
    json_free(tmm);
    json_free(samples);
    json_free(counts);
    free(more.data);
    bl_session_close(bl);
    return 0;
}
