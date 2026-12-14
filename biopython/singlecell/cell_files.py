# The same counts as two kinds of file: a folder that 10x Genomics' Cell Ranger
# writes, and an .h5ad file of AnnData, with what is known about each cell.
# With Scanpy and AnnData.
import warnings

import anndata
import scanpy

warnings.filterwarnings("ignore")
tenx = scanpy.read_10x_mtx("data/sc_10x")
print(f"10x folder: {tenx.n_obs} cells, {tenx.n_vars} genes")
for name in tenx.obs_names[:3]:
    counts = tenx[name].X
    print(f"{name} {counts.sum():.0f} counts of {counts.nnz} genes")

h5ad = anndata.read_h5ad("data/sc_cells.h5ad")
print(f"h5ad file: {h5ad.n_obs} cells, {h5ad.n_vars} genes, {h5ad.X.nnz} counts that are not 0")
for name, cell in h5ad.obs[:3].iterrows():
    print(f"{name} sample {cell['sample']} group {cell['group']} {h5ad[name].X.sum():.0f} counts")
print("mitochondrial", " ".join(h5ad.var_names[h5ad.var["mitochondrial"]]))
print(f"the same counts in both: {str((h5ad.X != tenx.X).nnz == 0).lower()}")
