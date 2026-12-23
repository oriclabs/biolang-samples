/*
 * Nonlinear regression of NIST's Misra1a: fits y = b1 * (1 - exp(-b2 * x)) from
 * the two starting points NIST gives, one far from the answer and one near it.
 * Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/misra1a/
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/nist_misra1a.csv"));
    Json *data = callf(bl, "read_csv", "[%s]", path.data);
    Json *xs = call_on(bl, "col", data, ", \"x\""), *ys = call_on(bl, "col", data, ", \"y\"");
    char *x = to_wire(xs), *y = to_wire(ys);
    /* The model is written in BioLang: the engine calls it for every point. */
    Json *function = eval(bl, "|x, b| b[0] * (1 - exp(-b[1] * x))");
    char *model = to_wire(function);

    const char *starts[] = {"500.0, 0.0001", "250.0, 0.0005"}, *names[] = {"500 0.0001", "250 0.0005"};
    for (int i = 0; i < 2; i++) {
        Json *fit = callf(bl, "nls", "[%s, %s, %s, [%s]]", x, y, model, starts[i]);
        const Json *b = jget(fit, "params"), *errors = jget(fit, "std_errors");
        printf("start %s\n", names[i]);
        printf("b1 %.4f NIST 238.94212918\n", jnum(jat(b, 0)));
        printf("b2 %.10f NIST 0.00055015643181\n", jnum(jat(b, 1)));
        printf("b1 error %.6f NIST 2.7070075241\n", jnum(jat(errors, 0)));
        printf("b2 error %.12f NIST 0.0000072668688436\n", jnum(jat(errors, 1)));
        printf("sum of squares %.8f NIST 0.12455138894\n", jnum(jget(fit, "rss")));
        json_free(fit);
    }

    free(model);
    json_free(function);
    free(y);
    free(x);
    json_free(ys);
    json_free(xs);
    json_free(data);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
