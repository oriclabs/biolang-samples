// FASTA: read a multi-record file, report length, GC and N bases per record,
// file totals and N50, keep the long GC-rich records, write them out and read
// the written file back.
//
// GC is G+C over the bases whose GC state is known, so the N run in contig05
// is left out of its denominator. read_fasta uppercases soft-masked
// (lowercase) bases as it reads.

import { mkdirSync } from "node:fs";
import { join } from "node:path";
import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

// Relative paths are read from cwd: the repository root.
const bl = await BioLang.create({ cwd: root(), write: true });

// A table comes back as BioTableValue; toRows() gives one object per record,
// with seq as a DNA value.
const contigs = bl.readFasta("data/assembly_contigs.fa").toRows();
console.log(`records: ${contigs.length}`);
for (const c of contigs) {
  const n = bl.baseCounts(c.seq).N;
  console.log(`${c.id} length=${c.length} gc=${fixed(bl.gcContent(c.seq), 4)} n=${n}`);
}

const stats = bl.fastaStats("data/assembly_contigs.fa");
console.log(`total_bp: ${stats.total_bp}`);
console.log(`min_length: ${stats.min_length}`);
console.log(`max_length: ${stats.max_length}`);
console.log(`mean_length: ${fixed(stats.mean_length, 4)}`);
console.log(`median_length: ${fixed(stats.median_length, 4)}`);
console.log(`n50: ${bl.n50(contigs.map((c) => c.length))}`);
console.log(`mean_gc: ${fixed(stats.mean_gc, 4)}`);

const kept = contigs.filter((c) => c.length >= 300 && bl.gcContent(c.seq) >= 0.45);
console.log("filter: length >= 300 and gc >= 0.45");
console.log(`kept: ${kept.length} [${kept.map((c) => c.id).join(", ")}]`);

const folder = "out/javascript/formats";
mkdirSync(join(root(), folder), { recursive: true });
bl.writeFasta(kept, `${folder}/filtered.fa`);
console.log(`read back: ${bl.nrow(bl.readFasta(`${folder}/filtered.fa`))}`);
