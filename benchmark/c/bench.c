/*
 * The benchmark with the C library: bench <data folder> <repeats>
 *
 * BioLang answers in JSON, and reading that is part of what is measured: the
 * JSON reader is the one of the C samples (c/common).
 */
#define _CRT_SECURE_NO_WARNINGS
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#else
#include <time.h>
#endif

#include "sample.h"

#define WARMUP 2

static uint64_t bl;
static const char *folder;
static char answer[256];

static double now_ms(void) {
#ifdef _WIN32
    LARGE_INTEGER count, per_second;
    QueryPerformanceCounter(&count);
    QueryPerformanceFrequency(&per_second);
    return (double)count.QuadPart * 1000.0 / (double)per_second.QuadPart;
#else
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec * 1000.0 + (double)t.tv_nsec / 1e6;
#endif
}

static const char *data(const char *name) {
    static char path[4096];
    snprintf(path, sizeof path, "%s/%s", folder, name);
    return path;
}

/* name("<path of file>") */
static Json *read_with(const char *name, const char *file) {
    Text path = {0};
    text_string(&path, data(file));
    Json *value = callf(bl, name, "[%s]", path.data);
    text_clear(&path);
    free(path.data);
    return value;
}

/* The genome as a JSON value, {"$dna": "..."}. */
static char *genome(void) {
    Json *reads = read_with("read_fasta", "genome.fa");
    char *wire = to_wire(jcell(reads, 0, "seq"));
    json_free(reads);
    return wire;
}

static char *genome_letters(void) {
    Json *reads = read_with("read_fasta", "genome.fa");
    const char *letters = jstr(jcell(reads, 0, "seq"));
    char *copy = malloc(strlen(letters) + 1);
    strcpy(copy, letters);
    json_free(reads);
    return copy;
}

static long long total(const Json *table, const char *column) {
    long long sum = 0;
    int c = jcol(table, column);
    const Json *rows = jget(jget(table, "$table"), "rows");
    for (size_t i = 0; i < rows->count; i++) sum += jint(rows->items[i]->items[c]);
    return sum;
}

static void reverse_complement(void) {
    char *g = genome();
    Json *value = callf(bl, "reverse_complement", "[%s]", g);
    snprintf(answer, sizeof answer, "%.12s", jstr(value));
    json_free(value);
    free(g);
}

static void gc_content(void) {
    char *g = genome();
    Json *value = callf(bl, "gc_content", "[%s]", g);
    snprintf(answer, sizeof answer, "%.6f", jnum(value));
    json_free(value);
    free(g);
}

static void translate(void) {
    char *g = genome();
    /* Without to_stop it ends at the first stop codon. */
    Json *value = callf(bl, "translate", "[%s, {\"to_stop\": false}]", g);
    snprintf(answer, sizeof answer, "%zu %.12s", strlen(jstr(value)), jstr(value));
    json_free(value);
    free(g);
}

static void edit_distance(void) {
    char *g = genome_letters();
    Json *value = callf(bl, "edit_distance", "[\"%.2000s\", \"%.2000s\"]", g, g + 5000);
    snprintf(answer, sizeof answer, "%lld", jint(value));
    json_free(value);
    free(g);
}

static void fasta(void) {
    Json *reads = read_with("read_fasta", "reads.fa");
    size_t bases = 0;
    for (size_t i = 0; i < jlen(reads); i++) bases += strlen(jstr(jcell(reads, i, "seq")));
    snprintf(answer, sizeof answer, "%zu %zu", jlen(reads), bases);
    json_free(reads);
}

static void fastq(void) {
    Json *reads = read_with("read_fastq", "reads.fastq");
    snprintf(answer, sizeof answer, "%zu %lld", jlen(reads), total(reads, "length"));
    json_free(reads);
}

static void kmers(void) {
    char *g = genome();
    Json *counts = callf(bl, "kmer_count", "[%s, 8]", g);
    snprintf(answer, sizeof answer, "%zu", jlen(counts));
    json_free(counts);
    free(g);
}

static void intervals(void) {
    Json *bed = read_with("read_bed", "intervals.bed");
    Json *merged = call_on(bl, "bed_merge", bed, "");
    snprintf(answer, sizeof answer, "%zu %lld", jlen(merged), total(merged, "end") - total(merged, "start"));
    json_free(merged);
    json_free(bed);
}

