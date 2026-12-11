// SAM: read a small alignment file, count mapped and unmapped records,
// decode the FLAG bits, filter on MAPQ, and count alignments per chromosome.
//
// Every line is a record: secondary (flag 256) and supplementary (2048)
// alignments are extra records for a read already counted. As samtools
// flagstat does, the pair counts are over primary records only. An unmapped
// read can still carry its mate's RNAME and POS, so per-chromosome counts
// use mapped records only. SAM POS is 1-based; the BED interval of an
// alignment is [POS - 1, POS - 1 + aligned length).
//
// sam_header is not in the WebAssembly build, so the @SQ header lines are
// read here from the file's text.

import { readFileSync } from "node:fs";
import { join } from "node:path";
import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });
const byKey = (a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0);

const text = readFileSync(join(root(), "data/small_alignments.sam"), "utf8");
const sq = text.split(/\r?\n/)
  .filter((line) => line.startsWith("@SQ\t"))
  .map((line) => Object.fromEntries(line.split("\t").slice(1).map((f) => [f.slice(0, 2), f.slice(3)])))
  .map((h) => `${h.SN} ${h.LN}`);
console.log(`reference sequences: ${sq.join(", ")}`);

// aligned_read() turns a SAM row into an AlignedRead, which stays in the
// engine as a handle; field() reads one of its fields.
const reads = bl.readSam("data/small_alignments.sam").toRows().map((r) => bl.alignedRead(r));
const all = bl.flagstat(reads);
const primary = reads.filter((r) => r.field("is_primary"));
const pairs = bl.flagstat(primary);
console.log(`records: ${all.total}`);
console.log(`mapped: ${all.mapped}`);
console.log(`unmapped: ${all.total - all.mapped}`);
console.log(`primary: ${primary.length}`);
console.log(`secondary: ${all.secondary}`);
console.log(`supplementary: ${all.supplementary}`);
console.log(`duplicates: ${all.duplicates}`);
console.log(`qc fail: ${reads.filter((r) => (r.field("flag") & 512) !== 0).length}`);
console.log(`paired (primary): ${pairs.paired}`);
console.log(`properly paired (primary): ${pairs.proper_pair}`);
console.log(`read1 (primary): ${pairs.read1}`);
console.log(`read2 (primary): ${pairs.read2}`);

const mapped = reads.filter((r) => r.field("is_mapped"));
const perChrom = bl.countBy(bl.table(mapped.map((r) => ({ chrom: r.field("rname") }))), "chrom")
  .sort(byKey).map((r) => `${r.key} ${r.count}`);
console.log(`mapped per chromosome: ${perChrom.join(", ")}`);
const good = primary.filter((r) => r.field("is_mapped") && r.field("mapq") >= 30);
console.log(`primary mapped, MAPQ >= 30: ${good.length}`);
console.log(`primary mapped, MAPQ >= 30, not duplicate: ${good.filter((r) => !r.field("is_duplicate")).length}`);

const firstRead = reads[0];
const iv = firstRead.field("interval");
console.log(`${firstRead.field("qname")} SAM POS ${firstRead.field("pos")} CIGAR ${firstRead.field("cigar")} -> BED ${iv.chrom}:${iv.start}-${iv.end}`);

const names = ["PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
  "READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY"];
console.log("flags:");
const flags = [...new Set(reads.map((r) => r.field("flag")))].sort((a, b) => a - b);
for (const flag of flags) {
  const set = names.filter((_, bit) => (flag & (1 << bit)) !== 0);
  console.log(`${flag} ${set.join(",")}`);
}
