// Ported from dart/bin/core/streams.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Streams: read a FASTQ file record by record instead of loading it.
// fastq() returns a lazy stream; each step pulls only the records it needs.
// Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
// Means over many reads are means of the per-read values.
//
// A stream has no Dart form (it would come out as an Opaque, which cannot
// be sent back), so it lives in the session and the steps over it are
// BioLang code; Dart gets the plain results.

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();
  bl['path'] = repo('data/many_reads.fastq');

  // Take a few records; the stream remembers where it stopped.
  bl.eval('let reads = fastq(path)');
  printed.writeln('first 3 ${bl.eval('stream_take(reads, 3) |> map(|r| r.id)')}');
  printed.writeln('next 2 ${bl.eval('stream_take(reads, 2) |> map(|r| r.id)')}');

  // The last two reads: skip past the rest without keeping them.
  printed.writeln('last 2 ${bl.eval('fastq(path) |> stream_skip(19998) |> stream_take(2) |> map(|r| r.id)')}');

  // Batches of 5000 reads, one batch in memory at a time.
  final batches = bl.eval('''
    stream_batch(fastq(path), 5000, |batch| {
        reads: len(batch),
        quality: batch |> map(|r| mean_phred(r.quality)) |> mean(),
        gc: batch |> map(|r| gc_content(r.seq)) |> mean()
    })''') as List;
  for (var i = 0; i < batches.length; i++) {
    final b = batches[i] as Map;
    printed.writeln('batch ${i + 1} reads ${b['reads']} mean_quality ${fixed(b['quality'])} mean_gc ${fixed(b['gc'])}');
  }

  // One pass over the whole file, keeping running totals only.
  final totals = bl.eval('''
    fastq(path) |> reduce({reads: 0, bases: 0, quality: 0.0, gc: 0.0, good: 0}, |t, r| {
        let q = mean_phred(r.quality)
        {
            reads: t.reads + 1,
            bases: t.bases + r.length,
            quality: t.quality + q,
            gc: t.gc + gc_content(r.seq),
            good: t.good + if q >= 32.0 { 1 } else { 0 }
        }
    })''') as Map<String, Object?>;
  final reads = totals['reads'] as int;
  printed.writeln('total reads $reads bases ${totals['bases']}');
  printed.writeln('mean_quality ${fixed((totals['quality'] as double) / reads)} '
      'mean_gc ${fixed((totals['gc'] as double) / reads)}');
  printed.writeln('reads with mean quality >= 32: ${totals['good']}');

  bl.close();
  return printed.toString();
}
