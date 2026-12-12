# The table verbs on a small gene table: filter, mutate, group_by +
# summarize, arrange / sort_by and select. The table starts as a pandas
# DataFrame, which a BioLang verb takes as it is; arrange and select give a
# table back, and .to_pandas() makes it a DataFrame again. filter, mutate and
# summarize take a BioLang function, which a Python function is not, so those
# steps are pandas here; the same verbs as one BioLang pipeline are in
# core/biolang_code.

import pandas as pd

import biolang as bl

genes = pd.DataFrame({
    "gene": ["TP53", "MYC", "EGFR", "KRAS", "BRCA1"],
    "tissue": ["tumor", "normal", "tumor", "normal", "tumor"],
    "count": [120, 45, 300, 80, 15],
    "length_kb": [2.5, 1.5, 4.0, 1.2, 7.1],
})
print(f"rows {bl.nrow(genes)} columns [{', '.join(bl.colnames(genes))}]")

# filter and mutate: the genes with count > 50, and a computed column.
expressed = genes[genes["count"] > 50].copy()
expressed["per_kb"] = expressed["count"] / expressed["length_kb"]
print("filter count > 50, mutate per_kb = count / length_kb")
for r in expressed.itertuples():
    print(f"{r.gene} {r.tissue} {r.count} {r.per_kb:.4f}")

# group_by gives a dict from tissue to that tissue's rows; one line per group
# is the summarize step.
print("group_by tissue, summarize")
groups = bl.group_by(genes, "tissue")
for tissue in sorted(groups):
    rows = groups[tissue]
    print(f"{tissue} {bl.nrow(rows)} {bl.sum(bl.col(rows, 'count'))} {bl.mean(bl.col(rows, 'length_kb')):.4f}")

# arrange sorts by columns; a leading - sorts that column descending.
print("arrange by tissue, then count descending")
for r in bl.arrange(genes, "tissue", "-count").to_pandas().itertuples():
    print(f"{r.tissue} {r.gene} {r.count}")

# Sorting by one column is arrange again; select keeps columns.
shortest = bl.select(bl.arrange(genes, "length_kb"), "gene", "length_kb").to_pandas()
print(f"sort_by length_kb, select gene and length_kb: columns [{', '.join(shortest.columns)}]")
for r in shortest.itertuples():
    print(f"{r.gene} {r.length_kb:.1f}")
