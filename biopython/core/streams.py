"""Streams: read a FASTQ file record by record instead of loading it.
SeqIO.parse returns a lazy iterator; each step pulls only the records it needs.
Per read: mean quality = mean Phred score, GC = G+C over length (a fraction).
Means over many reads are means of the per-read values."""

from itertools import batched, islice

from Bio import SeqIO
from Bio.SeqUtils import gc_fraction

PATH = "data/many_reads.fastq"


def ids(records):
    return "[" + ", ".join(r.id for r in records) + "]"


def mean_quality(record):
    q = record.letter_annotations["phred_quality"]
    return sum(q) / len(q)


# Take a few records; the iterator remembers where it stopped.
reads = SeqIO.parse(PATH, "fastq")
print(f"first 3 {ids(islice(reads, 3))}")
print(f"next 2 {ids(islice(reads, 2))}")

# The last two reads: skip past the rest without keeping them.
print(f"last 2 {ids(islice(SeqIO.parse(PATH, 'fastq'), 19998, 20000))}")

# Batches of 5000 reads, one batch in memory at a time.
for number, batch in enumerate(batched(SeqIO.parse(PATH, "fastq"), 5000), start=1):
    quality = sum(mean_quality(r) for r in batch) / len(batch)
    gc = sum(gc_fraction(r.seq) for r in batch) / len(batch)
    print(f"batch {number} reads {len(batch)} mean_quality {quality:.4f} mean_gc {gc:.4f}")

# One pass over the whole file, keeping running totals only.
n = bases = good = 0
quality = gc = 0.0
for r in SeqIO.parse(PATH, "fastq"):
    q = mean_quality(r)
    n += 1
    bases += len(r)
    quality += q
    gc += gc_fraction(r.seq)
    good += q >= 32
print(f"total reads {n} bases {bases}")
print(f"mean_quality {quality / n:.4f} mean_gc {gc / n:.4f}")
print(f"reads with mean quality >= 32: {good}")
