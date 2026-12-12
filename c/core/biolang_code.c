/*
 * Running BioLang code from C. The other samples call BioLang's builtins by
 * name and need none of this; code is for what those cannot do, or do more
 * slowly (see "SDK methods or BioLang code?" in the README).
 * Data always goes in as a variable or an argument, as JSON, never pasted into
 * the code with printf: it then arrives as it is, whatever quotes it holds,
 * and text from a file or a user can never run as code. eval, call and set are
 * the helpers of common/sample.h around bl_eval, bl_call and bl_set.
 * Errors and sessions have a sample of their own: core/errors_sessions.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

typedef struct {
    const char *name, *tissue;
    long long count;
    double length_kb;
} Gene;

static const Gene genes[] = {
    {"TP53", "tumor", 120, 2.5},  {"MYC", "normal", 45, 1.5},    {"EGFR", "tumor", 300, 4.0},
    {"KRAS", "normal", 80, 1.25}, {"BRCA1", "tumor", 15, 7.1},
};
enum { N_GENES = sizeof genes / sizeof *genes };

static const char *const functions =
    "fn reads_per_kb(count, length_kb) {\n"
    "    if length_kb <= 0.0 { error(\"length_kb must be above 0\") }\n"
    "    count / length_kb\n"
    "}\n"
    "fn per_kb_by_tissue(genes) {\n"
    "    genes\n"
    "        |> filter(|g| g.count > 20)\n"
    "        |> mutate(\"per_kb\", |g| g.count / g.length_kb)\n"
    "        |> group_by(\"tissue\")\n"
    "        |> summarize(|tissue, rows| {tissue: tissue, genes: nrow(rows), mean_per_kb: mean(col(rows, \"per_kb\"))})\n"
    "        |> arrange(\"tissue\")\n"
    "}\n";

/* The genes as a wire table. */
static Text gene_table(void) {
    Text t = {0};
    text_printf(&t, "{\"$table\":{\"columns\":[\"gene\",\"tissue\",\"count\",\"length_kb\"],\"rows\":[");
    for (size_t i = 0; i < N_GENES; i++) {
        text_printf(&t, "%s[", i ? "," : "");
        text_string(&t, genes[i].name);
        text_printf(&t, ",");
        text_string(&t, genes[i].tissue);
        text_printf(&t, ",%lld,", genes[i].count);
        text_float(&t, genes[i].length_kb);
        text_printf(&t, "]");
    }
    text_printf(&t, "]}}");
    return t;
}

/* Reads per kilobase of a gene: an ordinary C function around the BioLang
 * one, so its callers see no BioLang code. Returns 0 on an error and copies
 * its message. */
static int reads_per_kb(uint64_t bl, long long count, double length_kb, double *result, char message[256]) {
    Text args = {0};
    text_printf(&args, "[%lld,", count);
    text_float(&args, length_kb);
    text_printf(&args, "]");
    char *answer = bl_call(bl, "reads_per_kb", args.data);
    Json *parsed = json_parse(answer);
    bl_string_free(answer);
    free(args.data);
    int ok = jbool(jget(parsed, "ok"));
    if (ok)
        *result = jnum(jget(parsed, "value"));
    else
        snprintf(message, 256, "%s", jstr(jget(jget(parsed, "error"), "message")));
    json_free(parsed);
    return ok;
}

/* The job by calling builtins. The steps that take a function are C, and
 * every step sends the table over again. */
