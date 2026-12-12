/*
 * Streams: read a FASTQ file record by record instead of loading it.
 * fastq() returns a lazy stream; each step pulls only the records it needs.
 * Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
 * Means over many reads are means of the per-read values.
 * The single pass at the end can be faster in BioLang code: see "SDK methods
 * or BioLang code?" in the README, and core/biolang_code.
 *
 * The stream stays in the session: C gets {"$handle": n, ...}, sends it back
 * as it is, and pulls records with stream_take.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

/* The next n records of a stream, as a list. */
static Json *take(uint64_t bl, const Json *stream, int n) {
    char more[32];
    snprintf(more, sizeof more, ", %d", n);
    return call_on(bl, "stream_take", stream, more);
}

static void print_ids(const char *label, Json *records) {
    printf("%s [", label);
    for (size_t i = 0; i < jlen(records); i++) printf("%s%s", i ? ", " : "", jstr(jget(jat(records, i), "id")));
    printf("]\n");
    json_free(records);
}

/* The mean Phred score of a read's quality string. */
static double mean_phred(const char *quality) {
    long sum = 0, n = 0;
    for (; *quality; quality++, n++) sum += *quality - 33;
    return (double)sum / (double)n;
}

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/many_reads.fastq"));

    /* Take a few records; the stream remembers where it stopped. */
    Json *reads = callf(bl, "fastq", "[%s]", path.data);
    print_ids("first 3", take(bl, reads, 3));
    print_ids("next 2", take(bl, reads, 2));

    /* The last two reads: skip past the rest without keeping them. */
    Json *whole = callf(bl, "fastq", "[%s]", path.data);
    Json *rest = call_on(bl, "stream_skip", whole, ", 19998");
    print_ids("last 2", take(bl, rest, 2));

    /* One pass over the whole file in batches of 5000 reads, one batch in
     * memory at a time. qc_report() takes a whole batch in one call; the
     * running totals, and the mean Phred score of each read (a character's
     * code less 33), are worked out here. */
    Json *stream = callf(bl, "fastq", "[%s]", path.data);
    long long count = 0, bases = 0, good = 0;
    double quality = 0, gc = 0;
    for (int number = 1;; number++) {
        Json *batch = take(bl, stream, 5000);
        size_t n = jlen(batch);
        if (n == 0) {
            json_free(batch);
            break;
        }
        Json *qc = call_on(bl, "qc_report", batch, "");
        double mean_quality = jnum(jget(qc, "mean_quality")), mean_gc = jnum(jget(qc, "gc_mean"));
        printf("batch %d reads %zu mean_quality %.4f mean_gc %.4f\n", number, n, mean_quality, mean_gc);
        count += (long long)n;
        bases += jint(jget(qc, "total_bases"));
        quality += mean_quality * (double)n;
        gc += mean_gc * (double)n;
        for (size_t i = 0; i < n; i++) good += mean_phred(jstr(jget(jat(batch, i), "quality"))) >= 32.0;
        json_free(qc);
        json_free(batch);
    }
    printf("total reads %lld bases %lld\n", count, bases);
    printf("mean_quality %.4f mean_gc %.4f\n", quality / (double)count, gc / (double)count);
    printf("reads with mean quality >= 32: %lld\n", good);

    json_free(stream);
    json_free(rest);
    json_free(whole);
    json_free(reads);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
