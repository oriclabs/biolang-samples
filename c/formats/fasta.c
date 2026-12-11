/*
 * FASTA: read a multi-record file, report length, GC and N bases per record,
 * file totals and N50, keep the long GC-rich records, write them out and read
 * the written file back.
 *
 * GC is G+C over the bases whose GC state is known, so the N run in contig05
 * is left out of its denominator. read_fasta uppercases soft-masked
 * (lowercase) bases as it reads.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/assembly_contigs.fa"));

    /* read_fasta gives a table: id, description, seq (a $dna value), length. */
    Json *contigs = callf(bl, "read_fasta", "[%s]", path.data);
    size_t n = jlen(contigs);
    printf("records: %zu\n", n);
    double *gc = malloc(n * sizeof *gc);
    long long *lengths = malloc(n * sizeof *lengths);
    for (size_t i = 0; i < n; i++) {
        const char *seq = jstr(jcell(contigs, i, "seq"));
        Json *counts = callf(bl, "base_counts", "[{\"$dna\":\"%s\"}]", seq);
        Json *g = callf(bl, "gc_content", "[{\"$dna\":\"%s\"}]", seq);
        gc[i] = jnum(g);
        lengths[i] = jint(jcell(contigs, i, "length"));
        printf("%s length=%lld gc=%.4f n=%lld\n", jstr(jcell(contigs, i, "id")), lengths[i], gc[i],
               jint(jget(counts, "N")));
        json_free(counts);
        json_free(g);
    }

    Json *stats = callf(bl, "fasta_stats", "[%s]", path.data);
    printf("total_bp: %lld\n", jint(jget(stats, "total_bp")));
    printf("min_length: %lld\n", jint(jget(stats, "min_length")));
    printf("max_length: %lld\n", jint(jget(stats, "max_length")));
    printf("mean_length: %.4f\n", jnum(jget(stats, "mean_length")));
    printf("median_length: %.4f\n", jnum(jget(stats, "median_length")));
    Text list = {0};
    text_ints(&list, lengths, n);
    Json *n50 = callf(bl, "n50", "[%s]", list.data);
    printf("n50: %lld\n", jint(n50));
    printf("mean_gc: %.4f\n", jnum(jget(stats, "mean_gc")));

    /* Keep the long GC-rich records, as a JSON list of {id, seq} records. */
    Text kept = {0};
    size_t count = 0;
    text_printf(&kept, "[");
    printf("filter: length >= 300 and gc >= 0.45\n");
    printf("kept: ");
    for (size_t i = 0; i < n; i++) {
        if (lengths[i] < 300 || gc[i] < 0.45) continue;
        text_printf(&kept, "%s{\"id\":", count ? "," : "");
        text_string(&kept, jstr(jcell(contigs, i, "id")));
        text_printf(&kept, ",\"seq\":{\"$dna\":\"%s\"}}", jstr(jcell(contigs, i, "seq")));
        count++;
    }
    text_printf(&kept, "]");
    printf("%zu [", count);
    for (size_t i = 0, shown = 0; i < n; i++)
        if (lengths[i] >= 300 && gc[i] >= 0.45) printf("%s%s", shown++ ? ", " : "", jstr(jcell(contigs, i, "id")));
    printf("]\n");

    make_dirs(repo("out/c/formats"));
    Text out = {0};
    text_string(&out, repo("out/c/formats/filtered.fa"));
    json_free(callf(bl, "write_fasta", "[%s, %s]", kept.data, out.data));
    Json *back = callf(bl, "read_fasta", "[%s]", out.data);
    printf("read back: %zu\n", jlen(back));

    json_free(back);
    json_free(n50);
    json_free(stats);
    json_free(contigs);
    free(gc);
    free(lengths);
    free(path.data);
    free(list.data);
    free(kept.data);
    free(out.data);
    bl_session_close(bl);
    return 0;
}
