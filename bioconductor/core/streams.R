# Streams: read a FASTQ file record by record instead of loading it.
# A connection read with readLines(con, n) continues where it stopped;
# ShortRead's FastqStreamer yields the file in batches of reads.
# Per read: mean quality = mean Phred score, GC = G+C over length (a fraction).
# Means over many reads are means of the per-read values.

suppressPackageStartupMessages(library(ShortRead))

path <- "data/many_reads.fastq"
ids <- function(header_lines) paste0("[", paste(sub("^@", "", header_lines), collapse = ", "), "]")
read_ids <- function(con, n) {
  lines <- readLines(con, n = 4 * n)
  lines[seq(1, length(lines), by = 4)]
}

# Take a few records; the connection remembers where it stopped.
con <- file(path, "r")
cat("first 3 ", ids(read_ids(con, 3)), "\n", sep = "")
cat("next 2 ", ids(read_ids(con, 2)), "\n", sep = "")
close(con)

# The last two reads: skip past the rest without keeping them.
con <- file(path, "r")
invisible(readLines(con, n = 4 * 19998))
cat("last 2 ", ids(read_ids(con, 2)), "\n", sep = "")
close(con)

# Batches of 5000 reads, one batch in memory at a time; running totals
# for the whole file are kept as the batches go by.
totals <- c(reads = 0, bases = 0, quality = 0, gc = 0, good = 0)
streamer <- FastqStreamer(path, n = 5000)
batch_no <- 0
while (length(fq <- yield(streamer))) {
  batch_no <- batch_no + 1
  len <- width(fq)
  q <- alphabetScore(quality(fq)) / len
  gc <- as.vector(letterFrequency(sread(fq), "GC")) / len
  cat(sprintf("batch %d reads %d mean_quality %.4f mean_gc %.4f\n", batch_no, length(fq), mean(q), mean(gc)))
  totals <- totals + c(length(fq), sum(len), sum(q), sum(gc), sum(q >= 32))
}
close(streamer)
cat(sprintf("total reads %d bases %d\n", totals[["reads"]], totals[["bases"]]))
cat(sprintf("mean_quality %.4f mean_gc %.4f\n", totals[["quality"]] / totals[["reads"]], totals[["gc"]] / totals[["reads"]]))
cat(sprintf("reads with mean quality >= 32: %d\n", totals[["good"]]))
