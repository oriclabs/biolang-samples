# Trees: root a primate tree on its outgroup, remove a species, measure distances
# between species, then build a neighbour-joining tree from the cytochrome b
# genes and compare its groups with those of the first tree.
#
# The branch lengths of data/primates.nwk are ages in millions of years. The
# new root goes half way along the macaque's branch. Distances between the genes
# are Kimura's (1980), and the Robinson-Foulds distance is the number of groups
# that only one of the two trees has.

import math
from io import StringIO

from Bio import AlignIO, Phylo
from Bio.Phylo.TreeConstruction import DistanceMatrix, DistanceTreeConstructor


def newick(tree):
    """The tree as text, the smaller branch first at each node."""
    tree.ladderize()
    for clade in tree.find_clades():
        if not clade.is_terminal():
            clade.name = None  # nj() calls its inner nodes Inner1, Inner2, ...
    text = StringIO()
    Phylo.write(tree, text, "newick", format_branch_length="%.4f")
    return text.getvalue().strip().replace(":0.0000;", ";")


def root_on(tree, outgroup):
    """root_with_outgroup() puts the root at the tip; move it half way along."""
    tree.root_with_outgroup(outgroup)
    sides = tree.root.clades
    whole = sum(side.branch_length for side in sides)
    for side in sides:
        side.branch_length = whole / 2
    return tree


def groups(tree):
    """Each inner branch, as the tips on its side without the first tip."""
    tips = {t.name for t in tree.get_terminals()}
    sides = [{t.name for t in c.get_terminals()} for c in tree.get_nonterminals()]
    sides = [tips - s if min(tips) in s else s for s in sides]
    return {frozenset(s) for s in sides if 1 < len(s) < len(tips) - 1}


def k80(a, b):
    """Kimura's distance: transitions (A-G, C-T) and transversions apart."""
    purines = "AG"
    differ = [(x in purines) == (y in purines) for x, y in zip(a, b) if x != y]
    p, q = differ.count(True) / len(a), differ.count(False) / len(a)
    return -0.5 * math.log((1 - 2 * p - q) * math.sqrt(1 - 2 * q))


tree = Phylo.read("data/primates.nwk", "newick")
print(f"tips {', '.join(t.name for t in tree.get_terminals())}")
print(f"human to gibbon {tree.distance('human', 'gibbon'):.1f}")
root_on(tree, "macaque")
print(f"rooted on the macaque {newick(tree)}")
tree.prune("gibbon")
print(f"without the gibbon {newick(tree)}")

aln = AlignIO.read("data/primate_cytb.fa", "fasta")
print(f"genes {len(aln)} of {aln.get_alignment_length()} bases")
names = [r.id for r in aln]
rows = [[k80(a.seq, b.seq) for b in aln[:i]] + [0] for i, a in enumerate(aln)]
distances = DistanceMatrix(names, rows)
for other in names[1:]:
    print(f"human to {other} {distances['human', other]:.4f}")
joined = DistanceTreeConstructor().nj(distances)
print(f"neighbour joining {newick(root_on(joined, 'macaque'))}")

primates = Phylo.read("data/primates.nwk", "newick")
other_view = Phylo.read(StringIO("(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));"), "newick")
for name, tree in [("the primate tree", primates), ("human beside gorilla", other_view)]:
    a, b = groups(joined), groups(tree)
    print(f"groups shared with {name} {len(a & b)} Robinson-Foulds {len(a ^ b)}")
