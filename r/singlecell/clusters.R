# Which cells belong together? 200 cells of four kinds, described by ten numbers
# each, put into groups by the Leiden method and drawn in two dimensions by UMAP.
suppressPackageStartupMessages(library(biolang))

cells <- read.delim("data/cell_embedding.tsv")
points <- as.matrix(cells[-1]) # one row per cell, without its kind

groups <- bl$leiden_cluster(points, 15L) # each cell is linked to its 15 nearest
cat(sprintf("%d groups\n", length(unique(groups))))
for (group in sort(unique(groups))) {
  inside <- cells$kind[groups == group]
  cat(sprintf("group of %d cells, all of kind %d: %s\n", length(inside), inside[1],
              if (all(inside == inside[1])) "true" else "false"))
}

# UMAP starts at random, so no two programs draw the same picture. What has to
# be the same: the nearest cell in the picture is one of the same kind.
picture <- bl$umap(points, 2L)
apart <- as.matrix(dist(picture))
diag(apart) <- Inf # a cell is not its own neighbour
nearest <- apply(apart, 1, which.min)
cat(sprintf("nearest in the picture is of the same kind: %d of %d\n",
            sum(cells$kind[nearest] == cells$kind), nrow(cells)))
