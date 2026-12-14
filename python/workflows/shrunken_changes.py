# Two steps of an RNA-seq analysis that decide what the list of genes looks
# like: how the samples are made comparable, and how far the changes of genes
# with few reads are pulled towards zero.

import pandas as pd

import biolang as bl

counts = pd.read_csv("data/rnaseq_counts.tsv", sep="\t")
samples = pd.read_csv("data/rnaseq_samples.tsv", sep="\t")

# Trimmed means of M values (Robinson & Oshlack 2010).
print("tmm", " ".join(f"{f:.4f}" for f in bl.tmm_factors(counts)["factors"]))

# A model of the counts, and its changes with and without shrinking (Love et al. 2014).
design = bl.model_matrix(samples, "~ batch + condition", {"rows": "sample"})
fit = bl.nb_fit(counts, design)
shrunken = bl.nb_shrink(fit, "conditiontreated", {"prior": "normal"})["results"].to_dicts()
for row in shrunken[:6]:
    print(f"{row['gene']} log2 change {row['unshrunk']:.2f}, shrunken {row['log2fc']:.2f}")
