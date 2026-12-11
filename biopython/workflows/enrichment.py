"""Over-representation analysis: is each gene set over-represented in the
query genes, against a background of every gene that could have been picked?
p = P(X >= overlap) for X hypergeometric (upper tail, overlap included:
hypergeom.sf(overlap - 1, ...)), then Benjamini-Hochberg across all sets,
those with no overlap included."""

from pathlib import Path

from scipy import stats

background = Path("data/ora_background.txt").read_text().split()
query = set(Path("data/ora_query.txt").read_text().split())
sets = {}
for line in Path("data/ora_sets.gmt").read_text().splitlines():
    name, _description, *genes = line.split("\t")
    sets[name] = genes

rows = []
for term, genes in sets.items():
    overlap = len(query.intersection(genes))
    # sf(k - 1) = P(X > k - 1) = P(X >= k); arguments: population, successes, draws.
    p = stats.hypergeom.sf(overlap - 1, len(background), len(genes), len(query))
    rows.append([term, len(genes), overlap, p])

padj = stats.false_discovery_control([r[3] for r in rows], method="bh")
results = sorted(zip(rows, padj), key=lambda x: (x[1], x[0][0]))

print(f"background {len(background)} query {len(query)} sets {len(sets)}")
print("term size overlap pvalue padj")
for (term, size, overlap, p), q in results:
    print(f"{term} {size} {overlap} {p:.3e} {q:.3e}")
