// Ported from dart/bin/workflows/diff_expr.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Differential expression, gene by gene: counts per million, then a Welch
// t-test per gene with Benjamini-Hochberg adjustment (diff_expr).
// log2 fold change = log2((mean treated CPM + 1) / (mean control CPM + 1)).

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final counts = bl.readTsv(repo('data/de_counts.tsv')) as BlTable;
  final samples = counts.columns.where((c) => c != 'gene').toList();

  // Counts per million, in Dart: each count over its sample's total, times
  // one million.
  final totals = {
    for (final s in samples) s: counts.column(s).fold<int>(0, (a, x) => a + (x as int))
  };
  final cpm = BlTable(counts.columns, [
    for (final r in counts.toRecords())
      [for (final c in counts.columns) c == 'gene' ? r[c] : (r[c] as int) / totals[c]! * 1000000.0]
  ]);

  // Groups: 0 = control, 1 = treated, one label per sample column.
  final groups = [for (final s in samples) s.startsWith('treat') ? 1 : 0];
  final results = (bl.diffExpr(cpm, groups) as BlTable).toRecords()
    ..sort((a, b) {
      final c = (a['padj'] as double).compareTo(b['padj'] as double);
      return c != 0 ? c : (a['gene'] as String).compareTo(b['gene'] as String);
    });

  printed.writeln('gene log2fc pvalue padj');
  for (final r in results) {
    printed.writeln('${r['gene']} ${fixed(r['log2fc'])} ${sci(r['pvalue'])} ${sci(r['padj'])}');
  }
  final hits = [
    for (final r in results)
      if ((r['padj'] as double) < 0.05) r['gene']
  ];
  printed.writeln('significant at padj < 0.05: ${hits.length} $hits');

  bl.close();
  return printed.toString();
}
