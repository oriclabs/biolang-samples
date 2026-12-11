// Ported from dart/bin/formats/fasta.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// FASTA: read a multi-record file, report length, GC and N bases per record,
// file totals and N50, keep the long GC-rich records, write them out and read
// the written file back.
//
// GC is G+C over the bases whose GC state is known, so the N run in contig05
// is left out of its denominator. read_fasta uppercases soft-masked
// (lowercase) bases as it reads.

import 'dart:io';

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();
  final path = repo('data/assembly_contigs.fa');

  // read_fasta gives a table: id, description, seq (a Dna value), length.
  final contigs = bl.readFasta(path) as BlTable;
  printed.writeln('records: ${contigs.length}');
  for (final c in contigs.toRecords()) {
    final n = (bl.baseCounts(c['seq']) as Map)['N'];
    printed.writeln('${c['id']} length=${c['length']} gc=${fixed(bl.gcContent(c['seq']))} n=$n');
  }

  final stats = bl.fastaStats(path) as Map<String, Object?>;
  printed.writeln('total_bp: ${stats['total_bp']}');
  printed.writeln('min_length: ${stats['min_length']}');
  printed.writeln('max_length: ${stats['max_length']}');
  printed.writeln('mean_length: ${fixed(stats['mean_length'])}');
  printed.writeln('median_length: ${fixed(stats['median_length'])}');
  printed.writeln('n50: ${bl.n50(contigs.column('length'))}');
  printed.writeln('mean_gc: ${fixed(stats['mean_gc'])}');

  final kept = contigs
      .toRecords()
      .where((c) => (c['length'] as int) >= 300 && (bl.gcContent(c['seq']) as double) >= 0.45)
      .toList();
  printed.writeln('filter: length >= 300 and gc >= 0.45');
  printed.writeln('kept: ${kept.length} [${kept.map((c) => c['id']).join(', ')}]');

  final out = repo('out/dart/formats');
  Directory(out).createSync(recursive: true);
  bl.writeFasta(kept, '$out/filtered.fa');
  printed.writeln('read back: ${(bl.readFasta('$out/filtered.fa') as BlTable).length}');

  bl.close();
  return printed.toString();
}
