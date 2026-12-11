/*
 * Matrices and multivariate methods: transpose, product, determinant,
 * inverse and a linear solve; PCA; k-means; a sparse matrix.
 * PCA centres each column and does not scale it (R prcomp(scale. = FALSE));
 * a component's sign is arbitrary, so each is flipped to make its largest
 * absolute loading positive. k-means runs on two well-separated groups, where
 * every start finds the same clusters; clusters are numbered by centroid.
 *
 * A matrix crosses as {"$matrix": {"nrow": r, "ncol": c, "data": [...]}},
 * its data row by row.
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

/* A C array, row by row, as a wire matrix; the caller frees it. */
static char *matrix(const double *data, int nrow, int ncol) {
    Text t = {0};
    text_printf(&t, "{\"$matrix\":{\"nrow\":%d,\"ncol\":%d,\"data\":", nrow, ncol);
    text_floats(&t, data, (size_t)(nrow * ncol));
    text_printf(&t, "}}");
    return t.data;
}

static long long nrow(const Json *m) { return jint(jget(jget(m, "$matrix"), "nrow")); }
static long long ncol(const Json *m) { return jint(jget(jget(m, "$matrix"), "ncol")); }
static double at(const Json *m, long long i, long long j) {
    return jnum(jat(jget(jget(m, "$matrix"), "data"), (size_t)(i * ncol(m) + j)));
}

static void print_list4(const Json *xs) {
    for (size_t i = 0; i < jlen(xs); i++) printf("%s%.4f", i ? " " : "", jnum(jat(xs, i)));
}

static void print_matrix(const char *label, Json *m) {
    printf("%s %lldx%lld\n", label, nrow(m), ncol(m));
    for (long long i = 0; i < nrow(m); i++) {
        for (long long j = 0; j < ncol(m); j++) printf("%s%.4f", j ? " " : "", at(m, i, j));
        printf("\n");
    }
    json_free(m);
}

int main(void) {
    uint64_t bl = open_session();

    const double a_data[] = {2.0, 1.0, 0.5, 1.0, 3.0, 1.0, 0.5, 1.0, 4.0};
    const double b_data[] = {1.0, 2.0, 0.0, 1.0, 3.0, -1.0};
    char *a = matrix(a_data, 3, 3), *b = matrix(b_data, 3, 2);
    print_matrix("transpose(b)", callf(bl, "transpose", "[%s]", b));
    print_matrix("product(a, b)", callf(bl, "mat_mul", "[%s, %s]", a, b));
    Json *v = callf(bl, "determinant", "[%s]", a);
    printf("det(a) %.4f\n", jnum(v));
    json_free(v);
    v = callf(bl, "trace", "[%s]", a);
    printf("trace(a) %.4f\n", jnum(v));
    json_free(v);
    print_matrix("inverse(a)", callf(bl, "inverse", "[%s]", a));
    v = callf(bl, "solve", "[%s, [1.0, 2.0, 3.0]]", a);
    printf("solve(a, [1, 2, 3]) ");
    print_list4(v);
    printf("\n");
    json_free(v);

    /* Six samples (rows) by three genes (columns). */
    const double expr_data[] = {2.5, 2.4, 1.0, 0.5, 0.7, 2.1, 2.2, 2.9, 0.8,
                                1.9, 2.2, 1.5, 3.1, 3.0, 0.4, 2.3, 2.7, 1.1};
    char *expr = matrix(expr_data, 6, 3);
    Json *pc = callf(bl, "pca", "[%s, 2]", expr);
    printf("pca explained_variance_ratio ");
    print_list4(jget(pc, "explained_variance_ratio"));
    printf("\n");
    /* components: one row of loadings per component; transformed: sample scores. */
    const Json *components = jget(pc, "components");
    const Json *scores = jget(pc, "transformed");
    double signs[2];
    for (int k = 0; k < 2; k++) {
        long long largest = 0;
        for (long long j = 1; j < ncol(components); j++)
            if (fabs(at(components, k, j)) > fabs(at(components, k, largest))) largest = j;
        signs[k] = at(components, k, largest) < 0 ? -1.0 : 1.0;
    }
    for (int k = 0; k < 2; k++) {
        printf("PC%d loadings", k + 1);
        for (long long j = 0; j < ncol(components); j++) printf(" %.4f", at(components, k, j) * signs[k]);
        printf("\n");
    }
    for (long long i = 0; i < nrow(scores); i++)
        printf("sample %lld scores %.4f %.4f\n", i + 1, at(scores, i, 0) * signs[0], at(scores, i, 1) * signs[1]);

    Json *km = call(bl, "kmeans", "[[[1.0, 1.2], [0.8, 1.5], [1.3, 0.9], [1.1, 1.1], "
                                  "[5.0, 5.2], [5.4, 4.8], [4.7, 5.1], [5.2, 5.5]], 2]");
    const Json *centroids = jget(km, "centroids"); /* a table: dim_1, dim_2 */
    const Json *clusters = jget(km, "clusters");
    /* Number the clusters 1, 2 in order of the centroid's first coordinate. */
    int order[2] = {0, 1};
    if (jnum(jcell(centroids, 1, "dim_1")) < jnum(jcell(centroids, 0, "dim_1"))) {
        order[0] = 1;
        order[1] = 0;
    }
    for (int k = 0; k < 2; k++) {
        int c = order[k], size = 0;
        for (size_t i = 0; i < jlen(clusters); i++) size += jint(jat(clusters, i)) == c;
        printf("kmeans cluster %d size %d centroid %.4f %.4f\n", k + 1, size, jnum(jcell(centroids, (size_t)c, "dim_1")),
               jnum(jcell(centroids, (size_t)c, "dim_2")));
    }
    printf("kmeans assignments");
    for (size_t i = 0; i < jlen(clusters); i++) printf(" %d", jint(jat(clusters, i)) == order[0] ? 1 : 2);
    printf("\n");
    printf("kmeans within_ss %.4f\n", jnum(jget(km, "inertia")));

    /* A 3x4 sparse matrix from (row, col, value) entries, counted from 0. A
     * SparseMatrix has no wire form (it comes out as {"$opaque": ...}, which
     * cannot be sent back), so it stays in the session as `s`. */
    set(bl, "entries", "[{\"row\": 0, \"col\": 1, \"val\": 5.0}, {\"row\": 1, \"col\": 0, \"val\": 1.5}, "
                       "{\"row\": 2, \"col\": 0, \"val\": 4.0}, {\"row\": 2, \"col\": 3, \"val\": 2.0}]");
    json_free(eval(bl, "let s = sparse_matrix(3, 4, entries)"));
    v = eval(bl, "nnz(s)");
    printf("sparse nnz %lld row_sums ", jint(v));
    json_free(v);
    v = eval(bl, "sparse_row_sums(s)");
    print_list4(v);
    json_free(v);
    printf(" col_sums ");
    v = eval(bl, "sparse_col_sums(s)");
    print_list4(v);
    json_free(v);
    printf("\n");
    print_matrix("sparse as dense", eval(bl, "to_dense(s)"));

    json_free(km);
    json_free(pc);
    free(a);
    free(b);
    free(expr);
    bl_session_close(bl);
    return 0;
}
