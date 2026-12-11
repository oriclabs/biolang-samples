/*
 * The stress harness's C driver. stress/run_stress.py builds it with CMake
 * and runs it; it has the same command line, and writes the same JSON
 * shapes, as stress/python/stress.py.
 *
 *   stress roundtrip --out report.json
 *   stress large <test> <size>            (prints one JSON line)
 *   stress builtins --cases cases.jsonl --start 0 --results out.jsonl --timeout 20
 *   stress lifecycle --out report.json
 *
 * C has only the raw interface: values go in as wire JSON text and come back
 * as JSON text. A round trip compares the text that comes back with the text
 * the case expects; no JSON parser here, only a small scanner that finds a
 * key's value and decodes a string.
 */

#include <ctype.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "biolang.h"

#ifdef _WIN32
#include <windows.h>
#include <psapi.h>
#else
#include <pthread.h>
#include <time.h>
#include <unistd.h>
#endif

#define SDK "c"

/* ------------------------------------------------------------ platform */

#if defined(_MSC_VER)
#define ATOMIC_SET(p, v) InterlockedExchange((volatile LONG *)(p), (LONG)(v))
#define ATOMIC_GET(p) InterlockedCompareExchange((volatile LONG *)(p), 0, 0)
#else
#define ATOMIC_SET(p, v) __atomic_store_n((p), (v), __ATOMIC_SEQ_CST)
#define ATOMIC_GET(p) __atomic_load_n((p), __ATOMIC_SEQ_CST)
#endif

static double now_s(void) {
#ifdef _WIN32
    static LARGE_INTEGER freq;
    LARGE_INTEGER t;
    if (!freq.QuadPart) QueryPerformanceFrequency(&freq);
    QueryPerformanceCounter(&t);
    return (double)t.QuadPart / (double)freq.QuadPart;
#else
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec + ts.tv_nsec / 1e9;
#endif
}

static void sleep_ms(int ms) {
#ifdef _WIN32
    Sleep(ms);
#else
    usleep(ms * 1000);
#endif
}

static double rss_mb(void) {
#ifdef _WIN32
    PROCESS_MEMORY_COUNTERS c;
    if (!GetProcessMemoryInfo(GetCurrentProcess(), &c, sizeof c)) return -1;
    return (double)((long long)(c.WorkingSetSize / 104857.6)) / 10.0;
#else
    FILE *f = fopen("/proc/self/statm", "r");
    long pages = 0, resident = 0;
    if (!f) return -1;
    if (fscanf(f, "%ld %ld", &pages, &resident) != 2) resident = -1;
    fclose(f);
    return resident < 0 ? -1 : (double)((long long)(resident * (double)sysconf(_SC_PAGESIZE) / 104857.6)) / 10.0;
#endif
}

typedef struct thread_s {
    void (*fn)(void *);
    void *arg;
    volatile long done;
#ifdef _WIN32
    HANDLE handle;
#else
    pthread_t handle;
#endif
} thread_s;

#ifdef _WIN32
static DWORD WINAPI thread_main(LPVOID p) {
    thread_s *t = (thread_s *)p;
    t->fn(t->arg);
    ATOMIC_SET(&t->done, 1);
    return 0;
}
#else
static void *thread_main(void *p) {
    thread_s *t = (thread_s *)p;
    t->fn(t->arg);
    ATOMIC_SET(&t->done, 1);
    return NULL;
}
#endif

static thread_s *thread_start(void (*fn)(void *), void *arg) {
    thread_s *t = (thread_s *)calloc(1, sizeof *t);
    t->fn = fn;
    t->arg = arg;
#ifdef _WIN32
    t->handle = CreateThread(NULL, 0, thread_main, t, 0, NULL);
#else
    pthread_create(&t->handle, NULL, thread_main, t);
#endif
    return t;
}

/* 1 when the thread finished within ms (negative: wait for ever), and then it
 * is freed; 0 when it is still running, and then it is left alone. */
static int thread_wait(thread_s *t, int ms) {
    double end = now_s() + ms / 1000.0;
    while (!ATOMIC_GET(&t->done)) {
        if (ms >= 0 && now_s() > end) return 0;
        sleep_ms(1);
    }
#ifdef _WIN32
    WaitForSingleObject(t->handle, INFINITE);
    CloseHandle(t->handle);
#else
    pthread_join(t->handle, NULL);
#endif
    free(t);
    return 1;
}

/* ------------------------------------------------------------ text */

typedef struct {
    char *p;
    size_t n, cap;
} sb_t;

static void sb_grow(sb_t *b, size_t add) {
    if (b->n + add + 1 > b->cap) {
        size_t c = b->cap ? b->cap : 256;
        while (c < b->n + add + 1) c *= 2;
        b->p = (char *)realloc(b->p, c);
        if (!b->p) {
            fprintf(stderr, "out of memory\n");
            exit(3);
        }
        b->cap = c;
    }
}

static void sb_putn(sb_t *b, const char *s, size_t n) {
    sb_grow(b, n);
    memcpy(b->p + b->n, s, n);
    b->n += n;
    b->p[b->n] = 0;
}

static void sb_puts(sb_t *b, const char *s) { sb_putn(b, s, strlen(s)); }

static void sb_printf(sb_t *b, const char *fmt, ...) {
    char tmp[512];
    va_list ap;
    va_start(ap, fmt);
    int k = vsnprintf(tmp, sizeof tmp, fmt, ap);
    va_end(ap);
    if (k < 0) return;
    if ((size_t)k < sizeof tmp) {
        sb_putn(b, tmp, (size_t)k);
        return;
    }
    sb_grow(b, (size_t)k);
    va_start(ap, fmt);
    vsnprintf(b->p + b->n, (size_t)k + 1, fmt, ap);
    va_end(ap);
    b->n += (size_t)k;
}

static void sb_free(sb_t *b) {
    free(b->p);
    b->p = NULL;
    b->n = b->cap = 0;
}

/* The length of the valid UTF-8 sequence at s (n bytes left), or 0 if it is not one. */
static size_t utf8_seq(const unsigned char *s, size_t n) {
    size_t len;
    unsigned cp;
    if (s[0] < 0x80) return 1;
    if (s[0] >= 0xC2 && s[0] <= 0xDF) len = 2, cp = s[0] & 0x1F;
    else if (s[0] >= 0xE0 && s[0] <= 0xEF) len = 3, cp = s[0] & 0x0F;
    else if (s[0] >= 0xF0 && s[0] <= 0xF4) len = 4, cp = s[0] & 0x07;
    else return 0;
    if (len > n) return 0;
    for (size_t i = 1; i < len; i++) {
        if ((s[i] & 0xC0) != 0x80) return 0;
        cp = (cp << 6) | (s[i] & 0x3F);
    }
    if ((len == 3 && (cp < 0x800 || (cp >= 0xD800 && cp < 0xE000))) || (len == 4 && (cp < 0x10000 || cp > 0x10FFFF)))
        return 0;
    return len;
}

/* The inside of a JSON string for n bytes of text (NULs included); a byte
 * that is not UTF-8 is written as the text \xNN. */
static void sb_json_body(sb_t *b, const char *s, size_t n) {
    for (size_t i = 0; i < n;) {
        unsigned char c = (unsigned char)s[i];
        switch (c) {
        case '"': sb_puts(b, "\\\""); i++; continue;
        case '\\': sb_puts(b, "\\\\"); i++; continue;
        case '\n': sb_puts(b, "\\n"); i++; continue;
        case '\r': sb_puts(b, "\\r"); i++; continue;
        case '\t': sb_puts(b, "\\t"); i++; continue;
        default: break;
        }
        if (c < 0x20) {
            sb_printf(b, "\\u%04x", c);
            i++;
            continue;
        }
        size_t len = utf8_seq((const unsigned char *)s + i, n - i);
        if (!len) {
            sb_printf(b, "\\\\x%02x", c);
            i++;
            continue;
        }
        sb_putn(b, s + i, len);
        i += len;
    }
}

