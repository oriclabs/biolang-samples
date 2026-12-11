// Over-representation analysis: is each gene set over-represented in the
// query genes, against a background of every gene that could have been picked?
// p = P(X >= overlap) for X hypergeometric (upper tail, overlap included),
// then Benjamini-Hochberg across all sets, those with no overlap included.

import 'dart:io';

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  // The gene lists are plain text, one gene per line, read by Dart.
  final background = File(repo('data/ora_background.txt')).readAsLinesSync();
  final query = File(repo('data/ora_query.txt')).readAsLinesSync();
  final sets = bl.readGmt(repo('data/ora_sets.gmt')) as Map<String, Object?>;

  final results = (bl.enrich(query, sets, background.length) as BlTable).toRecords()
    ..sort((a, b) {
      final c = (a['fdr'] as double).compareTo(b['fdr'] as double);
      return c != 0 ? c : (a['term'] as String).compareTo(b['term'] as String);
    });

  print('background ${background.length} query ${query.length} sets ${sets.length}');
  print('term size overlap pvalue padj');
  for (final r in results) {
    print('${r['term']} ${(sets[r['term']] as List).length} ${r['overlap']} '
        '${sci(r['p_value'])} ${sci(r['fdr'])}');
  }

  bl.close();
}
