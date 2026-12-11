/*
 * Descriptive statistics of one sample of log2 expression values.
 * Definitions shared by all versions: variance and sd divide by n - 1;
 * quantiles interpolate linearly between order statistics (R type 7, numpy
 * "linear"); mad is scaled by 1.4826; the trimmed mean drops 10% from each
 * end; skewness and excess kurtosis are the bias-adjusted type 2 estimators
 * (SAS / SPSS, scipy bias=False).
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

static const double x[] = {7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95};
#define N (sizeof x / sizeof *x)

static Text values; /* x as a JSON list of floats */

/* Calls a builtin on x, with more arguments if given, and returns a number. */
static double stat(uint64_t bl, const char *builtin, const char *more) {
    Json *v = callf(bl, builtin, "[%s%s]", values.data, more);
    double result = jnum(v);
    json_free(v);
    return result;
}

int main(void) {
    uint64_t bl = open_session();
    text_floats(&values, x, N);

    printf("n %zu\n", N);
    printf("mean %.4f\n", stat(bl, "mean", ""));
    printf("median %.4f\n", stat(bl, "median", ""));
    printf("sd %.4f\n", stat(bl, "stdev", ""));
    printf("variance %.4f\n", stat(bl, "variance", ""));
    printf("min %.4f max %.4f\n", stat(bl, "min", ""), stat(bl, "max", ""));
    const char *qs[] = {"0.1", "0.25", "0.75", "0.9"};
    for (int i = 0; i < 4; i++) {
        char more[16];
        snprintf(more, sizeof more, ", %s", qs[i]);
        printf("quantile %.2f %.4f\n", atof(qs[i]), stat(bl, "quantile", more));
    }
    printf("iqr %.4f\n", stat(bl, "iqr", ""));
    printf("mad %.4f\n", stat(bl, "mad", ""));
    printf("trimmed_mean 0.1 %.4f\n", stat(bl, "trimmed_mean", ", 0.1"));
    printf("skewness %.4f\n", stat(bl, "skewness", ""));
    printf("kurtosis %.4f\n", stat(bl, "kurtosis", ""));

    /* summary collects the usual numbers in one record. */
    Json *s = callf(bl, "summary", "[%s]", values.data);
    printf("summary count %lld min %.4f median %.4f mean %.4f max %.4f sd %.4f\n", jint(jget(s, "count")),
           jnum(jget(s, "min")), jnum(jget(s, "median")), jnum(jget(s, "mean")), jnum(jget(s, "max")),
           jnum(jget(s, "sd")));

    json_free(s);
    free(values.data);
    bl_session_close(bl);
    return 0;
}
