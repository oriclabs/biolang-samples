/*
 * Intervals: overlaps between two BED files, merging, nearest feature and
 * covered bases; then a GFF3 file: features per type, gene lengths, and the
 * genes as BED intervals overlapped with the peaks.
 *
 * BED is 0-based and half-open: [start, end) has end - start bases, and
 * intervals that only touch (end == next start) do not overlap. GFF is
 * 1-based with both ends included: length is end - start + 1, and the BED
 * interval for a GFF feature is [start - 1, end). bed_merge joins
 * intervals that overlap or touch.
 *
 * Tables come back as {"$table": ...} JSON; to_wire writes one back out so
 * it can be passed to the next call.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* Total bases of a table of intervals: the sum of end - start. */
static long long width(const Json *t) {
    long long total = 0;
    for (size_t i = 0; i < jlen(t); i++) total += jint(jcell(t, i, "end")) - jint(jcell(t, i, "start"));
    return total;
}

/* Calls a builtin on two values that came from BioLang. */
static Json *call2(uint64_t bl, const char *name, const Json *a, const Json *b) {
    char *x = to_wire(a), *y = to_wire(b);
    Json *v = callf(bl, name, "[%s, %s]", x, y);
    free(x);
    free(y);
    return v;
}

static Json *call1(uint64_t bl, const char *name, const Json *a) {
    char *x = to_wire(a);
    Json *v = callf(bl, name, "[%s]", x);
    free(x);
    return v;
}

static Json *read_bed(uint64_t bl, const char *relative) {
    Text path = {0};
    text_string(&path, repo(relative));
    Json *v = callf(bl, "read_bed", "[%s]", path.data);
    free(path.data);
    return v;
}

