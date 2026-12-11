# K-mer counts, motif positions, restriction sites and open reading frames.
# Positions are 0-based; an end is exclusive (Python slice convention).
from collections import Counter

from Bio.Restriction import BamHI, EcoRI
from Bio.Seq import Seq
from Bio.SeqUtils import nt_search

seq = Seq("CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG")
text = str(seq)
print(f"length {len(seq)}")


def ranked(counter):
    return sorted(counter.items(), key=lambda kv: (-kv[1], kv[0]))


# Every overlapping 3-mer read off this strand, counted; top 5 by count, then k-mer.
counts = Counter(text[i:i + 3] for i in range(len(text) - 2))
print(f"kmers_distinct {len(counts)}")
for kmer, n in ranked(counts)[:5]:
    print(f"kmer {kmer} {n}")

# Canonical k-mers: a k-mer and its reverse complement are one k-mer, named by
# whichever sorts first (BioLang's kmer_count()).
canonical = Counter()
for kmer, n in counts.items():
    canonical[min(kmer, str(Seq(kmer).reverse_complement()))] += n
print(f"canonical_distinct {len(canonical)}")
for kmer, n in ranked(canonical)[:5]:
    print(f"canonical {kmer} {n}")


def as_list(values):
    return "[" + ", ".join(str(v) for v in values) + "]"


# nt_search() returns the pattern as a regex, then every overlapping match
# on this strand, 0-based.
print(f"motif GATC {as_list(nt_search(text, 'GATC')[1:])}")
print(f"motif CTGNAA {as_list(nt_search(text, 'CTGNAA')[1:])}")

# Bio.Restriction reports where the enzyme cuts (1-based, the first base after
# the cut); fst5 is the cut's offset into the site, so the site starts at
# cut - fst5 - 1 counted from 0.
for enzyme in (EcoRI, BamHI):
    starts = sorted(cut - enzyme.fst5 - 1 for cut in enzyme.search(seq, linear=True))
    print(f"restriction {enzyme} {enzyme.site} {as_list(starts)}")


# ORFs: ATG to the first in-frame stop (TAA, TAG, TGA), stop included, at least
# 30 nt, in the three frames of each strand. Translating a frame and splitting
# it at "*" gives the stretches between stops; an ORF starts at the first M of
# a stretch that a stop closes.
def orfs(seq, min_nt):
    found = []
    n = len(seq)
    for strand, s in (("+", seq), ("-", seq.reverse_complement())):
        for frame in range(3):
            sub = s[frame:]
            protein = str(sub[: len(sub) // 3 * 3].translate())
            aa = 0
            for stretch in protein.split("*")[:-1]:
                m = stretch.find("M")
                if m >= 0:
                    start = frame + 3 * (aa + m)
                    end = frame + 3 * (aa + len(stretch) + 1)
                    if end - start >= min_nt:
                        if strand == "-":
                            start, end = n - end, n - start
                        found.append((start, strand, end, stretch[m:]))
                aa += len(stretch) + 1
    return sorted(found)


for start, strand, end, protein in orfs(seq, 30):
    print(f"orf {strand} {start} {end} {protein}")
