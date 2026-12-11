# Sequence basics: a DNA sequence, validation, length, base counts, GC content,
# complement, reverse complement, transcription and translation.
# translate(to_stop=True) stops at the first stop codon, as BioLang's translate() does.
from Bio.Data import IUPACData
from Bio.Seq import Seq
from Bio.SeqUtils import gc_fraction

seq = Seq("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG")
print(f"sequence {seq}")
print(f"length {len(seq)}")
# BioLang's validate_seq() accepts A, C, G, T and N only.
print(f"valid {str(set(seq) <= set('ACGTN')).lower()}")


# Seq does not check its letters, so the check against the IUPAC DNA codes is explicit.
def checked_dna(text):
    bad = set(text.upper()) - set(IUPACData.ambiguous_dna_letters)
    if bad:
        raise ValueError(f"invalid DNA letters: {sorted(bad)}")
    return Seq(text.upper())


try:
    checked_dna("ACGTX")
    verdict = "accepted"
except ValueError:
    verdict = "rejected"
print(f"invalid ACGTX: {verdict}")

print(f"base_counts A {seq.count('A')} C {seq.count('C')} G {seq.count('G')} T {seq.count('T')}")
print(f"gc_content {gc_fraction(seq):.4f}")

# gc_fraction's default ambiguous="remove" leaves N out of the denominator.
gapped = Seq("GATTACANNGC")
print(f"gc_content GATTACANNGC {gc_fraction(gapped):.4f}")

print(f"complement {seq.complement()}")
print(f"reverse_complement {seq.reverse_complement()}")
print(f"transcription {seq.transcribe()}")
print(f"translation {seq.translate(to_stop=True)}")
