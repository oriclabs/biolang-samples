# Protein sequences: length, amino acid composition, and peptide masses on the
# integer residue-mass table used in cyclopeptide sequencing (G 57, A 71, ...
# W 186). peptide_mass() sums that table; it is not a monoisotopic or average
# molecular weight, and BioLang has no builtin for those or for pI.

import biolang as bl

prot = bl.Protein("MQIFVKTLTGKTITLEVEPSDTIENVKAKI")
print(f"protein {prot}")
print(f"is_protein {str(bl.is_protein(prot)).lower()}")
print(f"length {bl.seq_len(prot)}")

# Composition: residues present, alphabetically, with count and fraction.
n = bl.seq_len(prot)
composition = bl.frequencies(bl.chars(str(prot)))
for aa in sorted(composition):
    count = composition[aa]
    print(f"composition {aa} {count} {count / n:.4f}")

# The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
print(f"amino_acid_masses {bl.amino_acid_masses()}")

print(f"peptide_mass {prot} {bl.peptide_mass(prot)}")
print(f"peptide_mass SKADYEK {bl.peptide_mass(bl.Protein('SKADYEK'))}")

# Masses of every contiguous piece of a peptide (sorted, with 0 for the empty
# piece); the cyclic spectrum adds the pieces that wrap around the end.
nqel = bl.Protein("NQEL")
print(f"linear_spectrum NQEL {bl.linear_spectrum(nqel)}")
print(f"cyclic_spectrum NQEL {bl.cyclic_spectrum(nqel)}")
