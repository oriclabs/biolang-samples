/*
 * Annotate variants with the gene they fall in, their type, and for SNPs
 * whether they are transitions or transversions; then count per gene.
 * Variant positions are 1-based (VCF); gene intervals are 0-based, half-open
 * (BED), so the variant at POS covers the BED interval [POS - 1, POS).
 * Only the POS base is looked up, also for indels.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

typedef struct {
    char chrom[16], ref[16], alt[16], gene[32], kind[16], change[16];
    long long pos;
} Annotated;

int main(void) {
    uint64_t bl = open_session();

    Text path = {0};
    text_string(&path, repo("data/va_genes.bed"));
    Json *genes = callf(bl, "read_bed", "[%s]", path.data);
    Json *tree_value = call_on(bl, "interval_tree", genes, "");
    char *tree = to_wire(tree_value);

    /* variant() makes a Variant, which has no wire form (it comes out as
     * {"$opaque": ...}, which cannot be sent back), so its type and change
     * are worked out by a BioLang function defined in the session and called
     * from C. */
    json_free(eval(bl, "fn classify(chrom, pos, ref, alt) {\n"
                       "    let v = variant(chrom, pos, ref, alt)\n"
                       "    let kind = lower(variant_type(v))\n"
                       "    let change = if kind != \"snp\" { \"-\" } else if is_transition(v) { \"transition\" } "
                       "else { \"transversion\" }\n"
                       "    {kind: kind, change: change}\n"
                       "}"));

    text_clear(&path);
    text_string(&path, repo("data/va_variants.tsv"));
    Json *variants = callf(bl, "read_tsv", "[%s]", path.data);
    size_t n = jlen(variants);
    Annotated *rows = calloc(n, sizeof *rows);
    for (size_t i = 0; i < n; i++) {
        Annotated *a = &rows[i];
        snprintf(a->chrom, sizeof a->chrom, "%s", jstr(jcell(variants, i, "chrom")));
        snprintf(a->ref, sizeof a->ref, "%s", jstr(jcell(variants, i, "ref")));
        snprintf(a->alt, sizeof a->alt, "%s", jstr(jcell(variants, i, "alt")));
        a->pos = jint(jcell(variants, i, "pos"));
        Json *hits = callf(bl, "query_overlaps", "[%s, \"%s\", %lld, %lld]", tree, a->chrom, a->pos - 1, a->pos);
        snprintf(a->gene, sizeof a->gene, "%s", jlen(hits) > 0 ? jstr(jcell(hits, 0, "name")) : "intergenic");
        Json *c = callf(bl, "classify", "[\"%s\", %lld, \"%s\", \"%s\"]", a->chrom, a->pos, a->ref, a->alt);
        snprintf(a->kind, sizeof a->kind, "%s", jstr(jget(c, "kind")));
        snprintf(a->change, sizeof a->change, "%s", jstr(jget(c, "change")));
        json_free(hits);
        json_free(c);
    }

    printf("chrom pos ref alt gene type change\n");
    for (size_t i = 0; i < n; i++)
        printf("%s %lld %s %s %s %s %s\n", rows[i].chrom, rows[i].pos, rows[i].ref, rows[i].alt, rows[i].gene,
               rows[i].kind, rows[i].change);

    /* Per gene, genes in sorted order. */
    printf("gene variants snp indel\n");
    const char **names = malloc(n * sizeof *names);
    size_t distinct = 0;
    for (size_t i = 0; i < n; i++) {
        size_t k = 0;
        while (k < distinct && strcmp(names[k], rows[i].gene) != 0) k++;
        if (k == distinct) names[distinct++] = rows[i].gene;
    }
    sort_strings(names, distinct);
    for (size_t k = 0; k < distinct; k++) {
        int variants_in = 0, snp = 0, indel = 0;
        for (size_t i = 0; i < n; i++) {
            if (strcmp(rows[i].gene, names[k]) != 0) continue;
            variants_in++;
            snp += strcmp(rows[i].kind, "snp") == 0;
            indel += strcmp(rows[i].kind, "indel") == 0;
        }
        printf("%s %d %d %d\n", names[k], variants_in, snp, indel);
    }

    int ti = 0, tv = 0;
    for (size_t i = 0; i < n; i++) {
        ti += strcmp(rows[i].change, "transition") == 0;
        tv += strcmp(rows[i].change, "transversion") == 0;
    }
    printf("transitions %d transversions %d ti/tv %.4f\n", ti, tv, (double)ti / tv);

    free(names);
    free(rows);
    free(tree);
    free(path.data);
    json_free(variants);
    json_free(tree_value);
    json_free(genes);
    bl_session_close(bl);
    return 0;
}
