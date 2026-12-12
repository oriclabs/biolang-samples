// Ported from dart/bin/core/streams.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Streams: read a FASTQ file record by record instead of loading it.
// fastq() returns a lazy stream; each step pulls only the records it needs.
// Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
// Means over many reads are means of the per-read values.
// The single pass at the end can be faster in BioLang code: see "SDK methods
// or BioLang code?" in the README, and core/biolang_code.
//
// The stream stays in the session: Dart gets an Opaque, a handle to it, and
// pulls records with streamTake, which gives a list of maps.

import '../support.dart';

/// The mean Phred score of a read's quality string.
var printed = StringBuffer();

double meanPhred(String quality) => quality.codeUnits.fold(0, (sum, c) => sum + c - 33) / quality.length;

String run() {
  printed = StringBuffer();
  final bl = openSession();
  final path = repo('data/many_reads.fastq');
  List<Object?> ids(List<Object?> records) => [for (final r in records) (r as Map)['id']];

  // Take a few records; the stream remembers where it stopped.
  final reads = bl.fastq(path);
  printed.writeln('first 3 ${ids(bl.streamTake(reads, 3))}');
  printed.writeln('next 2 ${ids(bl.streamTake(reads, 2))}');

  // The last two reads: skip past the rest without keeping them.
  printed.writeln('last 2 ${ids(bl.streamTake(bl.streamSkip(bl.fastq(path), 19998), 2))}');

  // One pass over the whole file in batches of 5000 reads, one batch in memory
  // at a time. qc_report() takes a whole batch in one call; the running totals,
  // and the mean Phred score of each read (a character's code less 33), are
  // worked out here.
  final stream = bl.fastq(path);
  var number = 0, count = 0, bases = 0, good = 0;
  var quality = 0.0, gc = 0.0;
  for (var batch = bl.streamTake(stream, 5000); batch.isNotEmpty; batch = bl.streamTake(stream, 5000)) {
    final qc = bl.qcReport(batch);
    final meanQuality = qc['mean_quality'] as double, meanGc = qc['gc_mean'] as double;
    number++;
    printed.writeln('batch $number reads ${batch.length} mean_quality ${fixed(meanQuality)} mean_gc ${fixed(meanGc)}');
    count += batch.length;
    bases += qc['total_bases'] as int;
    quality += meanQuality * batch.length;
    gc += meanGc * batch.length;
    good += batch.where((r) => meanPhred((r as Map)['quality'] as String) >= 32.0).length;
  }
  printed.writeln('total reads $count bases $bases');
  printed.writeln('mean_quality ${fixed(quality / count)} mean_gc ${fixed(gc / count)}');
  printed.writeln('reads with mean quality >= 32: $good');

  bl.close();
  return printed.toString();
}
