/*
 * Two questions about genotypes: are they in Hardy-Weinberg proportions, and
 * how far apart are two populations?
 */
#include <stdio.h>

#include "sample.h"

/* People with two, one and no reference alleles, at three places. */
static const struct {
    const char *name;
    int aa, ab, bb;
} places[] = {{"rs1", 298, 489, 213}, {"rs2", 1469, 138, 5}, {"rs3", 120, 60, 20}};

/* Reference alleles and all alleles at five places, in each population. */
static const char *north = "[[10, 40], [25, 40], [38, 40], [3, 40], [20, 38]]";
static const char *south = "[[22, 36], [24, 36], [30, 36], [9, 34], [18, 36]]";

int main(void) {
    uint64_t bl = open_session();

    for (int i = 0; i < 3; i++) {
        Json *t = callf(bl, "hwe_test", "[%d, %d, %d]", places[i].aa, places[i].ab, places[i].bb);
        printf("%s p=%.4f expected %.2f %.2f %.2f chi2=%.4f pvalue=%s\n", places[i].name, jnum(jcell(t, 0, "p_ref")),
               jnum(jcell(t, 0, "expected_aa")), jnum(jcell(t, 0, "expected_ab")), jnum(jcell(t, 0, "expected_bb")),
               jnum(jcell(t, 0, "chi2")), sci(jnum(jcell(t, 0, "pvalue"))));
        json_free(t);
    }

    Json *fst = callf(bl, "fst_weir_cockerham", "[%s, %s]", north, south);
    printf("fst %.6f\n", jnum(fst));
    json_free(fst);
    fst = callf(bl, "fst_weir_cockerham", "[%s, %s]", north, north);
    printf("fst with itself %.6f\n", jnum(fst));
    json_free(fst);

    bl_session_close(bl);
    return 0;
}
