# Translation in detail: stopping at the first stop codon, translating
# through stop codons, the six reading frames, codon usage, and what happens
# to a TTG start codon. Standard genetic code throughout.
from collections import Counter

from Bio.Seq import Seq

seq = Seq("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC")
print(f"sequence {seq}")


def whole_codons(s):
    # Drop the incomplete last codon, which translate() would warn about.
    return s[: len(s) // 3 * 3]


print(f"translation_to_stop {whole_codons(seq).translate(to_stop=True)}")
# translate() reads on past stop codons by default and writes them as "*".
print(f"translation_through_stops {whole_codons(seq).translate()}")

# Frames +1..+3 on the sequence and -1..-3 on its reverse complement, each
# translated up to its first stop codon, as BioLang's six_frame_translate() does.
for sign, strand in (("+", seq), ("-", seq.reverse_complement())):
    for offset in range(3):
        protein = whole_codons(strand[offset:]).translate(to_stop=True)
        print(f"frame {sign}{offset + 1} {protein}")

# The codons of frame +1, stop codons included.
codons = Counter(str(seq[i:i + 3]) for i in range(0, len(seq) - 2, 3))
for codon in sorted(codons):
    print(f"codon {codon} {codons[codon]}")

# With the standard table TTG is leucine. translate(table=11, cds=True) would
# read the first codon as a start (M), as BioLang does with the same options.
print(f"ttg_start {Seq('TTGAAACTGTAA').translate(to_stop=True)}")
