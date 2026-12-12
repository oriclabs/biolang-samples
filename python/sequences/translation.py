# Translation in detail: stopping at the first stop codon, translating
# through stop codons, the six reading frames, codon usage, and what happens
# to a TTG start codon.

import biolang as bl

seq = bl.DNA("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC")
print(f"sequence {seq}")

# translate() ends at the first stop codon and leaves the stop out.
print(f"translation_to_stop {bl.translate(seq)}")

# With to_stop off it reads on: a stop codon is written as "*", and the last,
# incomplete codon is dropped.
print(f"translation_through_stops {bl.translate(seq, {'to_stop': False})}")

# six_frame_translate() gives frames +1..+3 on the sequence and -1..-3 on
# its reverse complement, each translated up to its first stop codon.
for frame in bl.six_frame_translate(seq):
    print(f"frame {frame['frame']} {frame['protein']}")

# codon_usage() counts the codons of frame +1, stop codons included.
usage = bl.codon_usage(seq)
for codon in sorted(usage):
    print(f"codon {codon} {usage[codon]}")

# TTG can start translation in many organisms, but translate() reads it with
# the standard table as leucine. With cds: true it checks a whole coding
# sequence and reads its start codon as M.
print(f"ttg_start {bl.translate(bl.DNA('TTGAAACTGTAA'))}")
