# SAM: read a small alignment file, count mapped and unmapped records,
# decode the FLAG bits, filter on MAPQ, and count alignments per chromosome.
#
# Biopython has no SAM reader and pysam does not install on Windows, so the
# eleven fixed columns are split by hand. Every line is a record: secondary
# (flag 256) and supplementary (2048) alignments are extra records for a
# read already counted. As samtools flagstat does, the pair counts are over
# primary records only. An unmapped read can still carry its mate's RNAME
# and POS, so per-chromosome counts use mapped records only. SAM POS is
# 1-based; the BED interval of an alignment is [POS - 1, POS - 1 + aligned
# length).

import re
from collections import Counter

NAMES = ["PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
         "READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY"]
UNMAP, SECONDARY, QCFAIL, DUP, SUPPLEMENTARY = 4, 256, 512, 1024, 2048

header, reads = [], []
with open("data/small_alignments.sam") as handle:
    for line in handle:
        fields = line.rstrip("\n").split("\t")
        if line.startswith("@"):
            header.append(fields)
        else:
            reads.append({"qname": fields[0], "flag": int(fields[1]), "rname": fields[2],
                          "pos": int(fields[3]), "mapq": int(fields[4]), "cigar": fields[5]})

sq = [dict(f.split(":", 1) for f in h[1:]) for h in header if h[0] == "@SQ"]
print("reference sequences: " + ", ".join(f"{s['SN']} {s['LN']}" for s in sq))


def count(rows, bit):
    return sum(r["flag"] & bit != 0 for r in rows)


primary = [r for r in reads if not r["flag"] & (SECONDARY | SUPPLEMENTARY)]
print(f"records: {len(reads)}")
print(f"mapped: {len(reads) - count(reads, UNMAP)}")
print(f"unmapped: {count(reads, UNMAP)}")
print(f"primary: {len(primary)}")
print(f"secondary: {count(reads, SECONDARY)}")
print(f"supplementary: {count(reads, SUPPLEMENTARY)}")
print(f"duplicates: {count(reads, DUP)}")
print(f"qc fail: {count(reads, QCFAIL)}")
print(f"paired (primary): {count(primary, 1)}")
print(f"properly paired (primary): {count(primary, 2)}")
print(f"read1 (primary): {count(primary, 64)}")
print(f"read2 (primary): {count(primary, 128)}")

mapped = [r for r in reads if not r["flag"] & UNMAP]
per_chrom = Counter(r["rname"] for r in mapped)
print(f"mapped per chromosome: {', '.join(f'{k} {n}' for k, n in sorted(per_chrom.items()))}")
good = [r for r in primary if not r["flag"] & UNMAP and r["mapq"] >= 30]
print(f"primary mapped, MAPQ >= 30: {len(good)}")
print(f"primary mapped, MAPQ >= 30, not duplicate: {sum(not r['flag'] & DUP for r in good)}")

first = reads[0]
# Bases on the reference: M, D, N, = and X operations
ref_len = sum(int(n) for n, op in re.findall(r"(\d+)([MIDNSHP=X])", first["cigar"]) if op in "MDN=X")
start = first["pos"] - 1
print(f"{first['qname']} SAM POS {first['pos']} CIGAR {first['cigar']} -> BED {first['rname']}:{start}-{start + ref_len}")

print("flags:")
for flag in sorted({r["flag"] for r in reads}):
    print(f"{flag} {','.join(name for bit, name in enumerate(NAMES) if flag & (1 << bit))}")
