/*
 * One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
 * measured five times on each of five instruments. Do the instruments agree?
 * Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/nist_sirstv.csv"));
    Json *data = callf(bl, "read_csv", "[%s]", path.data);

    /* The groups, as a JSON list of lists. */
    const char *instruments[] = {"instrument1", "instrument2", "instrument3", "instrument4", "instrument5"};
    Text groups = {0};
    for (int i = 0; i < 5; i++) {
        char more[32];
        snprintf(more, sizeof more, ", \"%s\"", instruments[i]);
        Json *values = call_on(bl, "col", data, more);
        text_printf(&groups, "%s", i ? "," : "");
        text_json(&groups, values);
        json_free(values);
    }
    Json *result = callf(bl, "anova", "[[%s]]", groups.data);

    printf("degrees of freedom %.0f and %.0f NIST 4 and 20\n", jnum(jget(result, "df_between")),
           jnum(jget(result, "df_within")));
    printf("sum of squares between %.10f NIST 0.0511462616\n", jnum(jget(result, "ss_between")));
    printf("sum of squares within %.10f NIST 0.21663656\n", jnum(jget(result, "ss_within")));
    printf("F %.8f NIST 1.18046237440255\n", jnum(jget(result, "f_statistic")));
    printf("R squared %.8f NIST 0.190999039051129\n", jnum(jget(result, "eta_squared")));
    /* NIST gives no p-value. A large one means the instruments agree. */
    printf("p %.4f\n", jnum(jget(result, "p_value")));

    json_free(result);
    free(groups.data);
    json_free(data);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
