/*
 * Correlation and linear regression on ten samples: response against dose,
 * with patient age as a second predictor. Pearson's p-value is the usual t
 * test on n - 2 degrees of freedom; Spearman's and Kendall's p-values are the
 * large-sample approximations (R cor.test exact = FALSE, scipy's defaults /
 * method="asymptotic"), so all versions use the same ones.
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

#define N 10
static const double dose[N] = {0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0};
static const double age[N] = {34.0, 51.0, 29.0, 62.0, 45.0, 38.0, 57.0, 41.0, 66.0, 49.0};
static const double response[N] = {2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9};

int main(void) {
    uint64_t bl = open_session();
    Text d = {0}, a = {0}, r = {0};
    text_floats(&d, dose, N);
    text_floats(&a, age, N);
    text_floats(&r, response, N);

    /* cor gives the coefficient; its test statistic is r * sqrt((n - 2) / (1 - r^2)). */
    Json *v = callf(bl, "cor", "[%s, %s]", d.data, r.data);
    double pearson = jnum(v);
    json_free(v);
    double t = pearson * sqrt((N - 2) / (1 - pearson * pearson));
    Text args = {0};
    text_printf(&args, "[");
    text_float(&args, -fabs(t));
    text_printf(&args, ", %d]", N - 2);
    v = call(bl, "pt", args.data);
    free(args.data);
    double p_pearson = 2 * jnum(v);
    json_free(v);
    printf("pearson r=%.4f t=%.4f p=%s\n", pearson, t, sci(p_pearson));

    Json *rho = callf(bl, "spearman", "[%s, %s]", d.data, r.data);
    printf("spearman rho=%.4f p=%s\n", jnum(jget(rho, "coefficient")), sci(jnum(jget(rho, "p_value"))));
    Json *tau = callf(bl, "kendall", "[%s, %s]", d.data, r.data);
    printf("kendall tau=%.4f p=%s\n", jnum(jget(tau, "coefficient")), sci(jnum(jget(tau, "p_value"))));
    v = callf(bl, "cor", "[%s, %s]", a.data, r.data);
    printf("pearson age r=%.4f\n", jnum(v));
    json_free(v);

    /* Simple linear regression: lm(x, y). */
    Json *fit = callf(bl, "lm", "[%s, %s]", d.data, r.data);
    printf("lm response ~ dose slope=%.4f intercept=%.4f r2=%.4f se_slope=%.4f p_slope=%s\n",
           jnum(jget(fit, "slope")), jnum(jget(fit, "intercept")), jnum(jget(fit, "r_squared")),
           jnum(jget(fit, "std_error")), sci(jnum(jget(fit, "p_value"))));

    /* Multiple regression: a formula over a table, coefficients in formula order. */
    Text table = {0};
    text_printf(&table, "{\"$table\":{\"columns\":[\"dose\",\"age\",\"response\"],\"rows\":[");
    for (int i = 0; i < N; i++) {
        text_printf(&table, "%s[", i ? "," : "");
        text_float(&table, dose[i]);
        text_printf(&table, ",");
        text_float(&table, age[i]);
        text_printf(&table, ",");
        text_float(&table, response[i]);
        text_printf(&table, "]");
    }
    text_printf(&table, "]}}");
    Json *multi = callf(bl, "lm", "[\"response ~ dose + age\", %s]", table.data);
    const char *terms[] = {"(Intercept)", "dose", "age"};
    for (size_t i = 0; i < 3; i++)
        printf("lm response ~ dose + age %s estimate=%.4f se=%.4f p=%s\n", terms[i],
               jnum(jat(jget(multi, "coefficients"), i)), jnum(jat(jget(multi, "std_errors"), i)),
               sci(jnum(jat(jget(multi, "p_values"), i))));
    printf("lm response ~ dose + age r2=%.4f adj_r2=%.4f F=%.4f p=%s\n", jnum(jget(multi, "r_squared")),
           jnum(jget(multi, "adj_r_squared")), jnum(jget(multi, "f_statistic")), sci(jnum(jget(multi, "f_p_value"))));

    json_free(multi);
    json_free(fit);
    json_free(tau);
    json_free(rho);
    free(table.data);
    free(d.data);
    free(a.data);
    free(r.data);
    bl_session_close(bl);
    return 0;
}
