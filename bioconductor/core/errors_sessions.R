# Errors caught with tryCatch, names that stay inside one environment, and
# functions loaded from another file into an environment.
# Each "session" is an environment: names assigned in one are not seen by
# the other. A plain vector index past the end gives NA in R, not an error,
# so the out-of-range case indexes a list with [[ ]].

suppressPackageStartupMessages(library(Biostrings))

outcome <- function(expr) {
  tryCatch({
    force(expr)
    "not caught"
  }, error = function(e) "caught")
}
fmt_list <- function(xs) paste0("[", paste(xs, collapse = ", "), "]")

# 1. Errors: an undefined name, a wrong argument type, an index out of range.
cat("error undefined name: ", outcome(undefined_name + 1), "\n", sep = "")
cat("error wrong type: ", outcome(letterFrequency(42, "GC")), "\n", sep = "")
cat("error index out of range: ", outcome(list(1, 2, 3)[[10]]), "\n", sep = "")

# 2. Session a keeps threshold and a function that reads it.
a <- new.env()
b <- new.env()
evalq({
  threshold <- 30
  above <- function(xs) xs[xs > threshold]
}, a)
cat("session a above: ", fmt_list(a$above(c(10, 35, 50))), "\n", sep = "")
evalq(threshold <- 40, a)
cat("session a above after change: ", fmt_list(a$above(c(10, 35, 50))), "\n", sep = "")

# Session b has an environment of its own.
seen <- if (exists("threshold", envir = b, inherits = FALSE)) "yes" else "no"
cat("session b sees threshold: ", seen, "\n", sep = "")

# 3. A file run in session a; its functions are then called from here.
sys.source("bioconductor/core/gc_tools.R", envir = a)
for (s in c("GCGCGGCCAT", "ATATTAAGCA", "ATGCAGCATC")) {
  seq <- DNAString(s)
  cat(sprintf("classify %s %.1f %s\n", s, a$gc_percent(seq), a$classify(seq)))
}