/* A JSON string of n bytes of UTF-8 (NULs included). */
static void sb_json_strn(sb_t *b, const char *s, size_t n) {
    sb_putn(b, "\"", 1);
    sb_json_body(b, s, n);
    sb_putn(b, "\"", 1);
}

static void sb_json_str(sb_t *b, const char *s) { sb_json_strn(b, s ? s : "", s ? strlen(s) : 0); }

/* How many bytes of s (n bytes of UTF-8) hold its first `chars` characters. */
static size_t utf8_prefix(const char *s, size_t n, size_t chars) {
    size_t i = 0, count = 0;
    while (i < n && count < chars) {
        i++;
        while (i < n && ((unsigned char)s[i] & 0xC0) == 0x80) i++;
        count++;
    }
    return i;
}

/* A JSON string of s, cut to `limit` characters with "..." as Python's driver does. */
static void sb_json_trunc(sb_t *b, const char *s, size_t n, size_t limit) {
    if (utf8_prefix(s, n, limit) >= n) {
        sb_json_strn(b, s, n);
        return;
    }
    sb_putn(b, "\"", 1);
    sb_json_body(b, s, utf8_prefix(s, n, limit - 3));
    sb_puts(b, "...\"");
}

/* ------------------------------------------------------------ JSON scanning */

static const char *ws(const char *p) {
    while (*p == ' ' || *p == '\n' || *p == '\r' || *p == '\t') p++;
    return p;
}

static const char *skip_string(const char *p) {
    p++;
    while (*p && *p != '"') p += (*p == '\\' && p[1]) ? 2 : 1;
    return *p ? p + 1 : p;
}

/* The end of the JSON value at p. */
static const char *skip_value(const char *p) {
    p = ws(p);
    if (*p == '"') return skip_string(p);
    if (*p == '{' || *p == '[') {
        int depth = 0;
        while (*p) {
            if (*p == '"') {
                p = skip_string(p);
                continue;
            }
            if (*p == '{' || *p == '[') depth++;
            else if (*p == '}' || *p == ']') {
                if (--depth == 0) return p + 1;
            }
            p++;
        }
        return p;
    }
    while (*p && *p != ',' && *p != '}' && *p != ']' && !isspace((unsigned char)*p)) p++;
    return p;
}

/* The value of a key of the object at obj, or NULL. */
static const char *find_key(const char *obj, const char *key) {
    if (!obj) return NULL;
    const char *p = ws(obj);
    size_t klen = strlen(key);
    if (*p != '{') return NULL;
    p = ws(p + 1);
    while (*p == '"') {
        const char *ks = p + 1;
        const char *ke = skip_string(p) - 1;
        p = ws(ke + 1);
        if (*p != ':') return NULL;
        p = ws(p + 1);
        if ((size_t)(ke - ks) == klen && memcmp(ks, key, klen) == 0) return p;
        p = ws(skip_value(p));
        if (*p != ',') break;
        p = ws(p + 1);
    }
    return NULL;
}

static int hex4(const char *p, unsigned *out) {
    unsigned v = 0;
    for (int i = 0; i < 4; i++) {
        char c = p[i];
        v <<= 4;
        if (c >= '0' && c <= '9') v |= (unsigned)(c - '0');
        else if (c >= 'a' && c <= 'f') v |= (unsigned)(c - 'a' + 10);
        else if (c >= 'A' && c <= 'F') v |= (unsigned)(c - 'A' + 10);
        else return 0;
    }
    *out = v;
    return 1;
}

static void put_utf8(sb_t *b, unsigned cp) {
    char u[4];
    if (cp < 0x80) {
        u[0] = (char)cp;
        sb_putn(b, u, 1);
    } else if (cp < 0x800) {
        u[0] = (char)(0xC0 | (cp >> 6));
        u[1] = (char)(0x80 | (cp & 0x3F));
        sb_putn(b, u, 2);
    } else if (cp < 0x10000) {
        u[0] = (char)(0xE0 | (cp >> 12));
        u[1] = (char)(0x80 | ((cp >> 6) & 0x3F));
        u[2] = (char)(0x80 | (cp & 0x3F));
        sb_putn(b, u, 3);
    } else {
        u[0] = (char)(0xF0 | (cp >> 18));
        u[1] = (char)(0x80 | ((cp >> 12) & 0x3F));
        u[2] = (char)(0x80 | ((cp >> 6) & 0x3F));
        u[3] = (char)(0x80 | (cp & 0x3F));
        sb_putn(b, u, 4);
    }
}

/* Decodes the JSON string at p into out (UTF-8; it may hold NULs). 0 if p is not a string. */
static int decode_string(const char *p, sb_t *out) {
    if (!p || *p != '"') return 0;
    sb_putn(out, "", 0);
    p++;
    while (*p && *p != '"') {
        if (*p != '\\') {
            const char *s = p;
            while (*p && *p != '"' && *p != '\\') p++;
            sb_putn(out, s, (size_t)(p - s));
            continue;
        }
        p++;
        switch (*p) {
        case 'n': sb_puts(out, "\n"); p++; break;
        case 't': sb_puts(out, "\t"); p++; break;
        case 'r': sb_puts(out, "\r"); p++; break;
        case 'b': sb_puts(out, "\b"); p++; break;
        case 'f': sb_puts(out, "\f"); p++; break;
        case 'u': {
            unsigned cp, lo;
            if (!hex4(p + 1, &cp)) return 0;
            p += 5;
            if (cp >= 0xD800 && cp < 0xDC00 && p[0] == '\\' && p[1] == 'u' && hex4(p + 2, &lo) && lo >= 0xDC00 &&
                lo < 0xE000) {
                cp = 0x10000 + ((cp - 0xD800) << 10) + (lo - 0xDC00);
                p += 6;
            } else if (cp >= 0xD800 && cp < 0xE000) {
                cp = 0xFFFD;
            }
            put_utf8(out, cp);
            break;
        }
        default: sb_putn(out, p, 1); p++;
        }
    }
    return 1;
}

/* The kind of wire value at p: int, float, string, bool, null, list, record, or its $tag. */
static const char *wire_kind(const char *p, char *buf, size_t size) {
    p = ws(p);
    switch (*p) {
    case '"': return "string";
    case '[': return "list";
    case 't': case 'f': return "bool";
    case 'n': return "null";
    case '{': {
        const char *k = ws(p + 1);
        if (k[0] == '"' && k[1] == '$') {
            const char *e = skip_string(k) - 1;
            size_t n = (size_t)(e - k - 1);
            if (n >= size) n = size - 1;
            memcpy(buf, k + 1, n);
            buf[n] = 0;
            return buf;
        }
        return "record";
    }
    default: {
        const char *e = skip_value(p);
        for (const char *q = p; q < e; q++)
            if (*q == '.' || *q == 'e' || *q == 'E') return "float";
        return "int";
    }
    }
}

static long count_elements(const char *p) {
    long n = 0;
    p = ws(p);
    if (*p != '[') return -1;
    p = ws(p + 1);
    if (*p == ']') return 0;
    while (*p) {
        p = ws(skip_value(p));
        n++;
        if (*p != ',') break;
        p = ws(p + 1);
    }
    return n;
}

/* ------------------------------------------------------------ results */

typedef struct {
    char *raw;
    int ok;
    const char *value; /* start of the value, or NULL */
    size_t value_len;
    const char *error; /* the error object, or NULL */
} res_t;

