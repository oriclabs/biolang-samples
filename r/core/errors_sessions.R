# BioLang errors as R conditions, variables that stay in a session, and
# functions loaded from a .bl file into a session and called from R.
# core/biolang_code shows how to send data to BioLang code and get it back.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")

# 1. A BioLang error is an R condition of class biolang_error (with $kind:
#    NameError, TypeError, ...), so tryCatch() catches it.
outcome <- function(code) {
  tryCatch({
    bl_eval(code)
    "not caught"
  }, biolang_error = function(e) "caught")
}
cat(sprintf("error undefined name: %s\n", outcome("undefined_name + 1")))
cat(sprintf("error wrong type: %s\n", outcome("gc_content(42)")))
cat(sprintf("error index out of range: %s\n", outcome("[1, 2, 3][10]")))

# 2. Each session keeps its own variables and functions.
a <- bl_session()
b <- bl_session()
invisible(bl_eval("let threshold = 30", session = a))
invisible(bl_eval("fn above(xs) { xs |> filter(|x| x > threshold) }", session = a))
cat(sprintf("session a above: %s\n", show(bl_call("above", c(10L, 35L, 50L), session = a))))
invisible(bl_eval("threshold = 40", session = a))
cat(sprintf("session a above after change: %s\n", show(bl_call("above", c(10L, 35L, 50L), session = a))))
seen <- tryCatch({
  bl_eval("threshold", session = b)
  "yes"
}, biolang_error = function(e) "no")
cat(sprintf("session b sees threshold: %s\n", seen))

# 3. data/gc_tools.bl defines gc_percent() and classify(); its text is run in
#    session a, and the functions are then called from R by name.
invisible(bl_eval(paste(readLines("data/gc_tools.bl", encoding = "UTF-8"), collapse = "\n"),
                  session = a))
for (s in c("GCGCGGCCAT", "ATATTAAGCA", "ATGCAGCATC")) {
  seq <- bl_dna(s)
  cat(sprintf("classify %s %.1f %s\n", s, bl_call("gc_percent", seq, session = a),
              bl_call("classify", seq, session = a)))
}
invisible(bl_close(a))
invisible(bl_close(b))
