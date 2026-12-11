"""Single-cell quality control and normalisation on a small count matrix,
with scanpy: per-cell and per-gene QC metrics, filtering, normalize_total +
log1p, highly variable genes (Seurat v3 / vst) and a pseudobulk by group and
sample. The matrix is read as non-zero (cell, gene, count) entries into a
sparse matrix, cells x genes.

Filters: cells with total counts >= 100 and percent mitochondrial < 15 (both
from the QC on all cells), then genes detected in >= 3 of the kept cells.
"""

import warnings
from pathlib import Path

import anndata as ad
import numpy as np
import pandas as pd
import scanpy as sc
from scipy import sparse

warnings.filterwarnings("ignore")

genes = Path("data/sc_genes.txt").read_text().split()
cells = pd.read_csv("data/sc_cells.tsv", sep="\t", dtype=str).set_index("cell")
entries = pd.read_csv("data/sc_counts.tsv", sep="\t")
rows = cells.index.get_indexer(entries["cell"])
cols = pd.Index(genes).get_indexer(entries["gene"])
counts = sparse.csr_matrix(
    (entries["count"].to_numpy(dtype=float), (rows, cols)), shape=(len(cells), len(genes))
)
adata = ad.AnnData(X=counts, obs=cells.copy(), var=pd.DataFrame(index=genes))


def fmt_list(values) -> str:
    return "[" + ", ".join(values) + "]"


# The sparse matrix itself.
nnz = adata.X.nnz
density = nnz / (adata.n_obs * adata.n_vars)
total = int(adata.X.sum())
print(f"cells {adata.n_obs} genes {adata.n_vars} nonzero {nnz} density {density:.4f} total {total}")
first = adata.X[0].toarray().ravel()
print(f"dense {adata.obs_names[0]} {fmt_list(str(int(v)) for v in first)}")

# Per-cell and per-gene QC on all cells.
adata.var["mt"] = adata.var_names.str.startswith("MT-")
sc.pp.calculate_qc_metrics(adata, qc_vars=["mt"], percent_top=None, log1p=False, inplace=True)
print("cell qc: cell total genes pct_mt")
for cell, row in adata.obs.iterrows():
    print(f"{cell} {int(row.total_counts)} {int(row.n_genes_by_counts)} {row.pct_counts_mt:.4f}")
print("gene qc: gene total cells mean pct_dropout")
for gene, row in adata.var.iterrows():
    print(f"{gene} {int(row.total_counts)} {int(row.n_cells_by_counts)} {row.mean_counts:.4f} {row.pct_dropout_by_counts:.4f}")

# Filtering.
keep = (adata.obs["total_counts"] >= 100) & (adata.obs["pct_counts_mt"] < 15)
kept = adata[keep.to_numpy()].copy()
n_before = kept.n_vars
sc.pp.filter_genes(kept, min_cells=3)
removed_cells = [c for c in adata.obs_names if c not in set(kept.obs_names)]
removed_genes = [g for g in adata.var_names if g not in set(kept.var_names)]
print(f"filter cells kept {kept.n_obs} of {adata.n_obs} removed {fmt_list(removed_cells)}")
print(f"filter genes kept {kept.n_vars} of {n_before} removed {fmt_list(removed_genes)}")
print(f"filtered nonzero {kept.X.nnz}")

# normalize_total to 10,000 per cell, then natural log1p.
kept.layers["counts"] = kept.X.copy()
sc.pp.normalize_total(kept, target_sum=1e4)
sums = np.asarray(kept.X.sum(axis=1)).ravel()
print(f"normalized row sums min {sums.min():.4f} max {sums.max():.4f}")
sc.pp.log1p(kept)
log_means = np.asarray(kept.X.mean(axis=0)).ravel()
print("log1p mean per gene")
for gene, value in zip(kept.var_names, log_means):
    print(f"{gene} {value:.4f}")

# Highly variable genes, Seurat v3 (vst) on the filtered raw counts.
sc.pp.highly_variable_genes(kept, flavor="seurat_v3", n_top_genes=10, layer="counts")
# The selected set is printed sorted by name: within it, several pairs of genes
# score within 0.5% of each other, too close to rank stably across loess fits.
top = sorted(kept.var_names[kept.var["highly_variable"].to_numpy()])
print(f"hvg top 10 {fmt_list(top)}")

# Pseudobulk: summed raw counts per group and sample.
raw = ad.AnnData(X=kept.layers["counts"], obs=kept.obs[["group", "sample"]].copy(), var=pd.DataFrame(index=kept.var_names))
pb = sc.get.aggregate(raw, by=["group", "sample"], func="sum")
order = sorted(range(pb.n_obs), key=lambda i: (pb.obs["group"].iloc[i], pb.obs["sample"].iloc[i]))
labels = [f"{pb.obs['group'].iloc[i]}/{pb.obs['sample'].iloc[i]}" for i in order]
sums = pb.layers["sum"]
sums = sums.toarray() if sparse.issparse(sums) else np.asarray(sums)
print("pseudobulk gene " + " ".join(labels))
for j, gene in enumerate(pb.var_names):
    print(gene + " " + " ".join(str(int(sums[i, j])) for i in order))
