# GenBank and alignment files: the features of a yeast gene record and the
# proteins of its coding sequences, then an RNA family's alignment. Each file is
# written in another format (EMBL, Clustal) and read back.
#
# Records and alignments come to R as lists. Positions are 1-based with both
# ends included, as in the GenBank file.
suppressPackageStartupMessages(library(biolang))

is_true <- function(x) tolower(as.character(isTRUE(x)))
type_of <- function(features) vapply(features, function(f) f$type, character(1))
coding <- function(record) Filter(function(f) f$type == "CDS", record$features)
# The protein of each CDS. feature_translate() starts at /codon_start.
proteins <- function(record) {
  vapply(coding(record), function(f) as.character(bl$feature_translate(record, f)), character(1))
}

dir.create("out/r/formats", recursive = TRUE, showWarnings = FALSE)

record <- bl$read_genbank("data/yeast_axl2.gb")[[1]]
cat(sprintf("record %s %d bases of %s\n", record$id, record$length, record$organism))
types <- table(type_of(record$features))
types <- types[order(names(types), method = "radix")]
cat("features ", paste(names(types), types, collapse = ", "), "\n", sep = "")
protein <- proteins(record)
for (i in seq_along(protein)) {
  f <- coding(record)[[i]]
  cat(sprintf("CDS %s %d..%d %s %d bases %d residues %s as the file says: %s\n",
              f$qualifiers$product[1], f$start, f$end, f$strand, nchar(bl$feature_seq(record, f)),
              nchar(protein[i]), substr(protein[i], 1, 10),
              is_true(protein[i] == f$qualifiers$translation[1])))
}

embl <- "out/r/formats/yeast_axl2.embl"
# An empty field, such as the structured comment here, comes to R as list() and
# biolang 1.9.0 sends that back as a List, which write_genbank() does not take
# in place of a Record: leave the empty fields out.
invisible(bl$write_genbank(Filter(length, record), embl))
back <- bl$read_genbank(embl)[[1]]
cat(sprintf("read back from EMBL: %s %d features\n", back$id, length(back$features)))
same <- identical(back$seq, record$seq) && identical(proteins(back), protein)
cat("same sequence and proteins: ", is_true(same), "\n", sep = "")

aln <- bl$read_alignment("data/tcv_hairpin.sto")
cat(sprintf("alignment %d sequences %d columns\n", aln$n_seqs, aln$length))
cat(sprintf("%s %d bases\n", aln$names, nchar(gsub("-", "", aln$sequences))), sep = "")
cat(sprintf("columns where every base is the same: %d\n", sum(bl$conservation_scores(aln) == 1)))
pairs <- strsplit(aln$column_annotations$SS_cons, "")[[1]]
cat(sprintf("base pairs in the consensus structure: %d\n", sum(pairs == "<")))

clustal <- "out/r/formats/tcv_hairpin.aln"
invisible(bl$write_alignment(aln, clustal))
again <- bl$read_alignment(clustal)
same <- identical(again[c("names", "sequences")], aln[c("names", "sequences")])
cat("read back from Clustal, the same: ", is_true(same), "\n", sep = "")
