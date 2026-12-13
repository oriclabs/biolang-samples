"""Writes data/steroid_results.csv: the result of workflows/steroid_genes for
every gene, with the gene's symbol in place of its Ensembl number. And
data/steroid_levels.csv: how active the 20 genes with the smallest adjusted
p-values are in each sample, as log2(counts per million + 1).

    python data/make_steroid_results.py hgnc_complete_set.txt

The argument is the gene table of the HGNC, https://www.genenames.org/download/.
Genes without a symbol are left out. data/reactome.gmt is ReactomePathways.gmt
of Reactome version 98, https://reactome.org/download-data, unchanged.
"""

import csv
import sys
from pathlib import Path

import numpy as np
import pandas as pd

import biolang as bl

here = Path(__file__).parent
samples = bl.read_tsv(str(here / "airway_samples.tsv"))
counts = bl.filter_low_counts(bl.read_tsv(str(here / "airway_counts.tsv")), 10, 4).to_pandas().set_index("gene")
size = pd.Series(bl.size_factors(counts.reset_index()), counts.columns) * counts.sum().mean()
logs = np.log2(counts / size * 1e6 + 1).reset_index()
design = bl.model_matrix(samples, "~ cell + dex", {"rows": "sample", "reference": {"dex": "untrt"}})
results = bl.gene_lm_test(bl.gene_lm_fit(logs, design), "dextrt")["results"].to_dicts()

with open(sys.argv[1], encoding="utf-8") as handle:
    symbols = {r["ensembl_gene_id"]: r["symbol"] for r in csv.DictReader(handle, delimiter="\t")}
seen = set()
with open(here / "steroid_results.csv", "w", encoding="ascii", newline="\n") as out:
    out.write("gene,log2fc,padj\n")
    for r in results:
        symbol = symbols.get(r["gene"])
        if symbol and symbol not in seen:
            seen.add(symbol)
            out.write(f"{symbol},{r['log2fc']:.4f},{r['padj']:.4g}\n")
print(f"wrote {len(seen)} genes")

first = sorted((r for r in results if r["gene"] in symbols), key=lambda r: r["padj"])[:20]
people = dict(zip(dict.fromkeys(samples.to_pandas()["cell"]), range(1, 5)))
names = {r["sample"]: f"{'treated' if r['dex'] == 'trt' else 'untreated'}_{people[r['cell']]}" for r in samples.to_dicts()}
levels = logs.set_index("gene").loc[[r["gene"] for r in first]].rename(index=symbols, columns=names)
levels[[f"{kind}_{i}" for kind in ("untreated", "treated") for i in range(1, 5)]].round(3).to_csv(here / "steroid_levels.csv", lineterminator="\n")
print(f"wrote {len(levels)} genes with their levels")
