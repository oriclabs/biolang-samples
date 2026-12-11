# FASTQ quality: decode one read's Phred+33 scores, mean quality per read,
# 3' quality trimming, a mean-quality filter and a file summary.
#
# Trimming keeps a read up to the end of the rightmost 5-base window whose
# mean quality is at least 20; a read with no such window is trimmed to
# nothing. Biopython has no quality trimmer, so the rule is written out here.

from statistics import fmean

from Bio import SeqIO


def trim_end(quals, threshold, window=5):
    """How many bases to keep: the end of the rightmost passing window."""
    window = min(window, len(quals))
    for end in range(len(quals), window - 1, -1):
        if window and sum(quals[end - window:end]) / window >= threshold:
            return end
    return 0


reads = list(SeqIO.parse("data/reads.fastq", "fastq"))
quals = [r.letter_annotations["phred_quality"] for r in reads]
print(f"reads: {len(reads)}")

first = reads[0]
scores = quals[0]
print(f"{first.id} length: {len(first)}")
print(f"{first.id} first 10 phred: [{', '.join(str(q) for q in scores[:10])}]")
print(f"{first.id} mean={fmean(scores):.4f} min={min(scores)} max={max(scores)}")

print("mean phred, first 5 reads:")
for r, q in zip(reads[:5], quals[:5]):
    print(f"{r.id} {fmean(q):.4f}")

kept_lengths = [trim_end(q, 20) for q in quals]
removed = [len(r) - k for r, k in zip(reads, kept_lengths)]
print("trim: 5-base window mean >= 20, from the 3' end")
print(f"read005 length {len(reads[4])} -> {kept_lengths[4]}")
print(f"reads trimmed: {sum(n > 0 for n in removed)}")
print(f"reads trimmed to nothing: {sum(k == 0 for k in kept_lengths)}")
print(f"bases removed: {sum(removed)}")

passing = [r for r, q in zip(reads, quals) if fmean(q) >= 25]
print(f"filter mean phred >= 25: {len(passing)} of {len(reads)}")
print(f"passing bases: {sum(len(r) for r in passing)}")

all_scores = [s for q in quals for s in q]
print(f"total_bases: {len(all_scores)}")
print(f"mean_length: {fmean(len(r) for r in reads):.4f}")
print(f"mean phred over all bases: {fmean(all_scores):.4f}")
print(f"mean of per-read means: {fmean(fmean(q) for q in quals):.4f}")
