// Which cells belong together? 200 cells of four kinds, described by ten
// numbers each, put into groups by the Leiden method and drawn in two
// dimensions by UMAP.

import 'dart:math' as math;

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  final cells = bl.readTsv(repo('data/cell_embedding.tsv')).toRecords();
  final kinds = [for (final c in cells) c['kind']];
  final points = [
    for (final c in cells) [for (var i = 1; i <= 10; i++) c['PC$i']]
  ];

  final groups = bl.leidenCluster(points, 15).cast<int>();
  final count = groups.reduce(math.max) + 1;
  print('$count groups');
  for (var group = 0; group < count; group++) {
    final found = [
      for (var i = 0; i < cells.length; i++)
        if (groups[i] == group) kinds[i]
    ];
    print('group of ${found.length} cells, all of kind ${found.first}: ${found.toSet().length == 1}');
  }

  // UMAP starts at random, so no two programs draw the same picture. What has
  // to be the same: the nearest cell in the picture is one of the same kind.
  final picture = bl.umap(points, 2) as Matrix;
  num apart(int a, int b) =>
      math.pow(picture.at(a, 0) - picture.at(b, 0), 2) + math.pow(picture.at(a, 1) - picture.at(b, 1), 2);
  var right = 0;
  for (var i = 0; i < cells.length; i++) {
    final others = [
      for (var j = 0; j < cells.length; j++)
        if (j != i) j
    ];
    final nearest = others.reduce((a, b) => apart(i, a) <= apart(i, b) ? a : b);
    if (kinds[nearest] == kinds[i]) right++;
  }
  print('nearest in the picture is of the same kind: $right of ${cells.length}');

  bl.close();
}
