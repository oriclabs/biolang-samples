# Differential expression, gene by gene: counts per million, then a Welch
# t-test per gene with Benjamini-Hochberg adjustment (diff_expr).
# log2 fold change = log2((mean treated CPM + 1) / (mean control CPM + 1)).
# The counts are read and normalised with pandas; the DataFrame goes
# straight into bl.diff_expr(), and its result comes back as a DataFrame.

import pandas as pd

import biolang as bl

counts = pd.read_csv("data/de_counts.tsv", sep="\t")
samples = [c for c in counts.columns if c != "gene"]

# Counts per million: each count over its sample's total, times one million.
cpm = counts.copy()
for s in samples:
    cpm[s] = counts[s] / counts[s].sum() * 1000000.0

# Groups: 0 = control, 1 = treated, one label per sample column.
groups = [1 if s.startswith("treat") else 0 for s in samples]
results = bl.diff_expr(cpm, groups).to_pandas().sort_values(["padj", "gene"])

print("gene log2fc pvalue padj")
for r in results.itertuples():
    print(f"{r.gene} {r.log2fc:.4f} {r.pvalue:.3e} {r.padj:.3e}")
hits = results.loc[results["padj"] < 0.05, "gene"].tolist()
print(f"significant at padj < 0.05: {len(hits)} [{', '.join(hits)}]")
