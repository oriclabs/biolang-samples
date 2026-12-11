/*
 * Streams: read a FASTQ file record by record instead of loading it.
 * fastq() returns a lazy stream; each step pulls only the records it needs.
 * Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
 * Means over many reads are means of the per-read values.
 *
 * A stream has no wire form (it would come out as {"$opaque": ...}, which
 * cannot be sent back), so it lives in the session and the steps over it
 * are BioLang code; C gets the plain results.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

static void print_ids(const char *label, Json *ids) {
    printf("%s ", label);
    print_list(ids);
    printf("\n");
    json_free(ids);
}

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/many_reads.fastq"));
    set(bl, "path", path.data);

    /* Take a few records; the stream remembers where it stopped. */
    json_free(eval(bl, "let reads = fastq(path)"));
    print_ids("first 3", eval(bl, "stream_take(reads, 3) |> map(|r| r.id)"));
    print_ids("next 2", eval(bl, "stream_take(reads, 2) |> map(|r| r.id)"));

    /* The last two reads: skip past the rest without keeping them. */
    print_ids("last 2", eval(bl, "fastq(path) |> stream_skip(19998) |> stream_take(2) |> map(|r| r.id)"));

    /* Batches of 5000 reads, one batch in memory at a time. */
    Json *batches = eval(bl, "stream_batch(fastq(path), 5000, |batch| {\n"
                             "    reads: len(batch),\n"
                             "    quality: batch |> map(|r| mean_phred(r.quality)) |> mean(),\n"
                             "    gc: batch |> map(|r| gc_content(r.seq)) |> mean()\n"
                             "})");
    for (size_t i = 0; i < jlen(batches); i++) {
        const Json *b = jat(batches, i);
        printf("batch %zu reads %lld mean_quality %.4f mean_gc %.4f\n", i + 1, jint(jget(b, "reads")),
               jnum(jget(b, "quality")), jnum(jget(b, "gc")));
    }

    /* One pass over the whole file, keeping running totals only. */
    Json *totals = eval(bl, "fastq(path) |> reduce({reads: 0, bases: 0, quality: 0.0, gc: 0.0, good: 0}, |t, r| {\n"
                            "    let q = mean_phred(r.quality)\n"
                            "    {\n"
                            "        reads: t.reads + 1,\n"
                            "        bases: t.bases + r.length,\n"
                            "        quality: t.quality + q,\n"
                            "        gc: t.gc + gc_content(r.seq),\n"
                            "        good: t.good + if q >= 32.0 { 1 } else { 0 }\n"
                            "    }\n"
                            "})");
    long long reads = jint(jget(totals, "reads"));
    printf("total reads %lld bases %lld\n", reads, jint(jget(totals, "bases")));
    printf("mean_quality %.4f mean_gc %.4f\n", jnum(jget(totals, "quality")) / (double)reads,
           jnum(jget(totals, "gc")) / (double)reads);
    printf("reads with mean quality >= 32: %lld\n", jint(jget(totals, "good")));

    json_free(totals);
    json_free(batches);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