static res_t res_take(char *raw) {
    res_t r = {raw, 0, NULL, 0, NULL};
    if (!raw) return r;
    const char *ok = find_key(raw, "ok");
    r.ok = ok && strncmp(ok, "true", 4) == 0;
    r.value = find_key(raw, "value");
    if (r.value) r.value_len = (size_t)(skip_value(r.value) - r.value);
    r.error = find_key(raw, "error");
    return r;
}

static void res_free(res_t *r) {
    if (r->raw) bl_string_free(r->raw);
    r->raw = NULL;
}

/* The error's kind and the first line of its message, without a "Kind: " prefix. */
static void res_error(const res_t *r, sb_t *kind, sb_t *message) {
    sb_putn(kind, "", 0);
    sb_putn(message, "", 0);
    if (!r->raw) {
        sb_puts(kind, "NoResult");
        sb_puts(message, "the library returned a null pointer");
        return;
    }
    sb_t full = {0};
    decode_string(find_key(r->error, "kind"), kind);
    decode_string(find_key(r->error, "message"), &full);
    size_t n = full.p ? strcspn(full.p, "\n") : 0;
    while (n > 0 && full.p[n - 1] == '\r') n--;
    const char *line = full.p ? full.p : "";
    if (kind->n && n > kind->n + 1 && strncmp(line, kind->p, kind->n) == 0 && line[kind->n] == ':' &&
        line[kind->n + 1] == ' ') {
        line += kind->n + 2;
        n -= kind->n + 2;
    }
    sb_putn(message, line, n);
    sb_free(&full);
}

/* "Kind: first line" of a failed result. */
static void res_error_text(const res_t *r, sb_t *out) {
    sb_t k = {0}, m = {0};
    res_error(r, &k, &m);
    sb_printf(out, "%s: %s", k.p, m.p);
    sb_free(&k);
    sb_free(&m);
}

/* Runs source; the value's text (when it is a string, decoded) into out. 1 if ok. */
static int eval_text(uint64_t s, const char *source, sb_t *out, int decode) {
    res_t r = res_take(bl_eval(s, source));
    int ok = r.ok && r.value;
    if (ok) {
        if (!(decode && decode_string(r.value, out))) sb_putn(out, r.value, r.value_len);
    } else {
        res_error_text(&r, out);
    }
    res_free(&r);
    return ok;
}

static void write_file(const char *path, const char *text, size_t n) {
    FILE *f = fopen(path, "wb");
    if (!f) {
        fprintf(stderr, "cannot write %s\n", path);
        exit(2);
    }
    fwrite(text, 1, n, f);
    fclose(f);
}

static void write_report(const char *path, const char *area, sb_t *results) {
    sb_t b = {0};
    sb_printf(&b, "{\n \"sdk\": \"%s\",\n \"area\": \"%s\",\n \"version\": ", SDK, area);
    sb_json_str(&b, bl_version());
    sb_puts(&b, ",\n \"results\": [\n");
    if (results->n) sb_putn(&b, results->p, results->n);
    sb_puts(&b, "\n ]\n}\n");
    write_file(path, b.p, b.n);
    sb_free(&b);
}

/* ------------------------------------------------------------ round trips */

typedef struct {
    const char *id;
    const char *wire;     /* what is sent */
    const char *expected; /* the text expected back; NULL: the same as wire */
    const char *literal;  /* BioLang source for the value, or NULL */
} rt_case;

static const rt_case CASES[] = {
    {"int_0", "0", NULL, "0"},
    {"int_neg1", "-1", NULL, "-1"},
    {"int_2p31", "2147483648", NULL, "2147483648"},
    {"int_2p53p1", "9007199254740993", NULL, "9007199254740993"},
    {"int_max64", "9223372036854775807", NULL, "9223372036854775807"},
    {"int_min64", "-9223372036854775808", NULL, NULL},
    {"int_2p64", "18446744073709551616", NULL, NULL},
    {"float_0.1", "0.1", NULL, "0.1"},
    {"float_neg0", "-0.0", NULL, "-0.0"},
    {"float_1e308", "1e308", "1e+308", "1e308"}, /* the engine writes 1e+308: the same value */
    {"float_5e-324", "5e-324", NULL, "5e-324"},
    {"float_nan", "{\"$float\":\"NaN\"}", NULL, NULL},
    {"float_inf", "{\"$float\":\"Infinity\"}", NULL, NULL},
    {"float_neginf", "{\"$float\":\"-Infinity\"}", NULL, NULL},
    {"float_whole", "2.0", NULL, "2.0"},
    {"str_empty", "\"\"", NULL, "\"\""},
    {"str_unicode", "\"héllo wörld ñ\"", NULL, "\"héllo wörld ñ\""},
    {"str_emoji", "\"DNA 🧬 test\"", NULL, "\"DNA 🧬 test\""},
    {"str_combining", "\"e\xcc\x81 a\xcc\x88\"", NULL, NULL},
    {"str_nul", "\"a\\u0000b\"", NULL, NULL},
    {"str_long", "<str_long>", NULL, NULL},
    {"bool_true", "true", NULL, "true"},
    {"bool_false", "false", NULL, "false"},
    {"null", "null", NULL, "nil"},
    {"list_empty", "[]", NULL, "[]"},
    {"list_nested", "[[1,2],[3,[4,5]]]", NULL, "[[1, 2], [3, [4, 5]]]"},
    {"list_mixed", "[1,2.5,\"x\",null,true]", NULL, "[1, 2.5, \"x\", nil, true]"},
    {"map_nested", "{\"a\":{\"b\":{\"c\":1}}}", NULL, "{a: {b: {c: 1}}}"},
    {"map_unicode_keys", "{\"ключ\":1,\"名前\":2}", NULL, NULL},
    {"map_nonident_keys", "{\"a b\":1,\"1x\":2,\"\":3,\"a-b\":4}", NULL, NULL},
    {"map_empty", "{}", NULL, "{}"},
    {"set", "{\"$set\":[1,2,3]}", NULL, "set([1, 2, 3])"},
    {"tuple", "{\"$tuple\":[1,\"a\"]}", NULL, NULL},
    {"dna", "{\"$dna\":\"ATGC\"}", NULL, "dna\"ATGC\""},
    {"rna", "{\"$rna\":\"AUGC\"}", NULL, "rna\"AUGC\""},
    {"protein", "{\"$protein\":\"MKV\"}", NULL, "protein\"MKV\""},
    {"dna_lower", "{\"$dna\":\"atgc\"}", NULL, NULL},
    {"dna_invalid", "{\"$dna\":\"ATGX\"}", NULL, NULL},
    {"dna_1M", "<dna_1M>", NULL, NULL},
    {"table_mixed", "{\"$table\":{\"columns\":[\"i\",\"f\",\"s\",\"b\"],\"rows\":[[1,1.5,\"x\",true],[2,2.5,\"y\",false]]}}",
     NULL, NULL},
    {"table_nulls",
     "{\"$table\":{\"columns\":[\"i\",\"f\",\"s\",\"b\"],\"rows\":[[null,null,null,null],[1,1.5,\"x\",true]]}}", NULL,
     NULL},
    {"table_0rows", "{\"$table\":{\"columns\":[\"a\",\"b\"],\"rows\":[]}}", NULL, NULL},
    {"table_1col", "{\"$table\":{\"columns\":[\"only\"],\"rows\":[[1],[2]]}}", NULL, NULL},
    {"table_unicode_cols", "{\"$table\":{\"columns\":[\"名前\",\"a b\"],\"rows\":[[1,2]]}}", NULL, NULL},
    /* C-specific: text the wire format may or may not take */
    {"c_int_neg0", "-0", "0", NULL},
    {"c_float_exp_upper", "1E5", "100000.0", NULL},
    {"c_float_exp_plus", "1e+308", NULL, NULL},
    {"c_float_overflow", "1e400", NULL, NULL},
    {"c_int_leading_zero", "007", NULL, NULL},
    {"c_bare_nan", "NaN", NULL, NULL},
    {"c_float_tag_lowercase", "{\"$float\":\"nan\"}", NULL, NULL},
    {"c_bad_json", "[1,2", NULL, NULL},
    {"c_trailing_text", "1 2", NULL, NULL},
    {"c_empty_text", "", NULL, NULL},
    {"c_duplicate_keys", "{\"a\":1,\"a\":2}", NULL, NULL},
    {"c_record_tag", "{\"$record\":{\"$dna\":\"x\"}}", NULL, NULL},
    {"c_map_tag", "{\"$map\":{\"a\":1}}", NULL, NULL},
    {"c_tag_and_key", "{\"$dna\":\"ACGT\",\"n\":1}", NULL, NULL},
    {"c_unknown_tag", "{\"$dan\":\"ACGT\"}", NULL, NULL},
    {"c_opaque", "{\"$opaque\":{\"type\":\"Stream\",\"text\":\"x\"}}", NULL, NULL},
    {"c_matrix", "{\"$matrix\":{\"nrow\":2,\"ncol\":2,\"data\":[1.0,2.0,3.0,4.0]}}", NULL, NULL},
    {"c_matrix_short", "{\"$matrix\":{\"nrow\":2,\"ncol\":2,\"data\":[1.0]}}", NULL, NULL},
    {"c_table_ragged", "{\"$table\":{\"columns\":[\"a\",\"b\"],\"rows\":[[1]]}}", NULL, NULL},
    {"c_table_dup_cols", "{\"$table\":{\"columns\":[\"a\",\"a\"],\"rows\":[[1,2]]}}", NULL, NULL},
    {"c_escaped_slash", "\"a\\/b\"", "\"a/b\"", NULL},
    {"c_escaped_unicode", "\"\\u00e9\"", "\"é\"", NULL},
    {"c_lone_surrogate_escape", "\"a\\ud800b\"", NULL, NULL},
    {"c_invalid_utf8", "\"a\xff" "b\"", NULL, NULL},
    {"c_deep_nesting", "<deep>", NULL, NULL},
    {"c_huge_int_text", "<huge_int>", NULL, NULL},
};

