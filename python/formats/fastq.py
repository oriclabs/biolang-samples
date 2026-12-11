# FASTQ quality: decode one read's Phred+33 scores, mean quality per read,
# 3' quality trimming, a mean-quality filter and a file summary.
#
# read_fastq() returns a bl.Table; its rows come to Python as dicts with the
# quality as a Phred+33 string, which the quality builtins take directly.
# fastq_stats() takes FASTQ text, read here by Python.
#
# Trimming keeps a read up to the end of the rightmost 5-base window whose
# mean quality is at least 20; a read with no such window is trimmed to
# nothing. trim_quality takes the quality string and returns the part kept.

from pathlib import Path

import biolang as bl

reads = bl.read_fastq("data/reads.fastq").to_dicts()
print(f"reads: {len(reads)}")

first = reads[0]
scores = bl.parse_qual(first["quality"])  # a list of ints
print(f"{first['id']} length: {first['length']}")
print(f"{first['id']} first 10 phred: [{', '.join(str(q) for q in scores[:10])}]")
print(f"{first['id']} mean={bl.mean_phred(first['quality']):.4f} "
      f"min={bl.min_phred(first['quality'])} max={bl.max_phred(first['quality'])}")

print("mean phred, first 5 reads:")
for r in reads[:5]:
    print(f"{r['id']} {bl.mean_phred(r['quality']):.4f}")

kept_lengths = [len(bl.trim_quality(r["quality"], 20)) for r in reads]
removed = [r["length"] - k for r, k in zip(reads, kept_lengths)]
print("trim: 5-base window mean >= 20, from the 3' end")
print(f"read005 length {reads[4]['length']} -> {kept_lengths[4]}")
print(f"reads trimmed: {sum(1 for n in removed if n > 0)}")
print(f"reads trimmed to nothing: {sum(1 for n in kept_lengths if n == 0)}")
print(f"bases removed: {sum(removed)}")

means = [bl.mean_phred(r["quality"]) for r in reads]
passing = [r for r, m in zip(reads, means) if m >= 25]
print(f"filter mean phred >= 25: {len(passing)} of {len(reads)}")
print(f"passing bases: {sum(r['length'] for r in passing)}")

stats = bl.fastq_stats(Path("data/reads.fastq").read_text())
print(f"total_bases: {stats['total_bases']}")
print(f"mean_length: {stats['mean_length']:.4f}")
print(f"mean phred over all bases: {stats['mean_quality']:.4f}")
print(f"mean of per-read means: {bl.mean(means):.4f}")
