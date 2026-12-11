# Intervals: overlaps between two BED files, merging, nearest feature and
# covered bases; then a GFF3 file: features per type, gene lengths, and the
# genes as BED intervals overlapped with the peaks.
#
# rtracklayer converts as it reads: a BED line [start, end), 0-based and
# half-open, becomes the GRanges range start + 1 to end, 1-based with both
# ends included, and a GFF line is already 1-based. width() is the number of
# bases either way. To print BED coordinates again, subtract 1 from start().
# reduce() joins ranges that overlap or touch, as bedtools merge does.

suppressPackageStartupMessages({
  library(GenomicRanges)
  library(rtracklayer)
})

bed <- function(gr) paste0(seqnames(gr), ":", start(gr) - 1L, "-", end(gr))

peaks <- import("data/chip_peaks.bed")
targets <- import("data/target_regions.bed")
cat("peaks: ", length(peaks), "\n", sep = "")
cat("targets: ", length(targets), "\n", sep = "")

hits <- findOverlaps(peaks, targets)
ov <- pintersect(peaks[queryHits(hits)], targets[subjectHits(hits)])
cat("overlapping pairs: ", length(hits), "\n", sep = "")
cat(sprintf("%s %s %dbp\n", peaks$name[queryHits(hits)], bed(ov), width(ov)), sep = "")
cat("peaks overlapping a target: ", length(unique(queryHits(hits))), "\n", sep = "")

merged <- reduce(peaks)
cat("merged peaks: ", length(merged), "\n", sep = "")
cat(paste(bed(merged), collapse = " "), "\n", sep = "")

cat("peak bases: ", sum(width(peaks)), "\n", sep = "")
cat("peak bases after merge: ", sum(width(merged)), "\n", sep = "")
runs <- as(coverage(peaks), "GRanges")
runs <- runs[runs$score > 0]
cat("max depth: ", max(runs$score), "\n", sep = "")
cat("bases at depth >= 2: ", sum(width(runs[runs$score >= 2])), "\n", sep = "")
cat("peak bases inside targets: ", sum(width(intersect(merged, reduce(targets)))), "\n", sep = "")

cat("nearest target:\n")
idx <- nearest(peaks, targets)
dist <- rep(NA_integer_, length(peaks))
dist[!is.na(idx)] <- distance(peaks[!is.na(idx)], targets[idx[!is.na(idx)]])
name <- ifelse(is.na(idx), "NA", targets$name[idx])
cat(sprintf("%s %s %s\n", peaks$name, name, ifelse(is.na(dist), "NA", dist)), sep = "")

features <- import("data/gene_models.gff3")
types <- table(as.character(features$type))
keys <- sort(names(types), method = "radix")
cat("features by type: ", paste(keys, types[keys], collapse = ", "), "\n", sep = "")

genes <- features[features$type == "gene"]
gene_hits <- countOverlaps(genes, peaks)
cat("genes (GFF 1-based closed -> BED 0-based half-open):\n")
cat(sprintf("%s gff=%s:%d-%d bed=%s length=%d peaks=%d\n", genes$Name, seqnames(genes),
            start(genes), end(genes), bed(genes), width(genes), gene_hits), sep = "")
