# What a mass spectrometer measured, from an mzML file: which spectra there are,
# what was broken into fragments, and the strongest peaks. With mzR.
suppressPackageStartupMessages(library(mzR))
file <- openMSfile("data/small_spectra.mzML")
about <- header(file)
cat(sprintf("%d spectra, %d of fragments\n", nrow(about), sum(about$msLevel == 2)))
for (i in seq_len(nrow(about))) {
  s <- peaks(file, i)
  top <- which.max(s[, 2])
  cat(sprintf("%s level %d at %.1f s, %d peaks, strongest %.4f with %.1f\n", about$spectrumId[i],
              about$msLevel[i], about$retentionTime[i], nrow(s), s[top, 1], s[top, 2]))
  if (about$msLevel[i] == 2) {
    cat(sprintf("  fragments of %.4f, charge %d\n", about$precursorMZ[i], about$precursorCharge[i]))
  }
}
total <- tic(file)
cat("total ion current", paste(sprintf("%.1f:%.0f", total[[1]] * 60, total[[2]]), collapse = " "), "\n")
