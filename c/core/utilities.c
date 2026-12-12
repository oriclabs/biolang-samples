/*
 * The small builtins, one or two lines each: strings, regular expressions,
 * hashes, base64, dates, JSON, records, type checks, maths, lists, sets,
 * genomic coordinate systems and ICD-10 codes, called from C with JSON
 * argument lists. Dates are fixed (never "now"). Rounding avoids ties:
 * BioLang rounds halves away from zero. substr and enumerate count from 0.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

static uint64_t bl;

/* Calls a builtin and keeps the result until the next call to it with the
 * same slot; the samples print it straight away. */
static const Json *c(int slot, const char *name, const char *arguments) {
    static Json *kept[8];
    json_free(kept[slot]);
    kept[slot] = call(bl, name, arguments);
    return kept[slot];
}

static const char *tf(const Json *v) { return jbool(v) ? "true" : "false"; }

/* A set's members, sorted, printed as a list: a set has no order. */
static void print_set(const Json *set) {
    const char *members[16];
    size_t n = jlen(set) < 16 ? jlen(set) : 16;
    for (size_t i = 0; i < n; i++) members[i] = jstr(jat(set, i));
    sort_strings(members, n);
    printf("[");
    for (size_t i = 0; i < n; i++) printf("%s%s", i ? ", " : "", members[i]);
    printf("]");
}

/* A record's keys, sorted, printed as a list. */
static void print_keys(const Json *record) {
    const Json *fields = jfields(record);
    const char *keys[16];
    size_t n = fields->count < 16 ? fields->count : 16;
    for (size_t i = 0; i < n; i++) keys[i] = fields->keys[i];
    sort_strings(keys, n);
    printf("[");
    for (size_t i = 0; i < n; i++) printf("%s%s", i ? ", " : "", keys[i]);
    printf("]");
}

static int by_length(const void *a, const void *b) {
    size_t x = strlen(*(const char *const *)a), y = strlen(*(const char *const *)b);
    return (x > y) - (x < y);
}

