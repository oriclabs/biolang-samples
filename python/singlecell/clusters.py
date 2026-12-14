# Which cells belong together? 200 cells of four kinds, described by ten numbers
# each, put into groups by the Leiden method and drawn in two dimensions by UMAP.

import math

import pandas as pd

import biolang as bl

cells = pd.read_csv("data/cell_embedding.tsv", sep="\t")
kinds = cells["kind"].tolist()
points = cells.drop(columns="kind").values.tolist()  # a list of ten numbers per cell

groups = bl.leiden_cluster(points, 15)  # each cell is linked to its 15 nearest
print(f"{len(set(groups))} groups")
for group in sorted(set(groups)):
    inside = [kind for kind, g in zip(kinds, groups) if g == group]
    print(f"group of {len(inside)} cells, all of kind {inside[0]}: {str(len(set(inside)) == 1).lower()}")

# UMAP starts at random, so no two programs draw the same picture. What has to
# be the same: the nearest cell in the picture is one of the same kind.
drawn = bl.umap(points, 2)
picture = [bl.row(drawn, i) for i in range(len(points))]
right = 0
for i, here in enumerate(picture):
    others = [j for j in range(len(picture)) if j != i]
    nearest = min(others, key=lambda j: math.dist(here, picture[j]))
    right += kinds[nearest] == kinds[i]
print(f"nearest in the picture is of the same kind: {right} of {len(points)}")
