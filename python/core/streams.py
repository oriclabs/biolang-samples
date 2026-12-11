# Streams: read a FASTQ file record by record instead of loading it.
# bl.fastq() returns a lazy BioLang stream; in Python it is an opaque
# bl.Value (not a Python iterator), and stream_take() pulls the next records
# from it as a list of dicts. Each step pulls only the records it needs.
# Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
# Means over many reads are means of the per-read values.

import biolang as bl

PATH = "data/many_reads.fastq"

# Take a few records; the stream remembers where it stopped.
reads = bl.fastq(PATH)
print(f"first 3 [{', '.join(r['id'] for r in bl.stream_take(reads, 3))}]")
print(f"next 2 [{', '.join(r['id'] for r in bl.stream_take(reads, 2))}]")

# The last two reads: skip past the rest without keeping them.
last = bl.stream_take(bl.stream_skip(bl.fastq(PATH), 19998), 2)
print(f"last 2 [{', '.join(r['id'] for r in last)}]")

# One pass over the whole file in batches of 5000 reads, one batch in memory
# at a time, keeping running totals across the batches.
stream = bl.fastq(PATH)
totals = {"reads": 0, "bases": 0, "quality": 0.0, "gc": 0.0, "good": 0}
number = 0
while batch := bl.stream_take(stream, 5000):
    number += 1
    quality = [bl.mean_phred(r["quality"]) for r in batch]
    gc = [bl.gc_content(r["seq"]) for r in batch]
    print(f"batch {number} reads {len(batch)} mean_quality {bl.mean(quality):.4f} mean_gc {bl.mean(gc):.4f}")
    for r, q, g in zip(batch, quality, gc):
        totals["reads"] += 1
        totals["bases"] += r["length"]
        totals["quality"] += q
        totals["gc"] += g
        totals["good"] += q >= 32.0

print(f"total reads {totals['reads']} bases {totals['bases']}")
print(f"mean_quality {totals['quality'] / totals['reads']:.4f} mean_gc {totals['gc'] / totals['reads']:.4f}")
print(f"reads with mean quality >= 32: {totals['good']}")
