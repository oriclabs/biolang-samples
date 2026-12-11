# Protein sequences: length, amino acid composition, and peptide masses on the
# integer residue-mass table used in cyclopeptide sequencing (G 57, A 71, ...
# W 186). Biopython's molecular_weight() is a different convention (average or
# monoisotopic masses plus water), so the table is written out here instead.
from Bio.Seq import Seq
from Bio.SeqUtils.ProtParam import ProteinAnalysis

INTEGER_MASS = {
    "G": 57, "A": 71, "S": 87, "P": 97, "V": 99, "T": 101, "C": 103,
    "I": 113, "L": 113, "N": 114, "D": 115, "K": 128, "Q": 128, "E": 129,
    "M": 131, "H": 137, "F": 147, "R": 156, "Y": 163, "W": 186,
}

prot = Seq("MQIFVKTLTGKTITLEVEPSDTIENVKAKI")
print(f"protein {prot}")
# Seq has no alphabet; every letter here is an amino acid code.
print(f"is_protein {str(set(prot) <= set(INTEGER_MASS)).lower()}")
print(f"length {len(prot)}")

# Composition: residues present, alphabetically, with count and fraction.
counts = ProteinAnalysis(str(prot)).count_amino_acids()
for aa in sorted(counts):
    if counts[aa] > 0:
        print(f"composition {aa} {counts[aa]} {counts[aa] / len(prot):.4f}")


def as_list(values):
    return "[" + ", ".join(str(v) for v in values) + "]"


def peptide_mass(peptide):
    return sum(INTEGER_MASS[aa] for aa in peptide)


# The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
print(f"amino_acid_masses {as_list(sorted(set(INTEGER_MASS.values())))}")

print(f"peptide_mass {prot} {peptide_mass(prot)}")
print(f"peptide_mass SKADYEK {peptide_mass('SKADYEK')}")


# Masses of every contiguous piece of a peptide (sorted, with 0 for the empty
# piece); the cyclic spectrum adds the pieces that wrap around the end.
def linear_spectrum(peptide):
    n = len(peptide)
    return sorted([0] + [peptide_mass(peptide[i:j]) for i in range(n) for j in range(i + 1, n + 1)])


def cyclic_spectrum(peptide):
    n = len(peptide)
    doubled = peptide + peptide
    pieces = [doubled[i:i + k] for k in range(1, n) for i in range(n)]
    return sorted([0, peptide_mass(peptide)] + [peptide_mass(p) for p in pieces])


print(f"linear_spectrum NQEL {as_list(linear_spectrum('NQEL'))}")
print(f"cyclic_spectrum NQEL {as_list(cyclic_spectrum('NQEL'))}")
