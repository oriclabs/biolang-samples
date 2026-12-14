# What a mass spectrometer measured, from an mzML file: which spectra there are,
# what was broken into fragments, and the strongest peaks.
suppressPackageStartupMessages(library(biolang))

spectra <- bl$read_mzml("data/small_spectra.mzML") # a data.frame, one row per spectrum
cat(sprintf("%d spectra, %d of fragments\n", nrow(spectra), sum(spectra$ms_level == 2)))

for (i in seq_len(nrow(spectra))) {
  s <- spectra[i, ]
  # Each spectrum has a list of masses (mz) and a list of how strong each one is.
  mz <- s$mz[[1]]
  intensity <- s$intensity[[1]]
  cat(sprintf("%s level %d at %.1f s, %d peaks, strongest %.4f with %.1f\n", s$id, s$ms_level,
              s$rt, length(mz), mz[which.max(intensity)], max(intensity)))
  if (s$ms_level == 2) {
    cat(sprintf("  fragments of %.4f, charge %d\n", s$precursor_mz, s$precursor_charge))
  }
}

tic <- bl$mzml_chromatograms("data/small_spectra.mzML")[1, ]
cat("total ion current", sprintf("%.1f:%.0f", tic$time[[1]], tic$intensity[[1]]), "\n")
