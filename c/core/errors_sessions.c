/*
 * Errors from BioLang seen in C, sessions that keep their own names, and
 * functions loaded from a .bl file into a session.
 * A call that fails answers {"ok": false, "error": {"kind", "message"}};
 * each session has its own variables and functions, so a name set in one
 * is not seen by another. core/biolang_code shows how to send data to BioLang
 * code and get it back.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

static const char *outcome(Json *value) {
    const char *text = value ? "not caught" : "caught";
    json_free(value);
    return text;
}

int main(void) {
    uint64_t a = open_session();
    uint64_t b = open_session();

    /* 1. Errors: an undefined name, a wrong argument type, an index out of range. */
    printf("error undefined name: %s\n", outcome(try_eval(a, "undefined_name + 1", NULL)));
    printf("error wrong type: %s\n", outcome(try_call(a, "gc_content", "[42]", NULL)));
    printf("error index out of range: %s\n", outcome(try_eval(a, "[1, 2, 3][10]", NULL)));

    /* 2. Session a keeps threshold and a function that reads it. */
    set(a, "threshold", "30");
    json_free(eval(a, "fn above(xs) { xs |> filter(|x| x > threshold) }"));
    Json *v = call(a, "above", "[[10, 35, 50]]");
    printf("session a above: ");
    print_list(v);
    printf("\n");
    json_free(v);
    set(a, "threshold", "40");
    v = call(a, "above", "[[10, 35, 50]]");
    printf("session a above after change: ");
    print_list(v);
    printf("\n");
    json_free(v);

    /* Session b has a namespace of its own. Here the C interface is used
     * directly: bl_get answers JSON text with "ok", which the caller frees. */
    char *result = bl_get(b, "threshold");
    Json *answer = json_parse(result);
    bl_string_free(result);
    printf("session b sees threshold: %s\n", jbool(jget(answer, "ok")) ? "yes" : "no");
    json_free(answer);

    /* 3. The functions of data/gc_tools.bl, read by C and run in session a,
     * then called with C values. */
    char *source = read_file(repo("data/gc_tools.bl"));
    json_free(eval(a, source));
    free(source);
    const char *seqs[] = {"GCGCGGCCAT", "ATATTAAGCA", "ATGCAGCATC"};
    for (int i = 0; i < 3; i++) {
        Json *percent = callf(a, "gc_percent", "[{\"$dna\":\"%s\"}]", seqs[i]);
        Json *label = callf(a, "classify", "[{\"$dna\":\"%s\"}]", seqs[i]);
        printf("classify %s %.1f %s\n", seqs[i], jnum(percent), jstr(label));
        json_free(percent);
        json_free(label);
    }

    bl_session_close(a);
    bl_session_close(b);
    return 0;
}
