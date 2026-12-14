# Which cells belong together? 200 cells of four kinds, described by ten numbers
# each, put into groups by the Leiden method and drawn in two dimensions by UMAP.
# With igraph and uwot.
suppressPackageStartupMessages({
  library(igraph)
  library(uwot)
})
cells <- read.delim("data/cell_embedding.tsv")
points <- as.matrix(cells[, -1])
nearest <- function(x, k) {
  apart <- as.matrix(dist(x))
  diag(apart) <- Inf
  t(apply(apart, 1, \(row) order(row)[seq_len(k)]))
}

# Each cell is tied to the 15 nearest, the closer the stronger.
near <- nearest(points, 15)
ties <- cbind(rep(seq_len(nrow(points)), 15), as.vector(near))
graph <- graph_from_edgelist(ties, directed = FALSE)
E(graph)$weight <- 1 / (1 + as.matrix(dist(points))[ties])
graph <- simplify(graph, edge.attr.comb = "first")
set.seed(1)
groups <- membership(cluster_leiden(graph, "modularity", n_iterations = 20))
cat(max(groups), "groups\n")
for (group in unique(groups)) {
  kinds <- cells$kind[groups == group]
  cat(sprintf("group of %d cells, all of kind %d: %s\n", length(kinds), kinds[1], tolower(length(unique(kinds)) == 1)))
}

# UMAP starts at random, so no two programs draw the same picture. What has to
# be the same: the nearest cell in the picture is one of the same kind.
set.seed(42)
picture <- umap(points, n_threads = 1)
right <- sum(cells$kind[nearest(picture, 1)] == cells$kind)
cat(sprintf("nearest in the picture is of the same kind: %d of %d\n", right, nrow(points)))
