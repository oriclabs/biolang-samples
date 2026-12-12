/*
 * BLAST results, a protein's properties and primer melting temperatures.
 *
 * The search is blastn's, of two pieces of phage phiX174, saved as XML. Each
 * row is one alignment (HSP); the best of a query is the one with the highest
 * bit score. Positions are 1-based with both ends included, and BLAST gives the
 * subject's start after its end on the minus strand. Melting temperatures are
 * by the nearest-neighbour model (SantaLucia & Hicks 2004 values) at 50 mM
 * sodium, 1.5 mM magnesium, 0.2 mM dNTPs and 250 nM of each strand.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* Prints the best alignment of the query in rows first to end - 1. */
static void print_best(const Json *hits, size_t first, size_t end) {
    size_t best = first;
    for (size_t i = first; i < end; i++)
        if (jnum(jcell(hits, i, "bitscore")) > jnum(jcell(hits, best, "bitscore"))) best = i;
    long long low = jint(jcell(hits, best, "sstart")), high = jint(jcell(hits, best, "send"));
    const char *strand = "+";
    if (low > high) {
        long long swap = low;
        low = high;
        high = swap;
        strand = "-";
    }
    long long length = jint(jcell(hits, best, "qlen"));
    double covered = 100.0 * (double)(jint(jcell(hits, best, "qend")) - jint(jcell(hits, best, "qstart")) + 1)
                     / (double)length;
    /* The subject is gi|9626372|ref|NC_001422.1|: the accession is fourth. */
    const char *subject = jstr(jcell(hits, best, "sseqid"));
    for (int bars = 0; bars < 3 && *subject; subject++) bars += *subject == '|';
    printf("%s %lld %zu %.*s:%lld-%lld %.2f %lld %.1f %s %.1f %s\n", jstr(jcell(hits, best, "qseqid")), length,
           end - first, (int)strcspn(subject, "|"), subject, low, high, jnum(jcell(hits, best, "pident")),
           jint(jcell(hits, best, "length")), covered, sci(jnum(jcell(hits, best, "evalue"))),
           jnum(jcell(hits, best, "bitscore")), strand);
}

int main(void) {
    uint64_t bl = open_session();

    Text path = {0};
    text_string(&path, repo("data/phage_blastn.xml"));
    Json *hits = callf(bl, "read_blast", "[%s]", path.data);
    printf("query length hsps best_hit identity aligned covered evalue bits strand\n");
    /* A query's alignments are next to each other. */
    for (size_t first = 0, end; first < jlen(hits); first = end) {
        const char *query = jstr(jcell(hits, first, "qseqid"));
        for (end = first; end < jlen(hits) && strcmp(jstr(jcell(hits, end, "qseqid")), query) == 0;) end++;
        print_best(hits, first, end);
    }

    const char *proteins[][2] = {
        {"ubiquitin", "MQIFVKTLTGKTITLEVEPSDTIENVKAKIQDKEGIPPDQQRLIFAGKQLEDGRTLSDYNIQKESTLHLVLRLRGG"},
        {"lysozyme", "KVFGRCELAAAMKRHGLDNYRGYSLGNWVCAAKFESNFNTQATNRNTDGSTDYGILQINSRWWCNDGRTPGSRNLCNIPC"
                     "SALLSSDITASVNCAKKIVSDGNGMNAWVAWRNRCKGTDVQAWIRGCRL"},
    };
    printf("protein residues daltons pI charge_pH7 gravy instability extinction\n");
    for (size_t i = 0; i < 2; i++) {
        Json *p = callf(bl, "protein_properties", "[{\"$protein\": \"%s\"}]", proteins[i][1]);
        printf("%s %lld %.1f %.2f %.2f %.3f %.2f %lld\n", proteins[i][0], jint(jget(p, "length")),
               jnum(jget(p, "molecular_weight")), jnum(jget(p, "isoelectric_point")), jnum(jget(p, "charge")),
               jnum(jget(p, "gravy")), jnum(jget(p, "instability_index")), jint(jget(p, "extinction_cystines")));
        json_free(p);
    }

    const char *primers[][2] = {{"M13 forward", "GTAAAACGACGGCCAGT"}, {"M13 reverse", "CAGGAAACAGCTATGAC"}};
    printf("primer bases wallace nearest_neighbour\n");
    for (size_t i = 0; i < 2; i++) {
        const char *seq = primers[i][1];
        Json *wallace = callf(bl, "tm", "[{\"$dna\": \"%s\"}, {\"method\": \"wallace\"}]", seq);
        Json *nearest = callf(bl, "tm",
                              "[{\"$dna\": \"%s\"}, {\"method\": \"nn\", \"table\": \"santalucia_2004\", "
                              "\"conc\": 250, \"template_conc\": 250, \"mg\": 1.5, \"dntps\": 0.2}]",
                              seq);
        printf("%s %zu %.0f %.2f\n", primers[i][0], strlen(seq), jnum(wallace), jnum(nearest));
        json_free(wallace);
        json_free(nearest);
    }

    json_free(hits);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
