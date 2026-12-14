# The same counts as two kinds of file: a folder that 10x Genomics' Cell Ranger
# writes, and an .h5ad file of AnnData, with what is known about each cell.

import biolang as bl

tenx = bl.read_10x("data/sc_10x")  # a dict; its matrix has one list per cell
print(f"10x folder: {tenx['n_cells']} cells, {tenx['n_genes']} genes")
for barcode, counts in list(zip(tenx["barcodes"], tenx["matrix"]))[:3]:
    print(f"{barcode} {sum(counts):.0f} counts of {sum(n > 0 for n in counts)} genes")

h5ad = bl.read_h5ad("data/sc_cells.h5ad")  # here the matrix is sparse: only counts that are not 0
matrix = h5ad["matrix"]
print(f"h5ad file: {h5ad['n_cells']} cells, {h5ad['n_genes']} genes, {bl.nnz(matrix)} counts that are not 0")
totals = bl.sparse_row_sums(matrix)
for cell, total in list(zip(h5ad["obs"].to_dicts(), totals))[:3]:
    print(f"{cell['barcode']} sample {cell['sample']} group {cell['group']} {total:.0f} counts")
print("mitochondrial", " ".join(g["gene"] for g in h5ad["var"].to_dicts() if g["mitochondrial"]))

dense = bl.to_dense(matrix)
same = all(bl.row(dense, i) == tenx["matrix"][i] for i in range(h5ad["n_cells"]))
print(f"the same counts in both: {str(same).lower()}")
