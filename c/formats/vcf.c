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
 * read_vcf() returns Variant values, which have no wire form: they come
 * out as {"$opaque": ...} and cannot be sent back. So the calls stay in the
 * session as the variable `calls`, the steps that need Variants run there,
 * and C gets plain numbers, strings and records back.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

/* Evaluates code that gives an Int and returns it. */
static long long count(uint64_t bl, const char *source) {
    Json *v = eval(bl, source);
    long long n = jint(v);
    json_free(v);
    return n;
}

/* Prints count_by's [{key, count}] records as "key count, key count". */
static void print_counts(const Json *counts) {
    for (size_t i = 0; i < jlen(counts); i++) {
        const Json *r = jat(counts, i);
        printf("%s%s %lld", i ? ", " : "", jstr(jget(r, "key")), jint(jget(r, "count")));
    }
    printf("\n");
}

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/sample_calls.vcf"));
    set(bl, "path", path.data);
    json_free(eval(bl, "let calls = read_vcf(path)"));

    printf("records: %lld\n", count(bl, "len(calls)"));
    Json *filters = eval(bl, "count_by(calls, \"filter\") |> sort_by(|r| r.key)");
    printf("filter values: ");
    print_counts(filters);
    printf("missing QUAL: %lld\n", count(bl, "calls |> filter(|v| v.qual == nil) |> len()"));

    json_free(eval(bl, "let biallelic = calls |> filter(|v| !is_multiallelic(v))"));
    printf("snps: %lld\n", count(bl, "biallelic |> filter(|v| is_snp(v)) |> len()"));
    printf("indels: %lld\n", count(bl, "biallelic |> filter(|v| is_indel(v)) |> len()"));
    Json *multi = eval(bl, "calls |> filter(|v| is_multiallelic(v)) "
                           "|> map(|v| {chrom: v.chrom, pos: v.pos, ref: v.ref, alt: v.alt, af: v.info.AF})");
    printf("multi-allelic: %zu\n", jlen(multi));
    for (size_t i = 0; i < jlen(multi); i++) {
        const Json *v = jat(multi, i);
        const Json *af = jget(v, "af");
        printf("%s:%lld %s>%s AF=[", jstr(jget(v, "chrom")), jint(jget(v, "pos")), jstr(jget(v, "ref")),
               jstr(jget(v, "alt")));
        for (size_t k = 0; k < jlen(af); k++) printf(k ? ", %.2f" : "%.2f", jnum(jat(af, k)));
        printf("]\n");
    }

    json_free(eval(bl, "let kept = calls |> filter(|v| v.qual >= 30 && v.info.DP >= 10)"));
    Json *kept = eval(bl, "kept |> map(|v| {chrom: v.chrom, pos: v.pos})");
    printf("QUAL >= 30 and DP >= 10: %zu\n", jlen(kept));
    printf("kept:");
    for (size_t i = 0; i < jlen(kept); i++)
        printf(" %s:%lld", jstr(jget(jat(kept, i), "chrom")), jint(jget(jat(kept, i), "pos")));
    printf("\n");
    Json *per_chrom = eval(bl, "count_by(kept, \"chrom\") |> sort_by(|r| r.key)");
    printf("kept per chromosome: ");
    print_counts(per_chrom);

    Json *stats = eval(bl, "variant_stats(to_table(kept))");
    printf("kept transitions: %lld\n", jint(jget(stats, "transitions")));
    printf("kept transversions: %lld\n", jint(jget(stats, "transversions")));
    Json *ratio = eval(bl, "tstv_ratio(kept)");
    printf("kept ti/tv: %.4f\n", jnum(ratio));
    Json *all = eval(bl, "tstv_ratio(calls)");
    printf("all records ti/tv: %.4f\n", jnum(all));

    json_free(all);
    json_free(ratio);
    json_free(stats);
    json_free(per_chrom);
    json_free(kept);
    json_free(multi);
    json_free(filters);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
