# Functions the errors_sessions sample loads into an environment (the R
# counterpart of data/gc_tools.bl).

gc_percent <- function(seq) {
  round(letterFrequency(seq, "GC", as.prob = TRUE)[[1]] * 100, 1)
}

classify <- function(seq) {
  gc <- gc_percent(seq)
  if (gc >= 60) "GC-rich" else if (gc <= 40) "AT-rich" else "balanced"
}
