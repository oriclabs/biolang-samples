/*
 * FASTQ quality: decode one read's Phred+33 scores, mean quality per read,
 * 3' quality trimming, a mean-quality filter and a file summary.
 *
 * Trimming keeps a read up to the end of the rightmost 5-base window whose
 * mean quality is at least 20; a read with no such window is trimmed to
 * nothing. trim_quality takes the quality string and returns the part kept.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* Calls a builtin on one quality string. */
static Json *on_quality(uint64_t bl, const char *builtin, const char *quality, const char *more) {
    Text args = {0};
    text_printf(&args, "[");
    text_string(&args, quality);
    text_printf(&args, "%s]", more);
    Json *v = call(bl, builtin, args.data);
    free(args.data);
    return v;
}

static double mean_phred(uint64_t bl, const char *quality) {
    Json *v = on_quality(bl, "mean_phred", quality, "");
    double mean = jnum(v);
    json_free(v);
    return mean;
}

int main(void) {
    uint64_t bl = open_session();
    const char *path = repo("data/reads.fastq");
    Text p = {0};
    text_string(&p, path);

    /* read_fastq gives a table: id, description, seq, length, quality. */
    Json *reads = callf(bl, "read_fastq", "[%s]", p.data);
    size_t n = jlen(reads);
    printf("reads: %zu\n", n);

    const char *id = jstr(jcell(reads, 0, "id"));
    const char *quality = jstr(jcell(reads, 0, "quality"));
    Json *scores = on_quality(bl, "parse_qual", quality, "");
    printf("%s length: %lld\n", id, jint(jcell(reads, 0, "length")));
    printf("%s first 10 phred: [", id);
    for (size_t i = 0; i < 10; i++) printf(i ? ", %lld" : "%lld", jint(jat(scores, i)));
    printf("]\n");
    Json *lo = on_quality(bl, "min_phred", quality, "");
    Json *hi = on_quality(bl, "max_phred", quality, "");
    printf("%s mean=%.4f min=%lld max=%lld\n", id, mean_phred(bl, quality), jint(lo), jint(hi));

    double *means = malloc(n * sizeof *means);
    long long *kept = malloc(n * sizeof *kept);
    for (size_t i = 0; i < n; i++) {
        const char *q = jstr(jcell(reads, i, "quality"));
        means[i] = mean_phred(bl, q);
        Json *trimmed = on_quality(bl, "trim_quality", q, ", 20");
        kept[i] = (long long)strlen(jstr(trimmed));
        json_free(trimmed);
    }
    printf("mean phred, first 5 reads:\n");
    for (size_t i = 0; i < 5; i++) printf("%s %.4f\n", jstr(jcell(reads, i, "id")), means[i]);

    long long trimmed = 0, emptied = 0, removed = 0;
    for (size_t i = 0; i < n; i++) {
        long long cut = jint(jcell(reads, i, "length")) - kept[i];
        trimmed += cut > 0;
        emptied += kept[i] == 0;
        removed += cut;
    }
    printf("trim: 5-base window mean >= 20, from the 3' end\n");
    printf("read005 length %lld -> %lld\n", jint(jcell(reads, 4, "length")), kept[4]);
    printf("reads trimmed: %lld\n", trimmed);
    printf("reads trimmed to nothing: %lld\n", emptied);
    printf("bases removed: %lld\n", removed);

    long long passing = 0, passing_bases = 0;
    for (size_t i = 0; i < n; i++) {
        if (means[i] < 25) continue;
        passing++;
        passing_bases += jint(jcell(reads, i, "length"));
    }
    printf("filter mean phred >= 25: %lld of %zu\n", passing, n);
    printf("passing bases: %lld\n", passing_bases);

    /* fastq_stats takes the text of a FASTQ file, here read by C. */
    char *text = read_file(path);
    Text args = {0};
    text_printf(&args, "[");
    text_string(&args, text);
    text_printf(&args, "]");
    Json *stats = call(bl, "fastq_stats", args.data);
    printf("total_bases: %lld\n", jint(jget(stats, "total_bases")));
    printf("mean_length: %.4f\n", jnum(jget(stats, "mean_length")));
    printf("mean phred over all bases: %.4f\n", jnum(jget(stats, "mean_quality")));
    Text list = {0};
    text_floats(&list, means, n);
    Json *mean = callf(bl, "mean", "[%s]", list.data);
    printf("mean of per-read means: %.4f\n", jnum(mean));

    json_free(mean);
    json_free(stats);
    json_free(lo);
    json_free(hi);
    json_free(scores);
    json_free(reads);
    free(text);
    free(args.data);
    free(list.data);
    free(p.data);
    free(means);
    free(kept);
    bl_session_close(bl);
    return 0;
}