static void by_methods(uint64_t bl) {
    Text kept = {0};
    text_printf(&kept, "{\"$table\":{\"columns\":[\"gene\",\"tissue\",\"per_kb\"],\"rows\":[");
    int first = 1;
    for (size_t i = 0; i < N_GENES; i++) {
        if (genes[i].count <= 20) continue;
        text_printf(&kept, "%s[", first ? "" : ",");
        first = 0;
        text_string(&kept, genes[i].name);
        text_printf(&kept, ",");
        text_string(&kept, genes[i].tissue);
        text_printf(&kept, ",");
        text_float(&kept, (double)genes[i].count / genes[i].length_kb);
        text_printf(&kept, "]");
    }
    text_printf(&kept, "]}}");
    Json *groups = callf(bl, "group_by", "[%s, \"tissue\"]", kept.data);
    const Json *by_tissue = jfields(groups);
    const char *tissues[8];
    size_t n = by_tissue->count < 8 ? by_tissue->count : 8;
    for (size_t i = 0; i < n; i++) tissues[i] = by_tissue->keys[i];
    sort_strings(tissues, n);
    for (size_t i = 0; i < n; i++) {
        const Json *rows = jget(groups, tissues[i]);
        Json *count = call_on(bl, "nrow", rows, "");
        Json *values = call_on(bl, "col", rows, ", \"per_kb\"");
        Json *mean = call_on(bl, "mean", values, "");
        printf("%s %lld %.4f\n", tissues[i], jint(count), jnum(mean));
        json_free(count);
        json_free(values);
        json_free(mean);
    }
    json_free(groups);
    free(kept.data);
}

/* The job as a pipeline: the BioLang function gets the table once and does
 * every step. */
static void by_pipeline(uint64_t bl) {
    Text table = gene_table();
    Json *summary = callf(bl, "per_kb_by_tissue", "[%s]", table.data);
    for (size_t i = 0; i < jlen(summary); i++)
        printf("%s %lld %.4f\n", jstr(jcell(summary, i, "tissue")), jint(jcell(summary, i, "genes")),
               jnum(jcell(summary, i, "mean_per_kb")));
    json_free(summary);
    free(table.data);
}

