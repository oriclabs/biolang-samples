# K-mer counts, motif positions, restriction sites and open reading frames.
# Positions are 0-based; an end is exclusive. Biostrings counts from 1, so
# every start it reports is shifted down by one.
suppressPackageStartupMessages(library(Biostrings))

seq <- DNAString("CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG")
cat("length ", length(seq), "\n", sep = "")

as_list <- function(values) paste0("[", paste(values, collapse = ", "), "]")
top <- function(counts, label, n = 5) {
  counts <- counts[counts > 0]
  counts <- counts[order(-counts, names(counts), method = "radix")]
  for (k in head(names(counts), n)) cat(label, " ", k, " ", counts[[k]], "\n", sep = "")
}

# Every overlapping 3-mer read off this strand, counted; top 5 by count, then k-mer.
counts <- oligonucleotideFrequency(seq, width = 3)
cat("kmers_distinct ", sum(counts > 0), "\n", sep = "")
top(counts, "kmer")

# Canonical k-mers: a k-mer and its reverse complement are one k-mer, named by
# whichever sorts first (BioLang's kmer_count()).
kmers <- names(counts)
rc <- as.character(reverseComplement(DNAStringSet(kmers)))
canonical <- tapply(counts, pmin(kmers, rc), sum)
cat("canonical_distinct ", sum(canonical > 0), "\n", sep = "")
top(canonical, "canonical")

# matchPattern() finds overlapping matches on this strand; fixed = "subject"
# lets the pattern use IUPAC codes (N = any base).
motif_starts <- function(pattern) start(matchPattern(pattern, seq, fixed = "subject")) - 1
cat("motif GATC ", as_list(motif_starts("GATC")), "\n", sep = "")
cat("motif CTGNAA ", as_list(motif_starts("CTGNAA")), "\n", sep = "")

# Where each recognition site starts. Both sites are palindromes, so the
# reverse strand gives the same positions.
sites <- c(EcoRI = "GAATTC", BamHI = "GGATCC")
for (enzyme in names(sites)) {
  cat("restriction ", enzyme, " ", sites[[enzyme]], " ",
      as_list(motif_starts(sites[[enzyme]])), "\n", sep = "")
}

# ORFs: ATG to the first in-frame stop (TAA, TAG, TGA), stop included, at least
# 30 nt, in the three frames of each strand. In each translated frame, an ORF
# starts at the first M after the previous stop and ends at the next stop.
orfs <- function(seq, min_nt) {
  n <- length(seq)
  found <- data.frame()
  strands <- list("+" = seq, "-" = reverseComplement(seq))
  for (strand in names(strands)) {
    for (frame in 0:2) {
      sub <- subseq(strands[[strand]], frame + 1)
      sub <- subseq(sub, 1, length(sub) %/% 3 * 3)
      protein <- as.character(translate(sub, no.init.codon = TRUE))
      stops <- gregexpr("*", protein, fixed = TRUE)[[1]]
      previous <- 0
      for (stop in stops[stops > 0]) {
        stretch <- substr(protein, previous + 1, stop - 1)
        m <- regexpr("M", stretch, fixed = TRUE)
        if (m > 0) {
          start <- frame + 3 * (previous + m - 1)
          end <- frame + 3 * stop
          if (end - start >= min_nt) {
            if (strand == "-") {
              flipped <- c(n - end, n - start)
              start <- flipped[1]
              end <- flipped[2]
            }
            found <- rbind(found, data.frame(start = start, end = end, strand = strand,
                                             protein = substring(stretch, m)))
          }
        }
        previous <- stop
      }
    }
  }
  found[order(found$start, found$strand), ]
}

found <- orfs(seq, 30)
for (i in seq_len(nrow(found))) {
  cat("orf ", found$strand[i], " ", found$start[i], " ", found$end[i], " ",
      found$protein[i], "\n", sep = "")
}