static char *make_wire(const char *wire) {
    sb_t b = {0};
    if (strcmp(wire, "<str_long>") == 0) {
        sb_grow(&b, 1000002);
        sb_puts(&b, "\"");
        memset(b.p + 1, 'x', 1000000);
        b.n = 1000001;
        sb_puts(&b, "\"");
    } else if (strcmp(wire, "<dna_1M>") == 0) {
        sb_puts(&b, "{\"$dna\":\"");
        for (int i = 0; i < 250000; i++) sb_putn(&b, "ACGT", 4);
        sb_puts(&b, "\"}");
    } else if (strcmp(wire, "<deep>") == 0) {
        for (int i = 0; i < 100000; i++) sb_putn(&b, "[", 1);
        for (int i = 0; i < 100000; i++) sb_putn(&b, "]", 1);
    } else if (strcmp(wire, "<huge_int>") == 0) {
        for (int i = 0; i < 400; i++) sb_putn(&b, "9", 1);
    } else {
        sb_puts(&b, wire);
    }
    return b.p;
}

static void rt_record(sb_t *results, const char *id, const char *route, const char *input, res_t *r,
                      const char *expected, uint64_t s, int with_bl) {
    if (results->n) sb_puts(results, ",\n");
    sb_puts(results, "  {\"id\": ");
    sb_json_str(results, id);
    sb_printf(results, ", \"route\": \"%s\", \"input\": ", route);
    sb_json_trunc(results, input, strlen(input), 160);
    if (r->ok && r->value) {
        char tag[64];
        int exact = r->value_len == strlen(expected) && memcmp(r->value, expected, r->value_len) == 0;
        sb_printf(results, ", \"ok\": true, \"back_type\": \"%s\", \"back\": ", wire_kind(r->value, tag, sizeof tag));
        sb_json_trunc(results, r->value, r->value_len, 160);
        sb_printf(results, ", \"verdict\": \"%s\"", exact ? "exact" : "changed");
        if (!exact) {
            sb_puts(results, ", \"expected\": ");
            sb_json_trunc(results, expected, strlen(expected), 160);
        }
        if (with_bl) {
            sb_t t = {0};
            int ok = eval_text(s, "type(v)", &t, 1);
            sb_puts(results, ", \"bl_type\": ");
            if (ok) sb_json_str(results, t.p);
            else {
                sb_t e = {0};
                sb_printf(&e, "error %s", t.p);
                sb_json_str(results, e.p);
                sb_free(&e);
            }
            sb_free(&t);
            if (eval_text(s, "str(v)", &t, 1)) {
                sb_puts(results, ", \"bl_str\": ");
                sb_json_trunc(results, t.p, t.n, 120);
            }
            sb_free(&t);
        }
    } else {
        sb_t e = {0};
        res_error_text(r, &e);
        sb_puts(results, ", \"ok\": false, \"verdict\": \"error\", \"error\": ");
        sb_json_str(results, e.p);
        sb_free(&e);
    }
    sb_puts(results, "}");
}

static void run_roundtrip(const char *out) {
    uint64_t s = bl_session_open();
    res_t r = res_take(bl_eval(s, "fn id(x) { x }"));
    res_free(&r);
    sb_t results = {0};
    for (size_t i = 0; i < sizeof CASES / sizeof CASES[0]; i++) {
        const rt_case *c = &CASES[i];
        char *wire = make_wire(c->wire);
        const char *expected = c->expected ? c->expected : wire;

        fprintf(stderr, "case %s set_get\n", c->id);
        res_t set = res_take(bl_set(s, "v", wire));
        if (set.ok) {
            res_t got = res_take(bl_get(s, "v"));
            rt_record(&results, c->id, "set_get", wire, &got, expected, s, 1);
            res_free(&got);
        } else {
            rt_record(&results, c->id, "set_get", wire, &set, expected, s, 0);
        }
        res_free(&set);

        fprintf(stderr, "case %s call_id\n", c->id);
        sb_t args = {0};
        sb_puts(&args, "[");
        sb_puts(&args, wire);
        sb_puts(&args, "]");
        res_t called = res_take(bl_call(s, "id", args.p));
        rt_record(&results, c->id, "call_id", wire, &called, expected, s, 0);
        res_free(&called);
        sb_free(&args);

        if (c->literal) {
            fprintf(stderr, "case %s eval_literal\n", c->id);
            res_t ev = res_take(bl_eval(s, c->literal));
            rt_record(&results, c->id, "eval_literal", c->literal, &ev, expected, s, 0);
            res_free(&ev);
        }
        free(wire);
    }
    bl_session_close(s);
    write_report(out, "roundtrip", &results);
    sb_free(&results);
}

/* ------------------------------------------------------------ large data */

static const char *BL_TABLE =
    "let t = table({id: range(0, N), score: range(0, N) |> map(|i| i * 0.5), "
    "name: range(0, N) |> map(|i| \"g\" + str(i)), flag: range(0, N) |> map(|i| i % 2 == 0), "
    "maybe: range(0, N) |> map(|i| if i % 10 == 0 { nil } else { i * 0.25 })})";

static void put_float(sb_t *b, double x) {
    char buf[40];
    snprintf(buf, sizeof buf, "%.17g", x);
    sb_puts(b, buf);
    if (!strpbrk(buf, ".eEn")) sb_puts(b, ".0");
}

