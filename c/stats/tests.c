/*
 * Hypothesis tests on small samples, with the variant of each stated:
 * - t tests: Welch (unequal variances, the default) and Student (pooled);
 *   paired t on before/after pairs.
 * - Mann-Whitney rank-sum: normal approximation with tie correction and
 *   continuity correction on tied data, and the exact test on untied data.
 *   U is the statistic of the first group (R's W).
 * - Wilcoxon signed-rank on the pairs: exact (no ties, no zero differences).
 * - Chi-square: goodness of fit, and independence on a 2x2 table with and
 *   without Yates' continuity correction, and on a 2x3 table (no correction).
 * - Fisher's exact test, two-sided, with the sample odds ratio ad/bc and the
 *   conditional maximum-likelihood one (R's estimate).
 * - p-value adjustment (Bonferroni, Holm, Benjamini-Hochberg) and some
 *   distribution functions (lower tail).
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

#define LIST(x) list_of(x, sizeof x / sizeof *x)

static const double control[] = {5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2};
static const double treated[] = {6.2, 6.8, 7.1, 6.9, 7.4, 6.0};
static const double before[] = {12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7};
static const double after[] = {11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1};
static const double low[] = {1.8, 2.4, 3.1, 2.9, 2.2};
static const double high[] = {3.5, 2.7, 4.2, 3.9, 4.8, 3.3};
static const double pvalues[] = {0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205};

/* A C array as a JSON list of floats; the caller frees it. */
static char *list_of(const double *x, size_t n) {
    Text t = {0};
    text_floats(&t, x, n);
    return t.data;
}

/* A test on two float lists with an options record ("" for none). */
static Json *test(uint64_t bl, const char *builtin, const double *a, size_t na, const double *b, size_t nb,
                  const char *options) {
    char *x = list_of(a, na), *y = list_of(b, nb);
    Json *v = callf(bl, builtin, "[%s, %s%s%s]", x, y, *options ? ", " : "", options);
    free(x);
    free(y);
    return v;
}
#define TEST(bl, builtin, a, b, options) test(bl, builtin, a, sizeof a / sizeof *a, b, sizeof b / sizeof *b, options)

static void print_t(const char *label, Json *r) {
    printf("%s t=%.4f df=%.4f p=%s\n", label, jnum(jget(r, "statistic")), jnum(jget(r, "df")),
           sci(jnum(jget(r, "p_value"))));
    json_free(r);
}

static void print_chi(const char *label, Json *r) {
    printf("%s chi2=%.4f df=%lld p=%s\n", label, jnum(jget(r, "chi2")), jint(jget(r, "df")),
           sci(jnum(jget(r, "p_value"))));
    json_free(r);
}

static void print_adjusted(uint64_t bl, const char *method) {
    char *p = LIST(pvalues);
    Json *adjusted = callf(bl, "p_adjust", "[%s, \"%s\"]", p, method);
    printf("p_adjust %s [", method);
    for (size_t i = 0; i < jlen(adjusted); i++) printf("%s%s", i ? ", " : "", sci(jnum(jat(adjusted, i))));
    printf("]\n");
    json_free(adjusted);
    free(p);
}

/* Calls a distribution function and returns its value. */
static double dist(uint64_t bl, const char *name, const char *arguments) {
    Json *v = call(bl, name, arguments);
    double x = jnum(v);
    json_free(v);
    return x;
}

int main(void) {
    uint64_t bl = open_session();

    print_t("welch_t", TEST(bl, "ttest", control, treated, ""));
    print_t("student_t", TEST(bl, "ttest", control, treated, "{\"variance\": \"pooled\"}"));
    print_t("paired_t", TEST(bl, "ttest_paired", before, after, ""));

    Json *r = TEST(bl, "wilcoxon", control, treated, "{\"method\": \"normal\", \"continuity\": true}");
    printf("mann_whitney normal+continuity U=%.1f p=%s\n", jnum(jget(r, "u_statistic")), sci(jnum(jget(r, "p_value"))));
    json_free(r);
    r = TEST(bl, "wilcoxon", low, high, "{\"method\": \"exact\"}");
    printf("mann_whitney exact U=%.1f p=%s\n", jnum(jget(r, "u_statistic")), sci(jnum(jget(r, "p_value"))));
    json_free(r);
    r = TEST(bl, "wilcoxon_paired", before, after, "{\"method\": \"exact\"}");
    printf("signed_rank exact V=%.1f p=%s\n", jnum(jget(r, "v_statistic")), sci(jnum(jget(r, "p_value"))));
    json_free(r);

    /* Goodness of fit: observed counts against expected counts with the same total. */
    print_chi("chi_square_gof", call(bl, "chi_square", "[[18, 55, 27], [25, 50, 25]]"));
    /* Rows: mutation yes / no; columns: responder yes / no. */
    print_chi("chi_square_2x2 yates", call(bl, "chi_square_contingency", "[[[12, 5], [7, 15]]]"));
    print_chi("chi_square_2x2 no_correction",
              call(bl, "chi_square_contingency", "[[[12, 5], [7, 15]], {\"correct\": false}]"));
    print_chi("chi_square_2x3", call(bl, "chi_square_contingency", "[[[12, 5, 9], [7, 15, 4]]]"));

    r = call(bl, "fisher_exact", "[12, 5, 7, 15]");
    printf("fisher_exact p=%s sample_or=%.4f conditional_or=%.4f\n", sci(jnum(jget(r, "p_value"))),
           jnum(jget(r, "odds_ratio")), jnum(jget(r, "conditional_odds_ratio")));
    json_free(r);

    /* Adjusted p-values keep the input order. */
    print_adjusted(bl, "bonferroni");
    print_adjusted(bl, "holm");
    print_adjusted(bl, "BH");

    printf("pnorm(1.5) %.4f qnorm(0.975) %.4f\n", dist(bl, "pnorm", "[1.5]"), dist(bl, "qnorm", "[0.975]"));
    printf("pt(2.1, 9) %.4f qt(0.975, 9) %.4f\n", dist(bl, "pt", "[2.1, 9]"), dist(bl, "qt", "[0.975, 9]"));
    printf("pchisq(5.2, 2) %.4f qchisq(0.95, 3) %.4f\n", dist(bl, "pchisq", "[5.2, 2]"),
           dist(bl, "qchisq", "[0.95, 3]"));
    printf("pbinom(3, 10, 0.2) %.4f dbinom(3, 10, 0.2) %.4f\n", dist(bl, "pbinom", "[3, 10, 0.2]"),
           dist(bl, "dbinom", "[3, 10, 0.2]"));
    printf("ppois(2, 4.5) %.4f pf(3.1, 2, 12) %.4f\n", dist(bl, "ppois", "[2, 4.5]"), dist(bl, "pf", "[3.1, 2, 12]"));

    bl_session_close(bl);
    return 0;
}
