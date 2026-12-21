// Ported from javascript/formats/fastq.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// FASTQ quality: decode one read's Phred+33 scores, mean quality per read,
// 3' quality trimming, a mean-quality filter and a file summary.
//
// Trimming keeps a read up to the end of the rightmost 5-base window whose
// mean quality is at least 20; a read with no such window is trimmed to
// nothing. trim_quality takes the quality string and returns the part kept.

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  // One object per read: id, description, seq, length and the quality string.
  const reads = bl.readFastq(repo("data/reads.fastq")).toRows();
  print(`reads: ${reads.length}`);

  const firstRead = reads[0];
  const scores = bl.parseQual(firstRead.quality);
  print(`${firstRead.id} length: ${firstRead.length}`);
  print(`${firstRead.id} first 10 phred: [${scores.slice(0, 10).join(", ")}]`);
  const q = firstRead.quality;
  print(`${firstRead.id} mean=${fixed(bl.meanPhred(q), 4)} min=${bl.minPhred(q)} max=${bl.maxPhred(q)}`);

  print("mean phred, first 5 reads:");
  for (const r of reads.slice(0, 5)) print(`${r.id} ${fixed(bl.meanPhred(r.quality), 4)}`);

  const keptLengths = reads.map((r) => bl.trimQuality(r.quality, 20).length);
  const removed = reads.map((r, i) => r.length - keptLengths[i]);
  print("trim: 5-base window mean >= 20, from the 3' end");
  print(`read005 length ${reads[4].length} -> ${keptLengths[4]}`);
  print(`reads trimmed: ${removed.filter((n) => n > 0).length}`);
  print(`reads trimmed to nothing: ${keptLengths.filter((n) => n === 0).length}`);
  print(`bases removed: ${bl.sum(removed)}`);

  const passing = reads.filter((r) => bl.meanPhred(r.quality) >= 25);
  print(`filter mean phred >= 25: ${passing.length} of ${reads.length}`);
  print(`passing bases: ${bl.sum(passing.map((r) => r.length))}`);

  // fastq_stats takes the file's text.
  const stats = bl.fastqStats(bl.readText(repo("data/reads.fastq")));
  print(`total_bases: ${stats.total_bases}`);
  print(`mean_length: ${fixed(stats.mean_length, 4)}`);
  print(`mean phred over all bases: ${fixed(stats.mean_quality, 4)}`);
  print(`mean of per-read means: ${fixed(bl.mean(reads.map((r) => bl.meanPhred(r.quality))), 4)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
