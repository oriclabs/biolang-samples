/*
 * Mean and standard deviation of NIST's NumAcc4: 1001 numbers near ten million
 * that differ only in the first decimal. NIST certifies the exact answers.
 * Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/numacc4/
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/nist_numacc4.csv"));
    Json *data = callf(bl, "read_csv", "[%s]", path.data);
    Json *y = call_on(bl, "col", data, ", \"y\"");
    Json *mean = call_on(bl, "mean", y, "");
    Json *sd = call_on(bl, "stdev", y, "");

    printf("values %zu\n", jlen(y));
    printf("mean %.4f NIST 10000000.2\n", jnum(mean));
    printf("standard deviation %.8f NIST 0.1\n", jnum(sd));

    json_free(sd);
    json_free(mean);
    json_free(y);
    json_free(data);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
