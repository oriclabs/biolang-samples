"""Writes data/va_variants.tsv and data/va_genes.bed for the variant annotation sample.

    python data/make_variant_tables.py

Both files are written out by hand below: a dozen variants and five genes is
small enough to read. Variant positions are 1-based, as in VCF; gene intervals
are 0-based and half-open, as in BED, so a gene with start 1000 and end 2000
covers 1-based positions 1001 to 2000. Several variants sit exactly on a gene's
first or last base, or one base outside it, so a mistake in the coordinate
conversion changes the answer.
"""

from pathlib import Path

GENES = [
    # chrom, start (0-based), end (exclusive), gene
    ("chr1", 1000, 2000, "GENE_A"),
    ("chr1", 5000, 7500, "GENE_B"),
    ("chr2", 300, 900, "GENE_C"),
    ("chr2", 4000, 4400, "GENE_D"),
    ("chr3", 100, 600, "GENE_E"),
]

VARIANTS = [
    # chrom, pos (1-based), ref, alt
    ("chr1", 1000, "A", "G"),  # one base before GENE_A
    ("chr1", 1001, "C", "T"),  # first base of GENE_A
    ("chr1", 1500, "G", "T"),
    ("chr1", 2000, "T", "C"),  # last base of GENE_A
    ("chr1", 2001, "G", "A"),  # one base after GENE_A
    ("chr1", 5100, "AT", "A"),
    ("chr1", 6200, "C", "CAG"),
    ("chr1", 7400, "G", "C"),
    ("chr2", 450, "A", "T"),
    ("chr2", 451, "C", "T"),
    ("chr2", 4200, "G", "A"),
    ("chr2", 9000, "T", "G"),
    ("chr3", 101, "TTA", "T"),
    ("chr3", 350, "A", "G"),
    ("chrX", 500, "C", "A"),
]


def main() -> None:
    here = Path(__file__).parent
    bed = "".join(f"{c}\t{s}\t{e}\t{g}\n" for c, s, e, g in GENES)
    (here / "va_genes.bed").write_text(bed, encoding="ascii", newline="\n")
    rows = ["chrom\tpos\tref\talt"] + [f"{c}\t{p}\t{r}\t{a}" for c, p, r, a in VARIANTS]
    (here / "va_variants.tsv").write_text("\n".join(rows) + "\n", encoding="ascii", newline="\n")
    print(f"wrote {here / 'va_genes.bed'} ({len(GENES)} genes)")
    print(f"wrote {here / 'va_variants.tsv'} ({len(VARIANTS)} variants)")


if __name__ == "__main__":
    main()
