"""A histogram, box plots, a scatter plot with a fitted line, and a heatmap.
The pictures go to out/biopython/visualization/; what is printed is the data
each picture shows, so it can be compared with other languages.
  histogram: explicit breaks 60, 65, ..., 100; bins are [left, right), except
             the last, which also holds 100 (numpy's rule).
  box plot:  type 7 quartiles (numpy's default percentile), whiskers at the
             most extreme values within 1.5 IQR of the box, outliers beyond
             (matplotlib's boxplot_stats, which the box plot draws).
  scatter:   least-squares line, response ~ dose.
  heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order."""

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from Bio import SeqIO
from matplotlib import cbook
from scipy import stats

out = Path("out/biopython/visualization")
out.mkdir(parents=True, exist_ok=True)


def fmt_list(xs):
    return "[" + ", ".join(f"{x:.4f}" for x in xs) + "]"


# Histogram of read lengths.
lengths = [len(r) for r in SeqIO.parse("data/reads.fastq", "fastq")]
breaks = np.arange(60, 105, 5)
counts, edges = np.histogram(lengths, bins=breaks)
print(f"histogram read length n {counts.sum()}")
for left, right, n in zip(edges[:-1], edges[1:], counts):
    print(f"bin {left} {right} {n}")
fig, ax = plt.subplots()
ax.hist(lengths, bins=breaks)
ax.set(title="Read length", xlabel="Value", ylabel="Count")
fig.savefig(out / "histogram.png")
plt.close(fig)

# Box plots of response by group.
points = pd.read_csv("data/plot_points.tsv", sep="\t")
groups = sorted(points.group.unique())
values = [points.response[points.group == g].to_numpy() for g in groups]
for g, s in zip(groups, cbook.boxplot_stats(values, whis=1.5, labels=groups)):
    print(
        f"box {g} n {len(points[points.group == g])} q1 {s['q1']:.4f} median {s['med']:.4f} "
        f"q3 {s['q3']:.4f} whiskers {s['whislo']:.4f} {s['whishi']:.4f} outliers {fmt_list(s['fliers'])}"
    )
fig, ax = plt.subplots()
ax.boxplot(values, whis=1.5, tick_labels=groups)
ax.set(xlabel="group", ylabel="response")
fig.savefig(out / "boxplot.png")
plt.close(fig)

# Scatter plot with a least-squares line.
fit = stats.linregress(points.dose, points.response)
print(f"fit response ~ dose slope {fit.slope:.4f} intercept {fit.intercept:.4f} r_squared {fit.rvalue ** 2:.4f}")
fig, ax = plt.subplots()
ax.scatter(points.dose, points.response)
xs = np.array([points.dose.min(), points.dose.max()])
ax.plot(xs, fit.intercept + fit.slope * xs)
ax.set(xlabel="dose", ylabel="response")
fig.savefig(out / "scatter.png")
plt.close(fig)

# Heatmap of row z-scores of log2(CPM + 1).
counts = pd.read_csv("data/de_counts.tsv", sep="\t", index_col="gene")
logcpm = np.log2(counts / counts.sum(axis=0) * 1e6 + 1)
z = logcpm.sub(logcpm.mean(axis=1), axis=0).div(logcpm.std(axis=1, ddof=1), axis=0)
print("heatmap " + " ".join(z.columns))
for gene, row in z.iterrows():
    print(gene + " " + " ".join(f"{x:.4f}" for x in row))
fig, ax = plt.subplots()
image = ax.imshow(z.to_numpy(), cmap="viridis", aspect="auto")
ax.set_xticks(range(len(z.columns)), z.columns, rotation=45)
ax.set_yticks(range(len(z.index)), z.index)
ax.set_title("log2(CPM + 1), row z-scores")
fig.colorbar(image)
fig.tight_layout()
fig.savefig(out / "heatmap.png")
plt.close(fig)
