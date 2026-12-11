# FASTA: read a multi-record file, report length, GC and N bases per record,
# file totals and N50, keep the long GC-rich records, write them out and read
# the written file back.
#
# read_fasta() returns a bl.Table; its rows come to Python as dicts whose
# "seq" is a bl.DNA. The filtering is done in Python and the kept records, a
# plain list of dicts, go back to write_fasta().
#
# GC is G+C over the bases whose GC state is known, so the N run in contig05
# is left out of its denominator. read_fasta uppercases soft-masked
# (lowercase) bases as it reads.

from pathlib import Path

import biolang as bl

contigs = bl.read_fasta("data/assembly_contigs.fa").to_dicts()
print(f"records: {len(contigs)}")
for c in contigs:
    n = bl.base_counts(c["seq"])["N"]
    print(f"{c['id']} length={c['length']} gc={bl.gc_content(c['seq']):.4f} n={n}")

stats = bl.fasta_stats("data/assembly_contigs.fa")
print(f"total_bp: {stats['total_bp']}")
print(f"min_length: {stats['min_length']}")
print(f"max_length: {stats['max_length']}")
print(f"mean_length: {stats['mean_length']:.4f}")
print(f"median_length: {stats['median_length']:.4f}")
print(f"n50: {bl.n50([c['length'] for c in contigs])}")
print(f"mean_gc: {stats['mean_gc']:.4f}")

kept = [c for c in contigs if c["length"] >= 300 and bl.gc_content(c["seq"]) >= 0.45]
print("filter: length >= 300 and gc >= 0.45")
print(f"kept: {len(kept)} [{', '.join(c['id'] for c in kept)}]")

out = Path("out/python/formats")
out.mkdir(parents=True, exist_ok=True)
bl.write_fasta(kept, (out / "filtered.fa").as_posix())
print(f"read back: {bl.nrow(bl.read_fasta((out / 'filtered.fa').as_posix()))}")
