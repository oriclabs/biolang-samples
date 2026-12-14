# Which gene sets sit at the top or at the bottom of a ranking? Gene set
# enrichment analysis (Subramanian et al. 2005) of 400 genes and five sets.

import pandas as pd

import biolang as bl

ranking = pd.read_csv("data/gene_ranking.tsv", sep="\t")  # columns gene and score
sets = bl.read_gmt("data/ranking_sets.gmt")  # a dict: the genes of each set

results = bl.gsea(ranking, sets).to_dicts()
for row in sorted(results, key=lambda row: row["term"]):
    edge = row["leading_edge"].split(",")
    # The p-value comes from shuffled scores, so it is not the same to the last
    # digit everywhere; on which side of 0.05 it is does not change.
    verdict = "enriched" if row["p_value"] < 0.05 else "not enriched"
    print(f"{row['term']} score {row['es']:.4f}, leading edge {len(edge)}, {verdict}")
