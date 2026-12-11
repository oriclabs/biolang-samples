# FASTA: read a multi-record file, report length, GC and N bases per record,
# file totals and N50, keep the long GC-rich records, write them out and read
# the written file back.
#
# gc_fraction's default (ambiguous="remove") is G+C over the bases whose GC
# state is known, so the N run in contig05 is left out of its denominator.
# SeqIO keeps soft-masked (lowercase) bases as they are; upper() before
# counting N.

import os
from statistics import fmean, median

from Bio import SeqIO
from Bio.SeqUtils import gc_fraction


def n50(lengths):
    """The length at which the longest records first reach half the total."""
    total, running = sum(lengths), 0
    for length in sorted(lengths, reverse=True):
        running += length
        if 2 * running >= total:
            return length


contigs = list(SeqIO.parse("data/assembly_contigs.fa", "fasta"))
print(f"records: {len(contigs)}")
for c in contigs:
    n = c.seq.upper().count("N")
    print(f"{c.id} length={len(c)} gc={gc_fraction(c.seq):.4f} n={n}")

lengths = [len(c) for c in contigs]
print(f"total_bp: {sum(lengths)}")
print(f"min_length: {min(lengths)}")
print(f"max_length: {max(lengths)}")
print(f"mean_length: {fmean(lengths):.4f}")
print(f"median_length: {median(lengths):.4f}")
print(f"n50: {n50(lengths)}")
print(f"mean_gc: {fmean(gc_fraction(c.seq) for c in contigs):.4f}")

kept = [c for c in contigs if len(c) >= 300 and gc_fraction(c.seq) >= 0.45]
print("filter: length >= 300 and gc >= 0.45")
print(f"kept: {len(kept)} [{', '.join(c.id for c in kept)}]")

os.makedirs("out/biopython/formats", exist_ok=True)
SeqIO.write(kept, "out/biopython/formats/filtered.fa", "fasta")
print(f"read back: {len(list(SeqIO.parse('out/biopython/formats/filtered.fa', 'fasta')))}")
