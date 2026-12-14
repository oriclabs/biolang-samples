// Which gene sets sit at the top or at the bottom of a ranking? Gene set
// enrichment analysis (Subramanian et al. 2005) of 400 genes and five sets.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();
  final ranking = bl.readTsv(repo('data/gene_ranking.tsv'));
  final sets = bl.readGmt(repo('data/ranking_sets.gmt'));

  final results = bl.gsea(ranking, sets).toRecords()
    ..sort((a, b) => (a['term'] as String).compareTo(b['term'] as String));
  for (final row in results) {
    final edge = (row['leading_edge'] as String).split(',');
    // The p-value comes from shuffled scores, so it is not the same to the last
    // digit everywhere; on which side of 0.05 it is does not change.
    final found = (row['p_value'] as double) < 0.05 ? 'enriched' : 'not enriched';
    print('${row['term']} score ${fixed(row['es'])}, leading edge ${edge.length}, $found');
  }

  bl.close();
}
