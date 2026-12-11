# Over-representation analysis: is each gene set over-represented in the
# query genes, against a background of every gene that could have been picked?
# p = P(X >= overlap) for X hypergeometric (upper tail, overlap included),
# then Benjamini-Hochberg across all sets, those with no overlap included.
# The gene lists and the GMT gene sets are read in Python; the sets go to
# bl.enrich() as a dict of term -> list of genes.

from pathlib import Path

import biolang as bl

background = Path("data/ora_background.txt").read_text().split()
query = Path("data/ora_query.txt").read_text().split()

# GMT: one set per line, tab-separated: name, description, genes...
sets = {}
for line in Path("data/ora_sets.gmt").read_text().splitlines():
    name, _description, *genes = line.split("\t")
    sets[name] = genes

results = bl.enrich(query, sets, len(background)).to_dicts()
results.sort(key=lambda r: (r["fdr"], r["term"]))

print(f"background {len(background)} query {len(query)} sets {len(sets)}")
print("term size overlap pvalue padj")
for r in results:
    print(f"{r['term']} {len(sets[r['term']])} {r['overlap']} {r['p_value']:.3e} {r['fdr']:.3e}")
