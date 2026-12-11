// FASTQ quality: decode one read's Phred+33 scores, mean quality per read,
// 3' quality trimming, a mean-quality filter and a file summary.
//
// Trimming keeps a read up to the end of the rightmost 5-base window whose
// mean quality is at least 20; a read with no such window is trimmed to
// nothing. trim_quality takes the quality string and returns the part kept.

import 'dart:io';

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();
  final path = repo('data/reads.fastq');

  // read_fastq gives a table: id, description, seq, length, quality.
  final reads = (bl.readFastq(path) as BlTable).toRecords();
  print('reads: ${reads.length}');

  final first = reads[0];
  final scores = bl.parseQual(first['quality']) as List;
  print('${first['id']} length: ${first['length']}');
  print('${first['id']} first 10 phred: ${list(scores.take(10))}');
  print('${first['id']} mean=${fixed(bl.meanPhred(first['quality']))} '
      'min=${bl.minPhred(first['quality'])} max=${bl.maxPhred(first['quality'])}');

  print('mean phred, first 5 reads:');
  for (final r in reads.take(5)) {
    print('${r['id']} ${fixed(bl.meanPhred(r['quality']))}');
  }

  final keptLengths = [
    for (final r in reads) (bl.trimQuality(r['quality'], 20) as String).length
  ];
  final removed = [
    for (var i = 0; i < reads.length; i++) (reads[i]['length'] as int) - keptLengths[i]
  ];
  print("trim: 5-base window mean >= 20, from the 3' end");
  print('read005 length ${reads[4]['length']} -> ${keptLengths[4]}');
  print('reads trimmed: ${removed.where((n) => n > 0).length}');
  print('reads trimmed to nothing: ${keptLengths.where((n) => n == 0).length}');
  print('bases removed: ${removed.fold(0, (a, b) => a + b)}');

  final means = [for (final r in reads) bl.meanPhred(r['quality']) as double];
  final passing = [
    for (var i = 0; i < reads.length; i++)
      if (means[i] >= 25) reads[i]
  ];
  print('filter mean phred >= 25: ${passing.length} of ${reads.length}');
  print('passing bases: ${passing.fold(0, (a, r) => a + (r['length'] as int))}');

  // fastq_stats takes the text of a FASTQ file, here read by Dart.
  final stats = bl.fastqStats(File(path).readAsStringSync()) as Map<String, Object?>;
  print('total_bases: ${stats['total_bases']}');
  print('mean_length: ${fixed(stats['mean_length'])}');
  print('mean phred over all bases: ${fixed(stats['mean_quality'])}');
  print('mean of per-read means: ${fixed(bl.mean(means))}');

  bl.close();
}
