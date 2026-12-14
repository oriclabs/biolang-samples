# Which cells belong together? 200 cells of four kinds, described by ten numbers
# each, put into groups by the Leiden method and drawn in two dimensions by UMAP.
# With igraph, umap-learn and scikit-learn.
import warnings

import igraph
import pandas as pd
import umap
from sklearn.neighbors import NearestNeighbors, kneighbors_graph

warnings.filterwarnings("ignore")
cells = pd.read_csv("data/cell_embedding.tsv", sep="\t")
points = cells.drop(columns="kind").to_numpy()

# Each cell is tied to the 15 nearest, the closer the stronger.
near = kneighbors_graph(points, 15, mode="distance").tocoo()
ties = {(min(i, j), max(i, j)): 1 / (1 + apart) for i, j, apart in zip(near.row, near.col, near.data)}
graph = igraph.Graph(n=len(points), edges=list(ties))
groups = graph.community_leiden("modularity", weights=list(ties.values()), n_iterations=-1).membership
print(f"{max(groups) + 1} groups")
kinds = cells["kind"].groupby(groups)
for group in sorted(kinds.groups, key=lambda g: cells.index[[m == g for m in groups]][0]):
    kind = kinds.get_group(group)
    print(f"group of {len(kind)} cells, all of kind {kind.iloc[0]}: {str(kind.nunique() == 1).lower()}")

# UMAP starts at random, so no two programs draw the same picture. What has to
# be the same: the nearest cell in the picture is one of the same kind.
picture = umap.UMAP(random_state=42).fit_transform(points)
nearest = NearestNeighbors(n_neighbors=1).fit(picture).kneighbors(return_distance=False)[:, 0]
right = int((cells["kind"].to_numpy()[nearest] == cells["kind"].to_numpy()).sum())
print(f"nearest in the picture is of the same kind: {right} of {len(points)}")
