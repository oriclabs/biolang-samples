# Trees: root a primate tree on its outgroup, remove a species, measure distances
# between species, then build a neighbour-joining tree from the cytochrome b
# genes and compare its groups with those of the first tree.
#
# The branch lengths of data/primates.nwk are ages in millions of years. The
# new root goes half way along the macaque's branch. Distances between the genes
# are Kimura's (1980), and the Robinson-Foulds distance is the number of groups
# that only one of the two trees has. The tree calls take Newick text, or the
# table of nodes that nw_parse() and the other tree calls return.

from pathlib import Path

import biolang as bl

primates = bl.nw_parse(Path("data/primates.nwk").read_text().strip())
print(f"tips {', '.join(bl.tree_leaves(primates))}")
print(f"human to gibbon {bl.patristic_distance(primates, 'human', 'gibbon'):.1f}")
# tree_ladderize() puts the smaller branch first at each node.
rooted = bl.tree_ladderize(bl.tree_reroot(primates, "macaque"))
print(f"rooted on the macaque {bl.to_newick(rooted)}")
print(f"without the gibbon {bl.to_newick(bl.tree_prune(rooted, 'gibbon'))}")

genes = bl.read_alignment("data/primate_cytb.fa")
print(f"genes {genes['n_seqs']} of {genes['length']} bases")
distances = bl.distance_matrix(genes, {"model": "k80"})    # a bl.Matrix with row names
human = distances.to_pandas().loc["human"]
for name in genes["names"][1:]:
    print(f"human to {name} {human[name]:.4f}")
joined = bl.neighbor_joining(distances)
print(f"neighbour joining {bl.to_newick(bl.tree_ladderize(bl.tree_reroot(joined, 'macaque')))}")

trees = {
    "the primate tree": primates,
    "human beside gorilla": "(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));",
}
for name, tree in trees.items():
    rf = bl.robinson_foulds(joined, tree)
    print(f"groups shared with {name} {rf['shared']} Robinson-Foulds {rf['distance']}")
