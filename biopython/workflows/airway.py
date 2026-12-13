"""The airway study (Himes et al. 2014): which genes does the steroid
dexamethasone switch on or off in human airway smooth muscle cells? Four cell
lines, each untreated and treated, so the design is ~ cell + dex.

Biopython has no such models, so this is pandas, SciPy and statsmodels: the
linear model with moderated variances is written out from Smyth (2004), and the
count model is statsmodels' negative binomial regression. Significant means an
adjusted p-value below 0.05."""

import numpy as np
import pandas as pd
from scipy import optimize, special, stats
from statsmodels.discrete.discrete_model import NegativeBinomial

counts = pd.read_csv("data/airway_counts.tsv", sep="\t", index_col="gene")
samples = pd.read_csv("data/airway_samples.tsv", sep="\t", index_col="sample")
print(f"genes {len(counts)} samples {len(samples)} reads {counts.to_numpy().sum()}")

# Genes with hardly any reads say nothing.
counts = counts[counts.sum(axis=1) >= 10]
print(f"genes with at least 10 reads {len(counts)}")

# The design: an intercept, three cell lines against the first, the treatment.
cells = pd.get_dummies(samples["cell"], drop_first=True, dtype=float)
design = np.column_stack([np.ones(len(samples)), cells, samples["dex"] == "trt"])

# Size factors, how deeply each sample was sequenced: its median ratio to the
# genes' geometric means, over the genes with reads in every sample.
logs = np.log(counts[(counts > 0).all(axis=1)])
factors = np.exp(logs.sub(logs.mean(axis=1), axis=0).median())
print("size factors " + " ".join(f"{f:.4f}" for f in factors))

# Logarithms of counts per million: least squares for each gene. The totals are
# evened out with the size factors: a few busy genes can make up a large part
# of a plain total.
logcpm = np.log2(counts / (factors * counts.sum().mean()) * 1e6 + 1).to_numpy()
inverse = np.linalg.inv(design.T @ design)
beta = logcpm @ design @ inverse
df = design.shape[0] - design.shape[1]
variance = ((logcpm - beta @ design.T) ** 2).sum(axis=1) / df

# The variances drawn towards a common value: the prior is found from the mean
# and the spread of the log variances (Smyth 2004, section 6.2).
e = np.log(variance) - special.digamma(df / 2) + np.log(df / 2)
spread = e.var(ddof=1) - special.polygamma(1, df / 2)
half = optimize.brentq(lambda x: special.polygamma(1, x) - spread, 1e-6, 1e6, xtol=1e-14)
prior_df = 2 * half
prior_variance = np.exp(e.mean() + special.digamma(half) - np.log(half))
print(f"linear model: prior variance {prior_variance:.4f} with {prior_df:.3f} degrees of freedom")

moderated = (prior_df * prior_variance + df * variance) / (prior_df + df)
t = beta[:, -1] / np.sqrt(moderated * inverse[-1, -1])
pvalue = 2 * stats.t.sf(abs(t), prior_df + df)
padj = stats.false_discovery_control(pvalue, method="bh")
res = pd.DataFrame({"log2fc": beta[:, -1], "t": t, "pvalue": pvalue, "padj": padj}, index=counts.index)
hits = res[res["padj"] < 0.05]
print(f"significant {len(hits)}: up {(hits['log2fc'] > 0).sum()} down {(hits['log2fc'] < 0).sum()}")
print("gene log2fc t padj")
for r in res.sort_values("pvalue").head(8).itertuples():
    print(f"{r.Index} {r.log2fc:.4f} {r.t:.3f} {r.padj:.3e}")

# Genes the paper names as answering to the steroid, by both models: the
# second is a negative binomial regression of the counts.
named = {"DUSP1": "ENSG00000120129", "KLF15": "ENSG00000163884", "PER1": "ENSG00000179094",
         "TSC22D3": "ENSG00000157514", "CRISPLD2": "ENSG00000103196"}
print("gene log2fc by the linear model, by the count model")
for name, gene in named.items():
    model = NegativeBinomial(counts.loc[gene].to_numpy(), design, exposure=factors.to_numpy())
    fit = model.fit(disp=False, method="bfgs", maxiter=500)
    print(f"{name} {res.loc[gene, 'log2fc']:.1f} {fit.params[design.shape[1] - 1] / np.log(2):.1f}")
