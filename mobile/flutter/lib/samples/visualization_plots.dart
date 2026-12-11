// Ported from dart/bin/visualization/plots.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// A histogram, box plots, a scatter plot with a fitted line, and a heatmap.
// The pictures go to out/dart/visualization/; what is printed is the data each
// picture shows, so it can be compared with other languages.
//   histogram: explicit breaks 60, 65, ..., 100; bins are [left, right),
//              except the last, which also holds 100.
//   box plot:  type 7 quartiles (R's default quantile), whiskers at the most
//              extreme values within 1.5 IQR of the box, outliers beyond.
//   scatter:   least-squares line, response ~ dose.
//   heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order.

import 'dart:io';
import 'dart:math' as math;

import '../support.dart';

var printed = StringBuffer();

String fmtList(Iterable<Object?> xs) => '[${xs.map((x) => fixed(x)).join(', ')}]';

String run() {
  printed = StringBuffer();
  final bl = openSession();
  final out = repo('out/dart/visualization');
  Directory(out).createSync(recursive: true);

  // Histogram of read lengths.
  final lengths = (bl.readFastq(repo('data/reads.fastq')) as BlTable).column('length');
  final breaks = [for (var b = 60; b <= 100; b += 5) b];
  final hist = bl.histogramData(lengths, {'breaks': breaks, 'closed': 'left'}) as Map<String, Object?>;
  printed.writeln('histogram read length n ${hist['n_included']}');
  // The bins, groups and outliers come back as tables.
  for (final b in (hist['bins'] as BlTable).toRecords()) {
    printed.writeln('bin ${(b['left'] as num).toInt()} ${(b['right'] as num).toInt()} ${b['count']}');
  }
  bl.saveSvg(bl.histogram(lengths, {'breaks': breaks, 'title': 'Read length'}), '$out/histogram.svg');

  // Box plots of response by group.
  final points = bl.readTsv(repo('data/plot_points.tsv')) as BlTable;
  final rows = points.toRecords();
  final groups = rows.map((r) => r['group'] as String).toSet().toList()..sort();
  for (final g in groups) {
    final values = [for (final r in rows) if (r['group'] == g) r['response']];
    final box = bl.boxplotData(values, {'method': 'type7', 'coef': 1.5}) as Map<String, Object?>;
    final s = (box['groups'] as BlTable).toRecords()[0];
    final outliers = (box['outliers'] as BlTable).column('value');
    printed.writeln('box $g n ${s['n']} q1 ${fixed(s['q1'])} median ${fixed(s['median'])} q3 ${fixed(s['q3'])} '
        'whiskers ${fixed(s['whisker_low'])} ${fixed(s['whisker_high'])} outliers ${fmtList(outliers)}');
  }
  bl.saveSvg(
      bl.layeredPlot(points, {
        'x': 'group',
        'y': 'response',
        'layers': [
          {'geom': 'boxplot'}
        ],
      }),
      '$out/boxplot.svg');

  // Scatter plot with a least-squares line.
  final dose = points.column('dose');
  final response = points.column('response');
  final fit = bl.lm(dose, response) as Map<String, Object?>;
  printed.writeln('fit response ~ dose slope ${fixed(fit['slope'])} intercept ${fixed(fit['intercept'])} '
      'r_squared ${fixed(fit['r_squared'])}');
  bl.saveSvg(
      bl.statsRelationshipPlot(dose, response, {
        'fit': true,
        'title': 'Response by dose',
        'x_label': 'dose',
        'y_label': 'response',
        'note': false,
      }),
      '$out/scatter.svg');

  // Heatmap of row z-scores of log2(CPM + 1). CPM and log2 are done in Dart.
  final counts = bl.readTsv(repo('data/de_counts.tsv')) as BlTable;
  final samples = counts.columns.where((c) => c != 'gene').toList();
  final totals = {
    for (final s in samples) s: counts.column(s).fold<int>(0, (a, x) => a + (x as int))
  };
  final genes = counts.column('gene');
  final z = [
    for (final r in counts.toRecords())
      bl.normalize([
        for (final s in samples) math.log((r[s] as int) / totals[s]! * 1000000.0 + 1.0) / math.ln2
      ], 'zscore') as List
  ];
  printed.writeln('heatmap ${samples.join(' ')}');
  for (var i = 0; i < genes.length; i++) {
    printed.writeln('${genes[i]} ${z[i].map((x) => fixed(x)).join(' ')}');
  }
  bl.saveSvg(
      bl.heatmap(z, {
        'row_labels': genes,
        'col_labels': samples,
        'title': 'log2(CPM + 1), row z-scores',
      }),
      '$out/heatmap.svg');

  bl.close();
  return printed.toString();
}
