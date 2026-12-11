/*
 * A histogram, box plots, a scatter plot with a fitted line, and a heatmap.
 * The pictures go to out/c/visualization/; what is printed is the data each
 * picture shows, so it can be compared with other languages.
 *   histogram: explicit breaks 60, 65, ..., 100; bins are [left, right),
 *              except the last, which also holds 100.
 *   box plot:  type 7 quartiles (R's default quantile), whiskers at the most
 *              extreme values within 1.5 IQR of the box, outliers beyond.
 *   scatter:   least-squares line, response ~ dose.
 *   heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order.
 *
 * A plot builtin returns the SVG text; save_svg writes it to a file.
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* Writes the SVG a plot builtin returned to out/c/visualization/<name>. */
static void save(uint64_t bl, Json *svg, const char *name) {
    char relative[128];
    snprintf(relative, sizeof relative, "out/c/visualization/%s", name);
    Text path = {0};
    text_string(&path, repo(relative));
    char *more = malloc(path.length + 3);
    snprintf(more, path.length + 3, ", %s", path.data);
    json_free(call_on(bl, "save_svg", svg, more));
    free(more);
    free(path.data);
    json_free(svg);
}

/* A table column as a JSON list. */
static char *column(const Json *table, const char *name) {
    Text t = {0};
    text_printf(&t, "[");
    for (size_t i = 0; i < jlen(table); i++) {
        if (i) text_printf(&t, ",");
        text_json(&t, jcell(table, i, name));
    }
    text_printf(&t, "]");
    return t.data;
}

