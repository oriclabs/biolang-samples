// FASTQ quality: decode one read's Phred+33 scores, mean quality per read,
// 3' quality trimming, a mean-quality filter and a file summary.
//
// Trimming keeps a read up to the end of the rightmost 5-base window whose
// mean quality is at least 20; a read with no such window is trimmed to
// nothing. trim_quality takes the quality string and returns the part kept.
//
// parse_qual is not in the WebAssembly build, so the first read's scores are
// decoded here (character code - 33), which is what parse_qual does.

import { readFileSync } from "node:fs";
import { join } from "node:path";
import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

// One object per read: id, description, seq, length and the quality string.
const reads = bl.readFastq("data/reads.fastq").toRows();
console.log(`reads: ${reads.length}`);

const firstRead = reads[0];
const scores = Array.from(firstRead.quality, (ch) => ch.charCodeAt(0) - 33);
console.log(`${firstRead.id} length: ${firstRead.length}`);
console.log(`${firstRead.id} first 10 phred: [${scores.slice(0, 10).join(", ")}]`);
const q = firstRead.quality;
console.log(`${firstRead.id} mean=${fixed(bl.meanPhred(q), 4)} min=${bl.minPhred(q)} max=${bl.maxPhred(q)}`);

console.log("mean phred, first 5 reads:");
for (const r of reads.slice(0, 5)) console.log(`${r.id} ${fixed(bl.meanPhred(r.quality), 4)}`);

const keptLengths = reads.map((r) => bl.trimQuality(r.quality, 20).length);
const removed = reads.map((r, i) => r.length - keptLengths[i]);
console.log("trim: 5-base window mean >= 20, from the 3' end");
console.log(`read005 length ${reads[4].length} -> ${keptLengths[4]}`);
console.log(`reads trimmed: ${removed.filter((n) => n > 0).length}`);
console.log(`reads trimmed to nothing: ${keptLengths.filter((n) => n === 0).length}`);
console.log(`bases removed: ${bl.sum(removed)}`);

const passing = reads.filter((r) => bl.meanPhred(r.quality) >= 25);
console.log(`filter mean phred >= 25: ${passing.length} of ${reads.length}`);
console.log(`passing bases: ${bl.sum(passing.map((r) => r.length))}`);

// fastq_stats takes the file's text, read here by Node.
const stats = bl.fastqStats(readFileSync(join(root(), "data/reads.fastq"), "utf8"));
console.log(`total_bases: ${stats.total_bases}`);
console.log(`mean_length: ${fixed(stats.mean_length, 4)}`);
console.log(`mean phred over all bases: ${fixed(stats.mean_quality, 4)}`);
console.log(`mean of per-read means: ${fixed(bl.mean(reads.map((r) => bl.meanPhred(r.quality))), 4)}`);
