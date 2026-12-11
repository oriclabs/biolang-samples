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
  const print = (line) => printed.push(line);

  const bl = await BioLang.create();
  const path = repo("data/many_reads.fastq");
  const ids = (records) => `[${records.map((r) => r.id).join(", ")}]`;

  // Take a few records; the stream remembers where it stopped.
  const reads = bl.fastq(path);
  print(`first 3 ${ids(bl.streamTake(reads, 3))}`);
  print(`next 2 ${ids(bl.streamTake(reads, 2))}`);

  // The last two reads: skip past the rest without keeping them.
  print(`last 2 ${ids(bl.streamTake(bl.streamSkip(bl.fastq(path), 19998), 2))}`);

  // Batches of 5000 reads, one batch in memory at a time. stream_batch with a
  // lambda is BioLang code, so it runs with evalValue; the path goes in with setValue.
  bl.setValue("path", path);
  const batches = bl.evalValue(`
    stream_batch(fastq(path), 5000, |batch| {
      reads: len(batch),
      quality: batch |> map(|r| mean_phred(r.quality)) |> mean(),
      gc: batch |> map(|r| gc_content(r.seq)) |> mean()
    })
  `);
  batches.forEach((b, i) => {
    print(`batch ${i + 1} reads ${b.reads} mean_quality ${fixed(b.quality, 4)} mean_gc ${fixed(b.gc, 4)}`);
  });

  // One pass over the whole file, keeping running totals only: JavaScript pulls
  // 1000 records at a time until the stream is empty.
  const totals = { reads: 0, bases: 0, quality: 0.0, gc: 0.0, good: 0 };
  const stream = bl.fastq(path);
  for (let chunk = bl.streamTake(stream, 1000); chunk.length > 0; chunk = bl.streamTake(stream, 1000)) {
    for (const r of chunk) {
      const q = bl.meanPhred(r.quality);
      totals.reads += 1;
      totals.bases += r.length;
      totals.quality += q;
      totals.gc += bl.gcContent(r.seq);
      if (q >= 32.0) totals.good += 1;
    }
  }
  print(`total reads ${totals.reads} bases ${totals.bases}`);
  print(`mean_quality ${fixed(totals.quality / totals.reads, 4)} mean_gc ${fixed(totals.gc / totals.reads, 4)}`);
  print(`reads with mean quality >= 32: ${totals.good}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
