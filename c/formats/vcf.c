/*
 * VCF: read a small call set, count SNPs, indels and multi-allelic sites,
 * filter on QUAL and the INFO field DP, and compute the transition /
 * transversion ratio.
 *
 * SNPs and indels are counted at biallelic sites; a site with two ALT
 * alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
 * is a single-base change counts once, so the A>C,G site adds one
 * transversion and one transition. QUAL "." means the caller gave none.
 *
 * read_vcf() returns Variant values, which stay in the session: C gets
 * {"$handle": n, "fields": {...}} for each, reads its fields here, and sends
 * it back to is_snp(), tstv_ratio() and the rest as it is.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

/* A yes or no question about one variant, such as is_snp. */
static int ask(uint64_t bl, const char *name, const Json *variant) {
    Json *v = call_on(bl, name, variant, "");
    int yes = jbool(v);
    json_free(v);
    return yes;
}

/* One of a variant's fields. */
static const Json *field(const Json *variant, const char *name) { return jget(jget(variant, "fields"), name); }

/* Prints count_by's [{key, count}] records as "key count, key count", in the
 * order of the keys. */
static void print_counts(const Json *counts) {
    const Json *sorted[16];
    size_t n = sorted_records(counts, "key", sorted, 16);
    for (size_t i = 0; i < n; i++)
        printf("%s%s %lld", i ? ", " : "", jstr(jget(sorted[i], "key")), jint(jget(sorted[i], "count")));
    printf("\n");
}

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/sample_calls.vcf"));
    Json *calls = callf(bl, "read_vcf", "[%s]", path.data);
    size_t n = jlen(calls);

    printf("records: %zu\n", n);
    Json *filters = call_on(bl, "count_by", calls, ", \"filter\"");
    printf("filter values: ");
    print_counts(filters);
    size_t no_qual = 0, snps = 0, indels = 0, multi = 0;
    for (size_t i = 0; i < n; i++) {
        const Json *v = jat(calls, i);
        no_qual += jnil(field(v, "qual"));
        if (ask(bl, "is_multiallelic", v)) {
            multi++;
            continue;
        }
        snps += ask(bl, "is_snp", v);
        indels += ask(bl, "is_indel", v);
    }
    printf("missing QUAL: %zu\n", no_qual);
    printf("snps: %zu\n", snps);
    printf("indels: %zu\n", indels);
    printf("multi-allelic: %zu\n", multi);
    for (size_t i = 0; i < n; i++) {
        const Json *v = jat(calls, i);
        if (!ask(bl, "is_multiallelic", v)) continue;
        const Json *af = jget(field(v, "info"), "AF");
        printf("%s:%lld %s>%s AF=[", jstr(field(v, "chrom")), jint(field(v, "pos")), jstr(field(v, "ref")),
               jstr(field(v, "alt")));
        for (size_t k = 0; k < jlen(af); k++) printf(k ? ", %.2f" : "%.2f", jnum(jat(af, k)));
        printf("]\n");
    }

    /* The variants kept, as a list to send back. A missing QUAL is null,
     * which the QUAL filter leaves out. */
    Text kept = {0}, sites = {0};
    size_t n_kept = 0;
    text_printf(&kept, "[");
    for (size_t i = 0; i < n; i++) {
        const Json *v = jat(calls, i), *qual = field(v, "qual");
        if (jnil(qual) || jnum(qual) < 30 || jint(jget(field(v, "info"), "DP")) < 10) continue;
        if (n_kept++) text_printf(&kept, ",");
        text_json(&kept, v);
        text_printf(&sites, " %s:%lld", jstr(field(v, "chrom")), jint(field(v, "pos")));
    }
    text_printf(&kept, "]");
    printf("QUAL >= 30 and DP >= 10: %zu\n", n_kept);
    printf("kept:%s\n", sites.data);
    Json *per_chrom = callf(bl, "count_by", "[%s, \"chrom\"]", kept.data);
    printf("kept per chromosome: ");
    print_counts(per_chrom);

    Json *table = callf(bl, "to_table", "[%s]", kept.data);
    Json *stats = call_on(bl, "variant_stats", table, "");
    printf("kept transitions: %lld\n", jint(jget(stats, "transitions")));
    printf("kept transversions: %lld\n", jint(jget(stats, "transversions")));
    Json *ratio = callf(bl, "tstv_ratio", "[%s]", kept.data);
    printf("kept ti/tv: %.4f\n", jnum(ratio));
    Json *all = call_on(bl, "tstv_ratio", calls, "");
    printf("all records ti/tv: %.4f\n", jnum(all));

    json_free(all);
    json_free(ratio);
    json_free(stats);
    json_free(per_chrom);
    json_free(table);
    free(kept.data);
    free(sites.data);
    json_free(filters);
    json_free(calls);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
