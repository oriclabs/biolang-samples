/*
 * How long did leukaemia stay away? Weeks in remission of 42 children, half on
 * 6-mercaptopurine and half on a placebo (Freireich et al. 1963, Blood 21:699).
 * An event of 0 means that the child was still in remission when last seen.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

/* The 21 children on the drug, then the 21 on the placebo. */
#define N 21
static const long long weeks[2 * N] = {6, 6, 6, 6, 7, 9, 10, 10, 11, 13, 16, 17, 19, 20, 22, 23, 25, 32, 32, 34, 35,
                                       1, 1, 2, 2, 3, 4, 4,  5,  5,  8,  8,  8,  8,  11, 11, 12, 12, 15, 17, 22, 23};
static const long long events[2 * N] = {1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0,
                                        1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1};

int main(void) {
    uint64_t bl = open_session();
    Text drug = {0}, placebo = {0}, all = {0};
    text_ints(&drug, weeks, N);
    text_printf(&drug, ", ");
    text_ints(&drug, events, N);
    text_ints(&placebo, weeks + N, N);
    text_printf(&placebo, ", ");
    text_ints(&placebo, events + N, N);

    /* The share still in remission after each relapse on the drug. */
    Json *k = callf(bl, "kaplan_meier", "[%s]", drug.data);
    for (size_t i = 0; i < jlen(jget(k, "times")); i++)
        printf("week %.0f: %.4f of %lld\n", jnum(jat(jget(k, "times"), i)), jnum(jat(jget(k, "survival"), i)),
               jint(jat(jget(k, "at_risk"), i)));

    /* Are the two curves the same? */
    Json *test = callf(bl, "log_rank_test", "[%s, %s]", drug.data, placebo.data);
    printf("log-rank chi2=%.4f p=%s\n", jnum(jget(test, "chi2")), sci(jnum(jget(test, "p_value"))));

    /* By how much does the drug lower the risk? Many relapses fall in the same
     * week, so how ties are treated matters. */
    long long on_drug[2 * N];
    for (int i = 0; i < 2 * N; i++) on_drug[i] = i < N;
    text_ints(&all, weeks, 2 * N);
    text_printf(&all, ", ");
    text_ints(&all, events, 2 * N);
    text_printf(&all, ", ");
    text_ints(&all, on_drug, 2 * N);
    const char *ties[] = {"efron", "breslow"};
    for (int i = 0; i < 2; i++) {
        Json *cox = callf(bl, "cox_ph", "[%s, {\"ties\": \"%s\"}]", all.data, ties[i]);
        printf("%s hazard ratio %.4f (%.4f to %.4f) p=%s concordance %.4f\n", ties[i],
               jnum(jat(jget(cox, "hazard_ratios"), 0)), jnum(jat(jget(cox, "hazard_ratio_lower"), 0)),
               jnum(jat(jget(cox, "hazard_ratio_upper"), 0)), sci(jnum(jat(jget(cox, "pvalues"), 0))),
               jnum(jget(cox, "concordance")));
        json_free(cox);
    }

    json_free(test);
    json_free(k);
    free(all.data);
    free(placebo.data);
    free(drug.data);
    bl_session_close(bl);
    return 0;
}
