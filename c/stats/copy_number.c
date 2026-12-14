/*
 * Where does a chromosome's copy number change? Log2 ratios of tumour to
 * normal, cut into segments by circular binary segmentation.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();

    /* One ratio on each line, read by C and written as a JSON list. */
    char *text = read_file(repo("data/log2_ratios.txt"));
    Text ratios = {0};
    int bins = 0;
    for (char *line = strtok(text, "\r\n"); line; line = strtok(NULL, "\r\n")) {
        text_printf(&ratios, bins++ ? ", " : "[");
        text_float(&ratios, strtod(line, NULL));
    }
    text_printf(&ratios, "]");
    printf("%d bins\n", bins);

    Json *segments = callf(bl, "cbs_segment", "[%s]", ratios.data);
    Json *called = call_on(bl, "cn_call", segments, ", 2");
    for (size_t i = 0; i < jlen(called); i++)
        printf("bins %lld to %lld: mean %.3f, copies %lld\n", jint(jcell(called, i, "start")) + 1,
               jint(jcell(called, i, "end")), jnum(jcell(called, i, "mean_ratio")),
               jint(jcell(called, i, "copy_number")));

    json_free(called);
    json_free(segments);
    free(ratios.data);
    free(text);
    bl_session_close(bl);
    return 0;
}
