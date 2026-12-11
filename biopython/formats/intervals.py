# Intervals: overlaps between two BED files, merging, nearest feature and
# covered bases; then a GFF3 file: features per type, gene lengths, and the
# genes as BED intervals overlapped with the peaks.
#
# Biopython has no BED, GFF or interval code, so this is plain Python.
# BED is 0-based and half-open: [start, end) has end - start bases, and
# intervals that only touch (end == next start) do not overlap. GFF is
# 1-based with both ends included: length is end - start + 1, and the BED
# interval for a GFF feature is [start - 1, end). Merging joins intervals
# that overlap or touch, as bedtools merge does.

from collections import Counter


def read_bed(path):
    with open(path) as handle:
        return [(c, int(s), int(e), name) for c, s, e, name in
                (line.rstrip("\n").split("\t")[:4] for line in handle if line.strip())]


def overlaps(a, b):
    """(a, b, overlap start, overlap end) for each pair on the same chromosome."""
    return [(x, y, max(x[1], y[1]), min(x[2], y[2]))
            for x in a for y in b if x[0] == y[0] and x[1] < y[2] and y[1] < x[2]]


def merge(intervals):
    out = []
    for c, s, e, *_ in sorted(intervals, key=lambda iv: (iv[0], iv[1])):
        if out and out[-1][0] == c and s <= out[-1][2]:
            out[-1][2] = max(out[-1][2], e)
        else:
            out.append([c, s, e])
    return out


def width(intervals):
    return sum(iv[2] - iv[1] for iv in intervals)


def distance(a, b):
    """Bases between two intervals on one chromosome; 0 when they overlap."""
    return max(0, b[1] - a[2], a[1] - b[2])


peaks = read_bed("data/chip_peaks.bed")
targets = read_bed("data/target_regions.bed")
print(f"peaks: {len(peaks)}")
print(f"targets: {len(targets)}")

hits = overlaps(peaks, targets)
print(f"overlapping pairs: {len(hits)}")
for p, _, s, e in hits:
    print(f"{p[3]} {p[0]}:{s}-{e} {e - s}bp")
print(f"peaks overlapping a target: {len({p[3] for p, *_ in hits})}")

merged = merge(peaks)
print(f"merged peaks: {len(merged)}")
print(" ".join(f"{c}:{s}-{e}" for c, s, e in merged))

print(f"peak bases: {width(peaks)}")
print(f"peak bases after merge: {width(merged)}")
# Depth in each run between consecutive interval edges
depth_runs = []
for chrom in sorted({p[0] for p in peaks}):
    on_chrom = [p for p in peaks if p[0] == chrom]
    edges = sorted({x for p in on_chrom for x in (p[1], p[2])})
    for s, e in zip(edges, edges[1:]):
        d = sum(p[1] <= s and e <= p[2] for p in on_chrom)
        if d:
            depth_runs.append((chrom, s, e, d))
print(f"max depth: {max(r[3] for r in depth_runs)}")
print(f"bases at depth >= 2: {width([r for r in depth_runs if r[3] >= 2])}")
inside = overlaps(merged, merge(targets))
print(f"peak bases inside targets: {sum(e - s for _, _, s, e in inside)}")

print("nearest target:")
for p in peaks:
    candidates = [t for t in targets if t[0] == p[0]]
    if candidates:
        best = min(candidates, key=lambda t: distance(p, t))
        print(f"{p[3]} {best[3]} {distance(p, best)}")
    else:
        print(f"{p[3]} NA NA")

with open("data/gene_models.gff3") as handle:
    features = [line.rstrip("\n").split("\t") for line in handle
                if line.strip() and not line.startswith("#")]
types = Counter(f[2] for f in features)
print(f"features by type: {', '.join(f'{k} {n}' for k, n in sorted(types.items()))}")

genes = []
for f in features:
    if f[2] == "gene":
        attrs = dict(item.split("=", 1) for item in f[8].split(";"))
        genes.append((f[0], int(f[3]) - 1, int(f[4]), attrs["Name"]))
gene_hits = Counter(g[3] for g, *_ in overlaps(genes, peaks))
print("genes (GFF 1-based closed -> BED 0-based half-open):")
for chrom, start, end, name in genes:
    print(f"{name} gff={chrom}:{start + 1}-{end} bed={chrom}:{start}-{end} "
          f"length={end - start} peaks={gene_hits[name]}")
