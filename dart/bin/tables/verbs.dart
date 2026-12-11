// The table verbs on a small gene table: filter, mutate, group_by +
// summarize, arrange / sort_by and select. Each verb takes a table and
// returns a new one, so they chain with |>. The table starts as Dart
// records; the steps that take a lambda run as BioLang code in the session.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  final genes = BlTable.fromRecords([
    {'gene': 'TP53', 'tissue': 'tumor', 'count': 120, 'length_kb': 2.5},
    {'gene': 'MYC', 'tissue': 'normal', 'count': 45, 'length_kb': 1.5},
    {'gene': 'EGFR', 'tissue': 'tumor', 'count': 300, 'length_kb': 4.0},
    {'gene': 'KRAS', 'tissue': 'normal', 'count': 80, 'length_kb': 1.2},
    {'gene': 'BRCA1', 'tissue': 'tumor', 'count': 15, 'length_kb': 7.1},
  ]);
  bl['genes'] = genes;
  print('rows ${bl.nrow(genes)} columns ${bl.colnames(genes)}');

  // filter keeps the rows the lambda accepts; mutate adds a computed column.
  final expressed = bl.eval('genes '
      '|> filter(|r| r.count > 50) '
      '|> mutate("per_kb", |r| r.count / r.length_kb)') as BlTable;
  print('filter count > 50, mutate per_kb = count / length_kb');
  for (final r in expressed.toRecords()) {
    print('${r['gene']} ${r['tissue']} ${r['count']} ${fixed(r['per_kb'])}');
  }

  // group_by makes one group per tissue; summarize turns each into one row.
  // Groups come back keyed by tissue, so sort them before printing.
  final byTissue = bl.arrange(bl.eval('''
    genes
      |> group_by("tissue")
      |> summarize(|tissue, rows| {
          tissue: tissue,
          n_genes: nrow(rows),
          total_count: sum(col(rows, "count")),
          mean_length_kb: mean(col(rows, "length_kb")),
      })'''), 'tissue') as BlTable;
  print('group_by tissue, summarize');
  for (final r in byTissue.toRecords()) {
    print('${r['tissue']} ${r['n_genes']} ${r['total_count']} ${fixed(r['mean_length_kb'])}');
  }

  // arrange sorts by columns; a leading - sorts that column descending.
  print('arrange by tissue, then count descending');
  for (final r in (bl.arrange(genes, 'tissue', ['-count']) as BlTable).toRecords()) {
    print('${r['tissue']} ${r['gene']} ${r['count']}');
  }

  // sort_by sorts by a key computed from each row; select keeps columns.
  final shortest =
      bl.select(bl.eval('genes |> sort_by(|r| r.length_kb)'), 'gene', ['length_kb']) as BlTable;
  print('sort_by length_kb, select gene and length_kb: columns ${bl.colnames(shortest)}');
  for (final r in shortest.toRecords()) {
    print('${r['gene']} ${fixed(r['length_kb'], 1)}');
  }

  bl.close();
}
