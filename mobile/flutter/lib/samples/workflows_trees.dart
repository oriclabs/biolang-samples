// Ported from dart/bin/workflows/trees.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Trees: root a primate tree on its outgroup, remove a species, measure
// distances between species, then build a neighbour-joining tree from the
// cytochrome b genes and compare its groups with those of the first tree.
//
// The branch lengths of data/primates.nwk are ages in millions of years. The
// new root goes half way along the macaque's branch. Distances between the
// genes are Kimura's (1980), and the Robinson-Foulds distance is the number of
// groups that only one of the two trees has. The tree calls take Newick text,
// or the table of nodes that nwParse() and the other tree calls return.

import 'dart:io';

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final primates = bl.nwParse(File(repo('data/primates.nwk')).readAsStringSync().trim());
  printed.writeln('tips ${bl.treeLeaves(primates).join(', ')}');
  printed.writeln('human to gibbon ${fixed(bl.patristicDistance(primates, 'human', 'gibbon'), 1)}');
  // treeLadderize() puts the smaller branch first at each node.
  final rooted = bl.treeLadderize(bl.treeReroot(primates, 'macaque'));
  printed.writeln('rooted on the macaque ${bl.toNewick(rooted)}');
  printed.writeln('without the gibbon ${bl.toNewick(bl.treePrune(rooted, 'gibbon'))}');

  final genes = bl.readAlignment(repo('data/primate_cytb.fa'));
  printed.writeln('genes ${genes['n_seqs']} of ${genes['length']} bases');
  final distances = bl.distanceMatrix(genes, {'model': 'k80'}) as Matrix;
  for (final (i, name) in distances.colNames!.indexed.skip(1)) {
    printed.writeln('human to $name ${fixed(distances.at(0, i))}');
  }
  final joined = bl.neighborJoining(distances);
  printed.writeln('neighbour joining ${bl.toNewick(bl.treeLadderize(bl.treeReroot(joined, 'macaque')))}');

  final trees = {
    'the primate tree': primates,
    'human beside gorilla': '(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));',
  };
  trees.forEach((name, tree) {
    final rf = bl.robinsonFoulds(joined, tree);
    printed.writeln('groups shared with $name ${rf['shared']} Robinson-Foulds ${rf['distance']}');
  });

  bl.close();
  return printed.toString();
}
