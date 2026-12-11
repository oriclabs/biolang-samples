"""The table verbs on a small gene table with pandas: filter (boolean
indexing), mutate (assign), group_by + summarize (groupby + agg), arrange
(sort_values) and select (column lists). Biopython has no tables; pandas is
the usual Python choice."""

import pandas as pd

genes = pd.DataFrame({
    "gene": ["TP53", "MYC", "EGFR", "KRAS", "BRCA1"],
    "tissue": ["tumor", "normal", "tumor", "normal", "tumor"],
    "count": [120, 45, 300, 80, 15],
    "length_kb": [2.5, 1.5, 4.0, 1.2, 7.1],
})
print(f"rows {len(genes)} columns [{', '.join(genes.columns)}]")

# Boolean indexing keeps rows; assign adds a computed column.
expressed = genes[genes["count"] > 50].assign(per_kb=lambda d: d["count"] / d["length_kb"])
print("filter count > 50, mutate per_kb = count / length_kb")
for r in expressed.itertuples():
    print(f"{r.gene} {r.tissue} {r.count} {r.per_kb:.4f}")

# groupby sorts its keys by default; agg makes one row per tissue.
by_tissue = genes.groupby("tissue", sort=True).agg(
    n_genes=("gene", "size"),
    total_count=("count", "sum"),
    mean_length_kb=("length_kb", "mean"),
).reset_index()
print("group_by tissue, summarize")
for r in by_tissue.itertuples():
    print(f"{r.tissue} {r.n_genes} {r.total_count} {r.mean_length_kb:.4f}")

# sort_values with one ascending flag per column.
print("arrange by tissue, then count descending")
for r in genes.sort_values(["tissue", "count"], ascending=[True, False]).itertuples():
    print(f"{r.tissue} {r.gene} {r.count}")

# A stable sort on one key, then keep two columns.
shortest = genes.sort_values("length_kb", kind="stable")[["gene", "length_kb"]]
print(f"sort_by length_kb, select gene and length_kb: columns [{', '.join(shortest.columns)}]")
for r in shortest.itertuples():
    print(f"{r.gene} {r.length_kb:.1f}")
