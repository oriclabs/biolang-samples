# Protein sequences: length, amino acid composition, and peptide masses on the
# integer residue-mass table used in cyclopeptide sequencing (G 57, A 71, ...
# W 186). That is not a monoisotopic or average molecular weight, so the table
# is written out here.
suppressPackageStartupMessages(library(Biostrings))

integer_mass <- c(G = 57, A = 71, S = 87, P = 97, V = 99, T = 101, C = 103,
                  I = 113, L = 113, N = 114, D = 115, K = 128, Q = 128, E = 129,
                  M = 131, H = 137, F = 147, R = 156, Y = 163, W = 186)

prot <- AAString("MQIFVKTLTGKTITLEVEPSDTIENVKAKI")
cat("protein ", as.character(prot), "\n", sep = "")
# An AAString holds amino acid codes by construction.
cat("is_protein ", tolower(is(prot, "AAString")), "\n", sep = "")
cat("length ", length(prot), "\n", sep = "")

# Composition: residues present, alphabetically, with count and fraction.
counts <- alphabetFrequency(prot)
counts <- counts[counts > 0]
for (aa in sort(names(counts))) {
  cat(sprintf("composition %s %d %.4f\n", aa, counts[[aa]], counts[[aa]] / length(prot)))
}

as_list <- function(values) paste0("[", paste(values, collapse = ", "), "]")
peptide_mass <- function(peptide) sum(integer_mass[strsplit(peptide, "")[[1]]])

# The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
cat("amino_acid_masses ", as_list(sort(unique(integer_mass))), "\n", sep = "")

cat("peptide_mass ", as.character(prot), " ", peptide_mass(as.character(prot)), "\n", sep = "")
cat("peptide_mass SKADYEK ", peptide_mass("SKADYEK"), "\n", sep = "")

# Masses of every contiguous piece of a peptide (sorted, with 0 for the empty
# piece); the cyclic spectrum adds the pieces that wrap around the end.
linear_spectrum <- function(peptide) {
  n <- nchar(peptide)
  pieces <- unlist(lapply(1:n, function(i) substring(peptide, i, i:n)))
  sort(c(0, sapply(pieces, peptide_mass, USE.NAMES = FALSE)))
}
cyclic_spectrum <- function(peptide) {
  n <- nchar(peptide)
  doubled <- paste0(peptide, peptide)
  pieces <- unlist(lapply(1:(n - 1), function(k) substring(doubled, 1:n, 1:n + k - 1)))
  sort(c(0, peptide_mass(peptide), sapply(pieces, peptide_mass, USE.NAMES = FALSE)))
}

cat("linear_spectrum NQEL ", as_list(linear_spectrum("NQEL")), "\n", sep = "")
cat("cyclic_spectrum NQEL ", as_list(cyclic_spectrum("NQEL")), "\n", sep = "")
