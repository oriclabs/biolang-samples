# A histogram of read lengths, saved as an SVG picture.
suppressPackageStartupMessages(library(biolang))

lengths <- c(92, 95, 97, 98, 99, 100, 100, 101, 101, 102, 103, 103, 104, 106, 109)
picture <- bl$histogram(lengths, list(bins = 6L, title = "Read lengths",
                                      xlabel = "Length (bases)", ylabel = "Reads"))
invisible(bl$save_svg(picture, "histogram.svg"))
cat("Saved histogram.svg\n")
