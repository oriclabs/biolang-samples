/*
 * Sequencing reads that were placed on a genome, from a BAM and a CRAM file,
 * and how many reads lie over each base, from a bigWig file.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* Calls a builtin that reads a file; more is the rest of its arguments, or "". */
static Json *load(uint64_t bl, const char *name, const char *file, const char *more) {
    Text path = {0};
    text_string(&path, repo(file));
    Json *value = callf(bl, name, "[%s%s]", path.data, more);
    free(path.data);
    return value;
}

static void describe(uint64_t bl, const char *name, const Json *reads) {
    printf("%s: %zu reads\n", name, jlen(reads));
    const char *chroms[] = {"chr1", "chr2"};
    for (int c = 0; c < 2; c++) {
        Text quality = {0};
        int here = 0, reverse = 0;
        for (size_t i = 0; i < jlen(reads); i++) {
            if (strcmp(jstr(jcell(reads, i, "rname")), chroms[c]) != 0) continue;
            text_printf(&quality, here++ ? ", %lld" : "%lld", jint(jcell(reads, i, "mapq")));
            /* 16 in the flag: the read is on the other strand. */
            if (jint(jcell(reads, i, "flag")) & 16) reverse++;
        }
        Json *mean = callf(bl, "mean", "[[%s]]", quality.data);
        printf("%s %d reads, %d on the reverse strand, mean quality %.3f\n", chroms[c], here, reverse, jnum(mean));
        json_free(mean);
        free(quality.data);
    }
    for (size_t i = 0; i < 3; i++)
        printf("%s %lld %s:%lld %lld %s %s %s\n", jstr(jcell(reads, i, "qname")), jint(jcell(reads, i, "flag")),
               jstr(jcell(reads, i, "rname")), jint(jcell(reads, i, "pos")), jint(jcell(reads, i, "mapq")),
               jstr(jcell(reads, i, "cigar")), jstr(jcell(reads, i, "seq")), jstr(jcell(reads, i, "qual")));
}

int main(void) {
    uint64_t bl = open_session();

    Json *bam = load(bl, "read_bam", "data/small_reads.bam", "");
    describe(bl, "BAM", bam);
    /* CRAM files are smaller, as they leave out what the genome already says. */
    Text genome = {0};
    text_printf(&genome, ", {\"reference\": ");
    text_string(&genome, repo("data/small_reference.fa"));
    text_printf(&genome, "}");
    Json *cram = load(bl, "read_cram", "data/small_reads.cram", genome.data);
    describe(bl, "CRAM", cram);

    /* Only the reads over a place: the index says where in the file they are. */
    Json *over = load(bl, "read_bam", "data/small_reads.bam", ", \"chr1:1500-1520\"");
    printf("over chr1:1500-1520");
    for (size_t i = 0; i < jlen(over); i++) printf(" %s", jstr(jcell(over, i, "qname")));
    printf("\n");

    /* Each step is a stretch of bases with as many reads. The first and the
     * last one reach over the ends of the region. */
    Json *steps = load(bl, "read_bigwig", "data/small_coverage.bw", ", \"chr1:1501-1600\"");
    double bases = 0, highest = 0;
    for (size_t i = 0; i < jlen(steps); i++) {
        long long start = jint(jcell(steps, i, "start")), end = jint(jcell(steps, i, "end"));
        double value = jnum(jcell(steps, i, "value"));
        if (start < 1500) start = 1500;
        if (end > 1600) end = 1600;
        bases += (double)(end - start) * value;
        if (value > highest) highest = value;
    }
    printf("coverage of chr1:1501-1600 %.2f, at most %.0f\n", bases / 100, highest);

    json_free(steps);
    json_free(over);
    json_free(cram);
    json_free(bam);
    free(genome.data);
    bl_session_close(bl);
    return 0;
}
