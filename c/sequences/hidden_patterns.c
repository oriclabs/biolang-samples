/*
 * Patterns that are not written out in a sequence: a binding site, the states
 * behind a series, and which letters of related proteins belong together.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

/* A casino changes between a fair die and a loaded one (Durbin et al. 1998). */
static const char *casino =
    "{\"states\": [\"fair\", \"loaded\"], \"symbols\": [\"1\", \"2\", \"3\", \"4\", \"5\", \"6\"],"
    " \"initial\": {\"fair\": 0.5, \"loaded\": 0.5},"
    " \"transition\": {\"fair\": {\"fair\": 0.95, \"loaded\": 0.05}, \"loaded\": {\"fair\": 0.1, \"loaded\": 0.9}},"
    " \"emission\": {\"fair\": {\"1\": %.17g, \"2\": %.17g, \"3\": %.17g, \"4\": %.17g, \"5\": %.17g, \"6\": %.17g},"
    " \"loaded\": {\"1\": 0.1, \"2\": 0.1, \"3\": 0.1, \"4\": 0.1, \"5\": 0.1, \"6\": 0.5}}}";
static const char *rolls =
    "31511624644664424531132163116415213362514454363165662656666665116645313265124563666463163666316232645523626666"
    "6625151631";

/* One chance of the learnt model: learnt.<part>.<state>.<key>. */
static double chance(const Json *model, const char *part, const char *state, const char *key) {
    return jnum(jget(jget(jget(model, part), state), key));
}

int main(void) {
    uint64_t bl = open_session();

    /* A site is known from six examples; where else does it look like that? */
    Json *profile = call(bl, "pwm", "[[\"TATAAT\", \"TATGAT\", \"TACAAT\", \"TATACT\", \"GATAAT\", \"TAAAAT\"]]");
    char *wire = to_wire(profile);
    Json *hits = callf(bl, "pwm_scan", "[\"GCTATAATGCGTACGATAATCCTACTATAGTT\", %s, 2.0]", wire);
    for (size_t i = 0; i < jlen(hits); i++)
        printf("site at %lld score %.4f\n", jint(jget(jat(hits, i), "pos")) + 1, jnum(jget(jat(hits, i), "score")));

    /* Which die was it, at each roll? */
    const double sixth = 1.0 / 6;
    Text model = {0};
    text_printf(&model, casino, sixth, sixth, sixth, sixth, sixth, sixth);
    printf("rolls %s\n", rolls);
    Json *states = callf(bl, "viterbi", "[\"%s\", %s]", rolls, model.data);
    printf("state ");
    for (size_t i = 0; i < jlen(states); i++) printf("%c", jstr(jat(states, i))[0] == 'f' ? 'F' : 'L');
    printf("\n");

    /* The same dice learnt from the rolls, in five rounds. */
    Json *learnt = callf(bl, "hmm_baum_welch", "[\"%s\", %s, 5]", rolls, model.data);
    printf("a six from the loaded die %.4f, from the fair one %.4f\n", chance(learnt, "emission", "loaded", "6"),
           chance(learnt, "emission", "fair", "6"));
    printf("stays loaded %.4f, stays fair %.4f\n", chance(learnt, "transition", "loaded", "loaded"),
           chance(learnt, "transition", "fair", "fair"));

    /* The first 30 letters of haemoglobin alpha in four versions, two of them
     * a letter short. */
    Json *family = call(bl, "msa",
                        "[[\"MVLSPADKTNVKAAWGKVGAHAGEYGAEAL\", \"MVLSGEDKSNIKAAWGKIGGHGAEYGAEAL\","
                        " \"MVLSAADKTNVKAAWSKVGGHAGEYGEAL\", \"MVLSANDKSNVKAAWGKVGNHAGEYGEAL\"]]");
    const Json *rows = jget(family, "sequences");
    for (size_t i = 0; i < jlen(rows); i++) printf("%s\n", jstr(jat(rows, i)));

    json_free(family);
    json_free(learnt);
    json_free(states);
    json_free(hits);
    json_free(profile);
    free(model.data);
    free(wire);
    bl_session_close(bl);
    return 0;
}
