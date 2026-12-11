// FASTA: read a multi-record file, report length, GC and N bases per record,
// file totals and N50, and keep the long GC-rich records.
//
// GC is G+C over the bases whose GC state is known, so the N run in contig05
// is left out of its denominator. read_fasta uppercases soft-masked
// (lowercase) bases as it reads.
//
// Not in the WebAssembly build: fasta_stats, so the totals are computed from
// the length and GC columns with sum/min/max/mean/median (the same numbers);
// write_fasta and mkdir (WebAssembly cannot write files), so the BioLang
// version's last step, writing the kept records and reading them back, is
// left out.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

// Relative paths are read from cwd: the repository root.
const bl = await BioLang.create({ cwd: root() });

// A table comes back as BioTableValue; toRows() gives one object per record,
// with seq as a DNA value.
const contigs = bl.readFasta("data/assembly_contigs.fa").toRows();
console.log(`records: ${contigs.length}`);
for (const c of contigs) {
  const n = bl.baseCounts(c.seq).N;
  console.log(`${c.id} length=${c.length} gc=${fixed(bl.gcContent(c.seq), 4)} n=${n}`);
}

const lengths = contigs.map((c) => c.length);
console.log(`total_bp: ${bl.sum(lengths)}`);
console.log(`min_length: ${bl.min(lengths)}`);
console.log(`max_length: ${bl.max(lengths)}`);
console.log(`mean_length: ${fixed(bl.mean(lengths), 4)}`);
console.log(`median_length: ${fixed(bl.median(lengths), 4)}`);
console.log(`n50: ${bl.n50(lengths)}`);
console.log(`mean_gc: ${fixed(bl.mean(contigs.map((c) => bl.gcContent(c.seq))), 4)}`);

const kept = contigs.filter((c) => c.length >= 300 && bl.gcContent(c.seq) >= 0.45);
console.log("filter: length >= 300 and gc >= 0.45");
console.log(`kept: ${kept.length} [${kept.map((c) => c.id).join(", ")}]`);
