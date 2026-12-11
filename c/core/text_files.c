/*
 * Text and file handling on a small tab-separated run log: lines, word
 * counts, grep (plain, inverted, ignoring case, with line numbers), cutting
 * fields, counting values, pasting lists together, path parts, and finally
 * writing a file, appending to it and reading it back.
 *
 * The log is read by C and its text passed to the builtins. cut numbers
 * fields from 0. uniq_count counts every occurrence (not only adjacent ones,
 * unlike Unix uniq -c), most first, ties in order of first appearance.
 * paste pads the shorter list with empty strings.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

static uint64_t bl;

/* Calls a builtin whose first argument is a C string, with more arguments. */
static Json *on_text(const char *name, const char *text, const char *more) {
    Text args = {0};
    text_printf(&args, "[");
    text_string(&args, text);
    text_printf(&args, "%s]", more);
    Json *v = call(bl, name, args.data);
    free(args.data);
    return v;
}

/* The strings of a list joined with "\n", as one malloc'd string. */
static char *join_lines(const Json *list) {
    Text t = {0};
    text_printf(&t, "%s", "");
    for (size_t i = 0; i < jlen(list); i++) text_printf(&t, "%s%s", i ? "\n" : "", jstr(jat(list, i)));
    return t.data;
}

static void print_counts(const char *label, Json *counts) {
    printf("%s", label);
    for (size_t i = 0; i < jlen(counts); i++)
        printf(" %s=%lld", jstr(jget(jat(counts, i), "value")), jint(jget(jat(counts, i), "count")));
    printf("\n");
    json_free(counts);
}

/* Prints a path with "/" separators. */
static void print_path(const char *path) {
    for (const char *c = path; *c; c++) putchar(*c == '\\' ? '/' : *c);
}

static const char *tf(const Json *v) { return jbool(v) ? "true" : "false"; }

