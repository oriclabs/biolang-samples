// The airway study (Himes et al. 2014): which genes does the steroid
// dexamethasone switch on or off in human airway smooth muscle cells? Four cell
// lines, each untreated and treated, so the design is ~ cell + dex.
//
// A negative binomial model of the counts (nb_fit), and a linear model of their
// logarithms for each gene (gene_lm_fit). Significant means an adjusted p-value
// below 0.05.

import 'dart:math';

import 'package:biolang_samples/samples.dart';

/// Genes the paper names as answering to the steroid.
const named = {
  'DUSP1': 'ENSG00000120129',
  'KLF15': 'ENSG00000163884',
  'PER1': 'ENSG00000179094',
  'TSC22D3': 'ENSG00000157514',
  'CRISPLD2': 'ENSG00000103196',
};

void main() {
  final bl = openSession();

  final all = bl.readTsv(repo('data/airway_counts.tsv')).toRecords();
  final samples = bl.readTsv(repo('data/airway_samples.tsv'));
  final names = samples.column('sample').cast<String>();
  final design = bl.modelMatrix(samples, '~ cell + dex', {
    'rows': 'sample',
    'reference': {'dex': 'untrt'}
  });
  int reads(Map<String, Object?> gene) => names.fold(0, (sum, s) => sum + (gene[s] as int));
  int total(List<Map<String, Object?>> genes) => genes.fold(0, (sum, gene) => sum + reads(gene));
  print('genes ${all.length} samples ${names.length} reads ${total(all)}');

  // Genes with hardly any reads say nothing.
  final counts = all.where((gene) => reads(gene) >= 10).toList();
  print('genes with at least 10 reads ${counts.length}');

  // The count model. Its size factors say how deeply each sample was sequenced.
  final columns = ['gene', ...names];
  final fit = bl.nbFit(BlTable(columns, [for (final gene in counts) [for (final c in columns) gene[c]]]), design);
  final factors = (fit['size_factors'] as List).cast<double>();
  print('size factors ${factors.map(fixed).join(' ')}');
  final counted = (bl.nbTest(fit, 'dextrt')['results'] as BlTable).toRecords();

  // Logarithms of counts per million: a linear model for each gene, with the
  // variances drawn towards a common value. The totals are evened out with the
  // size factors: a few busy genes can make up a large part of a plain total.
  final depth = total(counts) / names.length;
  final logcpm = BlTable(columns, [
    for (final gene in counts)
      [gene['gene'], for (final (i, s) in names.indexed) log((gene[s] as int) / (factors[i] * depth) * 1e6 + 1) / ln2]
  ]);
  final linear = bl.geneLmFit(logcpm, design);
  print('linear model: prior variance ${fixed(linear['prior_variance'])} '
      'with ${fixed(linear['prior_df'], 3)} degrees of freedom');
  final res = (bl.geneLmTest(linear, 'dextrt')['results'] as BlTable).toRecords()
    ..sort((a, b) => (a['pvalue'] as double).compareTo(b['pvalue'] as double));
  final hits = res.where((r) => (r['padj'] as double) < 0.05).toList();
  final up = hits.where((r) => (r['log2fc'] as double) > 0).length;
  print('significant ${hits.length}: up $up down ${hits.length - up}');
  print('gene log2fc t padj');
  for (final r in res.take(8)) {
    print('${r['gene']} ${fixed(r['log2fc'])} ${fixed(r['stat'], 3)} ${sci(r['padj'])}');
  }

  // The genes the paper names, by both models.
  Object? change(List<Map<String, Object?>> table, String gene) =>
      table.firstWhere((r) => r['gene'] == gene)['log2fc'];
  print('gene log2fc by the linear model, by the count model');
  for (final MapEntry(key: name, value: gene) in named.entries) {
    print('$name ${fixed(change(res, gene), 1)} ${fixed(change(counted, gene), 1)}');
  }

  bl.close();
}
