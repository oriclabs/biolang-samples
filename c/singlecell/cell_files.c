/*
 * The same counts as two kinds of file: a folder that 10x Genomics' Cell
 * Ranger writes, and an .h5ad file of AnnData, with what is known about each
 * cell. The sparse matrix of the .h5ad file stays in the session: C gets
 * {"$handle": n, ...}, which goes back to each call as it is.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};

    /* One row of counts for each cell. */
    text_string(&path, repo("data/sc_10x"));
    Json *tenx = callf(bl, "read_10x", "[%s]", path.data);
    const Json *counts = jget(tenx, "matrix");
    printf("10x folder: %lld cells, %lld genes\n", jint(jget(tenx, "n_cells")), jint(jget(tenx, "n_genes")));
    for (size_t i = 0; i < 3; i++) {
        const Json *cell = jat(counts, i);
        double total = 0;
        int found = 0;
        for (size_t j = 0; j < jlen(cell); j++) {
            total += jnum(jat(cell, j));
            found += jnum(jat(cell, j)) > 0;
        }
        printf("%s %.0f counts of %d genes\n", jstr(jat(jget(tenx, "barcodes"), i)), total, found);
    }

    text_clear(&path);
    text_string(&path, repo("data/sc_cells.h5ad"));
    Json *h5ad = callf(bl, "read_h5ad", "[%s]", path.data);
    const Json *matrix = jget(h5ad, "matrix");
    Json *nonzero = call_on(bl, "nnz", matrix, "");
    printf("h5ad file: %lld cells, %lld genes, %lld counts that are not 0\n", jint(jget(h5ad, "n_cells")),
           jint(jget(h5ad, "n_genes")), jint(nonzero));
    Json *totals = call_on(bl, "sparse_row_sums", matrix, "");
    const Json *cells = jget(h5ad, "obs"), *genes = jget(h5ad, "var");
    for (size_t i = 0; i < 3; i++)
        printf("%s sample %s group %s %.0f counts\n", jstr(jcell(cells, i, "barcode")), jstr(jcell(cells, i, "sample")),
               jstr(jcell(cells, i, "group")), jnum(jat(totals, i)));
    printf("mitochondrial");
    for (size_t j = 0; j < jlen(genes); j++)
        if (jbool(jcell(genes, j, "mitochondrial"))) printf(" %s", jstr(jcell(genes, j, "gene")));
    printf("\n");

    /* A matrix comes back as {"$matrix": {nrow, ncol, data}}, row by row. */
    Json *dense = call_on(bl, "to_dense", matrix, "");
    const Json *data = jget(jget(dense, "$matrix"), "data");
    int same = jlen(data) == jlen(cells) * jlen(genes);
    for (size_t k = 0; k < jlen(data); k++)
        same = same && jnum(jat(data, k)) == jnum(jat(jat(counts, k / jlen(genes)), k % jlen(genes)));
    printf("the same counts in both: %s\n", same ? "true" : "false");

    json_free(dense);
    json_free(totals);
    json_free(nonzero);
    json_free(h5ad);
    json_free(tenx);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
