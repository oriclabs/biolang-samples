"""Joins, reshaping and missing values with pandas: merge for joins, pivot
and melt for wide and long forms, isna / dropna / fillna for missing values.
Expression is in long form with one value missing (NaN) and one row absent.
Missing values print as NA."""

import pandas as pd

expr = pd.DataFrame({
    "gene": ["TP53", "TP53", "MYC", "MYC", "EGFR"],
    "sample": ["S1", "S2", "S1", "S2", "S1"],
    "tpm": [12.5, None, 30.1, 28.4, 7.2],
})
annotation = pd.DataFrame({"gene": ["TP53", "MYC", "KRAS"], "chrom": ["chr17", "chr8", "chr12"]})


def na(x):
    return "NA" if pd.isna(x) else str(x)


def na1(x):
    return "NA" if pd.isna(x) else f"{x:.1f}"


print("inner_join on gene")
for r in expr.merge(annotation, on="gene", how="inner").sort_values(["gene", "sample"]).itertuples():
    print(f"{r.gene} {r.sample} {na1(r.tpm)} {r.chrom}")
print("left_join on gene")
for r in expr.merge(annotation, on="gene", how="left").sort_values(["gene", "sample"]).itertuples():
    print(f"{r.gene} {r.sample} {na1(r.tpm)} {na(r.chrom)}")
# pandas has no anti join; keep the rows whose key is not in the other table.
print("anti_join: annotated genes with no expression rows")
for r in annotation[~annotation["gene"].isin(expr["gene"])].itertuples():
    print(f"{r.gene} {r.chrom}")

# Long to wide: one column per sample. EGFR has no S2 row, so it gets NaN.
wide = expr.pivot(index="gene", columns="sample", values="tpm").reset_index()
wide.columns.name = None
wide = wide.sort_values("gene")
print(f"pivot_wider sample/tpm: columns [{', '.join(wide.columns)}]")
for r in wide.itertuples():
    print(f"{r.gene} {na1(r.S1)} {na1(r.S2)}")

# Wide back to long: every gene now has a row for every sample.
long = wide.melt(id_vars="gene", value_vars=["S1", "S2"], var_name="sample", value_name="tpm")
long = long.sort_values(["gene", "sample"])
print(f"pivot_longer S1, S2: rows {len(long)}")
for r in long.itertuples():
    print(f"{r.gene} {r.sample} {na1(r.tpm)}")

n_missing = int(long["tpm"].isna().sum())
print(f"missing tpm {n_missing} of {len(long)}")
print(f"mean tpm without missing {long['tpm'].mean():.4f}")  # pandas skips NaN
print(f"drop_null rows {len(long.dropna())}")
filled = long.fillna(0.0)
print(f"fill_null 0: sum tpm {filled['tpm'].sum():.4f} missing {int(filled['tpm'].isna().sum())}")

print(f"distinct genes {len(expr.drop_duplicates('gene'))}")
print("rows per gene")
for gene, n in expr["gene"].value_counts().sort_index().items():
    print(f"{gene} {n}")
