// Ported from javascript/workflows/trees.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Trees: root a primate tree on its outgroup, remove a species, measure
// distances between species, then build a neighbour-joining tree from the
// cytochrome b genes and compare its groups with those of the first tree.
//
// The branch lengths of data/primates.nwk are ages in millions of years. The
// new root goes half way along the macaque's branch. Distances between the
// genes are Kimura's (1980), and the Robinson-Foulds distance is the number of
// groups that only one of the two trees has. The tree calls take Newick text,
// or the table of nodes that nwParse() and the other tree calls return.

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const primates = bl.nwParse(bl.readText(repo("data/primates.nwk")).trim());
  print(`tips ${bl.treeLeaves(primates).join(", ")}`);
  print(`human to gibbon ${fixed(bl.patristicDistance(primates, "human", "gibbon"), 1)}`);
  // treeLadderize() puts the smaller branch first at each node.
  const rooted = bl.treeLadderize(bl.treeReroot(primates, "macaque"));
  print(`rooted on the macaque ${bl.toNewick(rooted)}`);
  print(`without the gibbon ${bl.toNewick(bl.treePrune(rooted, "gibbon"))}`);

  const genes = bl.readAlignment(repo("data/primate_cytb.fa"));
  print(`genes ${genes.n_seqs} of ${genes.length} bases`);
  const distances = bl.distanceMatrix(genes, { model: "k80" });
  genes.names.slice(1).forEach((name, i) => {
    print(`human to ${name} ${fixed(distances.at(0, i + 1), 4)}`);
  });
  const joined = bl.neighborJoining(distances);
  print(`neighbour joining ${bl.toNewick(bl.treeLadderize(bl.treeReroot(joined, "macaque")))}`);

  const trees = {
    "the primate tree": primates,
    "human beside gorilla": "(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));",
  };
  for (const [name, tree] of Object.entries(trees)) {
    const rf = bl.robinsonFoulds(joined, tree);
    print(`groups shared with ${name} ${rf.shared} Robinson-Foulds ${rf.distance}`);
  }

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
