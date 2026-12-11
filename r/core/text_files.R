# Text and file handling on a small tab-separated run log: lines, word
# counts, grep (plain, inverted, ignoring case, with line numbers), cutting
# fields, counting values, pasting lists together, path parts, and finally
# writing a file, appending to it and reading it back. The log is read into
# one R string and handed to the bl$ functions.
#
# cut numbers fields from 0. uniq_count counts every occurrence (not only
# adjacent ones, unlike Unix uniq -c), most first, ties in order of first
# appearance. paste pads the shorter list with empty strings.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")
lower <- function(b) tolower(as.character(b))
# uniq_count gives a list of records {value, count}.
counts_text <- function(counts) {
  paste(vapply(counts, function(c) paste0(c$value, "=", c$count), character(1)), collapse = " ")
}

text <- readChar("data/run_log.tsv", file.size("data/run_log.tsv"), useBytes = TRUE)
Encoding(text) <- "UTF-8"

# Lines and counts.
cat(sprintf("lines %d\n", length(bl$lines(text))))
w <- bl$wc(text)
cat(sprintf("wc lines %d words %d chars %d bytes %d\n", w$lines, w$words, w$chars, w$bytes))

# grep: regular expressions over lines; options are a named list.
records <- bl$grep(text, "^#", list(invert = TRUE))
cat(sprintf("grep -v ^# %d\n", length(records)))
cat(sprintf("grep_count PASS %d\n", bl$grep_count(text, "PASS")))
failed <- bl$grep(text, "fail", list(ignore_case = TRUE))
failed_samples <- bl$cut(paste(failed, collapse = "\n"), "\t", 1L)
cat(sprintf("grep -i fail %d %s\n", length(failed), show(failed_samples)))
# With line numbers each match is a list (number, line).
numbered <- vapply(bl$grep(text, "TP53", list(line_numbers = TRUE)), function(p) p[[1]], integer(1))
cat(sprintf("grep -n TP53 %s\n", show(numbered)))

# cut: fields of the data lines, numbered from 0. One field gives a
# character vector, several give a list of vectors.
body <- paste(records, collapse = "\n")
genes <- bl$cut(body, "\t", 2L)
cat(sprintf("cut field 2 %s\n", show(genes)))
pairs <- bl$cut(body, "\t", c(1L, 3L))
first <- pairs[[1]]
last <- pairs[[length(pairs)]]
cat(sprintf("cut fields 1,3 first %s %s last %s %s\n", first[1], first[2], last[1], last[2]))

# Value counts.
cat("uniq_count gene ", counts_text(bl$uniq_count(genes)), "\n", sep = "")
samples <- vapply(pairs, function(p) p[1], character(1))
statuses <- vapply(pairs, function(p) p[2], character(1))
cat("uniq_count status ", counts_text(bl$uniq_count(statuses)), "\n", sep = "")

# paste: element by element (base R's paste() would recycle "x"). I("x") sends
# a list of one; a bare "x" would be a single string.
cat(sprintf("paste %s\n", show(bl$paste(head(samples, 3), head(statuses, 3), ":"))))
cat(sprintf("paste unequal %s\n", show(bl$paste(c("a", "b", "c"), I("x"), "-"))))

# Paths: path_join uses the platform's separator; printed with "/".
slash <- function(p) gsub("\\", "/", p, fixed = TRUE)
joined <- bl$path_join("data", "run_log.tsv")
cat(sprintf("path_join %s exists %s\n", slash(joined), lower(bl$file_exists(joined))))
cat(sprintf("path_join three %s\n", slash(bl$path_join("out", "core", "notes.txt"))))
cat(sprintf("basename %s %s\n", bl$basename("data/sc_cells.tsv"), bl$basename("a/b/reads.fastq.gz")))
paths <- c("a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv")
exts <- vapply(paths, function(p) paste0("\"", bl$extension(p), "\""), character(1), USE.NAMES = FALSE)
cat("extension ", paste(exts, collapse = " "), "\n", sep = "")
cat(sprintf("file_exists missing %s\n", lower(bl$file_exists("data/no_such_file.txt"))))

# Files: write the passing samples, append one line, read them back. The
# bl$ functions that return nil return a visible NULL, which Rscript would
# print, so they are wrapped in invisible().
out_dir <- "out/r/core"
invisible(bl$mkdir(out_dir))
path <- bl$path_join(out_dir, "pass_samples.txt")
passing <- samples[statuses == "PASS"]
invisible(bl$write_lines(path, passing))
cat(sprintf("file written %s exists %s\n", bl$basename(path), lower(bl$file_exists(path))))
invisible(bl$append_text(path, "S99\n"))
back <- bl$read_lines(path)
cat(sprintf("file read back %d %s\n", length(back), show(back)))
cat(sprintf("file count_lines %d bytes %d\n", bl$count_lines(path), bl$wc(path)$bytes))
