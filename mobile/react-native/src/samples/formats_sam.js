// Ported from javascript/formats/sam.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// SAM: read a small alignment file, count mapped and unmapped records,
// decode the FLAG bits, filter on MAPQ, and count alignments per chromosome.
//
// Every line is a record: secondary (flag 256) and supplementary (2048)
// alignments are extra records for a read already counted. As samtools
// flagstat does, the pair counts are over primary records only. An unmapped
// read can still carry its mate's RNAME and POS, so per-chromosome counts
// use mapped records only. SAM POS is 1-based; the BED interval of an
// alignment is [POS - 1, POS - 1 + aligned length).

import { BioLang } from '@biolang/react-native';
import { repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const byKey = (a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0);

  // sam_header() gives one {tag, fields} object per header line.
  const sq = bl.samHeader(repo("data/small_alignments.sam"))
    .filter((h) => h.tag === "SQ")
    .map((h) => `${h.fields.SN} ${h.fields.LN}`);
  print(`reference sequences: ${sq.join(", ")}`);

  // aligned_read() turns a SAM row into an AlignedRead, which stays in the
  // engine as a handle; `fields` has its fields, for reading.
  const reads = bl.readSam(repo("data/small_alignments.sam")).toRows().map((r) => bl.alignedRead(r));
  const all = bl.flagstat(reads);
  const primary = reads.filter((r) => r.fields.is_primary);
  const pairs = bl.flagstat(primary);
  print(`records: ${all.total}`);
  print(`mapped: ${all.mapped}`);
  print(`unmapped: ${all.total - all.mapped}`);
  print(`primary: ${primary.length}`);
  print(`secondary: ${all.secondary}`);
  print(`supplementary: ${all.supplementary}`);
  print(`duplicates: ${all.duplicates}`);
  print(`qc fail: ${reads.filter((r) => (r.fields.flag & 512) !== 0).length}`);
  print(`paired (primary): ${pairs.paired}`);
  print(`properly paired (primary): ${pairs.proper_pair}`);
  print(`read1 (primary): ${pairs.read1}`);
  print(`read2 (primary): ${pairs.read2}`);

  const mapped = reads.filter((r) => r.fields.is_mapped);
  const perChrom = bl.countBy(bl.table(mapped.map((r) => ({ chrom: r.fields.rname }))), "chrom")
    .sort(byKey).map((r) => `${r.key} ${r.count}`);
  print(`mapped per chromosome: ${perChrom.join(", ")}`);
  const good = primary.filter((r) => r.fields.is_mapped && r.fields.mapq >= 30);
  print(`primary mapped, MAPQ >= 30: ${good.length}`);
  print(`primary mapped, MAPQ >= 30, not duplicate: ${good.filter((r) => !r.fields.is_duplicate).length}`);

  const firstRead = reads[0];
  const iv = firstRead.fields.interval;
  print(`${firstRead.fields.qname} SAM POS ${firstRead.fields.pos} CIGAR ${firstRead.fields.cigar} -> BED ${iv.chrom}:${iv.start}-${iv.end}`);

  const names = ["PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
    "READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY"];
  print("flags:");
  const flags = [...new Set(reads.map((r) => r.fields.flag))].sort((a, b) => a - b);
  for (const flag of flags) {
    const set = names.filter((_, bit) => (flag & (1 << bit)) !== 0);
    print(`${flag} ${set.join(",")}`);
  }

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
