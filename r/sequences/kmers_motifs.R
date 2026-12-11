# K-mer counts, motif positions, restriction sites and open reading frames.
# Positions are 0-based; an end is exclusive (Python slice convention).
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")

seq <- bl_dna("CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG")
cat(sprintf("length %d\n", bl$seq_len(seq)))

# Every overlapping 3-mer read off this strand, counted (a named list); top 5
# by count, then k-mer. method = "radix" sorts strings by bytes, whatever the
# locale.
counts <- unlist(bl$frequencies(bl$kmers(seq, 3L)))
ranked <- data.frame(kmer = names(counts), count = unname(counts))
ranked <- ranked[order(-ranked$count, ranked$kmer, method = "radix"), ]
cat(sprintf("kmers_distinct %d\n", nrow(ranked)))
top <- head(ranked, 5)
cat(sprintf("kmer %s %d\n", top$kmer, top$count), sep = "")

# kmer_count() counts canonical k-mers: a k-mer and its reverse complement are
# one k-mer, named by whichever sorts first. It returns a data.frame.
canonical <- bl$kmer_count(seq, 3L)
canonical <- canonical[order(-canonical$count, canonical$kmer, method = "radix"), ]
cat(sprintf("canonical_distinct %d\n", nrow(canonical)))
top <- head(canonical, 5)
cat(sprintf("canonical %s %d\n", top$kmer, top$count), sep = "")

# Overlapping matches on this strand only.
cat(sprintf("motif GATC %s\n", show(bl$find_motif(seq, "GATC"))))
iupac <- vapply(bl$motif_find(seq, "CTGNAA"), function(m) m$start, integer(1))
cat(sprintf("motif CTGNAA %s\n", show(iupac)))

# Where each recognition site starts. Both sites are palindromes, so the
# reverse strand gives the same positions.
for (enzyme in c("EcoRI", "BamHI")) {
  sites <- bl$restriction_sites(seq, enzyme)
  starts <- vapply(sites, function(s) s$pos, integer(1))
  cat(sprintf("restriction %s %s %s\n", enzyme, sites[[1]]$site, show(starts)))
}

# ORFs: ATG to the first in-frame stop (TAA, TAG, TGA), stop included, at least
# 30 nt. find_orfs() reads the three frames of the strand it is given, so the
# reverse strand is its reverse complement, mapped back to forward coordinates.
n <- bl$seq_len(seq)
orf_table <- function(orfs, strand) {
  data.frame(
    start = vapply(orfs, function(o) o$start, integer(1)),
    end = vapply(orfs, function(o) o$end, integer(1)),
    strand = rep(strand, length(orfs)),
    protein = vapply(orfs, function(o) as.character(o$protein), character(1))
  )
}
forward <- orf_table(bl$find_orfs(seq, 30L), "+")
reverse <- orf_table(bl$find_orfs(bl$reverse_complement(seq), 30L), "-")
reverse[, c("start", "end")] <- data.frame(n - reverse$end, n - reverse$start)
orfs <- rbind(forward, reverse)
orfs <- orfs[order(orfs$start, orfs$strand, method = "radix"), ]
cat(sprintf("orf %s %d %d %s\n", orfs$strand, orfs$start, orfs$end, orfs$protein), sep = "")
