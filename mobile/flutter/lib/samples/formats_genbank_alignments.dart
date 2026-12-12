// Ported from dart/bin/formats/genbank_alignments.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// GenBank and alignment files: the features of a yeast gene record and the
// proteins of its coding sequences, then an RNA family's alignment. Each file
// is written in another format (EMBL, Clustal) and read back.
//
// Records and alignments come to Dart as maps. Positions are 1-based with both
// ends included, as in the GenBank file.

import 'dart:io';

import '../support.dart';

var printed = StringBuffer();

List<Map> coding(Map record) =>
    [for (final f in record['features'] as List) if (f['type'] == 'CDS') f as Map];

String run() {
  printed = StringBuffer();
  final bl = openSession();

  // The protein of each CDS. featureTranslate() starts at /codon_start.
  List<String> proteins(Map record) =>
      [for (final f in coding(record)) bl.featureTranslate(record, f).seq];

  final record = bl.readGenbank(repo('data/yeast_axl2.gb')).first as Map;
  printed.writeln('record ${record['id']} ${record['length']} bases of ${record['organism']}');
  final types = <String, int>{};
  for (final f in record['features'] as List) {
    types.update(f['type'] as String, (n) => n + 1, ifAbsent: () => 1);
  }
  printed.writeln('features ${[for (final t in types.keys.toList()..sort()) '$t ${types[t]}'].join(', ')}');
  final made = proteins(record);
  for (final (i, f) in coding(record).indexed) {
    final qualifiers = f['qualifiers'] as Map;
    final bases = (bl.featureSeq(record, f) as Dna).length;
    printed.writeln('CDS ${qualifiers['product'][0]} ${f['start']}..${f['end']} ${f['strand']} $bases bases '
        '${made[i].length} residues ${made[i].substring(0, 10)} '
        'as the file says: ${made[i] == qualifiers['translation'][0]}');
  }

  Directory(repo('out/dart/formats')).createSync(recursive: true);
  final embl = repo('out/dart/formats/yeast_axl2.embl');
  bl.writeGenbank(record, embl);
  final back = bl.readGenbank(embl).first as Map;
  printed.writeln('read back from EMBL: ${back['id']} ${(back['features'] as List).length} features');
  final same = back['seq'] == record['seq'] && proteins(back).join(' ') == made.join(' ');
  printed.writeln('same sequence and proteins: $same');

  final aln = bl.readAlignment(repo('data/tcv_hairpin.sto'));
  final rows = aln['sequences'] as List;
  printed.writeln('alignment ${aln['n_seqs']} sequences ${aln['length']} columns');
  for (final (i, name) in (aln['names'] as List).indexed) {
    printed.writeln('$name ${(rows[i] as String).replaceAll('-', '').length} bases');
  }
  final alike = bl.conservationScores(aln).where((score) => score == 1.0).length;
  printed.writeln('columns where every base is the same: $alike');
  final pairs = (aln['column_annotations'] as Map)['SS_cons'] as String;
  printed.writeln('base pairs in the consensus structure: ${'<'.allMatches(pairs).length}');

  final clustal = repo('out/dart/formats/tcv_hairpin.aln');
  bl.writeAlignment(aln, clustal);
  final again = bl.readAlignment(clustal);
  final unchanged = list(again['names'] as List) == list(aln['names'] as List) &&
      list(again['sequences'] as List) == list(rows);
  printed.writeln('read back from Clustal, the same: $unchanged');

  bl.close();
  return printed.toString();
}
