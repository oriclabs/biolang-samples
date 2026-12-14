/*
 * Which cells belong together? 200 cells of four kinds, described by ten
 * numbers each, put into groups by the Leiden method and drawn in two
 * dimensions by UMAP.
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/cell_embedding.tsv"));
    Json *cells = callf(bl, "read_tsv", "[%s]", path.data);
    size_t n = jlen(cells);

    /* The ten numbers of each cell, PC1 to PC10, as a list of lists. */
    Text points = {0};
    for (size_t i = 0; i < n; i++) {
        double point[10];
        for (int pc = 1; pc <= 10; pc++) {
            char name[8];
            snprintf(name, sizeof name, "PC%d", pc);
            point[pc - 1] = jnum(jcell(cells, i, name));
        }
        text_printf(&points, i ? ", " : "[");
        text_floats(&points, point, 10);
    }
    text_printf(&points, "]");

    /* The group of each cell; the groups are numbered from 0. */
    Json *groups = callf(bl, "leiden_cluster", "[%s, 15]", points.data);
    long long ngroups = 0;
    for (size_t i = 0; i < n; i++)
        if (jint(jat(groups, i)) >= ngroups) ngroups = jint(jat(groups, i)) + 1;
    printf("%lld groups\n", ngroups);
    for (long long group = 0; group < ngroups; group++) {
        long long size = 0, kind = -1;
        int alike = 1;
        for (size_t i = 0; i < n; i++) {
            if (jint(jat(groups, i)) != group) continue;
            if (size++ == 0) kind = jint(jcell(cells, i, "kind"));
            alike = alike && jint(jcell(cells, i, "kind")) == kind;
        }
        printf("group of %lld cells, all of kind %lld: %s\n", size, kind, alike ? "true" : "false");
    }

    /* UMAP starts at random, so no two programs draw the same picture. What
     * has to be the same: the nearest cell in the picture is one of the same
     * kind. The matrix comes back row by row: x and y of the first cell, then
     * of the second. */
    Json *picture = callf(bl, "umap", "[%s, 2]", points.data);
    const Json *xy = jget(jget(picture, "$matrix"), "data");
    int right = 0;
    for (size_t i = 0; i < n; i++) {
        size_t nearest = 0;
        double least = INFINITY;
        for (size_t j = 0; j < n; j++) {
            double dx = jnum(jat(xy, 2 * i)) - jnum(jat(xy, 2 * j));
            double dy = jnum(jat(xy, 2 * i + 1)) - jnum(jat(xy, 2 * j + 1));
            if (j == i || hypot(dx, dy) >= least) continue;
            nearest = j;
            least = hypot(dx, dy);
        }
        right += jint(jcell(cells, nearest, "kind")) == jint(jcell(cells, i, "kind"));
    }
    printf("nearest in the picture is of the same kind: %d of %zu\n", right, n);

    json_free(picture);
    json_free(groups);
    json_free(cells);
    free(points.data);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
