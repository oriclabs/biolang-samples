# Single-cell quality control and normalisation on a small count matrix:
# per-cell and per-gene QC metrics, filtering, normalize_total + log1p,
# highly variable genes (Seurat's vst) and a pseudobulk by group and sample.
# The inputs are read with pandas; the non-zero (cell, gene, count) entries
# become a BioLang sparse matrix, cells x genes. A sparse matrix has no
# Python form: it stays a bl.Value, which the per-builtin functions take
# back. QC tables and pseudobulk come back as bl.Table (.to_dicts()).
#
# Filters: cells with total counts >= 100 and percent mitochondrial < 15
# (both from the QC on all cells), then genes detected in >= 3 of the kept
# cells.

import pandas as pd

import biolang as bl

with open("data/sc_genes.txt", encoding="utf-8") as f:
    genes = f.read().splitlines()
cells = pd.read_csv("data/sc_cells.tsv", sep="\t")
cell_names = cells["cell"].tolist()
cell_index = {name: i for i, name in enumerate(cell_names)}
gene_index = {name: j for j, name in enumerate(genes)}
entries = [{"row": cell_index[c], "col": gene_index[g], "val": int(n)}
           for c, g, n in pd.read_csv("data/sc_counts.tsv", sep="\t").itertuples(index=False)]
counts = bl.sparse_matrix(len(cell_names), len(genes), entries)


def fmt_list(values):
    return "[" + ", ".join(str(v) for v in values) + "]"


# The sparse matrix itself.
n_cells, n_genes = len(cell_names), len(genes)
nonzero = bl.nnz(counts)
total = sum(bl.sparse_row_sums(counts))
print(f"cells {n_cells} genes {n_genes} nonzero {nonzero} density {nonzero / (n_cells * n_genes):.4f} total {int(total)}")
first_row = bl.row(bl.to_dense(counts), 0)
print(f"dense {cell_names[0]} {fmt_list(int(v) for v in first_row)}")

# Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one row per
# cell / gene, in matrix order; sparse_col_sums gives each gene's total.
cqc = bl.cell_qc(counts, genes, "MT-").to_dicts()
print("cell qc: cell total genes pct_mt")
for r in cqc:
    print(f"{cell_names[r['cell_idx']]} {int(r['total_counts'])} {r['n_genes']} {r['pct_mito']:.4f}")
gqc = bl.gene_qc(counts, genes).to_dicts()
gene_totals = bl.sparse_col_sums(counts)
print("gene qc: gene total cells mean pct_dropout")
for r in gqc:
    j = r["gene_idx"]
    print(f"{genes[j]} {int(gene_totals[j])} {r['n_cells']} {r['mean_expression']:.4f} {r['pct_dropout']:.4f}")

# Filtering: cells first, then genes counted in the kept cells.
keep_cells = [r["cell_idx"] for r in cqc if r["total_counts"] >= 100 and r["pct_mito"] < 15]
by_cell = bl.select_rows(counts, keep_cells)
keep_genes = [r["gene_idx"] for r in bl.gene_qc(by_cell).to_dicts() if r["n_cells"] >= 3]
kept = bl.select_cols(by_cell, keep_genes)
kept_cells = [cell_names[i] for i in keep_cells]
kept_genes = [genes[j] for j in keep_genes]
removed_cells = [name for i, name in enumerate(cell_names) if i not in keep_cells]
removed_genes = [name for j, name in enumerate(genes) if j not in keep_genes]
print(f"filter cells kept {len(keep_cells)} of {n_cells} removed {fmt_list(removed_cells)}")
print(f"filter genes kept {len(keep_genes)} of {n_genes} removed {fmt_list(removed_genes)}")
print(f"filtered nonzero {bl.nnz(kept)}")

# normalize_total to 10,000 per cell, then natural log1p.
normed = bl.normalize_total(kept, 10000.0)
sums = bl.sparse_row_sums(normed)
print(f"normalized row sums min {min(sums):.4f} max {max(sums):.4f}")
logged = bl.log1p_transform(normed)
print("log1p mean per gene")
for gene, s in zip(kept_genes, bl.sparse_col_sums(logged)):
    print(f"{gene} {s / len(kept_cells):.4f}")

# Highly variable genes, Seurat's vst on the filtered raw counts. The
# selected set is printed sorted by name.
hvg = sorted(kept_genes[j] for j in bl.highly_variable_genes(kept, 10, "vst"))
print(f"hvg top 10 {fmt_list(hvg)}")

# Pseudobulk: summed raw counts per group and sample. pseudobulk_aggregate
# returns genes x groups, columns named group__sample in sorted order.
groups = [cells["group"][i] for i in keep_cells]
samples = [cells["sample"][i] for i in keep_cells]
pb = bl.pseudobulk_aggregate(kept, groups, samples)
labels = bl.colnames(pb)
print("pseudobulk gene " + " ".join(label.replace("__", "/") for label in labels))
for gene, r in zip(kept_genes, pb.to_dicts()):
    print(gene + " " + " ".join(str(int(r[label])) for label in labels))
