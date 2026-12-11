# A histogram, box plots, a scatter plot with a fitted line, and a heatmap.
# The plot builtins return SVG text, saved to out/python/visualization/;
# what is printed is the data each picture shows, so it can be compared with
# other languages. Data are pandas DataFrames and Python lists; options go in
# as dicts.
#   histogram: explicit breaks 60, 65, ..., 100; bins are [left, right),
#              except the last, which also holds 100.
#   box plot:  type 7 quartiles (R's default quantile), whiskers at the most
#              extreme values within 1.5 IQR of the box, outliers beyond.
#   scatter:   least-squares line, response ~ dose.
#   heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order.

from pathlib import Path

import numpy as np
import pandas as pd

import biolang as bl

out = Path("out/python/visualization")
out.mkdir(parents=True, exist_ok=True)


def fmt_list(xs):
    return "[" + ", ".join(f"{x:.4f}" for x in xs) + "]"


# Histogram of read lengths.
lengths = bl.read_fastq("data/reads.fastq").to_pandas()["length"].tolist()
breaks = list(range(60, 105, 5))
hist = bl.histogram_data(lengths, {"breaks": breaks, "closed": "left"})
print(f"histogram read length n {hist['n_included']}")
for b in hist["bins"].to_dicts():
    print(f"bin {int(b['left'])} {int(b['right'])} {b['count']}")
bl.save_svg(bl.histogram(lengths, {"breaks": breaks, "title": "Read length"}), (out / "histogram.svg").as_posix())

# Box plots of response by group.
points = pd.read_csv("data/plot_points.tsv", sep="\t")
for g in sorted(points["group"].unique()):
    values = points.loc[points["group"] == g, "response"].tolist()
    box = bl.boxplot_data(values, {"method": "type7", "coef": 1.5})
    s = box["groups"].to_dicts()[0]
    outliers = [r["value"] for r in box["outliers"].to_dicts()]
    print(f"box {g} n {s['n']} q1 {s['q1']:.4f} median {s['median']:.4f} q3 {s['q3']:.4f} "
          f"whiskers {s['whisker_low']:.4f} {s['whisker_high']:.4f} outliers {fmt_list(outliers)}")
bl.save_svg(bl.layered_plot(points, {"x": "group", "y": "response", "layers": [{"geom": "boxplot"}]}),
            (out / "boxplot.svg").as_posix())

# Scatter plot with a least-squares line.
dose = points["dose"].tolist()
response = points["response"].tolist()
fit = bl.lm(dose, response)
print(f"fit response ~ dose slope {fit['slope']:.4f} intercept {fit['intercept']:.4f} "
      f"r_squared {fit['r_squared']:.4f}")
bl.save_svg(bl.stats_relationship_plot(dose, response, {"fit": True, "title": "Response by dose",
                                                        "x_label": "dose", "y_label": "response",
                                                        "note": False}),
            (out / "scatter.svg").as_posix())

# Heatmap of row z-scores of log2(CPM + 1): CPM and log2 in pandas / NumPy,
# the z-scores with normalize().
counts = pd.read_csv("data/de_counts.tsv", sep="\t")
samples = [c for c in counts.columns if c != "gene"]
cpm = counts[samples] / counts[samples].sum() * 1000000.0
genes = counts["gene"].tolist()
z = [bl.normalize(row.tolist(), "zscore") for row in np.log2(cpm + 1.0).to_numpy()]
print("heatmap " + " ".join(samples))
for gene, row in zip(genes, z):
    print(gene + " " + " ".join(f"{x:.4f}" for x in row))
bl.save_svg(bl.heatmap(z, {"row_labels": genes, "col_labels": samples,
                           "title": "log2(CPM + 1), row z-scores"}),
            (out / "heatmap.svg").as_posix())