int main(void) {
    uint64_t bl = open_session();

    /* 1. eval runs code; the result is the value of its last expression. */
    printf("1. run BioLang code\n");
    Json *value = eval(bl, "gc_content(dna\"GGCCATTA\")");
    printf("gc content of GGCCATTA %.1f\n", jnum(value));
    json_free(value);

    /* 2. set makes a BioLang variable from JSON. text_string quotes and
     * escapes a C string, an object is a Record, and null is nil. */
    printf("2. send data in\n");
    Text text = {0};
    text_string(&text, "O'Brien said \"hi\" {1 + 1}");
    Text table = gene_table();
    set(bl, "count", "42");
    set(bl, "ratio", "0.5");
    set(bl, "name", text.data);
    set(bl, "scores", "[5.1, 4.8, 6.2]");
    set(bl, "gene", "{\"name\": \"TP53\", \"start\": 7668402}");
    set(bl, "missing", "null");
    set(bl, "genes", table.data);
    value = eval(bl, "[typeof(count), typeof(ratio), typeof(name), typeof(scores), typeof(gene), typeof(missing), typeof(genes)]");
    Json *characters = eval(bl, "len(name)");
    printf("count %s\n", jstr(jat(value, 0)));
    printf("ratio %s\n", jstr(jat(value, 1)));
    printf("name %s, %lld characters\n", jstr(jat(value, 2)), jint(characters));
    printf("scores %s\n", jstr(jat(value, 3)));
    printf("gene %s\n", jstr(jat(value, 4)));
    printf("missing %s\n", jstr(jat(value, 5)));
    printf("genes %s\n", jstr(jat(value, 6)));
    json_free(characters);
    json_free(value);
    free(text.data);
    free(table.data);

    /* 3. Results come back as JSON, read into C with jnum, jstr, jint, jat,
     * jget and jcell. */
    printf("3. get data out\n");
    value = eval(bl, "mean(scores)");
    printf("number %.4f\n", jnum(value));
    json_free(value);
    value = eval(bl, "gene.name");
    printf("text %s\n", jstr(value));
    json_free(value);
    value = eval(bl, "sort(scores)");
    printf("list [");
    for (size_t i = 0; i < jlen(value); i++) printf("%s%.1f", i ? ", " : "", jnum(jat(value, i)));
    printf("]\n");
    json_free(value);
    value = eval(bl, "{name: gene.name, end: gene.start + 19149}");
    printf("record %s %lld\n", jstr(jget(value, "name")), jint(jget(value, "end")));
    json_free(value);
    value = eval(bl, "missing");
    printf("missing %s\n", jnil(value) ? "true" : "false");
    json_free(value);
    value = eval(bl, "genes");
    printf("table %zu rows, first %s %lld\n", jlen(value), jstr(jcell(value, 0, "gene")), jint(jcell(value, 0, "count")));
    json_free(value);

    /* 4. Functions defined once stay in the session; call runs one by name
     * with a JSON array of arguments. */
    json_free(eval(bl, functions));
    printf("4. define a BioLang function once\n");
    value = call(bl, "reads_per_kb", "[120, 2.5]");
    printf("reads_per_kb(120, 2.5) %.4f\n", jnum(value));
    json_free(value);

    /* 5. The C function around it, reads_per_kb, is above. */
    printf("5. wrap it in a function\n");
    char message[256];
    for (size_t i = 0; i < N_GENES; i++) {
        double per_kb;
        if (reads_per_kb(bl, genes[i].count, genes[i].length_kb, &per_kb, message))
            printf("%s %.4f\n", genes[i].name, per_kb);
    }

    /* 6. A Variant has no JSON form. It stays in the engine; C gets a handle,
     * {"$handle": n, "fields": {...}, ...}, which goes back to code or to a
     * builtin as it is. bl_handle_release lets the engine forget it before the
     * session closes. An interval tree is a table, so it comes out as one and
     * goes back in as one. */
    printf("6. values that stay in the engine\n");
    Json *v = eval(bl, "variant(\"chr1\", 150, \"A\", \"G\")");
    char *wire = to_wire(v);
    set(bl, "v", wire);
    free(wire);
    const Json *fields = jget(v, "fields");
    const char *chrom = jstr(jget(fields, "chrom"));
    long long pos = jint(jget(fields, "pos"));
    Json *snp = eval(bl, "is_snp(v)"), *transition = call_on(bl, "is_transition", v, "");
    printf("variant %s %lld snp %s transition %s\n", chrom, pos, jbool(snp) ? "true" : "false",
           jbool(transition) ? "true" : "false");
    Json *tree = call(bl, "interval_tree",
                      "[{\"$table\":{\"columns\":[\"chrom\",\"start\",\"end\",\"name\"],"
                      "\"rows\":[[\"chr1\",100,200,\"GENE_A\"],[\"chr1\",400,900,\"GENE_B\"]]}}]");
    Text where = {0};
    text_printf(&where, ",");
    text_string(&where, chrom);
    text_printf(&where, ",%lld,%lld", pos - 1, pos);
    Json *hits = call_on(bl, "query_overlaps", tree, where.data);
    printf("interval tree %s\n", jstr(jcell(hits, 0, "name")));
    bl_handle_release(bl, (uint64_t)jint(jget(v, "$handle")));
    free(where.data);
    json_free(hits);
    json_free(tree);
    json_free(transition);
    json_free(snp);
    json_free(v);

    /* 7. An error in the code is {"ok": false, "error": {"kind", "message"}},
     * which reads_per_kb above hands on. */
    printf("7. an error in the code\n");
    double unused;
    if (!reads_per_kb(bl, 120, 0, &unused, message))
        printf("caught: %s\n", strstr(message, "length_kb must be above 0") ? "true" : "false");

    /* 8. One job twice: reads per kb of the genes with count > 20, averaged
     * for each tissue. */
    printf("8. one job, two ways\n");
    printf("methods\n");
    by_methods(bl);
    printf("pipeline\n");
    by_pipeline(bl);

    bl_session_close(bl);
    return 0;
}
