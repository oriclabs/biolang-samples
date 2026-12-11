"""Differential expression, gene by gene: counts per million, then a Welch
t-test per gene with Benjamini-Hochberg adjustment.
log2 fold change = log2((mean treated CPM + 1) / (mean control CPM + 1))."""

import numpy as np
import pandas as pd
from scipy import stats

counts = pd.read_csv("data/de_counts.tsv", sep="\t", index_col="gene")

# Counts per million: each count over its sample's total, times one million.
cpm = counts / counts.sum(axis=0) * 1e6

treated = [s for s in cpm.columns if s.startswith("treat")]
control = [s for s in cpm.columns if not s.startswith("treat")]
a, b = cpm[control].to_numpy(), cpm[treated].to_numpy()

pvalue = stats.ttest_ind(b, a, axis=1, equal_var=False).pvalue
padj = stats.false_discovery_control(pvalue, method="bh")
log2fc = np.log2((b.mean(axis=1) + 1) / (a.mean(axis=1) + 1))

results = pd.DataFrame(
    {"gene": cpm.index, "log2fc": log2fc, "pvalue": pvalue, "padj": padj}
).sort_values(["padj", "gene"])

print("gene log2fc pvalue padj")
for r in results.itertuples():
    print(f"{r.gene} {r.log2fc:.4f} {r.pvalue:.3e} {r.padj:.3e}")
hits = results.loc[results.padj < 0.05, "gene"].tolist()
print(f"significant at padj < 0.05: {len(hits)} [{', '.join(hits)}]")
