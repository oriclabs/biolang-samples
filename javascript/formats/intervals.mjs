// Intervals: overlaps between two BED files, merging, nearest feature and
// covered bases; then a GFF3 file: features per type, gene lengths, and the
// genes as BED intervals overlapped with the peaks.
//
// BED is 0-based and half-open: [start, end) has end - start bases, and
// intervals that only touch (end == next start) do not overlap. GFF is
// 1-based with both ends included: length is end - start + 1, and the BED
// interval for a GFF feature is [start - 1, end). bed_merge joins
// intervals that overlap or touch.
//
// parse_attr is not in the WebAssembly build, so the GFF attribute column
// (key=value pairs separated by ;) is split here.

import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });
const byKey = (a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0);

// BED files come back as tables; they go back into the interval builtins as is.
const peaks = bl.readBed("data/chip_peaks.bed");
const targets = bl.readBed("data/target_regions.bed");
console.log(`peaks: ${bl.nrow(peaks)}`);
console.log(`targets: ${bl.nrow(targets)}`);

const hits = bl.bedIntersect(peaks, targets);
console.log(`overlapping pairs: ${bl.nrow(hits)}`);
for (const h of hits.toRows()) {
  console.log(`${h.name} ${h.chrom}:${h.overlap_start}-${h.overlap_end} ${h.overlap_length}bp`);
}
console.log(`peaks overlapping a target: ${bl.unique(hits.column("name")).length}`);

const merged = bl.bedMerge(peaks);
console.log(`merged peaks: ${bl.nrow(merged)}`);
console.log(merged.toRows().map((m) => `${m.chrom}:${m.start}-${m.end}`).join(" "));

const width = (rows) => bl.sum(rows.map((r) => r.end - r.start));
console.log(`peak bases: ${width(peaks.toRows())}`);
console.log(`peak bases after merge: ${width(merged.toRows())}`);
const depth = bl.coverage(bl.intervalTree(peaks));
console.log(`max depth: ${bl.max(depth.column("depth"))}`);
console.log(`bases at depth >= 2: ${width(depth.toRows().filter((r) => r.depth >= 2))}`);
const inside = bl.bedIntersect(merged, bl.bedMerge(targets));
console.log(`peak bases inside targets: ${bl.sum(inside.column("overlap_length"))}`);

// A peak with no target on its chromosome gets null for the target and distance.
console.log("nearest target:");
for (const c of bl.bedClosest(peaks, targets).toRows()) {
  console.log(`${c.name} ${c.b_name ?? "NA"} ${c.distance ?? "NA"}`);
}

const features = bl.readGff("data/gene_models.gff3");
const types = bl.countBy(features, "type").sort(byKey).map((r) => `${r.key} ${r.count}`);
console.log(`features by type: ${types.join(", ")}`);

const attribute = (text, key) => {
  const pair = text.split(";").map((p) => p.split("=")).find(([k]) => k === key);
  return pair ? pair[1] : null;
};
const genes = features.toRows()
  .filter((f) => f.type === "gene")
  .map((f) => ({ chrom: f.seqid, start: f.start - 1, end: f.end, name: attribute(f.attributes, "Name"), gff_start: f.start }));
const geneHits = bl.bedIntersect(bl.table(genes), peaks).toRows();
console.log("genes (GFF 1-based closed -> BED 0-based half-open):");
for (const g of genes) {
  const n = geneHits.filter((h) => h.name === g.name).length;
  console.log(`${g.name} gff=${g.chrom}:${g.gff_start}-${g.end} bed=${g.chrom}:${g.start}-${g.end} length=${g.end - g.start} peaks=${n}`);
}