int main(void) {
    uint64_t bl = open_session();

    Json *peaks = read_bed(bl, "data/chip_peaks.bed");
    Json *targets = read_bed(bl, "data/target_regions.bed");
    printf("peaks: %zu\n", jlen(peaks));
    printf("targets: %zu\n", jlen(targets));

    Json *hits = call2(bl, "bed_intersect", peaks, targets);
    printf("overlapping pairs: %zu\n", jlen(hits));
    Text names = {0};
    text_printf(&names, "[[");
    for (size_t i = 0; i < jlen(hits); i++) {
        printf("%s %s:%lld-%lld %lldbp\n", jstr(jcell(hits, i, "name")), jstr(jcell(hits, i, "chrom")),
               jint(jcell(hits, i, "overlap_start")), jint(jcell(hits, i, "overlap_end")),
               jint(jcell(hits, i, "overlap_length")));
        if (i) text_printf(&names, ",");
        text_string(&names, jstr(jcell(hits, i, "name")));
    }
    text_printf(&names, "]]");
    Json *unique = call(bl, "unique", names.data);
    printf("peaks overlapping a target: %zu\n", jlen(unique));

    Json *merged = call1(bl, "bed_merge", peaks);
    printf("merged peaks: %zu\n", jlen(merged));
    for (size_t i = 0; i < jlen(merged); i++)
        printf("%s%s:%lld-%lld", i ? " " : "", jstr(jcell(merged, i, "chrom")), jint(jcell(merged, i, "start")),
               jint(jcell(merged, i, "end")));
    printf("\n");

    printf("peak bases: %lld\n", width(peaks));
    printf("peak bases after merge: %lld\n", width(merged));
    Json *tree = call1(bl, "interval_tree", peaks);
    Json *depth = call1(bl, "coverage", tree);
    long long max_depth = 0, deep = 0;
    for (size_t i = 0; i < jlen(depth); i++) {
        long long d = jint(jcell(depth, i, "depth"));
        if (d > max_depth) max_depth = d;
        if (d >= 2) deep += jint(jcell(depth, i, "end")) - jint(jcell(depth, i, "start"));
    }
    printf("max depth: %lld\n", max_depth);
    printf("bases at depth >= 2: %lld\n", deep);
    Json *merged_targets = call1(bl, "bed_merge", targets);
    Json *inside = call2(bl, "bed_intersect", merged, merged_targets);
    long long inside_bases = 0;
    for (size_t i = 0; i < jlen(inside); i++) inside_bases += jint(jcell(inside, i, "overlap_length"));
    printf("peak bases inside targets: %lld\n", inside_bases);

    printf("nearest target:\n");
    Json *closest = call2(bl, "bed_closest", peaks, targets);
    for (size_t i = 0; i < jlen(closest); i++) {
        const Json *b_name = jcell(closest, i, "b_name");
        const Json *distance = jcell(closest, i, "distance");
        printf("%s %s ", jstr(jcell(closest, i, "name")), jnil(b_name) ? "NA" : jstr(b_name));
        if (jnil(distance)) printf("NA\n");
        else printf("%lld\n", jint(distance));
    }

    Text gff = {0};
    text_string(&gff, repo("data/gene_models.gff3"));
    Json *features = callf(bl, "read_gff", "[%s]", gff.data);
    char *features_wire = to_wire(features);
    Json *types = callf(bl, "count_by", "[%s, \"type\"]", features_wire);
    free(features_wire);
    const Json *sorted[32];
    size_t ntypes = sorted_records(types, "key", sorted, 32);
    printf("features by type: ");
    for (size_t i = 0; i < ntypes; i++)
        printf("%s%s %lld", i ? ", " : "", jstr(jget(sorted[i], "key")), jint(jget(sorted[i], "count")));
    printf("\n");

    /* The genes as a BED table, written by C from the GFF rows. */
    Text genes = {0};
    text_printf(&genes, "{\"$table\":{\"columns\":[\"chrom\",\"start\",\"end\",\"name\"],\"rows\":[");
    size_t ngenes = 0;
    for (size_t i = 0; i < jlen(features); i++) {
        if (strcmp(jstr(jcell(features, i, "type")), "gene") != 0) continue;
        Text args = {0};
        text_printf(&args, "[");
        text_string(&args, jstr(jcell(features, i, "attributes")));
        text_printf(&args, ", \"Name\"]");
        Json *name = call(bl, "parse_attr", args.data);
        free(args.data);
        text_printf(&genes, "%s[", ngenes++ ? "," : "");
        text_string(&genes, jstr(jcell(features, i, "seqid")));
        text_printf(&genes, ",%lld,%lld,", jint(jcell(features, i, "start")) - 1, jint(jcell(features, i, "end")));
        text_string(&genes, jstr(name));
        text_printf(&genes, "]");
        json_free(name);
    }
    text_printf(&genes, "]}}");
    Json *gene_table = json_parse(genes.data);
    char *peaks_wire = to_wire(peaks);
    Json *gene_hits = callf(bl, "bed_intersect", "[%s, %s]", genes.data, peaks_wire);
    free(peaks_wire);
    printf("genes (GFF 1-based closed -> BED 0-based half-open):\n");
    for (size_t g = 0; g < jlen(gene_table); g++) {
        const char *name = jstr(jcell(gene_table, g, "name"));
        const char *chrom = jstr(jcell(gene_table, g, "chrom"));
        long long start = jint(jcell(gene_table, g, "start")), end = jint(jcell(gene_table, g, "end"));
        int n = 0;
        for (size_t h = 0; h < jlen(gene_hits); h++) n += strcmp(jstr(jcell(gene_hits, h, "name")), name) == 0;
        printf("%s gff=%s:%lld-%lld bed=%s:%lld-%lld length=%lld peaks=%d\n", name, chrom, start + 1, end, chrom,
               start, end, end - start, n);
    }

    json_free(gene_hits);
    json_free(gene_table);
    json_free(types);
    json_free(features);
    json_free(closest);
    json_free(inside);
    json_free(merged_targets);
    json_free(depth);
    json_free(tree);
    json_free(merged);
    json_free(unique);
    json_free(hits);
    json_free(targets);
    json_free(peaks);
    free(names.data);
    free(gff.data);
    free(genes.data);
    bl_session_close(bl);
    return 0;
}