int main(void) {
    bl = open_session();
    char *text = read_file(repo("data/run_log.tsv"));

    /* Lines and counts. */
    Json *all_lines = on_text("lines", text, "");
    printf("lines %zu\n", jlen(all_lines));
    Json *w = on_text("wc", text, "");
    printf("wc lines %lld words %lld chars %lld bytes %lld\n", jint(jget(w, "lines")), jint(jget(w, "words")),
           jint(jget(w, "chars")), jint(jget(w, "bytes")));

    /* grep: regular expressions over lines. */
    Json *records = on_text("grep", text, ", \"^#\", {\"invert\": true}");
    printf("grep -v ^# %zu\n", jlen(records));
    Json *pass = on_text("grep_count", text, ", \"PASS\"");
    printf("grep_count PASS %lld\n", jint(pass));
    Json *failed = on_text("grep", text, ", \"fail\", {\"ignore_case\": true}");
    char *failed_text = join_lines(failed);
    Json *failed_samples = on_text("cut", failed_text, ", \"\\t\", 1");
    printf("grep -i fail %zu ", jlen(failed));
    print_list(failed_samples);
    printf("\n");
    Json *numbered = on_text("grep", text, ", \"TP53\", {\"line_numbers\": true}");
    printf("grep -n TP53 [");
    for (size_t i = 0; i < jlen(numbered); i++) printf(i ? ", %lld" : "%lld", jint(jat(jat(numbered, i), 0)));
    printf("]\n");

    /* cut: fields of the data lines, numbered from 0. */
    char *body = join_lines(records);
    Json *genes = on_text("cut", body, ", \"\\t\", 2");
    printf("cut field 2 ");
    print_list(genes);
    printf("\n");
    Json *pairs = on_text("cut", body, ", \"\\t\", [1, 3]");
    size_t n = jlen(pairs);
    const Json *first = jat(pairs, 0), *last = jat(pairs, n - 1);
    printf("cut fields 1,3 first %s %s last %s %s\n", jstr(jat(first, 0)), jstr(jat(first, 1)), jstr(jat(last, 0)),
           jstr(jat(last, 1)));

    /* Value counts: the samples and statuses as JSON lists written by C. */
    print_counts("uniq_count gene", call_on(bl, "uniq_count", genes, ""));
    Text samples = {0}, statuses = {0};
    text_printf(&samples, "[");
    text_printf(&statuses, "[");
    for (size_t i = 0; i < n; i++) {
        if (i) {
            text_printf(&samples, ",");
            text_printf(&statuses, ",");
        }
        text_string(&samples, jstr(jat(jat(pairs, i), 0)));
        text_string(&statuses, jstr(jat(jat(pairs, i), 1)));
    }
    text_printf(&samples, "]");
    text_printf(&statuses, "]");
    print_counts("uniq_count status", callf(bl, "uniq_count", "[%s]", statuses.data));

    /* paste: element by element (the first three of each). */
    Text three = {0};
    text_printf(&three, "[[");
    for (size_t i = 0; i < 3; i++) {
        if (i) text_printf(&three, ",");
        text_string(&three, jstr(jat(jat(pairs, i), 0)));
    }
    text_printf(&three, "], [");
    for (size_t i = 0; i < 3; i++) {
        if (i) text_printf(&three, ",");
        text_string(&three, jstr(jat(jat(pairs, i), 1)));
    }
    text_printf(&three, "], \":\"]");
    Json *pasted = call(bl, "paste", three.data);
    printf("paste ");
    print_list(pasted);
    printf("\n");
    Json *unequal = call(bl, "paste", "[[\"a\", \"b\", \"c\"], [\"x\"], \"-\"]");
    printf("paste unequal ");
    print_list(unequal);
    printf("\n");

    /* Paths: path_join uses the platform's separator; printed with "/". The
     * file is looked for under the repository root. */
    Json *joined = call(bl, "path_join", "[\"data\", \"run_log.tsv\"]");
    char under_root[4300];
    snprintf(under_root, sizeof under_root, "%s/%s", root(), jstr(joined));
    Json *exists = on_text("file_exists", under_root, "");
    printf("path_join ");
    print_path(jstr(joined));
    printf(" exists %s\n", tf(exists));
    Json *three_parts = call(bl, "path_join", "[\"out\", \"core\", \"notes.txt\"]");
    printf("path_join three ");
    print_path(jstr(three_parts));
    printf("\n");
    Json *b1 = call(bl, "basename", "[\"data/sc_cells.tsv\"]");
    Json *b2 = call(bl, "basename", "[\"a/b/reads.fastq.gz\"]");
    printf("basename %s %s\n", jstr(b1), jstr(b2));
    const char *paths[] = {"a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"};
    printf("extension");
    for (int i = 0; i < 4; i++) {
        Json *ext = on_text("extension", paths[i], "");
        printf(" \"%s\"", jstr(ext));
        json_free(ext);
    }
    printf("\n");
    Json *missing = on_text("file_exists", repo("data/no_such_file.txt"), "");
    printf("file_exists missing %s\n", tf(missing));

    /* Files: write the passing samples, append one line, read them back. */
    const char *out_dir = repo("out/c/core");
    make_dirs(out_dir);
    Json *path = on_text("path_join", out_dir, ", \"pass_samples.txt\"");
    const char *p = jstr(path);
    Text passing = {0};
    text_printf(&passing, ", [");
    for (size_t i = 0, k = 0; i < n; i++) {
        if (strcmp(jstr(jat(jat(pairs, i), 1)), "PASS") != 0) continue;
        if (k++) text_printf(&passing, ",");
        text_string(&passing, jstr(jat(jat(pairs, i), 0)));
    }
    text_printf(&passing, "]");
    json_free(on_text("write_lines", p, passing.data));
    Json *name = on_text("basename", p, "");
    Json *written = on_text("file_exists", p, "");
    printf("file written %s exists %s\n", jstr(name), tf(written));
    json_free(on_text("append_text", p, ", \"S99\\n\""));
    Json *back = on_text("read_lines", p, "");
    printf("file read back %zu ", jlen(back));
    print_list(back);
    printf("\n");
    Json *count = on_text("count_lines", p, "");
    Json *size = on_text("wc", p, "");
    printf("file count_lines %lld bytes %lld\n", jint(count), jint(jget(size, "bytes")));

    Json *keep[] = {all_lines, w, records, pass, failed, failed_samples, numbered, genes, pairs, pasted, unequal,
                    joined, exists, three_parts, b1, b2, missing, path, name, written, back, count, size};
    for (size_t i = 0; i < sizeof keep / sizeof *keep; i++) json_free(keep[i]);
    free(text);
    free(failed_text);
    free(body);
    free(samples.data);
    free(statuses.data);
    free(three.data);
    free(passing.data);
    bl_session_close(bl);
    return 0;
}
