/*
 * Linear regression of NIST's Longley data: employment in the United States from
 * 1947 to 1962, explained by six measurements that rise and fall together.
 * Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/longley/
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

static const char *terms[] = {"(Intercept)", "deflator", "gnp", "unemployed", "armed_forces", "population", "year"};
static const double estimates[] = {
    -3482258.63459582, 15.0618722713733, -0.0358191792925910, -2.02022980381683,
    -1.03322686717359, -0.0511041056535807, 1829.15146461355
};
static const double errors[] = {
    890420.383607373, 84.9149257747669, 0.0334910077722432, 0.488399681651699,
    0.214274163161675, 0.226073200069370, 455.478499142212
};

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/nist_longley.csv"));
    Json *data = callf(bl, "read_csv", "[%s]", path.data);
    Text table = {0};
    text_json(&table, data);
    Json *fit = callf(bl, "lm", "[\"employed ~ deflator + gnp + unemployed + armed_forces + population + year\", %s]", table.data);

    for (int i = 0; i < 7; i++)
        printf("%s %.6f NIST %.6f error %.6f NIST %.6f\n", terms[i], jnum(jat(jget(fit, "coefficients"), i)),
               estimates[i], jnum(jat(jget(fit, "std_errors"), i)), errors[i]);
    printf("R squared %.10f NIST 0.995479004577296\n", jnum(jget(fit, "r_squared")));
    printf("F %.6f NIST 330.285339234588\n", jnum(jget(fit, "f_statistic")));

    json_free(fit);
    free(table.data);
    json_free(data);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
