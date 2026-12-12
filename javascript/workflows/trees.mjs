// Trees: root a primate tree on its outgroup, remove a species, measure
// distances between species, then build a neighbour-joining tree from the
// cytochrome b genes and compare its groups with those of the first tree.
//
// The branch lengths of data/primates.nwk are ages in millions of years. The
// new root goes half way along the macaque's branch. Distances between the
// genes are Kimura's (1980), and the Robinson-Foulds distance is the number of
// groups that only one of the two trees has. The tree calls take Newick text,
// or the table of nodes that nwParse() and the other tree calls return.
//
// distance_matrix is not in the WebAssembly build, so Kimura's formula is
// written out here and the matrix goes to neighborJoining().

import { BioLang, BioMatrixValue } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

/** Kimura's distance: transitions (A-G, C-T) and transversions apart. */
function k80(a, b) {
  const purine = (base) => "AG".includes(base);
  const differ = [...a].map((x, i) => [x, b[i]]).filter(([x, y]) => x !== y);
  const transitions = differ.filter(([x, y]) => purine(x) === purine(y)).length;
  const p = transitions / a.length;
  const q = (differ.length - transitions) / a.length;
  return -0.5 * Math.log((1 - 2 * p - q) * Math.sqrt(1 - 2 * q));
}

const primates = bl.nwParse(bl.readText("data/primates.nwk").trim());
console.log(`tips ${bl.treeLeaves(primates).join(", ")}`);
console.log(`human to gibbon ${fixed(bl.patristicDistance(primates, "human", "gibbon"), 1)}`);
// treeLadderize() puts the smaller branch first at each node.
const rooted = bl.treeLadderize(bl.treeReroot(primates, "macaque"));
console.log(`rooted on the macaque ${bl.toNewick(rooted)}`);
console.log(`without the gibbon ${bl.toNewick(bl.treePrune(rooted, "gibbon"))}`);

const genes = bl.readAlignment("data/primate_cytb.fa");
console.log(`genes ${genes.n_seqs} of ${genes.length} bases`);
const distances = new BioMatrixValue({
  nrow: genes.n_seqs,
  ncol: genes.n_seqs,
  data: Float64Array.from(genes.sequences.flatMap((a) => genes.sequences.map((b) => (a === b ? 0 : k80(a, b))))),
  rowNames: genes.names,
  columnNames: genes.names,
});
genes.names.slice(1).forEach((name, i) => {
  console.log(`human to ${name} ${fixed(distances.at(0, i + 1), 4)}`);
});
const joined = bl.neighborJoining(distances);
console.log(`neighbour joining ${bl.toNewick(bl.treeLadderize(bl.treeReroot(joined, "macaque")))}`);

const trees = {
  "the primate tree": primates,
  "human beside gorilla": "(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));",
};
for (const [name, tree] of Object.entries(trees)) {
  const rf = bl.robinsonFoulds(joined, tree);
  console.log(`groups shared with ${name} ${rf.shared} Robinson-Foulds ${rf.distance}`);
}
