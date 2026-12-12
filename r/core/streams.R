# Streams: read a FASTQ file record by record instead of loading it.
# fastq() returns a lazy stream; in R it is a bl_value handle that stays in
# BioLang, and each step pulls only the records it needs.
# Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
# Means over many reads are means of the per-read values.
# The single pass at the end can be faster in BioLang code: see "SDK methods
# or BioLang code?" in the README, and core/biolang_code.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")
ids <- function(records) vapply(records, function(r) r$id, character(1))

path <- "data/many_reads.fastq"

# Take a few records (a list of named lists); the stream remembers where it
# stopped.
reads <- bl$fastq(path)
cat(sprintf("first 3 %s\n", show(ids(bl$stream_take(reads, 3L)))))
cat(sprintf("next 2 %s\n", show(ids(bl$stream_take(reads, 2L)))))

# The last two reads: skip past the rest without keeping them.
rest <- bl$stream_skip(bl$fastq(path), 19998L)
cat(sprintf("last 2 %s\n", show(ids(bl$stream_take(rest, 2L)))))

# One pass over the whole file in batches of 5000 reads, one batch in memory
# at a time. qc_report() takes a whole batch in one call; the running totals,
# and the mean Phred score of each read (a character's code less 33), are
# worked out here.
stream <- bl$fastq(path)
number <- reads <- bases <- good <- 0L
quality <- gc <- 0
while (length(batch <- bl$stream_take(stream, 5000L)) > 0) {
  number <- number + 1L
  n <- length(batch)
  qc <- bl$qc_report(batch)
  cat(sprintf("batch %d reads %d mean_quality %.4f mean_gc %.4f\n", number, n, qc$mean_quality,
              qc$gc_mean))
  reads <- reads + n
  bases <- bases + qc$total_bases
  quality <- quality + qc$mean_quality * n
  gc <- gc + qc$gc_mean * n
  good <- good + sum(vapply(batch, function(r) mean(utf8ToInt(r$quality) - 33L), numeric(1)) >= 32)
}
cat(sprintf("total reads %d bases %d\n", reads, bases))
cat(sprintf("mean_quality %.4f mean_gc %.4f\n", quality / reads, gc / reads))
cat(sprintf("reads with mean quality >= 32: %d\n", good))