static char *host_table(long n) {
    sb_t b = {0};
    sb_puts(&b, "{\"$table\":{\"columns\":[\"id\",\"score\",\"name\",\"flag\",\"maybe\"],\"rows\":[");
    for (long i = 0; i < n; i++) {
        if (i) sb_putn(&b, ",", 1);
        sb_printf(&b, "[%ld,", i);
        put_float(&b, i * 0.5);
        sb_printf(&b, ",\"g%ld\",%s,", i, i % 2 == 0 ? "true" : "false");
        if (i % 10 == 0) sb_puts(&b, "null");
        else put_float(&b, i * 0.25);
        sb_putn(&b, "]", 1);
    }
    sb_puts(&b, "]}}");
    return b.p;
}

static char *replace_n(const char *text, long n) {
    sb_t b = {0};
    char num[32];
    snprintf(num, sizeof num, "%ld", n);
    for (const char *p = text; *p; p++) {
        if (*p == 'N') sb_puts(&b, num);
        else sb_putn(&b, p, 1);
    }
    return b.p;
}

/* Sets name to wire; the error text into err on failure. */
static int set_ok(uint64_t s, const char *name, const char *wire, sb_t *err) {
    res_t r = res_take(bl_set(s, name, wire));
    int ok = r.ok;
    if (!ok) res_error_text(&r, err);
    res_free(&r);
    return ok;
}

static int eval_ok(uint64_t s, const char *source, sb_t *err) {
    res_t r = res_take(bl_eval(s, source));
    int ok = r.ok;
    if (!ok) res_error_text(&r, err);
    res_free(&r);
    return ok;
}

static void run_large(const char *test, long n) {
    uint64_t s = bl_session_open();
    sb_t rec = {0}, err = {0}, check = {0}, extra = {0};
    int ok = 1;
    double t0 = now_s(), secs = 0;
    if (strcmp(test, "table_in") == 0) {
        char *data = host_table(n);
        t0 = now_s();
        ok = set_ok(s, "t", data, &err);
        secs = now_s() - t0;
        free(data);
        if (ok) ok = eval_text(s, "nrow(t)", &check, 0);
    } else if (strcmp(test, "table_out") == 0) {
        char *src = replace_n(BL_TABLE, n);
        ok = eval_ok(s, src, &err);
        free(src);
        if (ok) {
            t0 = now_s();
            res_t r = res_take(bl_get(s, "t"));
            secs = now_s() - t0;
            if (r.ok && r.value) {
                double t1 = now_s();
                long rows = count_elements(find_key(find_key(r.value, "$table"), "rows"));
                sb_printf(&extra, ", \"scan_seconds\": %.6f", now_s() - t1);
                sb_printf(&check, "%ld", rows);
            } else {
                ok = 0;
                res_error_text(&r, &err);
            }
            res_free(&r);
        }
    } else if (strcmp(test, "list_in") == 0) {
        sb_t data = {0};
        sb_puts(&data, "[");
        for (long i = 0; i < n; i++) {
            if (i) sb_putn(&data, ",", 1);
            put_float(&data, i * 0.5);
        }
        sb_puts(&data, "]");
        t0 = now_s();
        ok = set_ok(s, "l", data.p, &err);
        secs = now_s() - t0;
        sb_free(&data);
        if (ok) ok = eval_text(s, "len(l)", &check, 0);
        if (ok && n > 2) {
            sb_t t = {0};
            if (eval_text(s, "type(l[2])", &t, 0)) sb_printf(&extra, ", \"check_type\": %s", t.p);
            sb_free(&t);
        }
    } else if (strcmp(test, "list_out") == 0) {
        char src[128];
        snprintf(src, sizeof src, "let l = range(0, %ld) |> map(|i| i * 0.5)", n);
        ok = eval_ok(s, src, &err);
        if (ok) {
            t0 = now_s();
            res_t r = res_take(bl_get(s, "l"));
            secs = now_s() - t0;
            if (r.ok && r.value) sb_printf(&check, "%ld", count_elements(r.value));
            else {
                ok = 0;
                res_error_text(&r, &err);
            }
            res_free(&r);
        }
    } else if (strcmp(test, "dna_in") == 0) {
        sb_t data = {0};
        sb_puts(&data, "{\"$dna\":\"");
        for (long i = 0; i < n / 4; i++) sb_putn(&data, "ACGT", 4);
        sb_puts(&data, "\"}");
        t0 = now_s();
        ok = set_ok(s, "d", data.p, &err);
        secs = now_s() - t0;
        sb_free(&data);
        if (ok) ok = eval_text(s, "len(d)", &check, 0);
    } else if (strcmp(test, "dna_out") == 0) {
        char src[128];
        snprintf(src, sizeof src, "let d = dna(str_repeat(\"ACGT\", %ld))", n / 4);
        ok = eval_ok(s, src, &err);
        if (ok) {
            t0 = now_s();
            res_t r = res_take(bl_get(s, "d"));
            secs = now_s() - t0;
            const char *seq = r.ok ? find_key(r.value, "$dna") : NULL;
            if (seq) sb_printf(&check, "%ld", (long)(skip_string(seq) - seq - 2));
            else {
                ok = 0;
                res_error_text(&r, &err);
            }
            res_free(&r);
        }
    } else if (strcmp(test, "calls") == 0) {
        t0 = now_s();
        for (long i = 0; i < n && ok; i++) {
            res_t r = res_take(bl_call(s, "abs", "[-1]"));
            if (!r.ok) {
                ok = 0;
                res_error_text(&r, &err);
            }
            res_free(&r);
        }
        secs = now_s() - t0;
        sb_printf(&extra, ", \"us_per_call\": %.4f", secs / (double)n * 1e6);
        sb_printf(&check, "%ld", n);
    } else if (strcmp(test, "leak") == 0) {
        char *data = host_table(n);
        sb_puts(&extra, ", \"rss_mb_by_iteration\": [");
        t0 = now_s();
        for (int i = 0; i < 50 && ok; i++) {
            ok = set_ok(s, "t", data, &err);
            res_t r = res_take(bl_get(s, "t"));
            res_free(&r);
            sb_printf(&extra, "%s%.1f", i ? ", " : "", rss_mb());
        }
        secs = now_s() - t0;
        sb_puts(&extra, "]");
        sb_puts(&check, "50");
        free(data);
    } else {
        ok = 0;
        sb_printf(&err, "unknown test %s", test);
        secs = now_s() - t0;
    }
    sb_printf(&rec, "{\"sdk\": \"%s\", \"test\": \"%s\", \"size\": %ld, \"ok\": %s, \"seconds\": %.6f", SDK, test, n,
              ok ? "true" : "false", secs);
    if (check.n) sb_printf(&rec, ", \"check\": %s", check.p);
    if (extra.n) sb_puts(&rec, extra.p);
    if (!ok) {
        sb_puts(&rec, ", \"error\": ");
        sb_json_trunc(&rec, err.p ? err.p : "", err.n, 300);
    }
    sb_printf(&rec, ", \"rss_mb\": %.1f}\n", rss_mb());
    bl_session_close(s);
    fwrite(rec.p, 1, rec.n, stdout);
    fflush(stdout);
    sb_free(&rec);
    sb_free(&err);
    sb_free(&check);
    sb_free(&extra);
}

/* ------------------------------------------------------------ builtins */

typedef struct {
    uint64_t session;
    double deadline;
    volatile long stop;
} watchdog_t;

/* Interrupts the session once the deadline passes, every 10 ms until stopped. */
static void watchdog(void *p) {
    watchdog_t *w = (watchdog_t *)p;
    while (!ATOMIC_GET(&w->stop)) {
        if (now_s() > w->deadline) bl_session_interrupt(w->session);
        sleep_ms(10);
    }
}

