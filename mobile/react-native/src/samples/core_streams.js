// Ported from javascript/core/streams.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Streams: read a FASTQ file record by record instead of loading it.
// fastq() returns a lazy stream; each step pulls only the records it needs.
// Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
// Means over many reads are means of the per-read values.
//
// The stream stays in the engine; JavaScript holds a handle to it and pulls
// records with stream_take, which returns an array of plain objects.

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const path = repo("data/many_reads.fastq");
  const ids = (records) => `[${records.map((r) => r.id).join(", ")}]`;

  // Take a few records; the stream remembers where it stopped.
  const reads = bl.fastq(path);
  print(`first 3 ${ids(bl.streamTake(reads, 3))}`);
  print(`next 2 ${ids(bl.streamTake(reads, 2))}`);

  // The last two reads: skip past the rest without keeping them.
  print(`last 2 ${ids(bl.streamTake(bl.streamSkip(bl.fastq(path), 19998), 2))}`);

  // One pass over the whole file in batches of 5000 reads, one batch in memory
  // at a time. qc_report() takes a whole batch in one call; the running totals,
  // and the mean Phred score of each read (a character's code less 33), are
  // worked out here.
  const meanPhred = (quality) => [...quality].reduce((sum, c) => sum + c.charCodeAt(0) - 33, 0) / quality.length;
  const stream = bl.fastq(path);
  let number = 0, count = 0, bases = 0, good = 0, quality = 0, gc = 0;
  for (let batch = bl.streamTake(stream, 5000); batch.length > 0; batch = bl.streamTake(stream, 5000)) {
    const n = batch.length;
    const qc = bl.qcReport(batch);
    number += 1;
    print(`batch ${number} reads ${n} mean_quality ${fixed(qc.mean_quality, 4)} mean_gc ${fixed(qc.gc_mean, 4)}`);
    count += n;
    bases += qc.total_bases;
    quality += qc.mean_quality * n;
    gc += qc.gc_mean * n;
    good += batch.filter((r) => meanPhred(r.quality) >= 32).length;
  }
  print(`total reads ${count} bases ${bases}`);
  print(`mean_quality ${fixed(quality / count, 4)} mean_gc ${fixed(gc / count, 4)}`);
  print(`reads with mean quality >= 32: ${good}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
