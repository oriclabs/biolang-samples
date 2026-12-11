# SAM: read a small alignment file, count mapped and unmapped records,
# decode the FLAG bits, filter on MAPQ, and count alignments per chromosome.
#
# Every line is a record: secondary (flag 256) and supplementary (2048)
# alignments are extra records for a read already counted. As samtools
# flagstat does, the pair counts are over primary records only. An unmapped
# read can still carry its mate's RNAME and POS, so per-chromosome counts
# use mapped records only. SAM POS is 1-based; the BED interval of an
# alignment is [POS - 1, POS - 1 + aligned length).
#
# read_sam() gives a bl.Table of plain values; aligned_read() turns a row into
# a BioLang AlignedRead, which flagstat() needs. An AlignedRead reaches Python
# as an opaque bl.Value, so a small BioLang function reads the fields this
# sample uses into a dict.

from collections import Counter

import biolang as bl

PATH = "data/small_alignments.sam"

bl.eval("""
fn read_fields(r) {
    {qname: r.qname, flag: r.flag, rname: r.rname, pos: r.pos, cigar: r.cigar,
     mapq: r.mapq, is_primary: r.is_primary, is_mapped: r.is_mapped,
     is_duplicate: r.is_duplicate,
     chrom: r.interval.chrom, start: r.interval.start, end: r.interval.end}
}
""")

header = bl.sam_header(PATH)  # a list of {tag, fields} dicts
sq = [f"{h['fields']['SN']} {h['fields']['LN']}" for h in header if h["tag"] == "SQ"]
print(f"reference sequences: {', '.join(sq)}")

reads = [bl.aligned_read(row) for row in bl.read_sam(PATH).to_dicts()]
fields = [bl.call("read_fields", r) for r in reads]

totals = bl.flagstat(reads)
primary = [r for r, f in zip(reads, fields) if f["is_primary"]]
pairs = bl.flagstat(primary)
print(f"records: {totals['total']}")
print(f"mapped: {totals['mapped']}")
print(f"unmapped: {totals['total'] - totals['mapped']}")
print(f"primary: {len(primary)}")
print(f"secondary: {totals['secondary']}")
print(f"supplementary: {totals['supplementary']}")
print(f"duplicates: {totals['duplicates']}")
print(f"qc fail: {sum(1 for f in fields if f['flag'] & 512)}")
print(f"paired (primary): {pairs['paired']}")
print(f"properly paired (primary): {pairs['proper_pair']}")
print(f"read1 (primary): {pairs['read1']}")
print(f"read2 (primary): {pairs['read2']}")

per_chrom = Counter(f["rname"] for f in fields if f["is_mapped"])
print(f"mapped per chromosome: {', '.join(f'{c} {per_chrom[c]}' for c in sorted(per_chrom))}")
good = [f for f in fields if f["is_primary"] and f["is_mapped"] and f["mapq"] >= 30]
print(f"primary mapped, MAPQ >= 30: {len(good)}")
print(f"primary mapped, MAPQ >= 30, not duplicate: {sum(1 for f in good if not f['is_duplicate'])}")

first = fields[0]
print(f"{first['qname']} SAM POS {first['pos']} CIGAR {first['cigar']} -> "
      f"BED {first['chrom']}:{first['start']}-{first['end']}")

names = ["PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
         "READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY"]
print("flags:")
for flag in sorted({f["flag"] for f in fields}):
    bits = [names[bit] for bit in range(12) if flag & (1 << bit)]
    print(f"{flag} {','.join(bits)}")
