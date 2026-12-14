# The same jobs with Bioconductor, and no BioLang. The jobs that neither it nor
# base R has a function for are left out.
# Rscript benchmark/bioconductor/bench.R <data folder> <repeats>
suppressPackageStartupMessages({
  library(Biostrings)
  library(ShortRead)
  library(GenomicRanges)
  library(rtracklayer)
})
args <- commandArgs(trailingOnly = TRUE)
data <- function(name) file.path(args[1], name)
repeats <- as.integer(args[2])
warmup <- 2
genome <- function() readDNAStringSet(data("genome.fa"))[[1]]
words <- readLines(data("words.txt"))
numbers <- as.numeric(readLines(data("numbers.txt")))

jobs <- list(
  reverse_complement = list("Biostrings", \() as.character(reverseComplement(genome())[1:12])),
  gc_content = list("Biostrings", \() sprintf("%.6f", sum(letterFrequency(genome(), c("G", "C"), as.prob = TRUE)))),
  translate = list("Biostrings", \() {
    g <- genome()
    protein <- translate(g[seq_len(length(g) %/% 3 * 3)])
    paste(length(protein), as.character(protein[1:12]))
  }),
  edit_distance = list("base R", \() {
    g <- genome()
    adist(as.character(g[1:2000]), as.character(g[5001:7000]))[1]
  }),
  fasta = list("Biostrings", \() {
    reads <- readDNAStringSet(data("reads.fa"))
    paste(length(reads), sum(width(reads)))
  }),
  fastq = list("ShortRead", \() {
    reads <- readFastq(data("reads.fastq"))
    paste(length(reads), format(sum(width(reads)), scientific = FALSE))
  }),
  kmers = list("Biostrings", \() {
    counts <- oligonucleotideFrequency(genome(), 8)
    # A k-mer and its reverse complement are one, as in kmer_count().
    other <- as.character(reverseComplement(DNAStringSet(names(counts))))
    both_strands <- counts + ifelse(other == names(counts), 0, counts[other])
    sum(both_strands[names(counts) <= other] > 0)
  }),
  intervals = list("GenomicRanges", \() {
    merged <- reduce(import(data("intervals.bed")))
    paste(length(merged), format(sum(width(merged)), scientific = FALSE))
  }),
  small_calls = list("base R", \() sum(mapply(\(a, b) sum(charToRaw(a) != charToRaw(b)), words[-length(words)], words[-1]))),
  numbers = list("base R", \() sprintf("%.6f", mean(numbers)))
)

for (name in names(jobs)) {
  times <- numeric(0)
  for (i in seq_len(warmup + repeats)) {
    start <- Sys.time()
    answer <- jobs[[name]][[2]]()
    times[i] <- as.numeric(difftime(Sys.time(), start, units = "secs")) * 1000
  }
  cat(name, as.character(answer), paste(sprintf("%.4f", times[-seq_len(warmup)]), collapse = " "), jobs[[name]][[1]], sep = "\t")
  cat("\n")
}
