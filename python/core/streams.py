# Streams: read a FASTQ file record by record instead of loading it.
# bl.fastq() returns a lazy BioLang stream. `for read in bl.fastq(path)` goes
# through it one record at a time; stream_take() pulls the next records as a
# list of dicts, which is faster over a whole file. Each step pulls only the
# records it needs.
# Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
# Means over many reads are means of the per-read values.
# The single pass at the end is about twice as fast in BioLang code: see
# "SDK methods or BioLang code?" in the README, and core/biolang_code.

from statistics import fmean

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
# at a time. qc_report() takes a whole batch in one call; the running totals,
# and the mean Phred score of each read (a character's code less 33), are
# worked out here.
stream = bl.fastq(PATH)
number = reads = bases = good = 0
quality = gc = 0.0
while batch := bl.stream_take(stream, 5000):
    number += 1
    qc = bl.qc_report(batch)
    print(f"batch {number} reads {len(batch)} mean_quality {qc['mean_quality']:.4f} mean_gc {qc['gc_mean']:.4f}")
    reads += len(batch)
    bases += qc["total_bases"]
    quality += qc["mean_quality"] * len(batch)
    gc += qc["gc_mean"] * len(batch)
    good += sum(1 for r in batch if fmean(r["quality"].encode()) - 33 >= 32.0)

print(f"total reads {reads} bases {bases}")
print(f"mean_quality {quality / reads:.4f} mean_gc {gc / reads:.4f}")
print(f"reads with mean quality >= 32: {good}")
