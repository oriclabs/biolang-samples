# Trees: root a primate tree on its outgroup, remove a species, measure distances
# between species, then build a neighbour-joining tree from the cytochrome b
# genes and compare its groups with those of the first tree (ape).
#
# The branch lengths of data/primates.nwk are ages in millions of years. The
# new root goes half way along the macaque's branch. Distances between the genes
# are Kimura's (1980), and the Robinson-Foulds distance is the number of groups
# that only one of the two trees has.

suppressPackageStartupMessages(library(ape))

# The tree as text, the smaller branch first at each node.
newick <- function(tree) {
  tree <- ladderize(tree, right = FALSE)
  tree$edge.length <- round(tree$edge.length, 4)
  write.tree(tree)
}

# root() gives the new root's two branches as 0 and the whole length.
root_on <- function(tree, outgroup) {
  tree <- root(tree, outgroup, resolve.root = TRUE)
  top <- tree$edge[, 1] == Ntip(tree) + 1
  tree$edge.length[top] <- sum(tree$edge.length[top]) / 2
  tree
}

primates <- read.tree("data/primates.nwk")
cat("tips ", paste(primates$tip.label, collapse = ", "), "\n", sep = "")
cat(sprintf("human to gibbon %.1f\n", cophenetic(primates)["human", "gibbon"]))
tree <- root_on(primates, "macaque")
cat("rooted on the macaque ", newick(tree), "\n", sep = "")
tree <- drop.tip(tree, "gibbon")
cat("without the gibbon ", newick(tree), "\n", sep = "")

genes <- read.FASTA("data/primate_cytb.fa")
names(genes) <- sub(" .*", "", names(genes))
cat(sprintf("genes %d of %d bases\n", length(genes), unique(lengths(genes))))
distances <- dist.dna(genes, model = "K80")
for (other in names(genes)[-1]) {
  cat(sprintf("human to %s %.4f\n", other, as.matrix(distances)["human", other]))
}
joined <- nj(distances)
cat("neighbour joining ", newick(root_on(joined, "macaque")), "\n", sep = "")

other_view <- read.tree(text = "(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));")
views <- list("the primate tree" = primates, "human beside gorilla" = other_view)
for (name in names(views)) {
  # Both trees have 3 groups of two or more tips on each side of a branch.
  apart <- dist.topo(joined, views[[name]], method = "PH85")
  shared <- (2 * (Ntip(joined) - 3) - apart) / 2
  cat(sprintf("groups shared with %s %d Robinson-Foulds %d\n", name, shared, apart))
}
