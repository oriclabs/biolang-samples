# Joins, reshaping and missing values on two small pandas DataFrames:
# expression in long form (one row per gene and sample, one value missing,
# one row absent) and a gene annotation. Each DataFrame goes straight into
# a per-builtin call; a missing pandas value (None, NaN) becomes BioLang's
# nil, and comes back as a pandas missing value. Missing values print as NA.

import pandas as pd

import biolang as bl

expr = pd.DataFrame({
    "gene": ["TP53", "TP53", "MYC", "MYC", "EGFR"],
    "sample": ["S1", "S2", "S1", "S2", "S1"],
    "tpm": [12.5, None, 30.1, 28.4, 7.2],
})
annotation = pd.DataFrame({
    "gene": ["TP53", "MYC", "KRAS"],
    "chrom": ["chr17", "chr8", "chr12"],
})


def na(x):
    return "NA" if pd.isna(x) else f"{x}"


def na1(x):
    return "NA" if pd.isna(x) else f"{x:.1f}"


# Joins match rows on the key column; sort the result to print it.
print("inner_join on gene")
for r in bl.arrange(bl.inner_join(expr, annotation, "gene"), "gene", "sample").to_pandas().itertuples():
    print(f"{r.gene} {r.sample} {na1(r.tpm)} {r.chrom}")
print("left_join on gene")
for r in bl.arrange(bl.left_join(expr, annotation, "gene"), "gene", "sample").to_pandas().itertuples():
    print(f"{r.gene} {r.sample} {na1(r.tpm)} {na(r.chrom)}")
print("anti_join: annotated genes with no expression rows")
for r in bl.anti_join(annotation, expr, "gene").to_pandas().itertuples():
    print(f"{r.gene} {r.chrom}")

# Long to wide: one column per sample. EGFR has no S2 row, so it gets NA.
wide = bl.arrange(bl.pivot_wider(expr, "sample", "tpm"), "gene")
print(f"pivot_wider sample/tpm: columns [{', '.join(bl.colnames(wide))}]")
for r in wide.to_pandas().itertuples():
    print(f"{r.gene} {na1(r.S1)} {na1(r.S2)}")

# Wide back to long: every gene now has a row for every sample.
long = bl.arrange(bl.pivot_longer(wide, ["S1", "S2"], "sample", "tpm"), "gene", "sample")
print(f"pivot_longer S1, S2: rows {bl.nrow(long)}")
long_df = long.to_pandas()
for r in long_df.itertuples():
    print(f"{r.gene} {r.sample} {na1(r.tpm)}")

# Missing values: count them, drop the rows that have them, or fill them.
print(f"missing tpm {int(long_df['tpm'].isna().sum())} of {bl.nrow(long)}")
print(f"mean tpm without missing {bl.col_mean(long, 'tpm'):.4f}")
print(f"drop_null rows {bl.nrow(bl.drop_null(long))}")
filled = bl.fill_null(long, 0.0).to_pandas()
print(f"fill_null 0: sum tpm {filled['tpm'].sum():.4f} missing {int(filled['tpm'].isna().sum())}")

# distinct keeps the first row of each gene; count_by counts rows per gene
# as a list of {key, count} dicts, most frequent first.
print(f"distinct genes {bl.nrow(bl.distinct(expr, 'gene'))}")
print("rows per gene")
for r in sorted(bl.count_by(expr, "gene"), key=lambda r: r["key"]):
    print(f"{r['key']} {r['count']}")
