// Ported from dart/bin/workflows/rnaseq_models.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Differential expression with a batch in the design: negative binomial models
// of the counts (nb_fit) and moderated linear models of their logarithms
// (gene_lm_fit), both for ~ batch + condition.
//
// The two methods see the same 300 genes; 65 of them were simulated with a
// change. Significant means an adjusted p-value below 0.05.

import 'dart:math';

import '../support.dart';

/// A number of a row; null (no p-value for the gene) is NaN, which sorts last.
var printed = StringBuffer();

double number(Map<String, Object?> row, String column) => row[column] as double? ?? double.nan;

/// A test's table of genes, the smallest p-value first.
List<Map<String, Object?>> genes(Map test) => (test['results'] as BlTable).toRecords()
  ..sort((a, b) => number(a, 'pvalue').compareTo(number(b, 'pvalue')));

Set<Object?> significant(List<Map<String, Object?>> genes) =>
    {for (final r in genes) if (number(r, 'padj') < 0.05) r['gene']};

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final counts = bl.readTsv(repo('data/rnaseq_counts.tsv'));
  final samples = bl.readTsv(repo('data/rnaseq_samples.tsv'));
  final design = bl.modelMatrix(samples, '~ batch + condition', {'rows': 'sample'});
  printed.writeln('genes ${counts.length} samples ${samples.length}');

  // Counts: size factors, dispersions, and a Wald test of the treatment.
  final fit = bl.nbFit(counts, design);
  printed.writeln('size factors ${(fit['size_factors'] as List).map(fixed).join(' ')}');
  final res = genes(bl.nbTest(fit, 'conditiontreated'));
  final hits = significant(res);
  final up = res.where((r) => hits.contains(r['gene']) && number(r, 'log2fc') > 0).length;
  printed.writeln('negative binomial: up $up down ${hits.length - up}');
  printed.writeln('gene log2fc se');
  for (final r in res.take(8)) {
    printed.writeln('${r['gene']} ${fixed(r['log2fc'], 2)} ${fixed(r['se'], 2)}');
  }

  // Variance-stabilised counts, on a log2 scale, for plots and clustering.
  final top = res.first['gene'] as String;
  final stable = bl.vst(fit) as Matrix;
  final row = stable.rowNames!.indexOf(top);
  double mean(String condition) {
    final values = [
      for (final (i, c) in samples.column('condition').indexed)
        if (c == condition) stable.at(row, i)
    ];
    return values.reduce((a, b) => a + b) / values.length;
  }
  printed.writeln('$top stabilised: control ${fixed(mean('control'), 1)} treated ${fixed(mean('treated'), 1)}');

  // Logarithms of counts per million: a linear model for each gene, with the
  // variances drawn towards a common value.
  final totals = {
    for (final s in counts.columns.skip(1)) s: counts.column(s).fold<int>(0, (a, x) => a + (x as int))
  };
  final logcpm = BlTable(counts.columns, [
    for (final r in counts.toRecords())
      [r['gene'], for (final s in totals.keys) log((r[s] as int) / totals[s]! * 1e6 + 1) / ln2]
  ]);
  final linear = bl.geneLmFit(logcpm, design);
  printed.writeln('linear model: prior variance ${fixed(linear['prior_variance'])} '
      'with ${fixed(linear['prior_df'], 3)} degrees of freedom');
  final moderated = genes(bl.geneLmTest(linear, 'conditiontreated'));
  final found = significant(moderated);
  printed.writeln('significant ${found.length}, also by the count model ${found.intersection(hits).length}');
  printed.writeln('gene log2fc t padj');
  for (final r in moderated.take(5)) {
    printed.writeln('${r['gene']} ${fixed(r['log2fc'])} ${fixed(r['stat'], 3)} ${sci(r['padj'])}');
  }
  final batch = significant(genes(bl.geneLmTest(linear, 'batchb')));
  printed.writeln('genes that differ between the batches ${batch.length}');

  bl.close();
  return printed.toString();
}