int main(void) {
    uint64_t bl = open_session();
    make_dirs(repo("out/c/visualization"));
    Text path = {0};

    /* Histogram of read lengths. */
    text_string(&path, repo("data/reads.fastq"));
    Json *reads = callf(bl, "read_fastq", "[%s]", path.data);
    char *lengths = column(reads, "length");
    const char *breaks = "[60, 65, 70, 75, 80, 85, 90, 95, 100]";
    Json *hist = callf(bl, "histogram_data", "[%s, {\"breaks\": %s, \"closed\": \"left\"}]", lengths, breaks);
    printf("histogram read length n %lld\n", jint(jget(hist, "n_included")));
    const Json *bins = jget(hist, "bins"); /* a table */
    for (size_t i = 0; i < jlen(bins); i++)
        printf("bin %lld %lld %lld\n", (long long)jnum(jcell(bins, i, "left")), (long long)jnum(jcell(bins, i, "right")),
               jint(jcell(bins, i, "count")));
    save(bl, callf(bl, "histogram", "[%s, {\"breaks\": %s, \"title\": \"Read length\"}]", lengths, breaks),
         "histogram.svg");

    /* Box plots of response by group, groups in sorted order. */
    text_clear(&path);
    text_string(&path, repo("data/plot_points.tsv"));
    Json *points = callf(bl, "read_tsv", "[%s]", path.data);
    char *points_wire = to_wire(points);
    const char *groups[16];
    size_t ngroups = 0;
    for (size_t i = 0; i < jlen(points); i++) {
        const char *group = jstr(jcell(points, i, "group"));
        size_t k = 0;
        while (k < ngroups && strcmp(groups[k], group) != 0) k++;
        if (k == ngroups && ngroups < 16) groups[ngroups++] = group;
    }
    sort_strings(groups, ngroups);
    for (size_t g = 0; g < ngroups; g++) {
        Text values = {0};
        text_printf(&values, "[");
        for (size_t i = 0, k = 0; i < jlen(points); i++) {
            if (strcmp(jstr(jcell(points, i, "group")), groups[g]) != 0) continue;
            if (k++) text_printf(&values, ",");
            text_float(&values, jnum(jcell(points, i, "response")));
        }
        text_printf(&values, "]");
        Json *box = callf(bl, "boxplot_data", "[%s, {\"method\": \"type7\", \"coef\": 1.5}]", values.data);
        const Json *stats = jget(box, "groups"), *outliers = jget(box, "outliers"); /* tables */
        printf("box %s n %lld q1 %.4f median %.4f q3 %.4f whiskers %.4f %.4f outliers [", groups[g],
               jint(jcell(stats, 0, "n")), jnum(jcell(stats, 0, "q1")), jnum(jcell(stats, 0, "median")),
               jnum(jcell(stats, 0, "q3")), jnum(jcell(stats, 0, "whisker_low")), jnum(jcell(stats, 0, "whisker_high")));
        for (size_t i = 0; i < jlen(outliers); i++) printf("%s%.4f", i ? ", " : "", jnum(jcell(outliers, i, "value")));
        printf("]\n");
        json_free(box);
        free(values.data);
    }
    save(bl,
         callf(bl, "layered_plot",
               "[%s, {\"x\": \"group\", \"y\": \"response\", \"layers\": [{\"geom\": \"boxplot\"}]}]", points_wire),
         "boxplot.svg");

    /* Scatter plot with a least-squares line. */
    char *dose = column(points, "dose"), *response = column(points, "response");
    Json *fit = callf(bl, "lm", "[%s, %s]", dose, response);
    printf("fit response ~ dose slope %.4f intercept %.4f r_squared %.4f\n", jnum(jget(fit, "slope")),
           jnum(jget(fit, "intercept")), jnum(jget(fit, "r_squared")));
    save(bl,
         callf(bl, "stats_relationship_plot",
               "[%s, %s, {\"fit\": true, \"title\": \"Response by dose\", \"x_label\": \"dose\", "
               "\"y_label\": \"response\", \"note\": false}]",
               dose, response),
         "scatter.svg");

    /* Heatmap of row z-scores of log2(CPM + 1). CPM and log2 are done in C. */
    text_clear(&path);
    text_string(&path, repo("data/de_counts.tsv"));
    Json *counts = callf(bl, "read_tsv", "[%s]", path.data);
    const Json *columns = jget(jget(counts, "$table"), "columns");
    size_t ncols = jlen(columns), ngenes = jlen(counts);
    double *totals = calloc(ncols, sizeof *totals);
    for (size_t c = 1; c < ncols; c++)
        for (size_t g = 0; g < ngenes; g++) totals[c] += (double)jint(jcell(counts, g, jstr(jat(columns, c))));
    printf("heatmap");
    for (size_t c = 1; c < ncols; c++) printf(" %s", jstr(jat(columns, c)));
    printf("\n");
    Text z = {0}, genes = {0}, samples = {0};
    text_printf(&z, "[");
    text_printf(&genes, "[");
    for (size_t g = 0; g < ngenes; g++) {
        Text row = {0};
        text_printf(&row, "[[");
        for (size_t c = 1; c < ncols; c++) {
            double cpm = (double)jint(jcell(counts, g, jstr(jat(columns, c)))) / totals[c] * 1000000.0;
            if (c > 1) text_printf(&row, ",");
            text_float(&row, log2(cpm + 1.0));
        }
        text_printf(&row, "], \"zscore\"]");
        Json *scores = call(bl, "normalize", row.data);
        const char *gene = jstr(jcell(counts, g, "gene"));
        printf("%s", gene);
        for (size_t c = 0; c < jlen(scores); c++) printf(" %.4f", jnum(jat(scores, c)));
        printf("\n");
        if (g) text_printf(&z, ",");
        text_json(&z, scores);
        if (g) text_printf(&genes, ",");
        text_string(&genes, gene);
        json_free(scores);
        free(row.data);
    }
    text_printf(&z, "]");
    text_printf(&genes, "]");
    text_printf(&samples, "[");
    for (size_t c = 1; c < ncols; c++) {
        if (c > 1) text_printf(&samples, ",");
        text_string(&samples, jstr(jat(columns, c)));
    }
    text_printf(&samples, "]");
    save(bl,
         callf(bl, "heatmap",
               "[%s, {\"row_labels\": %s, \"col_labels\": %s, \"title\": \"log2(CPM + 1), row z-scores\"}]", z.data,
               genes.data, samples.data),
         "heatmap.svg");

    free(totals);
    free(z.data);
    free(genes.data);
    free(samples.data);
    free(dose);
    free(response);
    free(points_wire);
    free(lengths);
    free(path.data);
    json_free(counts);
    json_free(fit);
    json_free(points);
    json_free(hist);
    json_free(reads);
    bl_session_close(bl);
    return 0;
}
