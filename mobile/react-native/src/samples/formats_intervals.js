// Ported from javascript/formats/intervals.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Intervals: overlaps between two BED files, merging, nearest feature and
// covered bases; then a GFF3 file: features per type, gene lengths, and the
// genes as BED intervals overlapped with the peaks.
//
// BED is 0-based and half-open: [start, end) has end - start bases, and
// intervals that only touch (end == next start) do not overlap. GFF is
// 1-based with both ends included: length is end - start + 1, and the BED
// interval for a GFF feature is [start - 1, end). bed_merge joins
// intervals that overlap or touch.

import { BioLang } from '@biolang/react-native';
import { repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const byKey = (a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0);

  // BED files come back as tables; they go back into the interval builtins as is.
  const peaks = bl.readBed(repo("data/chip_peaks.bed"));
  const targets = bl.readBed(repo("data/target_regions.bed"));
  print(`peaks: ${bl.nrow(peaks)}`);
  print(`targets: ${bl.nrow(targets)}`);

  const hits = bl.bedIntersect(peaks, targets);
  print(`overlapping pairs: ${bl.nrow(hits)}`);
  for (const h of hits.toRows()) {
    print(`${h.name} ${h.chrom}:${h.overlap_start}-${h.overlap_end} ${h.overlap_length}bp`);
  }
  print(`peaks overlapping a target: ${bl.unique(hits.column("name")).length}`);

  const merged = bl.bedMerge(peaks);
  print(`merged peaks: ${bl.nrow(merged)}`);
  print(merged.toRows().map((m) => `${m.chrom}:${m.start}-${m.end}`).join(" "));

  const width = (rows) => bl.sum(rows.map((r) => r.end - r.start));
  print(`peak bases: ${width(peaks.toRows())}`);
  print(`peak bases after merge: ${width(merged.toRows())}`);
  const depth = bl.coverage(bl.intervalTree(peaks));
  print(`max depth: ${bl.max(depth.column("depth"))}`);
  print(`bases at depth >= 2: ${width(depth.toRows().filter((r) => r.depth >= 2))}`);
  const inside = bl.bedIntersect(merged, bl.bedMerge(targets));
  print(`peak bases inside targets: ${bl.sum(inside.column("overlap_length"))}`);

  // A peak with no target on its chromosome gets null for the target and distance.
  print("nearest target:");
  for (const c of bl.bedClosest(peaks, targets).toRows()) {
    print(`${c.name} ${c.b_name ?? "NA"} ${c.distance ?? "NA"}`);
  }

  const features = bl.readGff(repo("data/gene_models.gff3"));
  const types = bl.countBy(features, "type").sort(byKey).map((r) => `${r.key} ${r.count}`);
  print(`features by type: ${types.join(", ")}`);

  const genes = features.toRows()
    .filter((f) => f.type === "gene")
    .map((f) => ({ chrom: f.seqid, start: f.start - 1, end: f.end, name: bl.parseAttr(f.attributes, "Name"), gff_start: f.start }));
  const geneHits = bl.bedIntersect(bl.table(genes), peaks).toRows();
  print("genes (GFF 1-based closed -> BED 0-based half-open):");
  for (const g of genes) {
    const n = geneHits.filter((h) => h.name === g.name).length;
    print(`${g.name} gff=${g.chrom}:${g.gff_start}-${g.end} bed=${g.chrom}:${g.start}-${g.end} length=${g.end - g.start} peaks=${n}`);
  }

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
