# Translation in detail: stopping at the first stop codon, translating
# through stop codons, the six reading frames, codon usage, and what happens
# to a TTG start codon. translate() uses the standard genetic code only.

import biolang as bl

seq = bl.DNA("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC")
print(f"sequence {seq}")

# translate() ends at the first stop codon and leaves the stop out.
print(f"translation_to_stop {bl.translate(seq)}")

# There is no option to read on past a stop, so translate codon by codon:
# chunk() gives a list of bl.DNA codons; a stop codon translates to an empty
# protein, written here as "*". The last, incomplete codon is dropped.
codons = [c for c in bl.chunk(seq, 3) if bl.seq_len(c) == 3]
through = "".join(str(bl.translate(c)) or "*" for c in codons)
print(f"translation_through_stops {through}")

# six_frame_translate() gives frames +1..+3 on the sequence and -1..-3 on
# its reverse complement, each translated up to its first stop codon.
for frame in bl.six_frame_translate(seq):
    print(f"frame {frame['frame']} {frame['protein']}")

# codon_usage() counts the codons of frame +1, stop codons included.
usage = bl.codon_usage(seq)
for codon in sorted(usage):
    print(f"codon {codon} {usage[codon]}")

# TTG can start translation in many organisms, but translate() reads it with
# the standard table as leucine; there is no start-codon or table option.
print(f"ttg_start {bl.translate(bl.DNA('TTGAAACTGTAA'))}")
