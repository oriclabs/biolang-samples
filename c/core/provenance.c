/*
 * Provenance and checkpoints, which only BioLang has: with_provenance wraps a
 * value with a record of where it came from, provenance reads that record
 * back, provenance_chain follows the parent links, and checkpoint /
 * resume_checkpoint save a value under a name and fetch it again.
 *
 * A wrapped value is a plain record, {__value, __provenance}, so it comes to
 * C as JSON and goes back (with to_wire) as the parent of the next step.
 * Only deterministic things are printed: with_provenance stamps each record
 * with the current time, so the sample checks the timestamp's form, not its
 * value. checkpoint writes ~/.biolang/checkpoints/<name>.json. nil prints as
 * "nil", as BioLang prints it.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* Prints a record's keys, sorted, as a list, leaving one key out (or none). */
static void print_keys(const Json *record, const char *skip) {
    const Json *fields = jfields(record);
    const char *keys[16];
    size_t n = 0;
    for (size_t i = 0; i < fields->count && n < 16; i++)
        if (!skip || strcmp(fields->keys[i], skip) != 0) keys[n++] = fields->keys[i];
    sort_strings(keys, n);
    printf("[");
    for (size_t i = 0; i < n; i++) printf("%s%s", i ? ", " : "", keys[i]);
    printf("]");
}

/* The operation of each record in a chain, as a list. */
static void print_operations(const Json *chain) {
    printf("[");
    for (size_t i = 0; i < jlen(chain); i++) printf("%s%s", i ? ", " : "", jstr(jget(jat(chain, i), "operation")));
    printf("]");
}

int main(void) {
    uint64_t bl = open_session();
    const long long counts[] = {12, 7, 30, 5, 18};
    Text list = {0};
    text_ints(&list, counts, 5);

    /* Three steps, each wrapping its result and pointing at the step before. */
    Json *loaded = callf(bl, "with_provenance", "[%s, {\"operation\": \"load\", \"source\": \"inline list\"}]", list.data);
    long long filtered[5];
    size_t n = 0;
    for (size_t i = 0; i < 5; i++)
        if (counts[i] >= 10) filtered[n++] = counts[i];
    Text kept_list = {0};
    text_ints(&kept_list, filtered, n);
    char *loaded_wire = to_wire(loaded);
    Json *kept = callf(bl, "with_provenance", "[%s, {\"operation\": \"filter\", \"rule\": \"x >= 10\", \"parent\": %s}]",
                       kept_list.data, loaded_wire);
    Json *sum = call_on(bl, "sum", jget(kept, "__value"), "");
    char *kept_wire = to_wire(kept);
    Json *total = callf(bl, "with_provenance", "[%lld, {\"operation\": \"sum\", \"parent\": %s}]", jint(sum), kept_wire);
    char *total_wire = to_wire(total);

    printf("wrapped keys ");
    print_keys(total, NULL);
    printf("\nvalues load ");
    print_list(jget(loaded, "__value"));
    printf(" filter ");
    print_list(jget(kept, "__value"));
    printf(" sum %lld\n", jint(jget(total, "__value")));

    Json *meta = callf(bl, "provenance", "[%s]", total_wire);
    printf("provenance keys ");
    print_keys(meta, "parent");
    printf(" operation %s\n", jstr(jget(meta, "operation")));
    Text args = {0};
    text_printf(&args, "[");
    text_string(&args, jstr(jget(meta, "timestamp")));
    text_printf(&args, ", ");
    text_string(&args, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$");
    text_printf(&args, "]");
    Json *is_rfc3339 = call(bl, "regex_match", args.data);
    printf("provenance timestamp is RFC 3339 %s\n", jbool(is_rfc3339) ? "true" : "false");
    Json *kept_meta = callf(bl, "provenance", "[%s]", kept_wire);
    Json *loaded_meta = callf(bl, "provenance", "[%s]", loaded_wire);
    printf("provenance filter rule %s source %s\n", jstr(jget(kept_meta, "rule")), jstr(jget(loaded_meta, "source")));

    /* The chain runs from the last step back to the first. */
    Json *chain = callf(bl, "provenance_chain", "[%s]", total_wire);
    printf("chain length %zu operations ", jlen(chain));
    print_operations(chain);
    Json *kept_chain = callf(bl, "provenance_chain", "[%s]", kept_wire);
    printf("\nchain from filter ");
    print_operations(kept_chain);
    printf("\n");

    /* A string as the metadata is taken as the operation's name. */
    Json *scaled = call(bl, "with_provenance", "[2.5, \"scale\"]");
    Json *scaled_meta = call_on(bl, "provenance", scaled, "");
    printf("string meta keys ");
    print_keys(scaled_meta, NULL);
    printf(" operation %s\n", jstr(jget(scaled_meta, "operation")));

    /* Values without provenance. */
    Json *plain = callf(bl, "provenance", "[%s]", list.data);
    Json *text = call(bl, "provenance", "[\"text\"]");
    printf("provenance of a plain list %s of a string %s\n", jnil(plain) ? "nil" : "?", jnil(text) ? "nil" : "?");
    Json *plain_chain = callf(bl, "provenance_chain", "[%s]", list.data);
    printf("chain of a plain list ");
    print_list(plain_chain);
    printf("\n");

    /* Checkpoints: checkpoint returns its value unchanged; resume_checkpoint
     * gives back what was saved under the name (as text), and nil for a name
     * never saved. Values are compared as wire JSON written the same way. */
    Text summary = {0};
    text_printf(&summary, "{\"genes\": [\"TP53\", \"BRCA1\"], \"kept\": %zu, \"total\": %lld}", n,
                jint(jget(total, "__value")));
    Json *saved = callf(bl, "checkpoint", "[\"biolang_samples_core_provenance\", %s]", summary.data);
    Json *summary_json = json_parse(summary.data);
    char *a = to_wire(saved), *b = to_wire(summary_json);
    printf("checkpoint returns its value %s\n", strcmp(a, b) == 0 ? "true" : "false");
    Json *resumed = call(bl, "resume_checkpoint", "[\"biolang_samples_core_provenance\"]");
    Json *resumed_text = call_on(bl, "str", resumed, "");
    Json *summary_text = callf(bl, "str", "[%s]", summary.data);
    printf("resume_checkpoint text %s\n", jstr(resumed_text));
    printf("resume_checkpoint same text as saved %s\n",
           strcmp(jstr(resumed_text), jstr(summary_text)) == 0 ? "true" : "false");
    Json *never = call(bl, "resume_checkpoint", "[\"biolang_samples_core_provenance_never_saved\"]");
    printf("resume_checkpoint never saved %s\n", jnil(never) ? "nil" : jstr(never));

    Json *all[] = {loaded,     kept,   sum,   total,        meta,    is_rfc3339,   kept_meta,    loaded_meta,
                   chain,      kept_chain, scaled, scaled_meta, plain, text, plain_chain, saved, summary_json,
                   resumed,    resumed_text, summary_text, never};
    for (size_t i = 0; i < sizeof all / sizeof *all; i++) json_free(all[i]);
    free(a);
    free(b);
    free(loaded_wire);
    free(kept_wire);
    free(total_wire);
    free(list.data);
    free(kept_list.data);
    free(args.data);
    free(summary.data);
    bl_session_close(bl);
    return 0;
}