int main(void) {
    bl = open_session();

    /* Strings */
    const Json *trimmed = c(0, "trim", "[\"  brca1 exon 11  \"]");
    char *wire = to_wire(trimmed);
    Text args = {0};
    text_printf(&args, "[%s]", wire);
    free(wire);
    printf("upper %s\n", jstr(c(1, "upper", args.data)));
    printf("pad %s %s\n", jstr(c(0, "pad_left", "[\"42\", 6, \"0\"]")), jstr(c(1, "pad_right", "[\"ab\", 5, \".\"]")));
    printf("replace %s\n", jstr(c(0, "str_replace", "[\"chr1:100:200\", \":\", \"_\"]")));
    printf("split ");
    print_list(c(0, "split", "[\"chr1:100-200\", \":\"]"));
    printf("\n");
    printf("substr %s\n", jstr(c(0, "substr", "[\"ATGCGTAC\", 2, 3]")));

    /* Regular expressions */
    const char *region = "\"^chr[0-9XY]+:[0-9]+-[0-9]+$\"";
    text_clear(&args);
    text_printf(&args, "[\"chr12:1500-2600\", %s]", region);
    const Json *yes = c(0, "regex_match", args.data);
    text_clear(&args);
    text_printf(&args, "[\"chr12:1500\", %s]", region);
    printf("regex match %s %s\n", tf(yes), tf(c(1, "regex_match", args.data)));
    printf("regex find_all ");
    print_list(c(0, "regex_find_all", "[\"rs123 and rs4567, rs89\", \"rs[0-9]+\"]"));
    printf("\n");
    printf("regex replace %s\n", jstr(c(0, "regex_replace", "[\"a1b22c333\", \"[0-9]+\", \"#\"]")));
    const Json *parts = c(0, "regex_captures", "[\"chr12:1500-2600\", \"^(chr[0-9XY]+):([0-9]+)-([0-9]+)$\"]");
    printf("regex captures %s %s %s\n", jstr(jat(parts, 1)), jstr(jat(parts, 2)), jstr(jat(parts, 3)));

    /* Hashes and base64 of the UTF-8 bytes of a string */
    printf("md5 %s\n", jstr(c(0, "md5", "[\"ACGTACGT\"]")));
    printf("sha256 %s\n", jstr(c(0, "sha256", "[\"ACGTACGT\"]")));
    printf("base64 %s %s\n", jstr(c(0, "base64_encode", "[\"BioLang\"]")),
           jstr(c(1, "base64_decode", "[\"QmlvTGFuZw==\"]")));

    /* Dates: date_parse gives an ISO 8601 date-time string. */
    const char *day = jstr(c(2, "date_parse", "[\"11/03/2026\", \"%d/%m/%Y\"]"));
    char buffer[256];
    snprintf(buffer, sizeof buffer, "[\"%s\", 30, \"days\"]", day);
    const char *later = jstr(c(3, "date_add", buffer));
    snprintf(buffer, sizeof buffer, "[\"%s\", \"%%Y-%%m-%%d\"]", day);
    const Json *day_text = c(0, "date_format", buffer);
    snprintf(buffer, sizeof buffer, "[\"%s\", \"%%Y-%%m-%%d\"]", later);
    printf("date %s plus 30 days %s\n", jstr(day_text), jstr(c(1, "date_format", buffer)));
    snprintf(buffer, sizeof buffer, "[\"2026-12-25\", \"%s\", \"days\"]", day);
    printf("date days to 2026-12-25 %lld\n", jint(c(0, "date_diff", buffer)));
    snprintf(buffer, sizeof buffer, "[\"%s\"]", day);
    const Json *weekday = c(0, "weekday", buffer);
    snprintf(buffer, sizeof buffer, "[\"%s\", \"%%d %%B %%Y\"]", day);
    printf("date weekday %s format %s\n", jstr(weekday), jstr(c(1, "date_format", buffer)));

    /* JSON: the text is a string argument, so it is escaped once more. */
    text_clear(&args);
    text_printf(&args, "[");
    text_string(&args, "{\"gene\": \"TP53\", \"chrom\": \"chr17\", \"exons\": [1, 2, 3], \"score\": 0.5, \"ok\": true}");
    text_printf(&args, "]");
    const Json *record = c(0, "json_parse", args.data);
    printf("json keys ");
    print_keys(record);
    printf("\n");
    printf("json gene %s exons ", jstr(jget(record, "gene")));
    print_list(jget(record, "exons"));
    printf(" score %.4f ok %s\n", jnum(jget(record, "score")), tf(jget(record, "ok")));
    printf("%s\n", jstr(c(1, "json_stringify", "[{\"chrom\": \"chr17\", \"gene\": \"TP53\", \"start\": 7668402}]")));

    /* Records */
    const char *gene = "{\"gene\": \"TP53\", \"chrom\": \"chr17\"}";
    snprintf(buffer, sizeof buffer, "[%s, {\"chrom\": \"17\", \"start\": 7668402}]", gene);
    const Json *placed = c(0, "merge", buffer);
    printf("record merge ");
    print_keys(placed);
    printf(" chrom %s start %lld\n", jstr(jget(placed, "chrom")), jint(jget(placed, "start")));
    snprintf(buffer, sizeof buffer, "[%s, \"gene\"]", gene);
    const Json *has_gene = c(0, "has_key", buffer);
    snprintf(buffer, sizeof buffer, "[%s, \"start\"]", gene);
    printf("record has_key gene %s start %s\n", tf(has_gene), tf(c(1, "has_key", buffer)));

    /* Type checks, on C values written as wire JSON */
    const char *values[] = {"42", "4.2", "\"x\"", "true", "null", "[1]", "{\"a\": 1}"};
    const char *checks[][2] = {{"is_bool", "bool"}, {"is_int", "int"},   {"is_float", "float"},  {"is_str", "str"},
                               {"is_nil", "nil"},   {"is_list", "list"}, {"is_record", "record"}};
    printf("types [");
    for (int i = 0; i < 7; i++) {
        const char *kind = "other";
        for (int k = 0; k < 7; k++) {
            snprintf(buffer, sizeof buffer, "[%s]", values[i]);
            if (jbool(c(0, checks[k][0], buffer))) {
                kind = checks[k][1];
                break;
            }
        }
        printf("%s%s", i ? ", " : "", kind);
    }
    printf("]\n");

    /* Maths: floor and ceil give Ints. */
    printf("math floor %lld ceil %lld floor %lld ceil %lld\n", jint(c(0, "floor", "[2.7]")), jint(c(1, "ceil", "[2.1]")),
           jint(c(2, "floor", "[-2.5]")), jint(c(3, "ceil", "[-2.5]")));
    printf("math log %.4f log10 %.4f log2 %.4f exp %.4f sqrt %.4f\n", jnum(c(0, "log", "[10.0]")),
           jnum(c(1, "log10", "[1000.0]")), jnum(c(2, "log2", "[8.0]")), jnum(c(3, "exp", "[1.0]")),
           jnum(c(4, "sqrt", "[2.0]")));
    printf("math round %.2f %.1f %.2f\n", jnum(c(0, "round", "[3.14159, 2]")), jnum(c(1, "round", "[-2.71828, 1]")),
           jnum(c(2, "round", "[1234.5678, 2]")));

    /* Lists. map, filter, reduce and sort_by take a BioLang function, which a
     * C function is not, so those four are C loops here. */
    const int xs[] = {5, 3, 8, 1, 9, 2};
    int sum = 0;
    printf("list map [");
    for (int i = 0; i < 6; i++) printf("%s%d", i ? ", " : "", xs[i] * 2);
    printf("] filter [");
    for (int i = 0, shown = 0; i < 6; i++)
        if (xs[i] % 2 == 1) printf("%s%d", shown++ ? ", " : "", xs[i]);
    for (int i = 0; i < 6; i++) sum += xs[i];
    printf("] reduce %d\n", sum);
    printf("list zip ");
    print_list(c(0, "zip", "[[\"a\", \"b\", \"c\"], [1, 2, 3]]"));
    printf(" enumerate ");
    print_list(c(0, "enumerate", "[[\"a\", \"b\", \"c\"]]"));
    printf("\n");
    printf("list flatten ");
    print_list(c(0, "flatten", "[[[1, 2], [3], [], [4, 5]]]"));
    printf(" unique ");
    print_list(c(0, "unique", "[[3, 1, 3, 2, 1]]"));
    printf("\n");
    const char *fruit[] = {"kiwi", "fig", "banana"};
    qsort(fruit, 3, sizeof *fruit, by_length);
    printf("list sort ");
    print_list(c(0, "sort", "[[5, 3, 8, 1, 9, 2]]"));
    printf(" sort_by length [%s, %s, %s]\n", fruit[0], fruit[1], fruit[2]);

    /* Sets cross as {"$set": [...]}. */
    const char *sets = "[{\"$set\": [\"TP53\", \"BRCA1\", \"EGFR\"]}, {\"$set\": [\"EGFR\", \"MYC\", \"TP53\"]}]";
    printf("set union ");
    print_set(c(0, "union", sets));
    printf(" intersection ");
    print_set(c(0, "intersection", sets));
    printf(" difference ");
    print_set(c(0, "difference", sets));
    printf("\n");

    /* Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed. */
    const struct {
        const char *label, *make, *value, *to;
    } coords[] = {
        {"gff 1001-2000 to bed", "coord_gff", "{\"chrom\": \"chr1\", \"start\": 1001, \"end\": 2000}", "bed"},
        {"bed 1000-2000 to gff", "coord_bed", "{\"chrom\": \"chr1\", \"start\": 1000, \"end\": 2000}", "gff"},
        {"vcf pos 1001 to bed", "coord_vcf", "{\"chrom\": \"chr1\", \"pos\": 1001}", "bed"},
    };
    for (int i = 0; i < 3; i++) {
        snprintf(buffer, sizeof buffer, "[%s]", coords[i].value);
        char *coord = to_wire(c(0, coords[i].make, buffer));
        snprintf(buffer, sizeof buffer, "[%s, \"%s\"]", coord, coords[i].to);
        free(coord);
        const Json *converted = c(1, "coord_convert", buffer);
        printf("coord %s %lld-%lld\n", coords[i].label, jint(jget(converted, "start")), jint(jget(converted, "end")));
    }

    /* ICD-10 codes: the chapter a code falls in, and a cleaned-up code. */
    const char *codes[] = {"E11.9", "I21.0", "J45.9", "Z00.0"};
    for (int i = 0; i < 4; i++) {
        snprintf(buffer, sizeof buffer, "[\"%s\"]", codes[i]);
        const Json *chapter = c(0, "icd_chapter", buffer);
        printf("icd %s chapter %lld %s\n", codes[i], jint(jget(chapter, "chapter")), jstr(jget(chapter, "roman")));
    }
    printf("icd normalize e119 %s\n", jstr(c(0, "icd_normalize", "[\"e119\"]")));

    free(args.data);
    bl_session_close(bl);
    return 0;
}
