/*
 * SAM: read a small alignment file, count mapped and unmapped records,
 * decode the FLAG bits, filter on MAPQ, and count alignments per chromosome.
 *
 * Every line is a record: secondary (flag 256) and supplementary (2048)
 * alignments are extra records for a read already counted. As samtools
 * flagstat does, the pair counts are over primary records only. An unmapped
 * read can still carry its mate's RNAME and POS, so per-chromosome counts
 * use mapped records only. SAM POS is 1-based; the BED interval of an
 * alignment is [POS - 1, POS - 1 + aligned length).
 *
 * flagstat() takes AlignedRead values, made from read_sam()'s rows with
 * aligned_read(). They stay in the session: C gets {"$handle": n, "fields":
 * {...}} for each, reads its fields here, and sends it back as it is.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

static const char *flag_names[] = {"PAIRED", "PROPER_PAIR", "UNMAP",     "MUNMAP", "REVERSE", "MREVERSE",
                                   "READ1",  "READ2",       "SECONDARY", "QCFAIL", "DUP",     "SUPPLEMENTARY"};

static int by_value(const void *a, const void *b) {
    long long x = *(const long long *)a, y = *(const long long *)b;
    return (x > y) - (x < y);
}

/* One of a read's fields, and one of its true / false fields. */
static const Json *field(const Json *read, const char *name) { return jget(jget(read, "fields"), name); }
static int flag(const Json *read, const char *name) { return jbool(field(read, name)); }

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/small_alignments.sam"));

    Json *header = callf(bl, "sam_header", "[%s]", path.data);
    printf("reference sequences: ");
    for (size_t i = 0, shown = 0; i < jlen(header); i++) {
        const Json *h = jat(header, i);
        if (strcmp(jstr(jget(h, "tag")), "SQ") != 0) continue;
        const Json *fields = jget(h, "fields");
        printf("%s%s %s", shown++ ? ", " : "", jstr(jget(fields, "SN")), jstr(jget(fields, "LN")));
    }
    printf("\n");

    Json *table = callf(bl, "read_sam", "[%s]", path.data);
    Json *rows = call_on(bl, "from_table", table, "");  /* a list of records */
    size_t n = jlen(rows);
    Json **reads = malloc((n ? n : 1) * sizeof *reads);
    Text every = {0}, primaries = {0};
    for (size_t i = 0; i < n; i++) {
        reads[i] = call_on(bl, "aligned_read", jat(rows, i), "");
        text_printf(&every, i ? "," : "[[");
        text_json(&every, reads[i]);
        if (!flag(reads[i], "is_primary")) continue;
        text_printf(&primaries, primaries.length ? "," : "[[");
        text_json(&primaries, reads[i]);
    }
    text_printf(&every, "]]");
    text_printf(&primaries, "]]");
    Json *all = call(bl, "flagstat", every.data);
    Json *pairs = call(bl, "flagstat", primaries.data);

    size_t primary = 0, qc_fail = 0, good = 0, good_unique = 0;
    for (size_t i = 0; i < n; i++) {
        const Json *r = reads[i];
        primary += flag(r, "is_primary");
        qc_fail += (jint(field(r, "flag")) & 512) != 0;
        if (flag(r, "is_primary") && flag(r, "is_mapped") && jint(field(r, "mapq")) >= 30) {
            good++;
            good_unique += !flag(r, "is_duplicate");
        }
    }
    long long total = jint(jget(all, "total")), mapped = jint(jget(all, "mapped"));
    printf("records: %lld\n", total);
    printf("mapped: %lld\n", mapped);
    printf("unmapped: %lld\n", total - mapped);
    printf("primary: %zu\n", primary);
    printf("secondary: %lld\n", jint(jget(all, "secondary")));
    printf("supplementary: %lld\n", jint(jget(all, "supplementary")));
    printf("duplicates: %lld\n", jint(jget(all, "duplicates")));
    printf("qc fail: %zu\n", qc_fail);
    printf("paired (primary): %lld\n", jint(jget(pairs, "paired")));
    printf("properly paired (primary): %lld\n", jint(jget(pairs, "proper_pair")));
    printf("read1 (primary): %lld\n", jint(jget(pairs, "read1")));
    printf("read2 (primary): %lld\n", jint(jget(pairs, "read2")));

    /* Mapped records per chromosome: count_by on records C writes. */
    Text chroms = {0};
    text_printf(&chroms, "[[");
    for (size_t i = 0, k = 0; i < n; i++) {
        if (!flag(reads[i], "is_mapped")) continue;
        text_printf(&chroms, "%s{\"chrom\":", k++ ? "," : "");
        text_string(&chroms, jstr(field(reads[i], "rname")));
        text_printf(&chroms, "}");
    }
    text_printf(&chroms, "], \"chrom\"]");
    Json *per_chrom = call(bl, "count_by", chroms.data);
    const Json *sorted[16];
    size_t m = sorted_records(per_chrom, "key", sorted, 16);
    printf("mapped per chromosome: ");
    for (size_t k = 0; k < m; k++)
        printf("%s%s %lld", k ? ", " : "", jstr(jget(sorted[k], "key")), jint(jget(sorted[k], "count")));
    printf("\n");
    printf("primary mapped, MAPQ >= 30: %zu\n", good);
    printf("primary mapped, MAPQ >= 30, not duplicate: %zu\n", good_unique);

    const Json *first = reads[0], *bed = field(first, "interval");
    printf("%s SAM POS %lld CIGAR %s -> BED %s:%lld-%lld\n", jstr(field(first, "qname")), jint(field(first, "pos")),
           jstr(field(first, "cigar")), jstr(jget(bed, "chrom")), jint(jget(bed, "start")), jint(jget(bed, "end")));

    printf("flags:\n");
    long long *flags = malloc((n ? n : 1) * sizeof *flags);
    for (size_t i = 0; i < n; i++) flags[i] = jint(field(reads[i], "flag"));
    qsort(flags, n, sizeof *flags, by_value);
    for (size_t i = 0; i < n; i++) {
        if (i && flags[i] == flags[i - 1]) continue;
        printf("%lld ", flags[i]);
        for (int bit = 0, shown = 0; bit < 12; bit++)
            if (flags[i] & (1LL << bit)) printf("%s%s", shown++ ? "," : "", flag_names[bit]);
        printf("\n");
    }

    free(flags);
    free(chroms.data);
    free(path.data);
    json_free(per_chrom);
    for (size_t i = 0; i < n; i++) json_free(reads[i]);
    free(reads);
    free(every.data);
    free(primaries.data);
    json_free(rows);
    json_free(table);
    json_free(pairs);
    json_free(all);
    json_free(header);
    bl_session_close(bl);
    return 0;
}
