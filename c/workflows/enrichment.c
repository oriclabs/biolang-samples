/*
 * Over-representation analysis: is each gene set over-represented in the
 * query genes, against a background of every gene that could have been picked?
 * p = P(X >= overlap) for X hypergeometric (upper tail, overlap included),
 * then Benjamini-Hochberg across all sets, those with no overlap included.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* The non-empty lines of a text file as a JSON list of strings; *count gets
 * how many. The caller frees the text. */
static char *lines_of(const char *path, size_t *count) {
    char *text = read_file(path);
    Text list = {0};
    text_printf(&list, "[");
    *count = 0;
    for (char *line = strtok(text, "\r\n"); line; line = strtok(NULL, "\r\n")) {
        if (*count) text_printf(&list, ",");
        text_string(&list, line);
        (*count)++;
    }
    text_printf(&list, "]");
    free(text);
    return list.data;
}

typedef struct {
    const char *term;
    long long overlap;
    double p, fdr;
} Row;

static int by_fdr(const void *a, const void *b) {
    const Row *x = a, *y = b;
    if (x->fdr != y->fdr) return x->fdr < y->fdr ? -1 : 1;
    return strcmp(x->term, y->term);
}

int main(void) {
    uint64_t bl = open_session();

    /* The gene lists are plain text, one gene per line, read by C. */
    size_t nbackground, nquery;
    char *background = lines_of(repo("data/ora_background.txt"), &nbackground);
    char *query = lines_of(repo("data/ora_query.txt"), &nquery);
    Text path = {0};
    text_string(&path, repo("data/ora_sets.gmt"));
    Json *sets = callf(bl, "read_gmt", "[%s]", path.data); /* a map: term -> genes */
    char *sets_wire = to_wire(sets);

    Json *table = callf(bl, "enrich", "[%s, %s, %zu]", query, sets_wire, nbackground);
    size_t n = jlen(table);
    Row *rows = malloc(n * sizeof *rows);
    for (size_t i = 0; i < n; i++)
        rows[i] = (Row){jstr(jcell(table, i, "term")), jint(jcell(table, i, "overlap")),
                        jnum(jcell(table, i, "p_value")), jnum(jcell(table, i, "fdr"))};
    qsort(rows, n, sizeof *rows, by_fdr);

    printf("background %zu query %zu sets %zu\n", nbackground, nquery, jfields(sets)->count);
    printf("term size overlap pvalue padj\n");
    for (size_t i = 0; i < n; i++)
        printf("%s %zu %lld %s %s\n", rows[i].term, jlen(jget(sets, rows[i].term)), rows[i].overlap, sci(rows[i].p),
               sci(rows[i].fdr));

    free(rows);
    free(background);
    free(query);
    free(sets_wire);
    free(path.data);
    json_free(table);
    json_free(sets);
    bl_session_close(bl);
    return 0;
}
