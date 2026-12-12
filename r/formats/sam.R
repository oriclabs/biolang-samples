# SAM: read a small alignment file, count mapped and unmapped records,
# decode the FLAG bits, filter on MAPQ, and count alignments per chromosome.
#
# Every line is a record: secondary (flag 256) and supplementary (2048)
# alignments are extra records for a read already counted. As samtools
# flagstat does, the pair counts are over primary records only. An unmapped
# read can still carry its mate's RNAME and POS, so per-chromosome counts
# use mapped records only. SAM POS is 1-based; the BED interval of an
# alignment is [POS - 1, POS - 1 + aligned length).
suppressPackageStartupMessages(library(biolang))

key_counts <- function(counts) {   # count_by()'s {key, count} records, sorted by key
  keys <- vapply(counts, function(r) r$key, character(1))
  n <- vapply(counts, function(r) r$count, integer(1))
  o <- order(keys, method = "radix")
  paste(keys[o], n[o], collapse = ", ")
}

header <- bl$sam_header("data/small_alignments.sam")   # a list of {tag, fields}
sq <- Filter(function(h) h$tag == "SQ", header)
cat(sprintf("reference sequences: %s\n",
            paste(vapply(sq, function(h) paste(h$fields$SN, h$fields$LN), character(1)),
                  collapse = ", ")))

# read_sam() returns a data.frame: the SAM columns, and what the FLAG, POS and
# CIGAR say (is_primary, is_mapped, ...). flagstat() takes AlignedRead values,
# so each row (as a named list, which BioLang takes as a record) goes through
# aligned_read(). Those stay in the session: R holds a bl_value for each,
# which goes back as it is, and to_record() gives a value's fields.
sam <- bl$read_sam("data/small_alignments.sam")
reads <- lapply(seq_len(nrow(sam)), function(i) bl$aligned_read(as.list(sam[i, ])))

all <- bl$flagstat(reads)
primary <- reads[sam$is_primary]
pairs <- bl$flagstat(primary)
cat(sprintf("records: %d\n", all$total))
cat(sprintf("mapped: %d\n", all$mapped))
cat(sprintf("unmapped: %d\n", all$total - all$mapped))
cat(sprintf("primary: %d\n", length(primary)))
cat(sprintf("secondary: %d\n", all$secondary))
cat(sprintf("supplementary: %d\n", all$supplementary))
cat(sprintf("duplicates: %d\n", all$duplicates))
cat(sprintf("qc fail: %d\n", sum(bitwAnd(sam$flag, 512L) != 0)))
cat(sprintf("paired (primary): %d\n", pairs$paired))
cat(sprintf("properly paired (primary): %d\n", pairs$proper_pair))
cat(sprintf("read1 (primary): %d\n", pairs$read1))
cat(sprintf("read2 (primary): %d\n", pairs$read2))

mapped <- data.frame(chrom = sam$rname[sam$is_mapped])
cat(sprintf("mapped per chromosome: %s\n", key_counts(bl$count_by(mapped, "chrom"))))
good <- sam$is_primary & sam$is_mapped & sam$mapq >= 30
cat(sprintf("primary mapped, MAPQ >= 30: %d\n", sum(good)))
cat(sprintf("primary mapped, MAPQ >= 30, not duplicate: %d\n", sum(good & !sam$is_duplicate)))

bed <- bl$to_record(bl$to_record(reads[[1]])$interval)
cat(sprintf("%s SAM POS %d CIGAR %s -> BED %s:%d-%d\n", sam$qname[1], sam$pos[1], sam$cigar[1],
            bed$chrom, bed$start, bed$end))

names <- c("PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
           "READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY")
cat("flags:\n")
for (flag in sort(unique(sam$flag))) {
  set <- names[bitwAnd(flag, bitwShiftL(1L, 0:11)) != 0]
  cat(sprintf("%d %s\n", flag, paste(set, collapse = ",")))
}
