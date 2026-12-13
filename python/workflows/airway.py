# The airway study (Himes et al. 2014): which genes does the steroid
# dexamethasone switch on or off in human airway smooth muscle cells? Four cell
# lines, each untreated and treated, so the design is ~ cell + dex.
#
# A negative binomial model of the counts (nb_fit), and a linear model of their
# logarithms for each gene (gene_lm_fit). Significant means an adjusted p-value
# below 0.05. The tables are pandas DataFrames on the Python side.

import numpy as np
import pandas as pd

import biolang as bl

counts = pd.read_csv("data/airway_counts.tsv", sep="\t", index_col="gene")
samples = pd.read_csv("data/airway_samples.tsv", sep="\t")
design = bl.model_matrix(samples, "~ cell + dex", {"rows": "sample", "reference": {"dex": "untrt"}})
print(f"genes {len(counts)} samples {len(samples)} reads {counts.to_numpy().sum()}")

# Genes with hardly any reads say nothing.
counts = counts[counts.sum(axis=1) >= 10]
print(f"genes with at least 10 reads {len(counts)}")

# The count model. Its size factors say how deeply each sample was sequenced.
fit = bl.nb_fit(counts.reset_index(), design)
factors = np.array(fit["size_factors"])
print("size factors " + " ".join(f"{f:.4f}" for f in factors))
counted = bl.nb_test(fit, "dextrt")["results"].to_pandas().set_index("gene")

# Logarithms of counts per million: a linear model for each gene, with the
# variances drawn towards a common value. The totals are evened out with the
# size factors: a few busy genes can make up a large part of a plain total.
logcpm = np.log2(counts / (factors * counts.sum().mean()) * 1e6 + 1)
linear = bl.gene_lm_fit(logcpm.reset_index(), design)
print(f"linear model: prior variance {linear['prior_variance']:.4f} "
      f"with {linear['prior_df']:.3f} degrees of freedom")
res = bl.gene_lm_test(linear, "dextrt")["results"].to_pandas().set_index("gene")
hits = res[res["padj"] < 0.05]
print(f"significant {len(hits)}: up {(hits['log2fc'] > 0).sum()} down {(hits['log2fc'] < 0).sum()}")
print("gene log2fc t padj")
for r in res.sort_values("pvalue").head(8).itertuples():
    print(f"{r.Index} {r.log2fc:.4f} {r.stat:.3f} {r.padj:.3e}")

# Genes the paper names as answering to the steroid, by both models.
named = {"DUSP1": "ENSG00000120129", "KLF15": "ENSG00000163884", "PER1": "ENSG00000179094",
         "TSC22D3": "ENSG00000157514", "CRISPLD2": "ENSG00000103196"}
print("gene log2fc by the linear model, by the count model")
for name, gene in named.items():
    print(f"{name} {res.loc[gene, 'log2fc']:.1f} {counted.loc[gene, 'log2fc']:.1f}")
