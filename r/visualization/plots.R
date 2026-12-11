# A histogram, box plots, a scatter plot with a fitted line, and a heatmap.
# The plot builtins return SVG text, saved to out/r/visualization/; what is
# printed is the data each picture shows, so it can be compared with other
# languages.
#   histogram: explicit breaks 60, 65, ..., 100; bins are [left, right),
#              except the last, which also holds 100.
#   box plot:  type 7 quartiles (R's default quantile), whiskers at the most
#              extreme values within 1.5 IQR of the box, outliers beyond.
#   scatter:   least-squares line, response ~ dose.
#   heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order.
# Options are named lists, which BioLang receives as records.
suppressPackageStartupMessages(library(biolang))

out <- "out/r/visualization"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
save <- function(svg, name) invisible(bl$save_svg(svg, file.path(out, name)))
fmt_list <- function(xs) paste0("[", paste(sprintf("%.4f", unlist(xs)), collapse = ", "), "]")

# Histogram of read lengths.
lengths <- bl$read_fastq("data/reads.fastq")$length
breaks <- seq(60L, 100L, by = 5L)
hist <- bl$histogram_data(lengths, list(breaks = breaks, closed = "left"))
cat(sprintf("histogram read length n %d\n", hist$n_included))
bins <- hist$bins                                 # a data.frame, one row per bin
cat(sprintf("bin %d %d %d\n", as.integer(bins$left), as.integer(bins$right), bins$count), sep = "")
save(bl$histogram(lengths, list(breaks = breaks, title = "Read length")), "histogram.svg")

# Box plots of response by group.
points <- bl$read_tsv("data/plot_points.tsv")
for (g in sort(unique(points$group), method = "radix")) {
  values <- points$response[points$group == g]
  box <- bl$boxplot_data(values, list(method = "type7", coef = 1.5))
  s <- box$groups[1, ]
  cat(sprintf("box %s n %d q1 %.4f median %.4f q3 %.4f whiskers %.4f %.4f outliers %s\n", g, s$n,
              s$q1, s$median, s$q3, s$whisker_low, s$whisker_high, fmt_list(box$outliers$value)))
}
# A list of one layer: list() keeps it a list (a length-one vector would not).
save(bl$layered_plot(points, list(x = "group", y = "response",
                                  layers = list(list(geom = "boxplot")))), "boxplot.svg")

# Scatter plot with a least-squares line.
fit <- bl$lm(points$dose, points$response)
cat(sprintf("fit response ~ dose slope %.4f intercept %.4f r_squared %.4f\n", fit$slope,
            fit$intercept, fit$r_squared))
save(bl$stats_relationship_plot(points$dose, points$response,
                                list(fit = TRUE, title = "Response by dose", x_label = "dose",
                                     y_label = "response", note = FALSE)), "scatter.svg")

# Heatmap of row z-scores of log2(CPM + 1).
counts <- bl$read_tsv("data/de_counts.tsv")
samples <- setdiff(names(counts), "gene")
cpm <- sapply(samples, function(s) counts[[s]] / sum(counts[[s]]) * 1e6)   # genes x samples
z <- t(apply(log2(cpm + 1), 1, function(row) bl$normalize(row, "zscore")))
cat(sprintf("heatmap %s\n", paste(samples, collapse = " ")))
for (i in seq_len(nrow(z))) {
  cat(sprintf("%s %s\n", counts$gene[i], paste(sprintf("%.4f", z[i, ]), collapse = " ")))
}
save(bl$heatmap(unname(z), list(row_labels = counts$gene, col_labels = samples,
                                title = "log2(CPM + 1), row z-scores")), "heatmap.svg")
