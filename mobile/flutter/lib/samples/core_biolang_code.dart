// Ported from dart/bin/core/biolang_code.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Running BioLang code from Dart. The other samples call BioLang's builtins
// as methods and need none of this; code is for what those cannot do, or do
// more slowly (see "SDK methods or BioLang code?" in the README).
// Data always goes in as a variable or an argument, never pasted into the code
// with string interpolation: it then arrives as it is, whatever quotes it
// holds, and text from a file or a user can never run as code.
// Errors and sessions have a sample of their own: core/errors_sessions.

import '../support.dart';

var printed = StringBuffer();

const functions = '''
fn reads_per_kb(count, length_kb) {
    if length_kb <= 0.0 { error("length_kb must be above 0") }
    count / length_kb
}

fn per_kb_by_tissue(genes) {
    genes
        |> filter(|g| g.count > 20)
        |> mutate("per_kb", |g| g.count / g.length_kb)
        |> group_by("tissue")
        |> summarize(|tissue, rows| {tissue: tissue, genes: nrow(rows), mean_per_kb: mean(col(rows, "per_kb"))})
        |> arrange("tissue")
}
''';

/// Reads per kilobase of a gene: an ordinary Dart function around the BioLang
/// one, so its callers see no BioLang code.
double readsPerKb(Session bl, int count, double lengthKb) =>
    bl.call('reads_per_kb', [count, lengthKb]) as double;

/// The job with SDK methods. The steps that take a function are Dart, and
/// every step sends the table over again.
List<Map<String, Object?>> byMethods(Session bl, List<Map<String, Object?>> genes) {
  final kept = BlTable.fromRecords([
    for (final g in genes)
      if ((g['count'] as int) > 20) {...g, 'per_kb': (g['count'] as int) / (g['length_kb'] as double)}
  ]);
  final groups = bl.groupBy(kept, 'tissue') as Map;
  return [
    for (final tissue in groups.keys.cast<String>().toList()..sort())
      {
        'tissue': tissue,
        'genes': bl.nrow(groups[tissue]),
        'mean_per_kb': bl.mean(bl.col(groups[tissue], 'per_kb')),
      }
  ];
}

/// The job as a pipeline: the BioLang function gets the table once and does
/// every step.
List<Map<String, Object?>> byPipeline(Session bl, List<Map<String, Object?>> genes) =>
    (bl.call('per_kb_by_tissue', [BlTable.fromRecords(genes)]) as BlTable).toRecords();

