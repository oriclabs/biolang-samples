/*
 * Hello Genomics: the ten steps of the first BioLang tutorial, from C.
 * https://biolang.dev/docs/tutorials/hello-genomics.html
 *
 * A DNA value crosses as the wire value {"$dna": "ACGT"}. call() takes the
 * arguments as a JSON array, callf() the same with printf-style text, and
 * call_on() passes on a value that came back from BioLang.
 */
#include <stdio.h>
#include <string.h>

#include "sample.h"

#define DNA "{\"$dna\":\"%s\"}"

/* Each of these frees what the call returned. */
static long long int_of(Json *v) {
    long long n = jint(v);
    json_free(v);
    return n;
}

static double num_of(Json *v) {
    double x = jnum(v);
    json_free(v);
    return x;
}

static void print_text(const char *label, Json *v) {
    printf("%s %s\n", label, jstr(v));
    json_free(v);
}

static double gc_content(uint64_t bl, const char *letters) {
    return num_of(callf(bl, "gc_content", "[" DNA "]", letters));
}

static const char *starts_with_atg(uint64_t bl, const char *letters) {
    Json *codon = callf(bl, "slice", "[" DNA ", 0, 3]", letters);
    const char *answer = strcmp(jstr(codon), "ATG") == 0 ? "true" : "false";
    json_free(codon);
    return answer;
}

/* Step 10: a function of your own */
static const char *classify_gc(uint64_t bl, const char *letters) {
    double gc = gc_content(bl, letters);
    return gc >= 0.6 ? "high" : gc >= 0.4 ? "medium" : "low";
}

int main(void) {
    uint64_t bl = open_session();

    /* Step 1: a DNA sequence */
    const char *seq = "ATGCGATCGATCGATCG";
    long long length = int_of(callf(bl, "len", "[" DNA "]", seq));
    printf("sequence %s\n", seq);
    printf("length %lld\n", length);
    print_text("type", callf(bl, "type", "[" DNA "]", seq));

    /* Step 2: base composition and GC content */
    Json *counts = callf(bl, "base_counts", "[" DNA "]", seq);
    printf("base_counts A %lld C %lld G %lld T %lld\n", jint(jget(counts, "A")), jint(jget(counts, "C")),
           jint(jget(counts, "G")), jint(jget(counts, "T")));
    json_free(counts);
    double gc = gc_content(bl, seq);
    printf("gc_content %.4f\n", gc);
    printf("at_content %.4f\n", 1 - gc);

    /* Step 3: reverse complement, and back again */
    const char *forward = "ATGCGATCG";
    Json *revcomp = callf(bl, "reverse_complement", "[" DNA "]", forward);
    Json *back = call_on(bl, "reverse_complement", revcomp, "");
    printf("reverse_complement %s\n", jstr(revcomp));
    printf("round_trip %s\n", strcmp(jstr(back), forward) == 0 ? "true" : "false");
    json_free(back);
    json_free(revcomp);

    /* Step 4: transcription, DNA to RNA */
    Json *rna = callf(bl, "transcribe", "[" DNA "]", forward);
    printf("transcription %s\n", jstr(rna));
    print_text("type", call_on(bl, "type", rna, ""));
    json_free(rna);

    /* Step 5: translation, up to the first stop codon */
    rna = callf(bl, "transcribe", "[" DNA "]", "ATGGCTAGCAAATGA");
    Json *protein = call_on(bl, "translate", rna, "");
    printf("translation %s\n", jstr(protein));
    print_text("type", call_on(bl, "type", protein, ""));
    json_free(protein);
    json_free(rna);

    /* Step 6: slices, counted from 0, the end left out */
    print_text("first_five", callf(bl, "slice", "[" DNA ", 0, 5]", seq));
    print_text("rest", callf(bl, "slice", "[" DNA ", 5, %lld]", seq, length));
    print_text("first_codon", callf(bl, "slice", "[" DNA ", 0, 3]", seq));

    /* Step 7: classifying */
    gc = gc_content(bl, forward);
    printf("class %s\n", gc > 0.6 ? "high GC" : gc > 0.4 ? "medium GC" : "low GC");
    printf("starts_with_ATG %s\n", starts_with_atg(bl, forward));

    /* Step 8: a small report */
    const char *gene = "ATGGCTAGCAAATTTCCCGGGATCGATCGATCGATGA";
    rna = callf(bl, "transcribe", "[" DNA "]", gene);
    protein = call_on(bl, "translate", rna, "");
    printf("report length %lld bp\n", int_of(callf(bl, "len", "[" DNA "]", gene)));
    printf("report GC %.2f%%\n", gc_content(bl, gene) * 100);
    printf("report protein %s (%lld aa)\n", jstr(protein), int_of(call_on(bl, "len", protein, "")));
    json_free(protein);
    json_free(rna);
    Json *starts = callf(bl, "find_motif", "[" DNA ", " DNA "]", gene, "ATG");
    printf("report ATG sites ");
    print_list(starts);
    printf("\n");
    json_free(starts);
    counts = callf(bl, "base_counts", "[" DNA "]", gene);
    const char *bases[] = {"A", "T", "G", "C"};
    for (int i = 0; i < 4; i++) {
        long long n = jint(jget(counts, bases[i]));
        printf("%s ", bases[i]);
        for (long long k = 0; k < n; k++) putchar('#');
        printf(" (%lld)\n", n);
    }
    json_free(counts);

    /* Step 9: joining sequences */
    Json *first = callf(bl, "concat", "[" DNA ", " DNA "]", "ATG", "GCT");
    Json *joined = call_on(bl, "concat", first, ", {\"$dna\":\"TAA\"}");
    printf("joined %s\n", jstr(joined));
    json_free(joined);
    json_free(first);

    /* Step 10 */
    const char *sequences[] = {"ATGCCCGGGAAATTT", "GGCGCGCGCGCGCGC", "AAATTTAAATTTAAAT"};
    for (int i = 0; i < 3; i++) {
        const char *s = sequences[i];
        printf("summary length %lld GC %s start %s\n", int_of(callf(bl, "len", "[" DNA "]", s)),
               classify_gc(bl, s), starts_with_atg(bl, s));
    }

    bl_session_close(bl);
    return 0;
}
