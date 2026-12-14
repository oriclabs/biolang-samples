// Two steps of an RNA-seq analysis that decide what the list of genes looks
// like: how the samples are made comparable, and how far the changes of genes
// with few reads are pulled towards zero.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();
  final counts = bl.readTsv(repo('data/rnaseq_counts.tsv'));
  final samples = bl.readTsv(repo('data/rnaseq_samples.tsv'));

  // Trimmed means of M values (Robinson & Oshlack 2010).
  final factors = bl.tmmFactors(counts)['factors'] as List;
  print('tmm ${factors.map(fixed).join(' ')}');

  // A model of the counts, and its changes with and without shrinking (Love et al. 2014).
  final design = bl.modelMatrix(samples, '~ batch + condition', {'rows': 'sample'});
  final fit = bl.nbFit(counts, design);
  final shrunken = bl.nbShrink(fit, 'conditiontreated', {'prior': 'normal'});
  // The table has the genes in the order of the counts.
  for (final row in (shrunken['results'] as BlTable).toRecords().take(6)) {
    print('${row['gene']} log2 change ${fixed(row['unshrunk'], 2)}, shrunken ${fixed(row['log2fc'], 2)}');
  }

  bl.close();
}