String run() {
  printed = StringBuffer();
  final genes = <Map<String, Object?>>[
    {'gene': 'TP53', 'tissue': 'tumor', 'count': 120, 'length_kb': 2.5},
    {'gene': 'MYC', 'tissue': 'normal', 'count': 45, 'length_kb': 1.5},
    {'gene': 'EGFR', 'tissue': 'tumor', 'count': 300, 'length_kb': 4.0},
    {'gene': 'KRAS', 'tissue': 'normal', 'count': 80, 'length_kb': 1.25},
    {'gene': 'BRCA1', 'tissue': 'tumor', 'count': 15, 'length_kb': 7.1},
  ];
  final bl = openSession();

  // 1. eval() runs code and returns the value of its last expression.
  printed.writeln('1. run BioLang code');
  printed.writeln('gc content of GGCCATTA ${bl.eval('gc_content(dna"GGCCATTA")')}');

  // 2. session['name'] = value makes a BioLang variable from a Dart value. A
  //    map becomes a Record, null nil, and a BlTable a Table.
  printed.writeln('2. send data in');
  bl['count'] = 42;
  bl['ratio'] = 0.5;
  bl['name'] = 'O\'Brien said "hi" {1 + 1}';
  bl['scores'] = [5.1, 4.8, 6.2];
  bl['gene'] = {'name': 'TP53', 'start': 7668402};
  bl['missing'] = null;
  bl['genes'] = BlTable.fromRecords(genes);
  printed.writeln('count ${bl.eval('typeof(count)')}');
  printed.writeln('ratio ${bl.eval('typeof(ratio)')}');
  printed.writeln('name ${bl.eval('typeof(name)')}, ${bl.eval('len(name)')} characters');
  printed.writeln('scores ${bl.eval('typeof(scores)')}');
  printed.writeln('gene ${bl.eval('typeof(gene)')}');
  printed.writeln('missing ${bl.eval('typeof(missing)')}');
  printed.writeln('genes ${bl.eval('typeof(genes)')}');

  // 3. Results come back as double, int, String, List, Map, null and BlTable.
  printed.writeln('3. get data out');
  final number = bl.eval('mean(scores)') as double;
  final text = bl.eval('gene.name') as String;
  final sorted = (bl.eval('sort(scores)') as List).cast<double>();
  final longer = bl.eval('{name: gene.name, end: gene.start + 19149}') as Map;
  final rows = (bl.eval('genes') as BlTable).toRecords();
  printed.writeln('number ${fixed(number)}');
  printed.writeln('text $text');
  printed.writeln('list $sorted');
  printed.writeln('record ${longer['name']} ${longer['end']}');
  printed.writeln('missing ${bl.eval('missing') == null}');
  printed.writeln('table ${rows.length} rows, first ${rows[0]['gene']} ${rows[0]['count']}');

  // 4. Functions defined once stay in the session; call() runs one by name
  //    with a list of Dart values.
  bl.eval(functions);
  printed.writeln('4. define a BioLang function once');
  printed.writeln('reads_per_kb(120, 2.5) ${fixed(bl.call('reads_per_kb', [120, 2.5]))}');

  // 5. The Dart function around it, readsPerKb, is above.
  printed.writeln('5. wrap it in a function');
  for (final g in genes) {
    printed.writeln('${g['gene']} ${fixed(readsPerKb(bl, g['count'] as int, g['length_kb'] as double))}');
  }

  // 6. A Variant has no Dart type. It stays in the engine; Dart gets an
  //    Opaque, a handle with the value's fields, which goes back to code or to
  //    a builtin as it is. release() lets the engine forget it before the
  //    session closes. An interval tree is a table, so it comes out as one and
  //    goes back in as one.
  printed.writeln('6. values that stay in the engine');
  final v = bl.eval('variant("chr1", 150, "A", "G")') as Opaque;
  bl['v'] = v;
  final chrom = v.fields!['chrom'], pos = v.fields!['pos'] as int;
  printed.writeln('variant $chrom $pos snp ${bl.eval('is_snp(v)')} transition ${bl.call('is_transition', [v])}');
  final tree = bl.call('interval_tree', [
    BlTable.fromRecords([
      {'chrom': 'chr1', 'start': 100, 'end': 200, 'name': 'GENE_A'},
      {'chrom': 'chr1', 'start': 400, 'end': 900, 'name': 'GENE_B'},
    ])
  ]);
  final hits = bl.call('query_overlaps', [tree, chrom, pos - 1, pos]) as BlTable;
  printed.writeln('interval tree ${hits.column('name')[0]}');
  bl.release(v);

  // 7. An error in the code is a BioLangException, with kind and message.
  printed.writeln('7. an error in the code');
  try {
    readsPerKb(bl, 120, 0);
  } on BioLangException catch (e) {
    printed.writeln('caught: ${e.message.contains('length_kb must be above 0')}');
  }

  // 8. One job twice: reads per kb of the genes with count > 20, averaged for
  //    each tissue.
  printed.writeln('8. one job, two ways');
  for (final (way, job) in [('methods', byMethods), ('pipeline', byPipeline)]) {
    printed.writeln(way);
    for (final r in job(bl, genes)) {
      printed.writeln('${r['tissue']} ${r['genes']} ${fixed(r['mean_per_kb'])}');
    }
  }

  bl.close();
  return printed.toString();
}
