// Sequencing reads that were placed on a genome, from a BAM and a CRAM file, and
// how many reads lie over each base, from a bigWig file.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

function describe(name, table) {
  const reads = table.toRows();
  console.log(`${name}: ${reads.length} reads`);
  for (const chrom of ["chr1", "chr2"]) {
    const here = reads.filter((r) => r.rname === chrom);
    const reverse = here.filter((r) => r.is_reverse);
    const quality = bl.mean(here.map((r) => r.mapq));
    console.log(`${chrom} ${here.length} reads, ${reverse.length} on the reverse strand, mean quality ${fixed(quality, 3)}`);
  }
  for (const r of reads.slice(0, 3)) {
    console.log(`${r.qname} ${r.flag} ${r.rname}:${r.pos} ${r.mapq} ${r.cigar} ${r.seq} ${r.qual}`);
  }
}

describe("BAM", bl.readBam("data/small_reads.bam"));
// CRAM files are smaller, as they leave out what the genome already says.
describe("CRAM", bl.readCram("data/small_reads.cram", { reference: "data/small_reference.fa" }));

// Only the reads over a place: the index says where in the file they are.
const over = bl.readBam("data/small_reads.bam", "chr1:1500-1520");
console.log(`over chr1:1500-1520 ${over.column("qname").join(" ")}`);

// Each step is a stretch of bases with as many reads. The first and the last one
// reach over the ends of the region.
const steps = bl.readBigwig("data/small_coverage.bw", "chr1:1501-1600");
const bases = steps.toRows().map((s) => (Math.min(s.end, 1600) - Math.max(s.start, 1500)) * s.value);
console.log(`coverage of chr1:1501-1600 ${fixed(bl.sum(bases) / 100, 2)}, at most ${bl.max(steps.column("value"))}`);