static char *read_all(const char *path, size_t *size) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    sb_t b = {0};
    char buf[65536];
    size_t k;
    while ((k = fread(buf, 1, sizeof buf, f)) > 0) sb_putn(&b, buf, k);
    fclose(f);
    if (size) *size = b.n;
    return b.p ? b.p : calloc(1, 1);
}

static void run_builtins(const char *cases_path, long start, const char *results_path, double timeout) {
    char *all = read_all(cases_path, NULL);
    if (!all) {
        fprintf(stderr, "cannot read %s\n", cases_path);
        exit(2);
    }
    FILE *out = fopen(results_path, "ab");
    if (!out) {
        fprintf(stderr, "cannot open %s\n", results_path);
        exit(2);
    }
    long index = 0;
    char *line = all;
    while (*line) {
        char *end = strchr(line, '\n');
        if (end) *end = 0;
        const char *p = ws(line);
        if (*p == '{' && index++ >= start) {
            sb_t id = {0}, rec = {0};
            decode_string(find_key(p, "id"), &id);
            const char *program_at = find_key(p, "program");
            if (!program_at) {
                const char *skip = find_key(p, "skip");
                sb_puts(&rec, "{\"id\": ");
                sb_json_strn(&rec, id.p, id.n);
                sb_puts(&rec, ", \"status\": \"skip\", \"reason\": ");
                if (skip) sb_putn(&rec, skip, (size_t)(skip_value(skip) - skip));
                else sb_puts(&rec, "null");
                sb_puts(&rec, "}\n");
            } else {
                sb_t program = {0};
                decode_string(program_at, &program);
                sb_puts(&rec, "{\"id\": ");
                sb_json_strn(&rec, id.p, id.n);
                sb_puts(&rec, ", \"status\": \"started\"}\n");
                fwrite(rec.p, 1, rec.n, out);
                fflush(out);
                rec.n = 0;
                /* No case line on stderr: run_stress.py reads it only when a builtins
                 * run ends, so a full pipe would block. "started" names the case. */

                uint64_t s = bl_session_open();
                watchdog_t w = {s, now_s() + timeout, 0};
                thread_s *wd = thread_start(watchdog, &w);
                double t0 = now_s();
                res_t r = res_take(bl_eval(s, program.p));
                long ms = (long)((now_s() - t0) * 1000);
                ATOMIC_SET(&w.stop, 1);
                thread_wait(wd, -1);
                const char *output = find_key(r.raw, "output");
                sb_puts(&rec, "{\"id\": ");
                sb_json_strn(&rec, id.p, id.n);
                if (r.ok) {
                    sb_puts(&rec, ", \"status\": \"ok\", \"output\": ");
                    if (output) sb_putn(&rec, output, (size_t)(skip_value(output) - output));
                    else sb_puts(&rec, "\"\"");
                    res_t str = res_take(bl_eval(s, "str(__r)"));
                    if (str.ok && str.value) {
                        sb_puts(&rec, ", \"str\": ");
                        sb_putn(&rec, str.value, str.value_len);
                    } else {
                        sb_t e = {0};
                        res_error_text(&str, &e);
                        sb_puts(&rec, ", \"str_error\": ");
                        sb_json_str(&rec, e.p);
                        sb_free(&e);
                    }
                    res_free(&str);
                    res_t got = res_take(bl_get(s, "__r"));
                    if (got.ok && got.value) {
                        char tag[64];
                        sb_printf(&rec, ", \"conv\": \"ok\", \"host_type\": \"%s\"",
                                  wire_kind(got.value, tag, sizeof tag));
                    } else {
                        sb_t e = {0};
                        res_error_text(&got, &e);
                        sb_puts(&rec, ", \"conv\": ");
                        sb_json_trunc(&rec, e.p, e.n, 200);
                        sb_free(&e);
                    }
                    res_free(&got);
                } else if (!r.raw) {
                    sb_puts(&rec, ", \"status\": \"host_error\", \"kind\": \"NoResult\", \"message\": \"bl_eval returned a null pointer\"");
                } else {
                    sb_t kind = {0}, message = {0};
                    res_error(&r, &kind, &message);
                    sb_printf(&rec, ", \"status\": \"%s\", \"kind\": ",
                              strcmp(kind.p, "Interrupted") == 0 ? "timeout" : "error");
                    sb_json_strn(&rec, kind.p, kind.n);
                    sb_puts(&rec, ", \"message\": ");
                    sb_json_strn(&rec, message.p, message.n);
                    sb_puts(&rec, ", \"output\": ");
                    if (output) sb_putn(&rec, output, (size_t)(skip_value(output) - output));
                    else sb_puts(&rec, "\"\"");
                    sb_free(&kind);
                    sb_free(&message);
                }
                sb_printf(&rec, ", \"ms\": %ld}\n", ms);
                res_free(&r);
                bl_session_close(s);
                sb_free(&program);
            }
            fwrite(rec.p, 1, rec.n, out);
            fflush(out);
            sb_free(&rec);
            sb_free(&id);
        }
        if (!end) break;
        line = end + 1;
    }
    fclose(out);
    free(all);
}

/* ------------------------------------------------------------ lifecycle */

static const char *LOOP = "let i = 0\nwhile true { i = i + 1 }";
static const char *BUILTIN = "len(sort(range(0, 5000000) |> map(|i| (i * 7919) % 1000003)))";

typedef struct {
    uint64_t session;
    const char *source;
    sb_t result; /* "finished", the error kind, or the value text */
    char tag;
    int evals;
} job_t;

/* Runs job->source once; the error kind, or "finished", into job->result. */
static void eval_job(void *p) {
    job_t *j = (job_t *)p;
    res_t r = res_take(bl_eval(j->session, j->source));
    if (r.ok) sb_puts(&j->result, "finished");
    else if (!r.raw) sb_puts(&j->result, "null result");
    else {
        sb_t m = {0};
        res_error(&r, &j->result, &m);
        sb_free(&m);
    }
    res_free(&r);
}

/* 300 increments of n_<tag>, then its value into job->result. */
static void count_job(void *p) {
    job_t *j = (job_t *)p;
    char src[64];
    snprintf(src, sizeof src, "let n_%c = 0", j->tag);
    sb_t err = {0};
    if (!eval_ok(j->session, src, &err)) {
        sb_printf(&j->result, "error %s", err.p);
        sb_free(&err);
        return;
    }
    for (int i = 0; i < 300; i++) {
        snprintf(src, sizeof src, "n_%c = n_%c + 1", j->tag, j->tag);
        if (!eval_ok(j->session, src, &err)) {
            sb_printf(&j->result, "error %s", err.p);
            sb_free(&err);
            return;
        }
    }
    snprintf(src, sizeof src, "n_%c", j->tag);
    eval_text(j->session, src, &j->result, 0);
}

typedef struct {
    uint64_t session;
    int delay_ms;
    int returned;
} interrupter_t;

static void interrupt_job(void *p) {
    interrupter_t *it = (interrupter_t *)p;
    sleep_ms(it->delay_ms);
    it->returned = bl_session_interrupt(it->session);
}

typedef struct {
    uint64_t session;
    int returned;
} closer_t;

static void close_job(void *p) {
    closer_t *c = (closer_t *)p;
    c->returned = bl_session_close(c->session);
}

typedef struct {
    sb_t text;
    int calls;
#ifdef _WIN32
    DWORD thread;
#else
    pthread_t thread;
#endif
} collected_t;

static void collect_output(void *context, const char *text) {
    collected_t *c = (collected_t *)context;
    sb_puts(&c->text, text ? text : "<null>");
    c->calls++;
#ifdef _WIN32
    c->thread = GetCurrentThreadId();
#else
    c->thread = pthread_self();
#endif
}

