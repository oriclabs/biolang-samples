# Differential expression with a batch in the design: negative binomial models
# of the counts (nb_fit) and moderated linear models of their logarithms
# (gene_lm_fit), both for ~ batch + condition.
#
# The two methods see the same 300 genes; 65 of them were simulated with a
# change. Significant means an adjusted p-value below 0.05. The tables are
# pandas DataFrames on the Python side.

import numpy as np
import pandas as pd

import biolang as bl

counts = pd.read_csv("data/rnaseq_counts.tsv", sep="\t")
samples = pd.read_csv("data/rnaseq_samples.tsv", sep="\t")
design = bl.model_matrix(samples, "~ batch + condition", {"rows": "sample"})
print(f"genes {len(counts)} samples {len(samples)}")


def test(result):
    """A test's table of genes, the smallest p-value first."""
    return result["results"].to_pandas().sort_values("pvalue")


# Counts: size factors, dispersions, and a Wald test of the treatment.
fit = bl.nb_fit(counts, design)
print("size factors " + " ".join(f"{s:.4f}" for s in fit["size_factors"]))
res = test(bl.nb_test(fit, "conditiontreated"))
hits = res[res["padj"] < 0.05]
print(f"negative binomial: up {(hits['log2fc'] > 0).sum()} down {(hits['log2fc'] < 0).sum()}")
print("gene log2fc se")
for r in res.head(8).itertuples():
    print(f"{r.gene} {r.log2fc:.2f} {r.se:.2f}")

# Variance-stabilised counts, on a log2 scale, for plots and clustering.
top = res["gene"].iloc[0]
stable = bl.vst(fit).to_pandas().loc[top]
means = stable.groupby(samples.set_index("sample")["condition"]).mean()
print(f"{top} stabilised: control {means['control']:.1f} treated {means['treated']:.1f}")

# Logarithms of counts per million: a linear model for each gene, with the
# variances drawn towards a common value.
logcpm = counts.set_index("gene")
logcpm = np.log2(logcpm / logcpm.sum() * 1e6 + 1).reset_index()
linear = bl.gene_lm_fit(logcpm, design)
print(f"linear model: prior variance {linear['prior_variance']:.4f} "
      f"with {linear['prior_df']:.3f} degrees of freedom")
moderated = test(bl.gene_lm_test(linear, "conditiontreated"))
found = moderated[moderated["padj"] < 0.05]
print(f"significant {len(found)}, also by the count model {found['gene'].isin(hits['gene']).sum()}")
print("gene log2fc t padj")
for r in moderated.head(5).itertuples():
    print(f"{r.gene} {r.log2fc:.4f} {r.stat:.3f} {r.padj:.3e}")
batch = test(bl.gene_lm_test(linear, "batchb"))
print(f"genes that differ between the batches {(batch['padj'] < 0.05).sum()}")
