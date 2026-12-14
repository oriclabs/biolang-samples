"""Writes the counts of data/sc_counts.tsv as the files single-cell tools
exchange, and an embedding of 200 made-up cells.

    pip install anndata scipy pandas        # anndata 0.13.2
    python data/make_cell_files.py

data/sc_cells.h5ad                              an AnnData file (singlecell/cell_files)
data/sc_10x/{matrix.mtx,barcodes.tsv,features.tsv}.gz   a Cell Ranger folder (the same)
data/cell_embedding.tsv                         200 cells of four kinds in ten
                                                dimensions (singlecell/clusters)
"""

import gzip
import random
from pathlib import Path

import anndata
import numpy as np
import pandas as pd
from scipy.sparse import csr_matrix

DATA = Path(__file__).resolve().parent
cells = pd.read_csv(DATA / "sc_cells.tsv", sep="\t", index_col="cell")
genes = (DATA / "sc_genes.txt").read_text().split()
counts = pd.read_csv(DATA / "sc_counts.tsv", sep="\t")
rows, columns = cells.index.get_indexer(counts["cell"]), pd.Index(genes).get_indexer(counts["gene"])
matrix = csr_matrix((counts["count"].to_numpy(np.float32), (rows, columns)), shape=(len(cells), len(genes)))

adata = anndata.AnnData(matrix, obs=cells.astype("category"), var=pd.DataFrame(index=genes))
adata.var["mitochondrial"] = [gene.startswith("MT-") for gene in genes]
adata.obs["total"] = np.asarray(matrix.sum(axis=1)).ravel()
adata.write_h5ad(DATA / "sc_cells.h5ad", compression="gzip")

folder = DATA / "sc_10x"
folder.mkdir(exist_ok=True)


def write(name, lines):
    # No time in the header, so that the files are the same on every run.
    with open(folder / name, "wb") as file, gzip.GzipFile("", "wb", mtime=0, fileobj=file) as out:
        out.write(("\n".join(lines) + "\n").encode())


write("barcodes.tsv.gz", cells.index)
write("features.tsv.gz", (f"ID{i + 1:04d}\t{gene}\tGene Expression" for i, gene in enumerate(genes)))
write("matrix.mtx.gz", ["%%MatrixMarket matrix coordinate integer general",
                        f"{len(genes)} {len(cells)} {len(counts)}",
                        *(f"{c + 1} {r + 1} {n}" for r, c, n in zip(rows, columns, counts["count"]))])

rng = random.Random(3)
centres = [[rng.gauss(0, 4) for _ in range(10)] for _ in range(4)]
points = [(kind, [rng.gauss(middle, 1.3) for middle in centres[kind]])
          for kind, n in enumerate([80, 60, 40, 20]) for _ in range(n)]
rng.shuffle(points)
with open(DATA / "cell_embedding.tsv", "w", newline="\n") as out:
    out.write("kind\t" + "\t".join(f"PC{i + 1}" for i in range(10)) + "\n")
    for kind, values in points:
        out.write(f"{kind}\t" + "\t".join(f"{value:.4f}" for value in values) + "\n")
