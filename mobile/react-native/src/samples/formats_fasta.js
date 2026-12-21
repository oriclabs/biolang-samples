// Ported from javascript/formats/fasta.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// FASTA: read a multi-record file, report length, GC and N bases per record,
// file totals and N50, keep the long GC-rich records, write them out and read
// the written file back.
//
// GC is G+C over the bases whose GC state is known, so the N run in contig05
// is left out of its denominator. read_fasta uppercases soft-masked
// (lowercase) bases as it reads.

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  // A table comes back as BioTableValue; toRows() gives one object per record,
  // with seq as a DNA value.
  const path = repo("data/assembly_contigs.fa");
  const contigs = bl.readFasta(path).toRows();
  print(`records: ${contigs.length}`);
  for (const c of contigs) {
    const n = bl.baseCounts(c.seq).N;
    print(`${c.id} length=${c.length} gc=${fixed(bl.gcContent(c.seq), 4)} n=${n}`);
  }

  const stats = bl.fastaStats(path);
  print(`total_bp: ${stats.total_bp}`);
  print(`min_length: ${stats.min_length}`);
  print(`max_length: ${stats.max_length}`);
  print(`mean_length: ${fixed(stats.mean_length, 4)}`);
  print(`median_length: ${fixed(stats.median_length, 4)}`);
  print(`n50: ${bl.n50(contigs.map((c) => c.length))}`);
  print(`mean_gc: ${fixed(stats.mean_gc, 4)}`);

  const kept = contigs.filter((c) => c.length >= 300 && bl.gcContent(c.seq) >= 0.45);
  print("filter: length >= 300 and gc >= 0.45");
  print(`kept: ${kept.length} [${kept.map((c) => c.id).join(", ")}]`);

  const out = repo("out/react-native/formats");
  bl.mkdir(out);
  bl.writeFasta(kept, `${out}/filtered.fa`);
  print(`read back: ${bl.readFasta(`${out}/filtered.fa`).length}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