static sb_t LC = {0};

static void lc_add(const char *test, int ok, const char *detail, double t0) {
    if (LC.n) sb_puts(&LC, ",\n");
    sb_printf(&LC, "  {\"test\": \"%s\", \"ok\": %s, \"detail\": ", test, ok ? "true" : "false");
    sb_json_str(&LC, detail);
    sb_printf(&LC, ", \"seconds\": %.3f}", now_s() - t0);
}

/* "eval: <result text>" of one call, shortened, for details. */
static void brief(sb_t *d, const char *label, char *raw) {
    res_t r = res_take(raw);
    sb_printf(d, "%s: ", label);
    if (!raw) sb_puts(d, "null pointer");
    else if (r.ok) {
        sb_puts(d, "ok ");
        if (r.value) sb_putn(d, r.value, r.value_len < 60 ? r.value_len : 60);
    } else {
        res_error_text(&r, d);
    }
    res_free(&r);
}

static void run_lifecycle(const char *out) {
    double t0;
    sb_t d = {0};

    /* two_sessions */
    t0 = now_s();
    {
        uint64_t a = bl_session_open(), b = bl_session_open();
        sb_t va = {0}, vb = {0}, err = {0};
        eval_ok(a, "let v = 1", &err);
        eval_ok(b, "let v = 2", &err);
        eval_text(a, "v", &va, 0);
        eval_text(b, "v", &vb, 0);
        bl_session_close(a);
        bl_session_close(b);
        sb_printf(&d, "a=%s b=%s (session ids %llu, %llu; interface version %u)", va.p, vb.p, (unsigned long long)a,
                  (unsigned long long)b, bl_interface_version());
        lc_add("two_sessions", strcmp(va.p, "1") == 0 && strcmp(vb.p, "2") == 0, d.p, t0);
        sb_free(&va);
        sb_free(&vb);
        sb_free(&err);
        d.n = 0;
    }

    fprintf(stderr, "case one_session_two_threads\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        job_t ja = {s, NULL, {0}, 'a', 0}, jb = {s, NULL, {0}, 'b', 0};
        thread_s *ta = thread_start(count_job, &ja);
        thread_s *tb = thread_start(count_job, &jb);
        thread_wait(ta, -1);
        thread_wait(tb, -1);
        bl_session_close(s);
        sb_printf(&d, "sums={a: %s, b: %s}", ja.result.p, jb.result.p);
        lc_add("one_session_two_threads", strcmp(ja.result.p, "300") == 0 && strcmp(jb.result.p, "300") == 0, d.p, t0);
        sb_free(&ja.result);
        sb_free(&jb.result);
        d.n = 0;
    }

    fprintf(stderr, "case close_twice\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        int first = bl_session_close(s), second = bl_session_close(s);
        sb_printf(&d, "first close returned %d, second %d", first, second);
        lc_add("close_twice", first == 0 && second == -1, d.p, t0);
        d.n = 0;
    }

    fprintf(stderr, "case use_after_close\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        bl_session_close(s);
        res_t r = res_take(bl_eval(s, "1 + 1"));
        int ok = r.raw && !r.ok;
        res_free(&r);
        brief(&d, "eval", bl_eval(s, "1 + 1"));
        brief(&d, "; get", bl_get(s, "x"));
        brief(&d, "; set", bl_set(s, "x", "1"));
        brief(&d, "; call", bl_call(s, "abs", "[-1]"));
        sb_printf(&d, "; interrupt returned %d; set_output returned %d", bl_session_interrupt(s),
                  bl_session_set_output(s, NULL, NULL));
        lc_add("use_after_close", ok, d.p, t0);
        d.n = 0;
    }

    fprintf(stderr, "case interrupt_loop\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        job_t j = {s, LOOP, {0}, 0, 0};
        thread_s *t = thread_start(eval_job, &j);
        sleep_ms(500);
        double t1 = now_s();
        int rc = bl_session_interrupt(s);
        int returned = thread_wait(t, 10000);
        double latency = now_s() - t1;
        sb_t after = {0};
        if (returned) {
            eval_text(s, "1 + 1", &after, 0);
            bl_session_close(s);
        }
        sb_printf(&d, "result=%s stop_latency=%.3fs usable_after=%s (interrupt returned %d)",
                  returned ? j.result.p : "still running", latency, after.p ? after.p : "None", rc);
        lc_add("interrupt_loop", returned && strcmp(j.result.p, "Interrupted") == 0 && after.p && strcmp(after.p, "2") == 0,
               d.p, t0);
        sb_free(&after);
        d.n = 0;
    }

    fprintf(stderr, "case interrupt_builtin\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        job_t j = {s, BUILTIN, {0}, 0, 0};
        thread_s *t = thread_start(eval_job, &j);
        sleep_ms(500);
        double t1 = now_s();
        bl_session_interrupt(s);
        int returned = thread_wait(t, 60000);
        double latency = now_s() - t1;
        if (returned) bl_session_close(s);
        sb_printf(&d, "result=%s stop_latency=%.3fs", returned ? j.result.p : "still running", latency);
        lc_add("interrupt_builtin", returned && strcmp(j.result.p, "Interrupted") == 0, d.p, t0);
        d.n = 0;
    }

    fprintf(stderr, "case interrupt_from_thread\n");
    t0 = now_s();
    {
        /* This thread runs the call; another thread interrupts it. */
        uint64_t s = bl_session_open();
        interrupter_t it = {s, 500, 99};
        thread_s *t = thread_start(interrupt_job, &it);
        double t1 = now_s();
        res_t r = res_take(bl_eval(s, LOOP));
        double took = now_s() - t1;
        thread_wait(t, -1);
        sb_t kind = {0}, message = {0};
        res_error(&r, &kind, &message);
        res_free(&r);
        sb_t after = {0};
        eval_text(s, "1 + 1", &after, 0);
        bl_session_close(s);
        sb_printf(&d, "bl_eval returned %s after %.3fs (interrupt at 0.5s returned %d); usable_after=%s", kind.p, took,
                  it.returned, after.p);
        lc_add("interrupt_from_thread", strcmp(kind.p, "Interrupted") == 0 && strcmp(after.p, "2") == 0, d.p, t0);
        sb_free(&kind);
        sb_free(&message);
        sb_free(&after);
        d.n = 0;
    }

    fprintf(stderr, "case interrupt_idle\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        int rc = bl_session_interrupt(s);
        sb_t v = {0};
        int ok = eval_text(s, "1 + 1", &v, 0);
        bl_session_close(s);
        sb_printf(&d, "interrupt returned %d; eval after it: %s", rc, v.p);
        lc_add("interrupt_idle", ok && strcmp(v.p, "2") == 0, d.p, t0);
        sb_free(&v);
        d.n = 0;
    }

    fprintf(stderr, "case deep_recursion\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        res_t r = res_take(bl_eval(s, "fn f(n) { f(n + 1) }\nf(0)"));
        if (r.ok) sb_puts(&d, "no error");
        else res_error_text(&r, &d);
        lc_add("deep_recursion", r.raw && !r.ok, d.p, t0);
        res_free(&r);
        bl_session_close(s);
        d.n = 0;
    }

    fprintf(stderr, "case many_sessions\n");
    t0 = now_s();
    {
        double before = rss_mb();
        int failures = 0;
        for (int i = 0; i < 500; i++) {
            uint64_t s = bl_session_open();
            if (!s) failures++;
            res_t r = res_take(bl_eval(s, "let x = [1, 2, 3]"));
            res_free(&r);
            bl_session_close(s);
        }
        sb_printf(&d, "rss before=%.1f MB after 500 open/close=%.1f MB; open failures=%d", before, rss_mb(), failures);
        lc_add("many_sessions", failures == 0, d.p, t0);
        d.n = 0;
    }

    fprintf(stderr, "case sessions_not_closed\n");
    t0 = now_s();
    {
        double before = rss_mb();
        uint64_t ids[200];
        for (int i = 0; i < 200; i++) {
            ids[i] = bl_session_open();
            res_t r = res_take(bl_eval(ids[i], "let x = str_repeat(\"A\", 1000000)"));
            res_free(&r);
        }
        double unclosed = rss_mb();
        for (int i = 0; i < 200; i++) bl_session_close(ids[i]);
        sleep_ms(200);
        sb_printf(&d, "rss before=%.1f MB after 200 unclosed sessions=%.1f MB after closing them=%.1f MB (C has no collector)",
                  before, unclosed, rss_mb());
        lc_add("sessions_not_closed", 1, d.p, t0);
        d.n = 0;
    }

    fprintf(stderr, "case invented_session\n");
    t0 = now_s();
    {
        uint64_t fake = 987654321ULL;
        brief(&d, "eval", bl_eval(fake, "1 + 1"));
        brief(&d, "; get", bl_get(fake, "x"));
        brief(&d, "; set", bl_set(fake, "x", "1"));
        brief(&d, "; call", bl_call(fake, "abs", "[-1]"));
        brief(&d, "; eval on session 0", bl_eval(0, "1 + 1"));
        sb_printf(&d, "; interrupt returned %d; close returned %d; set_output returned %d", bl_session_interrupt(fake),
                  bl_session_close(fake), bl_session_set_output(fake, NULL, NULL));
        lc_add("invented_session", 1, d.p, t0);
        d.n = 0;
    }

    fprintf(stderr, "case null_and_bad_arguments\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        brief(&d, "eval(NULL)", bl_eval(s, NULL));
        brief(&d, "; call(NULL, NULL)", bl_call(s, NULL, NULL));
        brief(&d, "; call(abs, NULL)", bl_call(s, "abs", NULL));
        brief(&d, "; call(abs, \"{}\")", bl_call(s, "abs", "{}"));
        brief(&d, "; get(NULL)", bl_get(s, NULL));
        brief(&d, "; set(x, NULL)", bl_set(s, "x", NULL));
        brief(&d, "; set(NULL, 1)", bl_set(s, NULL, "1"));
        brief(&d, "; eval(invalid UTF-8)", bl_eval(s, "\"\xff\xfe\""));
        brief(&d, "; set(\"not a name\")", bl_set(s, "not a name", "1"));
        brief(&d, "; set(\"\")", bl_set(s, "", "1"));
        bl_string_free(NULL);
        sb_t v = {0};
        int ok = eval_text(s, "1 + 1", &v, 0);
        sb_printf(&d, "; bl_string_free(NULL) returned; the session then gave %s", v.p);
        lc_add("null_and_bad_arguments", ok, d.p, t0);
        sb_free(&v);
        bl_session_close(s);
        d.n = 0;
    }

    fprintf(stderr, "case output_callback\n");
    t0 = now_s();
    {
        uint64_t s = bl_session_open();
        collected_t c = {{0}, 0, 0};
        int rc = bl_session_set_output(s, collect_output, &c);
        res_t r = res_take(bl_eval(s, "println(\"one\")\nprint(\"two\")\n3"));
        const char *output = find_key(r.raw, "output");
        sb_t in_result = {0};
        decode_string(output, &in_result);
        res_free(&r);
#ifdef _WIN32
        int other_thread = c.calls && c.thread != GetCurrentThreadId();
#else
        int other_thread = c.calls && !pthread_equal(c.thread, pthread_self());
#endif
        bl_session_set_output(s, NULL, NULL);
        res_t r2 = res_take(bl_eval(s, "println(\"back\")"));
        sb_t after = {0};
        decode_string(find_key(r2.raw, "output"), &after);
        res_free(&r2);
        bl_session_close(s);
        sb_t q = {0};
        sb_json_str(&q, c.text.p ? c.text.p : "");
        sb_printf(&d, "set_output returned %d; callback got %s in %d calls, on %s thread; result output while set: \"%s\"; after unset: %s",
                  rc, q.p, c.calls, other_thread ? "another" : "the calling", in_result.p ? in_result.p : "",
                  after.p ? after.p : "");
        lc_add("output_callback", c.text.p && strcmp(c.text.p, "one\ntwo") == 0 && (!in_result.p || !in_result.n), d.p,
               t0);
        sb_free(&q);
        sb_free(&in_result);
        sb_free(&after);
        sb_free(&c.text);
        d.n = 0;
    }

    fprintf(stderr, "case close_during_eval\n");
    t0 = now_s();
    {
        /* One thread is in bl_eval (an endless loop) when another closes the session. */
        uint64_t s = bl_session_open();
        job_t j = {s, LOOP, {0}, 0, 0};
        thread_s *t = thread_start(eval_job, &j);
        sleep_ms(500);
        closer_t c = {s, 99};
        double t1 = now_s();
        thread_s *ct = thread_start(close_job, &c);
        int closed = thread_wait(ct, 10000);
        double close_took = now_s() - t1;
        if (!closed) {
            sb_printf(&d, "bl_session_close did not return within 10 s while another thread was in bl_eval");
            lc_add("close_during_eval", 0, d.p, t0);
        } else {
            int interrupt_rc = bl_session_interrupt(s);
            int returned = thread_wait(t, 10000);
            if (returned)
                sb_printf(&d, "bl_session_close returned %d after %.3fs; the running bl_eval then returned %s after %.3fs",
                          c.returned, close_took, j.result.p, now_s() - t1);
            else
                sb_printf(&d, "bl_session_close returned %d after %.3fs, but the running bl_eval was still running 10 s "
                              "later (bl_session_interrupt on the closed id returned %d; nothing can stop it now)",
                          c.returned, close_took, interrupt_rc);
            lc_add("close_during_eval", returned, d.p, t0);
        }
        d.n = 0;
    }

    write_report(out, "lifecycle", &LC);
    sb_free(&d);
}

