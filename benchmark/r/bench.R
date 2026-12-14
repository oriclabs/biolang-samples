# The benchmark with the R SDK: Rscript benchmark/r/bench.R <data folder> <repeats>
suppressPackageStartupMessages(library(biolang))
args <- commandArgs(trailingOnly = TRUE)
data <- function(name) file.path(args[1], name)
repeats <- as.integer(args[2])
warmup <- 2

genome <- function() bl$read_fasta(data("genome.fa"))$seq[[1]]
words <- readLines(data("words.txt"))
numbers <- as.numeric(readLines(data("numbers.txt")))
model <- list(
  states = c("A", "B"), symbols = c("x", "y", "z"),
  transition = list(A = list(A = 0.641, B = 0.359), B = list(A = 0.729, B = 0.271)),
  emission = list(A = list(x = 0.117, y = 0.691, z = 0.192), B = list(x = 0.097, y = 0.42, z = 0.483))
)
pairs <- list(
  list(1:10, c(3, 1, 5, 2, 7, 4, 9, 6, 10, 8)),
  list(c(3, 10, 8, 2, 5, 4, 7, 1, 6, 9), c(5, 2, 3, 1, 7, 4, 10, 8, 6, 9)),
  list(c(8, 6, 7, 9, 4, 1, 3, 10, 2, 5), c(8, 2, 7, 6, 9, 1, 5, 3, 10, 4))
)

jobs <- list(
  reverse_complement = \() substr(as.character(bl$reverse_complement(genome())), 1, 12),
  gc_content = \() sprintf("%.6f", bl$gc_content(genome())),
  translate = \() {
    protein <- as.character(bl$translate(genome(), list(to_stop = FALSE)))  # or it ends at the first stop codon
    paste(nchar(protein), substr(protein, 1, 12))
  },
  edit_distance = \() {
    g <- as.character(genome())
    bl$edit_distance(substr(g, 1, 2000), substr(g, 5001, 7000))
  },
  fasta = \() {
    reads <- bl$read_fasta(data("reads.fa"))
    paste(nrow(reads), sum(nchar(as.character(reads$seq))))
  },
  fastq = \() {
    reads <- bl$read_fastq(data("reads.fastq"))
    paste(nrow(reads), format(sum(reads$length), scientific = FALSE))
  },
  kmers = \() nrow(bl$kmer_count(genome(), 8)),
  intervals = \() {
    merged <- bl$bed_merge(bl$read_bed(data("intervals.bed")))
    paste(nrow(merged), format(sum(merged$end) - sum(merged$start), scientific = FALSE))
  },
  viterbi = \() paste(head(unlist(bl$viterbi(readLines(data("observed.txt")), model)), 12), collapse = ""),
  suffix_array = \() paste(head(unlist(bl$suffix_array(substr(as.character(genome()), 1, 200000))), 4), collapse = ","),
  reversal_distance = \() paste(vapply(pairs, \(p) bl$reversal_distance(p[[1]], p[[2]]), numeric(1)), collapse = " "),
  # 10,000 calls, each with little to do: what is measured is the way into BioLang and back.
  small_calls = \() sum(mapply(bl$hamming_distance, words[-length(words)], words[-1])),
  # A million numbers of R's own, handed to BioLang.
  numbers = \() sprintf("%.6f", bl$mean(numbers))
)

for (name in names(jobs)) {
  times <- numeric(0)
  for (i in seq_len(warmup + repeats)) {
    start <- Sys.time()
    answer <- jobs[[name]]()
    times[i] <- as.numeric(difftime(Sys.time(), start, units = "secs")) * 1000
  }
  cat(name, as.character(answer), paste(sprintf("%.4f", times[-seq_len(warmup)]), collapse = " "), sep = "\t")
  cat("\n")
}
