"""Annotate variants with the gene they fall in, their type, and for SNPs
whether they are transitions or transversions; then count per gene.
Variant positions are 1-based (VCF); gene intervals are 0-based, half-open
(BED), so the variant at POS is inside a gene when start < POS <= end.
Only the POS base is looked up, also for indels."""

import pandas as pd

genes = pd.read_csv("data/va_genes.bed", sep="\t", header=None, names=["chrom", "start", "end", "name"])
variants = pd.read_csv("data/va_variants.tsv", sep="\t")

TRANSITIONS = {("A", "G"), ("G", "A"), ("C", "T"), ("T", "C")}


def gene_at(chrom: str, pos: int) -> str:
    hit = genes[(genes.chrom == chrom) & (genes.start < pos) & (pos <= genes.end)]
    return hit.name.iloc[0] if len(hit) else "intergenic"


def kind_of(ref: str, alt: str) -> str:
    if len(ref) == 1 and len(alt) == 1:
        return "snp"
    return "indel" if len(ref) != len(alt) else "mnp"


variants["gene"] = [gene_at(c, p) for c, p in zip(variants.chrom, variants.pos)]
variants["kind"] = [kind_of(r, a) for r, a in zip(variants.ref, variants.alt)]
variants["change"] = [
    "-" if k != "snp" else "transition" if (r, a) in TRANSITIONS else "transversion"
    for r, a, k in zip(variants.ref, variants.alt, variants.kind)
]

print("chrom pos ref alt gene type change")
for v in variants.itertuples():
    print(f"{v.chrom} {v.pos} {v.ref} {v.alt} {v.gene} {v.kind} {v.change}")

print("gene variants snp indel")
for gene, rows in sorted(variants.groupby("gene")):
    print(f"{gene} {len(rows)} {(rows.kind == 'snp').sum()} {(rows.kind == 'indel').sum()}")

ti = (variants.change == "transition").sum()
tv = (variants.change == "transversion").sum()
print(f"transitions {ti} transversions {tv} ti/tv {ti / tv:.4f}")
