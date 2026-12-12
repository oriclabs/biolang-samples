# Trees: root a primate tree on its outgroup, remove a species, measure distances
# between species, then build a neighbour-joining tree from the cytochrome b
# genes and compare its groups with those of the first tree.
#
# The branch lengths of data/primates.nwk are ages in millions of years. The
# new root goes half way along the macaque's branch. Distances between the genes
# are Kimura's (1980), and the Robinson-Foulds distance is the number of groups
# that only one of the two trees has. The tree calls take Newick text, or the
# data.frame of nodes that nw_parse() and the other tree calls return.
suppressPackageStartupMessages(library(biolang))

primates <- bl$nw_parse(readLines("data/primates.nwk"))
cat("tips ", paste(bl$tree_leaves(primates), collapse = ", "), "\n", sep = "")
cat(sprintf("human to gibbon %.1f\n", bl$patristic_distance(primates, "human", "gibbon")))
# tree_ladderize() puts the smaller branch first at each node.
rooted <- bl$tree_ladderize(bl$tree_reroot(primates, "macaque"))
cat("rooted on the macaque ", bl$to_newick(rooted), "\n", sep = "")
cat("without the gibbon ", bl$to_newick(bl$tree_prune(rooted, "gibbon")), "\n", sep = "")

genes <- bl$read_alignment("data/primate_cytb.fa")
cat(sprintf("genes %d of %d bases\n", genes$n_seqs, genes$length))
distances <- bl$distance_matrix(genes, list(model = "k80"))   # a matrix with row names
others <- genes$names[-1]
cat(sprintf("human to %s %.4f\n", others, distances["human", others]), sep = "")
joined <- bl$neighbor_joining(distances)
rooted <- bl$tree_ladderize(bl$tree_reroot(joined, "macaque"))
cat("neighbour joining ", bl$to_newick(rooted), "\n", sep = "")

trees <- list(
  "the primate tree" = primates,
  "human beside gorilla" = "(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));"
)
for (name in names(trees)) {
  rf <- bl$robinson_foulds(joined, trees[[name]])
  cat(sprintf("groups shared with %s %d Robinson-Foulds %d\n", name, rf$shared, rf$distance))
}
