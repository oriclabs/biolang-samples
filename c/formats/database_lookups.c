/*
 * Three questions to public databases: a record by its number, a gene by its
 * Ensembl name, and what a data set at GEO is about. It needs the internet.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();

    /* NCBI: the messenger RNA of human beta-globin, as FASTA text. */
    Json *fasta = call(bl, "ncbi_fetch", "[\"NM_000518.5\", \"nucleotide\"]");
    const char *text = jstr(fasta);
    size_t title = strcspn(text, "\n");
    printf("%.*s\n", (int)title - 1, text + 1);
    char *bases = malloc(strlen(text) + 1);
    size_t n = 0;
    for (const char *p = text + title; *p; p++)
        if (*p >= 'A' && *p <= 'Z') bases[n++] = *p;
    printf("%zu bases, starting %.30s\n", n, bases);

    /* Ensembl: where the gene is. */
    Json *gene = call(bl, "ensembl_gene", "[\"ENSG00000244734\"]");
    printf("%s %s on chromosome %s, strand %lld, %s\n", jstr(jget(gene, "symbol")), jstr(jget(gene, "biotype")),
           jstr(jget(gene, "chromosome")), jint(jget(gene, "strand")), jstr(jget(gene, "canonical_transcript")));

    /* GEO: the data set behind the airway samples. */
    Json *series = call(bl, "geo_series", "[\"GSE52778\"]");
    printf("%s %s, %lld samples on %s\n", jstr(jget(series, "accession")), jstr(jget(series, "organism")),
           jint(jget(series, "n_samples")), jstr(jget(series, "platform")));
    printf("%s\n", jstr(jget(series, "title")));

    json_free(series);
    json_free(gene);
    json_free(fasta);
    free(bases);
    bl_session_close(bl);
    return 0;
}
