# K-mer counts, motif positions, restriction sites and open reading frames.
# Positions are 0-based; an end is exclusive (Python slice convention).
# Lists and dicts come back from BioLang; the ranking and the reverse-strand
# coordinate mapping are done in Python.

import biolang as bl

seq = bl.DNA(
    "CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG"
)
print(f"length {bl.seq_len(seq)}")

# Every overlapping 3-mer read off this strand, counted; top 5 by count, then k-mer.
counts = bl.frequencies(bl.kmers(seq, 3))  # a dict k-mer -> count
ranked = sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))
print(f"kmers_distinct {len(ranked)}")
for kmer, count in ranked[:5]:
    print(f"kmer {kmer} {count}")

# kmer_count() counts canonical k-mers: a k-mer and its reverse complement are
# one k-mer, named by whichever sorts first. It returns a bl.Table.
canonical = sorted(bl.kmer_count(seq, 3).to_dicts(), key=lambda r: (-r["count"], r["kmer"]))
print(f"canonical_distinct {len(canonical)}")
for row in canonical[:5]:
    print(f"canonical {row['kmer']} {row['count']}")

# Overlapping matches on this strand only.
print(f"motif GATC {bl.find_motif(seq, 'GATC')}")
iupac = [m["start"] for m in bl.motif_find(seq, "CTGNAA")]
print(f"motif CTGNAA {iupac}")

# Where each recognition site starts. Both sites are palindromes, so the
# reverse strand gives the same positions.
for enzyme in ["EcoRI", "BamHI"]:
    sites = bl.restriction_sites(seq, enzyme)
    starts = [s["pos"] for s in sites]
    print(f"restriction {enzyme} {sites[0]['site']} {starts}")

# ORFs: ATG to the first in-frame stop (TAA, TAG, TGA), stop included, at least
# 30 nt. find_orfs() reads the three frames of the strand it is given, so the
# reverse strand is its reverse complement, mapped back to forward coordinates.
n = bl.seq_len(seq)
orfs = [(o["start"], o["end"], "+", str(o["protein"])) for o in bl.find_orfs(seq, 30)]
orfs += [(n - o["end"], n - o["start"], "-", str(o["protein"]))
         for o in bl.find_orfs(bl.reverse_complement(seq), 30)]
for start, end, strand, protein in sorted(orfs, key=lambda o: (o[0], o[2])):
    print(f"orf {strand} {start} {end} {protein}")
