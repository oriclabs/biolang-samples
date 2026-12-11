# Streams: read a FASTQ file record by record instead of loading it.
# fastq() returns a lazy stream; in R it is a bl_value handle that stays in
# BioLang, and each step pulls only the records it needs.
# Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
# Means over many reads are means of the per-read values.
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

# Batches of 5000 reads, one batch in memory at a time. The per-batch summary
# is a BioLang lambda, so this step runs with bl_eval() on the stream handle.
batches <- bl_eval("stream_batch(reads, 5000, |batch| {
    reads: len(batch),
    quality: batch |> map(|r| mean_phred(r.quality)) |> mean(),
    gc: batch |> map(|r| gc_content(r.seq)) |> mean()
})", bindings = list(reads = bl$fastq(path)))
for (i in seq_along(batches)) {
  b <- batches[[i]]
  cat(sprintf("batch %d reads %d mean_quality %.4f mean_gc %.4f\n", i, b$reads, b$quality, b$gc))
}

# One pass over the whole file, keeping running totals only.
totals <- bl_eval("reads |> reduce({reads: 0, bases: 0, quality: 0.0, gc: 0.0, good: 0}, |t, r| {
    let q = mean_phred(r.quality)
    {
        reads: t.reads + 1,
        bases: t.bases + r.length,
        quality: t.quality + q,
        gc: t.gc + gc_content(r.seq),
        good: t.good + if q >= 32.0 { 1 } else { 0 }
    }
})", bindings = list(reads = bl$fastq(path)))
cat(sprintf("total reads %d bases %d\n", totals$reads, totals$bases))
cat(sprintf("mean_quality %.4f mean_gc %.4f\n", totals$quality / totals$reads, totals$gc / totals$reads))
cat(sprintf("reads with mean quality >= 32: %d\n", totals$good))
