# Sequence basics: a DNA sequence held in Python as bl.DNA, validation,
# length, base counts, GC content, complement, reverse complement,
# transcription and translation, each through a per-builtin call.
# translate() stops at the first stop codon and leaves the stop out.

import biolang as bl

seq = bl.DNA("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG")
print(f"sequence {seq}")
print(f"length {bl.seq_len(seq)}")
print(f"valid {str(bl.validate_seq(seq)).lower()}")

# bl.dna() checks every letter against the IUPAC DNA codes and raises
# bl.BioLangError for anything else. (bl.DNA("...") is only checked when it
# is first handed to a builtin.)
try:
    bl.dna("ACGTX")
    verdict = "accepted"
except bl.BioLangError:
    verdict = "rejected"
print(f"invalid ACGTX: {verdict}")

counts = bl.base_counts(seq)  # a dict
print(f"base_counts A {counts['A']} C {counts['C']} G {counts['G']} T {counts['T']}")
print(f"gc_content {bl.gc_content(seq):.4f}")

# N has no known GC state, so gc_content() leaves it out of the denominator.
print(f"gc_content GATTACANNGC {bl.gc_content(bl.DNA('GATTACANNGC')):.4f}")

print(f"complement {bl.complement(seq)}")
print(f"reverse_complement {bl.reverse_complement(seq)}")
print(f"transcription {bl.transcribe(seq)}")
print(f"translation {bl.translate(seq)}")
