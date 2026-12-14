/*
 * Repeated measurements: 24 patients seen five times, on a drug or a placebo.
 * Each patient has a level and a trend of their own, which a mixed model
 * separates from what the drug does.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

/* The formula, and each term with its standard error. */
static void show(const Json *fit, int digits) {
    printf("%s\n", jstr(jget(fit, "formula")));
    const Json *terms = jget(fit, "terms");
    for (size_t i = 0; i < jlen(terms); i++)
        printf("%s %.*f se %.*f\n", jstr(jat(terms, i)), digits, jnum(jat(jget(fit, "coefficients"), i)), digits,
               jnum(jat(jget(fit, "standard_errors"), i)));
}

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/clinic_visits.tsv"));
    Json *table = callf(bl, "read_tsv", "[%s]", path.data);
    char *visits = to_wire(table);

    /* A number: the score, with a level and a slope for each patient. */
    Json *score = callf(bl, "lmer", "[\"score ~ arm * visit + (visit | patient)\", %s]", visits);
    show(score, 3);
    const Json *spread = jget(score, "variance_components");
    for (size_t i = 0; i < jlen(spread); i++) {
        const char *effect = jstr(jcell(spread, i, "effect"));
        printf("spread of %s %.3f\n", *effect ? effect : jstr(jcell(spread, i, "group")), jnum(jcell(spread, i, "sd")));
    }
    printf("REML log-likelihood %.3f\n", jnum(jget(score, "log_likelihood")));

    /* Yes or no: whether the patient responded. */
    Json *response = callf(bl, "glmer", "[\"responded ~ arm * visit + (1 | patient)\", %s, \"binomial\"]", visits);
    show(response, 2);
    printf("AIC %.2f\n", jnum(jget(response, "aic")));

    /* A count: relapses since the visit before. */
    Json *relapses = callf(bl, "glmer", "[\"relapses ~ arm + (1 | patient)\", %s, \"poisson\"]", visits);
    show(relapses, 2);
    printf("AIC %.2f\n", jnum(jget(relapses, "aic")));

    json_free(relapses);
    json_free(response);
    json_free(score);
    json_free(table);
    free(visits);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
