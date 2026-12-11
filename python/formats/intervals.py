# Intervals: overlaps between two BED files, merging, nearest feature and
# covered bases; then a GFF3 file: features per type, gene lengths, and the
# genes, built as a pandas DataFrame, overlapped with the peaks.
#
# BED is 0-based and half-open: [start, end) has end - start bases, and
# intervals that only touch (end == next start) do not overlap. GFF is
# 1-based with both ends included: length is end - start + 1, and the BED
# interval for a GFF feature is [start - 1, end). bed_merge joins
# intervals that overlap or touch.

from collections import Counter

import pandas as pd

import biolang as bl


def width(rows):
    """Bases covered by a list of interval dicts."""
    return sum(r["end"] - r["start"] for r in rows)


peaks = bl.read_bed("data/chip_peaks.bed")        # a bl.Table
targets = bl.read_bed("data/target_regions.bed")
print(f"peaks: {bl.nrow(peaks)}")
print(f"targets: {bl.nrow(targets)}")

hits = bl.bed_intersect(peaks, targets).to_dicts()
print(f"overlapping pairs: {len(hits)}")
for h in hits:
    print(f"{h['name']} {h['chrom']}:{h['overlap_start']}-{h['overlap_end']} {h['overlap_length']}bp")
print(f"peaks overlapping a target: {len({h['name'] for h in hits})}")

merged = bl.bed_merge(peaks)
merged_rows = merged.to_dicts()
print(f"merged peaks: {len(merged_rows)}")
print(" ".join(f"{m['chrom']}:{m['start']}-{m['end']}" for m in merged_rows))

print(f"peak bases: {width(peaks.to_dicts())}")
print(f"peak bases after merge: {width(merged_rows)}")
depth = bl.coverage(bl.interval_tree(peaks)).to_dicts()  # runs of equal depth
print(f"max depth: {max(r['depth'] for r in depth)}")
print(f"bases at depth >= 2: {width([r for r in depth if r['depth'] >= 2])}")
inside = bl.bed_intersect(merged, bl.bed_merge(targets)).to_dicts()
print(f"peak bases inside targets: {sum(r['overlap_length'] for r in inside)}")

# A peak with no target on its chromosome has nil (None) target and distance.
print("nearest target:")
for c in bl.bed_closest(peaks, targets).to_dicts():
    name = c["b_name"] if c["b_name"] is not None else "NA"
    distance = c["distance"] if c["distance"] is not None else "NA"
    print(f"{c['name']} {name} {distance}")

features = bl.read_gff("data/gene_models.gff3").to_dicts()
types = Counter(f["type"] for f in features)
print(f"features by type: {', '.join(f'{t} {types[t]}' for t in sorted(types))}")

genes = pd.DataFrame(
    [{"chrom": f["seqid"], "start": f["start"] - 1, "end": f["end"],
      "name": bl.parse_attr(f["attributes"], "Name"), "gff_start": f["start"]}
     for f in features if f["type"] == "gene"]
)
gene_hits = Counter(h["name"] for h in bl.bed_intersect(genes, peaks).to_dicts())
print("genes (GFF 1-based closed -> BED 0-based half-open):")
for g in genes.itertuples():
    print(f"{g.name} gff={g.chrom}:{g.gff_start}-{g.end} bed={g.chrom}:{g.start}-{g.end} "
          f"length={g.end - g.start} peaks={gene_hits[g.name]}")
