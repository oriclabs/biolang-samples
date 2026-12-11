# Intervals: overlaps between two BED files, merging, nearest feature and
# covered bases; then a GFF3 file: features per type, gene lengths, and the
# genes as BED intervals overlapped with the peaks.
#
# BED is 0-based and half-open: [start, end) has end - start bases, and
# intervals that only touch (end == next start) do not overlap. GFF is
# 1-based with both ends included: length is end - start + 1, and the BED
# interval for a GFF feature is [start - 1, end). bed_merge joins
# intervals that overlap or touch.
suppressPackageStartupMessages(library(biolang))

# The BED readers and interval builtins take and return data.frames.
peaks <- bl$read_bed("data/chip_peaks.bed")
targets <- bl$read_bed("data/target_regions.bed")
cat(sprintf("peaks: %d\n", nrow(peaks)))
cat(sprintf("targets: %d\n", nrow(targets)))

hits <- bl$bed_intersect(peaks, targets)
cat(sprintf("overlapping pairs: %d\n", nrow(hits)))
cat(sprintf("%s %s:%d-%d %dbp\n", hits$name, hits$chrom, hits$overlap_start,
            hits$overlap_end, hits$overlap_length), sep = "")
cat(sprintf("peaks overlapping a target: %d\n", length(unique(hits$name))))

merged <- bl$bed_merge(peaks)
cat(sprintf("merged peaks: %d\n", nrow(merged)))
cat(paste0(merged$chrom, ":", merged$start, "-", merged$end, collapse = " "), "\n", sep = "")

width <- function(t) sum(t$end - t$start)
cat(sprintf("peak bases: %d\n", width(peaks)))
cat(sprintf("peak bases after merge: %d\n", width(merged)))
depth <- bl$coverage(bl$interval_tree(peaks))   # runs of equal depth
cat(sprintf("max depth: %d\n", max(depth$depth)))
cat(sprintf("bases at depth >= 2: %d\n", width(depth[depth$depth >= 2, ])))
inside <- bl$bed_intersect(merged, bl$bed_merge(targets))
cat(sprintf("peak bases inside targets: %d\n", sum(inside$overlap_length)))

# A peak with no target on its chromosome gets nil, which is NA in R.
cat("nearest target:\n")
closest <- bl$bed_closest(peaks, targets)
cat(sprintf("%s %s %d\n", closest$name, closest$b_name, closest$distance), sep = "")

features <- bl$read_gff("data/gene_models.gff3")
types <- bl$count_by(features, "type")           # a list of {key, count} records
keys <- vapply(types, function(r) r$key, character(1))
counts <- vapply(types, function(r) r$count, integer(1))
o <- order(keys, method = "radix")
cat(sprintf("features by type: %s\n", paste(keys[o], counts[o], collapse = ", ")))

gff_genes <- features[features$type == "gene", ]
genes <- data.frame(
  chrom = gff_genes$seqid,
  start = gff_genes$start - 1L,
  end = gff_genes$end,
  name = vapply(gff_genes$attributes, bl$parse_attr, character(1), "Name", USE.NAMES = FALSE),
  gff_start = gff_genes$start
)
gene_hits <- bl$bed_intersect(genes, peaks)
cat("genes (GFF 1-based closed -> BED 0-based half-open):\n")
for (i in seq_len(nrow(genes))) {
  g <- genes[i, ]
  n <- sum(gene_hits$name == g$name)
  cat(sprintf("%s gff=%s:%d-%d bed=%s:%d-%d length=%d peaks=%d\n", g$name, g$chrom,
              g$gff_start, g$end, g$chrom, g$start, g$end, g$end - g$start, n))
}