/* ------------------------------------------------------------ main */

int main(int argc, char **argv) {
    const char *area = NULL, *out = NULL, *cases = NULL, *results = NULL;
    const char *rest[4] = {0};
    int nrest = 0;
    long start = 0;
    double timeout = 20;
    for (int i = 1; i < argc; i++) {
        const char *a = argv[i];
        int has = i + 1 < argc;
        if (strcmp(a, "--out") == 0 && has) out = argv[++i];
        else if (strcmp(a, "--cases") == 0 && has) cases = argv[++i];
        else if (strcmp(a, "--start") == 0 && has) start = atol(argv[++i]);
        else if (strcmp(a, "--results") == 0 && has) results = argv[++i];
        else if (strcmp(a, "--timeout") == 0 && has) timeout = atof(argv[++i]);
        else if (!area) area = a;
        else if (nrest < 4) rest[nrest++] = a;
    }
    if (!area) {
        fprintf(stderr, "usage: stress roundtrip|large|builtins|lifecycle ...\n");
        return 2;
    }
    if (strcmp(area, "roundtrip") == 0 && out) run_roundtrip(out);
    else if (strcmp(area, "large") == 0 && nrest == 2) run_large(rest[0], atol(rest[1]));
    else if (strcmp(area, "builtins") == 0 && cases && results) run_builtins(cases, start, results, timeout);
    else if (strcmp(area, "lifecycle") == 0 && out) run_lifecycle(out);
    else {
        fprintf(stderr, "unknown area or missing arguments: %s\n", area);
        return 2;
    }
    fflush(stdout);
    fflush(stderr);
    /* A thread still in bl_eval (close_during_eval) must not hold the exit up. */
    _Exit(0);
}
