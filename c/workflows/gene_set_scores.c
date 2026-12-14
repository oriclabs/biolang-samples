/*
 * Which gene sets sit at the top or at the bottom of a ranking? Gene set
 * enrichment analysis (Subramanian et al. 2005) of 400 genes and five sets.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* Calls a builtin that reads a file. */
static Json *load(uint64_t bl, const char *name, const char *file) {
    Text path = {0};
    text_string(&path, repo(file));
    Json *value = callf(bl, name, "[%s]", path.data);
    free(path.data);
    return value;
}

int main(void) {
    uint64_t bl = open_session();
    Json *ranking = load(bl, "read_tsv", "data/gene_ranking.tsv");
    Json *sets = load(bl, "read_gmt", "data/ranking_sets.gmt");
    Text more = {0};
    text_printf(&more, ", ");
    text_json(&more, sets);
    Json *results = call_on(bl, "gsea", ranking, more.data);

    /* The names of the sets, sorted, and the row of each. */
    const char *terms[16];
    size_t n = jlen(results) < 16 ? jlen(results) : 16;
    for (size_t i = 0; i < n; i++) terms[i] = jstr(jcell(results, i, "term"));
    sort_strings(terms, n);
    for (size_t i = 0; i < n; i++) {
        size_t row = 0;
        while (strcmp(jstr(jcell(results, row, "term")), terms[i]) != 0) row++;
        int edge = 1;
        for (const char *p = jstr(jcell(results, row, "leading_edge")); *p; p++) edge += *p == ',';
        /* The p-value comes from shuffled scores, so it is not the same to the
         * last digit everywhere; on which side of 0.05 it is does not change. */
        const char *found = jnum(jcell(results, row, "p_value")) < 0.05 ? "enriched" : "not enriched";
        printf("%s score %.4f, leading edge %d, %s\n", terms[i], jnum(jcell(results, row, "es")), edge, found);
    }

    json_free(results);
    json_free(sets);
    json_free(ranking);
    free(more.data);
    bl_session_close(bl);
    return 0;
}
