# Text and file handling on a small tab-separated run log: lines, word
# counts, grep (plain, inverted, ignoring case, with line numbers), cutting
# fields, counting values, pasting lists together, path parts, and finally
# writing a file, appending to it and reading it back.
#
# Base R. Definitions used by every implementation: lines are split on "\n"
# and a final newline does not start a new line; words are runs of
# non-whitespace; chars are Unicode characters and bytes UTF-8 bytes; fields
# are numbered from 0; value counts are sorted by count, most first, ties in
# order of first appearance; paste pads the shorter list with empty strings
# (R's paste() would recycle it); a written list of lines ends each line, the
# last one included, with "\n".

text <- readChar("data/run_log.tsv", file.size("data/run_log.tsv"), useBytes = TRUE)
Encoding(text) <- "UTF-8"

fmt_list <- function(values) paste0("[", paste(values, collapse = ", "), "]")
tf <- function(x) if (x) "true" else "false"

value_counts <- function(values) {
  first <- unique(values)
  counts <- vapply(first, function(v) sum(values == v), integer(1))
  o <- order(-counts, seq_along(first))
  paste0(first[o], "=", counts[o], collapse = " ")
}

# Lines and counts.
lines <- strsplit(sub("\n$", "", text), "\n", fixed = TRUE)[[1]]
cat(sprintf("lines %d\n", length(lines)))
words <- strsplit(trimws(text), "[[:space:]]+")[[1]]
cat(sprintf("wc lines %d words %d chars %d bytes %d\n", length(lines), length(words),
            nchar(text, type = "chars"), nchar(text, type = "bytes")))

# grep: regular expressions over lines.
records <- grep("^#", lines, invert = TRUE, value = TRUE)
cat(sprintf("grep -v ^# %d\n", length(records)))
cat(sprintf("grep_count PASS %d\n", length(grep("PASS", lines))))
failed <- grep("fail", lines, ignore.case = TRUE, value = TRUE)
fields <- function(x) strsplit(x, "\t", fixed = TRUE)
cat(sprintf("grep -i fail %d %s\n", length(failed), fmt_list(sapply(fields(failed), `[`, 2))))
cat(sprintf("grep -n TP53 %s\n", fmt_list(grep("TP53", lines))))

# cut: fields of the data lines, numbered from 0 (R indexes from 1).
parts <- fields(records)
genes <- sapply(parts, `[`, 3)
cat(sprintf("cut field 2 %s\n", fmt_list(genes)))
samples <- sapply(parts, `[`, 2)
statuses <- sapply(parts, `[`, 4)
n <- length(records)
cat(sprintf("cut fields 1,3 first %s %s last %s %s\n", samples[1], statuses[1], samples[n], statuses[n]))

# Value counts.
cat("uniq_count gene ", value_counts(genes), "\n", sep = "")
cat("uniq_count status ", value_counts(statuses), "\n", sep = "")

# paste: element by element.
cat(sprintf("paste %s\n", fmt_list(paste0(samples[1:3], ":", statuses[1:3]))))
a <- c("a", "b", "c")
b <- c("x", "", "")
cat(sprintf("paste unequal %s\n", fmt_list(paste0(a, "-", b))))

# Paths: file.path always uses "/".
joined <- file.path("data", "run_log.tsv")
cat(sprintf("path_join %s exists %s\n", joined, tf(file.exists(joined))))
cat(sprintf("path_join three %s\n", file.path("out", "core", "notes.txt")))
cat(sprintf("basename %s %s\n", basename("data/sc_cells.tsv"), basename("a/b/reads.fastq.gz")))
# The text after the last dot of the file name; none for a name whose only dot
# is its first character (tools::file_ext would return "hidden" for ".hidden").
extension <- function(path) {
  name <- basename(path)
  if (!grepl(".", substring(name, 2), fixed = TRUE)) return("")
  sub("^.*\\.", "", name)
}
exts <- sapply(c("a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"), extension)
cat("extension ", paste0('"', exts, '"', collapse = " "), "\n", sep = "")
cat(sprintf("file_exists missing %s\n", tf(file.exists("data/no_such_file.txt"))))

# Files: write the passing samples, append one line, read them back.
out_dir <- "out/bioconductor/core"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
path <- file.path(out_dir, "pass_samples.txt")
passing <- samples[statuses == "PASS"]
con <- file(path, "wb")
writeLines(passing, con, sep = "\n")
close(con)
cat(sprintf("file written %s exists %s\n", basename(path), tf(file.exists(path))))
con <- file(path, "ab")
writeLines("S99", con, sep = "\n")
close(con)
back <- readLines(path)
cat(sprintf("file read back %d %s\n", length(back), fmt_list(back)))
cat(sprintf("file count_lines %d bytes %d\n", length(back), file.size(path)))
