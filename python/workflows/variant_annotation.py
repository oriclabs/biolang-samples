# Annotate variants with the gene they fall in, their type, and for SNPs
# whether they are transitions or transversions; then count per gene.
# Variant positions are 1-based (VCF); gene intervals are 0-based, half-open
# (BED), so the variant at POS covers the BED interval [POS - 1, POS).
# Only the POS base is looked up, also for indels.
#
# The variants are read with pandas; each row becomes a BioLang Variant with
# bl.variant() (an opaque bl.Value that the variant builtins take), and the
# gene comes from a BioLang interval tree built from the BED file.

from collections import Counter

import pandas as pd

import biolang as bl

tree = bl.interval_tree(bl.read_bed("data/va_genes.bed"))
variants = pd.read_csv("data/va_variants.tsv", sep="\t")

annotated = []
for r in variants.itertuples():
    v = bl.variant(r.chrom, r.pos, r.ref, r.alt)
    hits = bl.query_overlaps(tree, r.chrom, r.pos - 1, r.pos)  # a bl.Table
    gene = bl.col(hits, "name")[0] if bl.nrow(hits) > 0 else "intergenic"
    kind = bl.variant_type(v).lower()
    if kind != "snp":
        change = "-"
    elif bl.is_transition(v):
        change = "transition"
    else:
        change = "transversion"
    annotated.append({"chrom": r.chrom, "pos": r.pos, "ref": r.ref, "alt": r.alt,
                      "gene": gene, "kind": kind, "change": change})

print("chrom pos ref alt gene type change")
for a in annotated:
    print(f"{a['chrom']} {a['pos']} {a['ref']} {a['alt']} {a['gene']} {a['kind']} {a['change']}")

print("gene variants snp indel")
per_gene = pd.DataFrame(annotated).groupby("gene")["kind"]
for gene, kinds in sorted(per_gene):
    print(f"{gene} {len(kinds)} {(kinds == 'snp').sum()} {(kinds == 'indel').sum()}")

changes = Counter(a["change"] for a in annotated)
ti, tv = changes["transition"], changes["transversion"]
print(f"transitions {ti} transversions {tv} ti/tv {ti / tv:.4f}")
