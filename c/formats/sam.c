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
 * flagstat() and the is_mapped / is_primary / interval fields need
 * AlignedRead values, made from read_sam()'s rows with aligned_read(). An
 * AlignedRead has no wire form (it comes out as {"$opaque": ...} and cannot
 * be sent back), so the reads stay in the session as the variable `reads`,
 * and C gets plain records of the fields it prints.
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

    set(bl, "path", path.data);
    json_free(eval(bl, "let reads = read_sam(path) |> map(|r| aligned_read(r))"));
    json_free(eval(bl, "let primary = reads |> filter(|r| r.is_primary)"));
    Json *all = eval(bl, "flagstat(reads)");
    Json *pairs = eval(bl, "flagstat(primary)");
    Json *records = eval(bl, "reads |> map(|r| {flag: r.flag, rname: r.rname, mapq: r.mapq, "
                             "primary: r.is_primary, mapped: r.is_mapped, duplicate: r.is_duplicate})");
    size_t n = jlen(records);

    size_t primary = 0, qc_fail = 0, good = 0, good_unique = 0;
    for (size_t i = 0; i < n; i++) {
        const Json *r = jat(records, i);
        primary += jbool(jget(r, "primary"));
        qc_fail += (jint(jget(r, "flag")) & 512) != 0;
        if (jbool(jget(r, "primary")) && jbool(jget(r, "mapped")) && jint(jget(r, "mapq")) >= 30) {
            good++;
            good_unique += !jbool(jget(r, "duplicate"));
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
        const Json *r = jat(records, i);
        if (!jbool(jget(r, "mapped"))) continue;
        text_printf(&chroms, "%s{\"chrom\":", k++ ? "," : "");
        text_string(&chroms, jstr(jget(r, "rname")));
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

    Json *first = eval(bl, "let r = reads[0]\n"
                           "{qname: r.qname, pos: r.pos, cigar: r.cigar, chrom: r.interval.chrom, "
                           "start: r.interval.start, end: r.interval.end}");
    printf("%s SAM POS %lld CIGAR %s -> BED %s:%lld-%lld\n", jstr(jget(first, "qname")), jint(jget(first, "pos")),
           jstr(jget(first, "cigar")), jstr(jget(first, "chrom")), jint(jget(first, "start")),
           jint(jget(first, "end")));

    printf("flags:\n");
    long long *flags = malloc((n ? n : 1) * sizeof *flags);
    for (size_t i = 0; i < n; i++) flags[i] = jint(jget(jat(records, i), "flag"));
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
    json_free(first);
    json_free(per_chrom);
    json_free(records);
    json_free(pairs);
    json_free(all);
    json_free(header);
    bl_session_close(bl);
    return 0;
}
