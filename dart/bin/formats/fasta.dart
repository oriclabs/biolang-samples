// FASTA: read a multi-record file, report length, GC and N bases per record,
// file totals and N50, keep the long GC-rich records, write them out and read
// the written file back.
//
// GC is G+C over the bases whose GC state is known, so the N run in contig05
// is left out of its denominator. read_fasta uppercases soft-masked
// (lowercase) bases as it reads.

import 'dart:io';

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();
  final path = repo('data/assembly_contigs.fa');

  // read_fasta gives a table: id, description, seq (a Dna value), length.
  final contigs = bl.readFasta(path) as BlTable;
  print('records: ${contigs.length}');
  for (final c in contigs.toRecords()) {
    final n = (bl.baseCounts(c['seq']) as Map)['N'];
    print('${c['id']} length=${c['length']} gc=${fixed(bl.gcContent(c['seq']))} n=$n');
  }

  final stats = bl.fastaStats(path) as Map<String, Object?>;
  print('total_bp: ${stats['total_bp']}');
  print('min_length: ${stats['min_length']}');
  print('max_length: ${stats['max_length']}');
  print('mean_length: ${fixed(stats['mean_length'])}');
  print('median_length: ${fixed(stats['median_length'])}');
  print('n50: ${bl.n50(contigs.column('length'))}');
  print('mean_gc: ${fixed(stats['mean_gc'])}');

  final kept = contigs
      .toRecords()
      .where((c) => (c['length'] as int) >= 300 && (bl.gcContent(c['seq']) as double) >= 0.45)
      .toList();
  print('filter: length >= 300 and gc >= 0.45');
  print('kept: ${kept.length} [${kept.map((c) => c['id']).join(', ')}]');

  final out = repo('out/dart/formats');
  Directory(out).createSync(recursive: true);
  bl.writeFasta(kept, '$out/filtered.fa');
  print('read back: ${(bl.readFasta('$out/filtered.fa') as BlTable).length}');

  bl.close();
}
