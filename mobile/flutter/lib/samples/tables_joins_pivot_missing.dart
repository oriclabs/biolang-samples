// Ported from dart/bin/tables/joins_pivot_missing.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Joins, reshaping and missing values on two small tables: expression in
// long form (one row per gene and sample, one value missing as null, one row
// absent) and a gene annotation. Missing values print as NA.

import '../support.dart';

var printed = StringBuffer();

String na(Object? x) => x == null ? 'NA' : '$x';
String na1(Object? x) => x == null ? 'NA' : fixed(x, 1);

List<Map<String, Object?>> rows(Object? table) => (table as BlTable).toRecords();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final expr = BlTable.fromRecords([
    {'gene': 'TP53', 'sample': 'S1', 'tpm': 12.5},
    {'gene': 'TP53', 'sample': 'S2', 'tpm': null},
    {'gene': 'MYC', 'sample': 'S1', 'tpm': 30.1},
    {'gene': 'MYC', 'sample': 'S2', 'tpm': 28.4},
    {'gene': 'EGFR', 'sample': 'S1', 'tpm': 7.2},
  ]);
  final annotation = BlTable.fromRecords([
    {'gene': 'TP53', 'chrom': 'chr17'},
    {'gene': 'MYC', 'chrom': 'chr8'},
    {'gene': 'KRAS', 'chrom': 'chr12'},
  ]);

  // Joins match rows on the key column; sort the result to print it.
  printed.writeln('inner_join on gene');
  for (final r in rows(bl.arrange(bl.innerJoin(expr, annotation, 'gene'), 'gene', ['sample']))) {
    printed.writeln('${r['gene']} ${r['sample']} ${na1(r['tpm'])} ${r['chrom']}');
  }
  printed.writeln('left_join on gene');
  for (final r in rows(bl.arrange(bl.leftJoin(expr, annotation, 'gene'), 'gene', ['sample']))) {
    printed.writeln('${r['gene']} ${r['sample']} ${na1(r['tpm'])} ${na(r['chrom'])}');
  }
  printed.writeln('anti_join: annotated genes with no expression rows');
  for (final r in rows(bl.antiJoin(annotation, expr, 'gene'))) {
    printed.writeln('${r['gene']} ${r['chrom']}');
  }

  // Long to wide: one column per sample. EGFR has no S2 row, so it gets NA.
  final wide = bl.arrange(bl.pivotWider(expr, 'sample', 'tpm'), 'gene') as BlTable;
  printed.writeln('pivot_wider sample/tpm: columns ${bl.colnames(wide)}');
  for (final r in wide.toRecords()) {
    printed.writeln('${r['gene']} ${na1(r['S1'])} ${na1(r['S2'])}');
  }

  // Wide back to long: every gene now has a row for every sample.
  final long = bl.arrange(bl.pivotLonger(wide, ['S1', 'S2'], 'sample', 'tpm'), 'gene', ['sample'])
      as BlTable;
  printed.writeln('pivot_longer S1, S2: rows ${bl.nrow(long)}');
  for (final r in long.toRecords()) {
    printed.writeln('${r['gene']} ${r['sample']} ${na1(r['tpm'])}');
  }

  // Missing values: count them, drop the rows that have them, or fill them.
  final missing = long.column('tpm').where((x) => x == null).length;
  printed.writeln('missing tpm $missing of ${bl.nrow(long)}');
  printed.writeln('mean tpm without missing ${fixed(bl.colMean(long, 'tpm'))}');
  printed.writeln('drop_null rows ${bl.nrow(bl.dropNull(long))}');
  final filled = bl.fillNull(long, 0.0) as BlTable;
  final filledTpm = filled.column('tpm');
  printed.writeln('fill_null 0: sum tpm ${fixed(bl.sum(filledTpm))} '
      'missing ${filledTpm.where((x) => x == null).length}');

  // distinct keeps the first row of each gene; count_by counts rows per gene
  // as a list of {key, count} records, most frequent first.
  printed.writeln('distinct genes ${bl.nrow(bl.distinct(expr, 'gene'))}');
  printed.writeln('rows per gene');
  final perGene = rows(BlTable.fromRecords((bl.countBy(expr, 'gene') as List).cast()))
    ..sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
  for (final r in perGene) {
    printed.writeln('${r['key']} ${r['count']}');
  }

  bl.close();
  return printed.toString();
}
