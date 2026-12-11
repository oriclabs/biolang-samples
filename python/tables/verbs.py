# The table verbs on a small gene table: filter, mutate, group_by +
# summarize, arrange / sort_by and select. The table starts as a pandas
# DataFrame. Verbs that take a lambda run as a BioLang pipeline in a session
# (the DataFrame is set as a session variable); the others are per-builtin
# calls that take the DataFrame directly. Results come back with
# .to_pandas().

import pandas as pd

import biolang as bl

genes = pd.DataFrame({
    "gene": ["TP53", "MYC", "EGFR", "KRAS", "BRCA1"],
    "tissue": ["tumor", "normal", "tumor", "normal", "tumor"],
    "count": [120, 45, 300, 80, 15],
    "length_kb": [2.5, 1.5, 4.0, 1.2, 7.1],
})
print(f"rows {bl.nrow(genes)} columns [{', '.join(bl.colnames(genes))}]")

with bl.Session() as s:
    s["genes"] = genes  # a pandas DataFrame becomes a BioLang Table

    # filter keeps the rows the lambda accepts; mutate adds a computed column.
    expressed = s.eval("""
        genes
            |> filter(|r| r.count > 50)
            |> mutate("per_kb", |r| r.count / r.length_kb)
    """).to_pandas()

    # group_by makes one group per tissue; summarize turns each into one row.
    # Groups come back keyed by tissue, so they are sorted before printing.
    by_tissue = s.eval("""
        genes
            |> group_by("tissue")
            |> summarize(|tissue, rows| {
                tissue: tissue,
                n_genes: nrow(rows),
                total_count: sum(col(rows, "count")),
                mean_length_kb: mean(col(rows, "length_kb")),
            })
            |> arrange("tissue")
    """).to_pandas()

    # sort_by sorts by a key computed from each row; select keeps columns.
    shortest = s.eval('genes |> sort_by(|r| r.length_kb) |> select("gene", "length_kb")').to_pandas()

print("filter count > 50, mutate per_kb = count / length_kb")
for r in expressed.itertuples():
    print(f"{r.gene} {r.tissue} {r.count} {r.per_kb:.4f}")

print("group_by tissue, summarize")
for r in by_tissue.itertuples():
    print(f"{r.tissue} {r.n_genes} {r.total_count} {r.mean_length_kb:.4f}")

# arrange sorts by columns; a leading - sorts that column descending.
print("arrange by tissue, then count descending")
for r in bl.arrange(genes, "tissue", "-count").to_pandas().itertuples():
    print(f"{r.tissue} {r.gene} {r.count}")

print(f"sort_by length_kb, select gene and length_kb: columns [{', '.join(shortest.columns)}]")
for r in shortest.itertuples():
    print(f"{r.gene} {r.length_kb:.1f}")
