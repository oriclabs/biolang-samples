/*
 * Single-cell quality control and normalisation on a small count matrix:
 * per-cell and per-gene QC metrics, filtering, normalize_total + log1p,
 * highly variable genes (Seurat's vst) and a pseudobulk by group and sample.
 * The matrix is built from non-zero (cell, gene, count) entries into a
 * sparse matrix, cells x genes.
 *
 * Filters: cells with total counts >= 100 and percent mitochondrial < 15
 * (both from the QC on all cells), then genes detected in >= 3 of the kept
 * cells.
 *
 * A SparseMatrix has no wire form (it comes out as {"$opaque": ...}, which
 * cannot be sent back), so the matrices stay in the session; C builds the
 * entries, chooses the cells and genes to keep, and prints. Totals and sums
 * of counts come back as floats and are printed as integers.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

static uint64_t bl;

static int index_of(const char **names, size_t n, const char *name) {
    for (size_t i = 0; i < n; i++)
        if (strcmp(names[i], name) == 0) return (int)i;
    return -1;
}

static void print_names(const char **names, const int *chosen, size_t n) {
    printf("[");
    for (size_t i = 0; i < n; i++) printf("%s%s", i ? ", " : "", names[chosen[i]]);
    printf("]");
}

static void set_ints(const char *name, const int *xs, size_t n) {
    Text t = {0};
    text_printf(&t, "[");
    for (size_t i = 0; i < n; i++) text_printf(&t, i ? ",%d" : "%d", xs[i]);
    text_printf(&t, "]");
    set(bl, name, t.data);
    free(t.data);
}

static int contains(const int *xs, size_t n, int x) {
    for (size_t i = 0; i < n; i++)
        if (xs[i] == x) return 1;
    return 0;
}

int main(void) {
    bl = open_session();

    /* Gene names, one per line, read by C; the cells and counts tables by BioLang. */
    char *gene_text = read_file(repo("data/sc_genes.txt"));
    const char *genes[256];
    size_t n_genes = 0;
    for (char *line = strtok(gene_text, "\r\n"); line && n_genes < 256; line = strtok(NULL, "\r\n"))
        genes[n_genes++] = line;
    Text path = {0};
    text_string(&path, repo("data/sc_cells.tsv"));
    Json *cells = callf(bl, "read_tsv", "[%s]", path.data);
    size_t n_cells = jlen(cells);
    const char **cell_names = malloc(n_cells * sizeof *cell_names);
    for (size_t i = 0; i < n_cells; i++) cell_names[i] = jstr(jcell(cells, i, "cell"));
    text_clear(&path);
    text_string(&path, repo("data/sc_counts.tsv"));
    Json *table = callf(bl, "read_tsv", "[%s]", path.data);

    /* The entries, {row, col, val} with row and col counted from 0. */
    Text entries = {0}, names = {0};
    text_printf(&entries, "[");
    for (size_t i = 0; i < jlen(table); i++)
        text_printf(&entries, "%s{\"row\":%d,\"col\":%d,\"val\":%lld}", i ? "," : "",
                    index_of(cell_names, n_cells, jstr(jcell(table, i, "cell"))),
                    index_of(genes, n_genes, jstr(jcell(table, i, "gene"))), jint(jcell(table, i, "count")));
    text_printf(&entries, "]");
    text_strings(&names, genes, n_genes);
    set(bl, "entries", entries.data);
    set(bl, "genes", names.data);
    json_free(evalf(bl, "let counts = sparse_matrix(%zu, %zu, entries)", n_cells, n_genes));

    /* The sparse matrix itself. */
    Json *nnz = eval(bl, "nnz(counts)");
    Json *total = eval(bl, "sum(sparse_row_sums(counts))");
    printf("cells %zu genes %zu nonzero %lld density %.4f total %lld\n", n_cells, n_genes, jint(nnz),
           (double)jint(nnz) / (double)(n_cells * n_genes), jint(total));
    Json *dense = eval(bl, "row(to_dense(counts), 0)");
    printf("dense %s [", cell_names[0]);
    for (size_t j = 0; j < jlen(dense); j++) printf(j ? ", %lld" : "%lld", jint(jat(dense, j)));
    printf("]\n");

    /* Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one row
     * per cell / gene, in matrix order; sparse_col_sums gives each gene's total. */
    Json *cqc = eval(bl, "cell_qc(counts, genes, \"MT-\")");
    printf("cell qc: cell total genes pct_mt\n");
    int *keep_cells = malloc(n_cells * sizeof *keep_cells), *removed_cells = malloc(n_cells * sizeof *removed_cells);
    size_t n_keep = 0, n_removed = 0;
    for (size_t i = 0; i < jlen(cqc); i++) {
        int cell = (int)jint(jcell(cqc, i, "cell_idx"));
        double counts = jnum(jcell(cqc, i, "total_counts")), mito = jnum(jcell(cqc, i, "pct_mito"));
        printf("%s %lld %lld %.4f\n", cell_names[cell], (long long)counts, jint(jcell(cqc, i, "n_genes")), mito);
        /* Filtering, in C: cells first. */
        if (counts >= 100 && mito < 15) keep_cells[n_keep++] = cell;
        else removed_cells[n_removed++] = cell;
    }
    Json *gqc = eval(bl, "gene_qc(counts, genes)");
    Json *gene_totals = eval(bl, "sparse_col_sums(counts)");
    printf("gene qc: gene total cells mean pct_dropout\n");
    for (size_t i = 0; i < jlen(gqc); i++) {
        long long j = jint(jcell(gqc, i, "gene_idx"));
        printf("%s %lld %lld %.4f %.4f\n", genes[j], jint(jat(gene_totals, (size_t)j)), jint(jcell(gqc, i, "n_cells")),
               jnum(jcell(gqc, i, "mean_expression")), jnum(jcell(gqc, i, "pct_dropout")));
    }

    /* Then genes counted in the kept cells. */
    set_ints("keep_cells", keep_cells, n_keep);
    json_free(eval(bl, "let by_cell = select_rows(counts, keep_cells)"));
    Json *kept_qc = eval(bl, "gene_qc(by_cell)");
    int *keep_genes = malloc(n_genes * sizeof *keep_genes), *removed_genes = malloc(n_genes * sizeof *removed_genes);
    size_t n_keep_genes = 0, n_removed_genes = 0;
    for (size_t i = 0; i < jlen(kept_qc); i++)
        if (jint(jcell(kept_qc, i, "n_cells")) >= 3) keep_genes[n_keep_genes++] = (int)jint(jcell(kept_qc, i, "gene_idx"));
    for (size_t j = 0; j < n_genes; j++)
        if (!contains(keep_genes, n_keep_genes, (int)j)) removed_genes[n_removed_genes++] = (int)j;
    set_ints("keep_genes", keep_genes, n_keep_genes);
    json_free(eval(bl, "let kept = select_cols(by_cell, keep_genes)"));
    printf("filter cells kept %zu of %zu removed ", n_keep, n_cells);
    print_names(cell_names, removed_cells, n_removed);
    printf("\nfilter genes kept %zu of %zu removed ", n_keep_genes, n_genes);
    print_names(genes, removed_genes, n_removed_genes);
    Json *kept_nnz = eval(bl, "nnz(kept)");
    printf("\nfiltered nonzero %lld\n", jint(kept_nnz));

    /* normalize_total to 10,000 per cell, then natural log1p. */
    json_free(eval(bl, "let normed = normalize_total(kept, 10000.0)"));
    Json *sums = eval(bl, "sparse_row_sums(normed)");
    double lo = jnum(jat(sums, 0)), hi = lo;
    for (size_t i = 1; i < jlen(sums); i++) {
        double s = jnum(jat(sums, i));
        if (s < lo) lo = s;
        if (s > hi) hi = s;
    }
    printf("normalized row sums min %.4f max %.4f\n", lo, hi);
    Json *log_sums = eval(bl, "sparse_col_sums(log1p_transform(normed))");
    printf("log1p mean per gene\n");
    for (size_t j = 0; j < n_keep_genes; j++)
        printf("%s %.4f\n", genes[keep_genes[j]], jnum(jat(log_sums, j)) / (double)n_keep);

    /* Highly variable genes, Seurat's vst on the filtered raw counts. The
     * selected set is printed sorted by name. */
    Json *hvg = eval(bl, "highly_variable_genes(kept, 10, \"vst\")");
    const char *hvg_names[64];
    size_t n_hvg = jlen(hvg) < 64 ? jlen(hvg) : 64;
    for (size_t i = 0; i < n_hvg; i++) hvg_names[i] = genes[keep_genes[jint(jat(hvg, i))]];
    sort_strings(hvg_names, n_hvg);
    printf("hvg top 10 [");
    for (size_t i = 0; i < n_hvg; i++) printf("%s%s", i ? ", " : "", hvg_names[i]);
    printf("]\n");

    /* Pseudobulk: summed raw counts per group and sample. pseudobulk_aggregate
     * returns genes x groups, columns named group__sample in sorted order. */
    Text groups = {0}, samples = {0};
    text_printf(&groups, "[");
    text_printf(&samples, "[");
    for (size_t i = 0; i < n_keep; i++) {
        if (i) {
            text_printf(&groups, ",");
            text_printf(&samples, ",");
        }
        text_string(&groups, jstr(jcell(cells, (size_t)keep_cells[i], "group")));
        text_string(&samples, jstr(jcell(cells, (size_t)keep_cells[i], "sample")));
    }
    text_printf(&groups, "]");
    text_printf(&samples, "]");
    set(bl, "groups", groups.data);
    set(bl, "samples", samples.data);
    Json *pb = eval(bl, "pseudobulk_aggregate(kept, groups, samples)");
    const Json *labels = jget(jget(pb, "$table"), "columns");
    printf("pseudobulk gene");
    for (size_t c = 0; c < jlen(labels); c++) {
        printf(" ");
        for (const char *l = jstr(jat(labels, c)); *l; l++) {
            if (l[0] == '_' && l[1] == '_') {
                putchar('/');
                l++;
            } else {
                putchar(*l);
            }
        }
    }
    printf("\n");
    for (size_t j = 0; j < n_keep_genes; j++) {
        printf("%s", genes[keep_genes[j]]);
        for (size_t c = 0; c < jlen(labels); c++) printf(" %lld", jint(jcell(pb, j, jstr(jat(labels, c)))));
        printf("\n");
    }

    Json *all[] = {cells, table, nnz, total, dense, cqc, gqc, gene_totals, kept_qc, kept_nnz, sums, log_sums, hvg, pb};
    for (size_t i = 0; i < sizeof all / sizeof *all; i++) json_free(all[i]);
    free(gene_text);
    free(cell_names);
    free(keep_cells);
    free(removed_cells);
    free(keep_genes);
    free(removed_genes);
    free(entries.data);
    free(names.data);
    free(groups.data);
    free(samples.data);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
