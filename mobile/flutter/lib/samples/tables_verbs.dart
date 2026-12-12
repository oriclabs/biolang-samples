// Ported from dart/bin/tables/verbs.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// The table verbs on a small gene table: filter, mutate, group_by +
// summarize, arrange / sort_by and select. The table starts as Dart maps.
// group_by, arrange and select are SDK methods. filter, mutate and summarize
// take a BioLang function, which a Dart function is not, so those steps are
// Dart code here; the same verbs as one BioLang pipeline are in
// core/biolang_code.

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final genes = BlTable.fromRecords([
    {'gene': 'TP53', 'tissue': 'tumor', 'count': 120, 'length_kb': 2.5},
    {'gene': 'MYC', 'tissue': 'normal', 'count': 45, 'length_kb': 1.5},
    {'gene': 'EGFR', 'tissue': 'tumor', 'count': 300, 'length_kb': 4.0},
    {'gene': 'KRAS', 'tissue': 'normal', 'count': 80, 'length_kb': 1.2},
    {'gene': 'BRCA1', 'tissue': 'tumor', 'count': 15, 'length_kb': 7.1},
  ]);
  printed.writeln('rows ${bl.nrow(genes)} columns ${bl.colnames(genes)}');

  // filter and mutate: the genes with count > 50, and a computed column.
  final expressed = [
    for (final r in genes.toRecords())
      if ((r['count'] as int) > 50) {...r, 'per_kb': (r['count'] as int) / (r['length_kb'] as double)}
  ];
  printed.writeln('filter count > 50, mutate per_kb = count / length_kb');
  for (final r in expressed) {
    printed.writeln('${r['gene']} ${r['tissue']} ${r['count']} ${fixed(r['per_kb'])}');
  }

  // group_by gives a map from tissue to that tissue's rows; one line per
  // group is the summarize step.
  printed.writeln('group_by tissue, summarize');
  final groups = bl.groupBy(genes, 'tissue') as Map;
  for (final tissue in groups.keys.cast<String>().toList()..sort()) {
    final rows = groups[tissue] as BlTable;
    printed.writeln('$tissue ${rows.length} ${bl.sum(rows.column('count'))} ${fixed(bl.mean(rows.column('length_kb')))}');
  }

  // arrange sorts by columns; a leading - sorts that column descending.
  printed.writeln('arrange by tissue, then count descending');
  for (final r in (bl.arrange(genes, 'tissue', ['-count']) as BlTable).toRecords()) {
    printed.writeln('${r['tissue']} ${r['gene']} ${r['count']}');
  }

  // Sorting by one column is arrange again; select keeps columns.
  final shortest =
      bl.select(bl.arrange(genes, 'length_kb'), 'gene', ['length_kb']) as BlTable;
  printed.writeln('sort_by length_kb, select gene and length_kb: columns ${bl.colnames(shortest)}');
  for (final r in shortest.toRecords()) {
    printed.writeln('${r['gene']} ${fixed(r['length_kb'], 1)}');
  }

  bl.close();
  return printed.toString();
}
