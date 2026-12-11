# Protein sequences: length, amino acid composition, and peptide masses on the
# integer residue-mass table used in cyclopeptide sequencing (G 57, A 71, ...
# W 186). peptide_mass() sums that table; it is not a monoisotopic or average
# molecular weight, and BioLang has no builtin for those or for pI.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")

prot <- bl_protein("MQIFVKTLTGKTITLEVEPSDTIENVKAKI")
cat(sprintf("protein %s\n", prot))
cat(sprintf("is_protein %s\n", tolower(bl$is_protein(prot))))
cat(sprintf("length %d\n", bl$seq_len(prot)))

# Composition: residues present, alphabetically, with count and fraction.
# frequencies() returns a named list of counts.
n <- bl$seq_len(prot)
composition <- bl$frequencies(bl$chars(as.character(prot)))
for (aa in sort(names(composition), method = "radix")) {
  count <- composition[[aa]]
  cat(sprintf("composition %s %d %.4f\n", aa, count, count / n))
}

# The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
cat(sprintf("amino_acid_masses %s\n", show(bl$amino_acid_masses())))

cat(sprintf("peptide_mass %s %d\n", prot, bl$peptide_mass(prot)))
cat(sprintf("peptide_mass SKADYEK %d\n", bl$peptide_mass(bl_protein("SKADYEK"))))

# Masses of every contiguous piece of a peptide (sorted, with 0 for the empty
# piece); the cyclic spectrum adds the pieces that wrap around the end.
nqel <- bl_protein("NQEL")
cat(sprintf("linear_spectrum NQEL %s\n", show(bl$linear_spectrum(nqel))))
cat(sprintf("cyclic_spectrum NQEL %s\n", show(bl$cyclic_spectrum(nqel))))