static void viterbi(void) {
    char *observed = read_file(data("observed.txt"));
    Json *path = callf(bl, "viterbi",
                       "[\"%.*s\", {\"states\": [\"A\", \"B\"], \"symbols\": [\"x\", \"y\", \"z\"],"
                       " \"transition\": {\"A\": {\"A\": 0.641, \"B\": 0.359}, \"B\": {\"A\": 0.729, \"B\": 0.271}},"
                       " \"emission\": {\"A\": {\"x\": 0.117, \"y\": 0.691, \"z\": 0.192},"
                       " \"B\": {\"x\": 0.097, \"y\": 0.42, \"z\": 0.483}}}]",
                       (int)strcspn(observed, "\r\n"), observed);
    answer[0] = 0;
    for (size_t i = 0; i < 12; i++) strcat(answer, jstr(jat(path, i)));
    json_free(path);
    free(observed);
}

static void suffix_array(void) {
    char *g = genome_letters();
    Json *order = callf(bl, "suffix_array", "[\"%.200000s\"]", g);
    snprintf(answer, sizeof answer, "%lld,%lld,%lld,%lld", jint(jat(order, 0)), jint(jat(order, 1)),
             jint(jat(order, 2)), jint(jat(order, 3)));
    json_free(order);
    free(g);
}

static void reversal_distance(void) {
    static const char *pairs[] = {
        "[[1,2,3,4,5,6,7,8,9,10], [3,1,5,2,7,4,9,6,10,8]]",
        "[[3,10,8,2,5,4,7,1,6,9], [5,2,3,1,7,4,10,8,6,9]]",
        "[[8,6,7,9,4,1,3,10,2,5], [8,2,7,6,9,1,5,3,10,4]]",
    };
    long long distance[3];
    for (int i = 0; i < 3; i++) {
        Json *value = call(bl, "reversal_distance", pairs[i]);
        distance[i] = jint(value);
        json_free(value);
    }
    snprintf(answer, sizeof answer, "%lld %lld %lld", distance[0], distance[1], distance[2]);
}

/* 10,000 calls, each with little to do: what is measured is the way into BioLang and back. */
static char *words;
static void small_calls(void) {
    long long sum = 0;
    const char *word = words, *next;
    while ((next = strchr(word, '\n')) && strlen(next + 1) >= 20) {
        Json *value = callf(bl, "hamming_distance", "[\"%.20s\", \"%.20s\"]", word, next + 1);
        sum += jint(value);
        json_free(value);
        word = next + 1;
    }
    snprintf(answer, sizeof answer, "%lld", sum);
}

/* A million numbers of C's own, handed to BioLang. */
static double *values;
static size_t value_count;
static void numbers(void) {
    Text list = {0};
    text_printf(&list, "[");
    text_floats(&list, values, value_count);
    text_printf(&list, "]");
    Json *value = call(bl, "mean", list.data);
    snprintf(answer, sizeof answer, "%.6f", jnum(value));
    json_free(value);
    free(list.data);
}

static void run(const char *name, void (*job)(void), int repeats) {
    for (int i = 0; i < WARMUP; i++) job();
    double *times = malloc(sizeof(double) * (size_t)repeats);
    for (int i = 0; i < repeats; i++) {
        double start = now_ms();
        job();
        times[i] = now_ms() - start;
    }
    printf("%s\t%s\t", name, answer);
    for (int i = 0; i < repeats; i++) printf("%s%.4f", i ? " " : "", times[i]);
    printf("\n");
    fflush(stdout);
    free(times);
}

int main(int argc, char **argv) {
    if (argc < 3) return 2;
    folder = argv[1];
    int repeats = atoi(argv[2]);
    bl = open_session();

    words = read_file(data("words.txt"));
    char *text = read_file(data("numbers.txt"));
    values = malloc(sizeof(double) * 1000000);
    for (char *at = text, *end; value_count < 1000000; at = end) {
        double value = strtod(at, &end);
        if (end == at) break;
        values[value_count++] = value;
    }
    free(text);

    run("reverse_complement", reverse_complement, repeats);
    run("gc_content", gc_content, repeats);
    run("translate", translate, repeats);
    run("edit_distance", edit_distance, repeats);
    run("fasta", fasta, repeats);
    run("fastq", fastq, repeats);
    run("kmers", kmers, repeats);
    run("intervals", intervals, repeats);
    run("viterbi", viterbi, repeats);
    run("suffix_array", suffix_array, repeats);
    run("reversal_distance", reversal_distance, repeats);
    run("small_calls", small_calls, repeats);
    run("numbers", numbers, repeats);

    free(values);
    free(words);
    bl_session_close(bl);
    return 0;
}
