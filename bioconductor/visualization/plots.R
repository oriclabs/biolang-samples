# A histogram, box plots, a scatter plot with a fitted line, and a heatmap.
# The pictures go to out/bioconductor/visualization/; what is printed is the
# data each picture shows, so it can be compared with other languages.
#   histogram: explicit breaks 60, 65, ..., 100; bins are [left, right),
#              except the last, which also holds 100. hist() closes bins on
#              the right by default, so right = FALSE, include.lowest = TRUE.
#   box plot:  type 7 quartiles, whiskers at the most extreme values within
#              1.5 IQR of the box, outliers beyond: ggplot2's stat_boxplot,
#              read back with layer_data(). (boxplot.stats() uses Tukey's
#              hinges instead, which differ from type 7 quartiles.)
#   scatter:   least-squares line, response ~ dose.
#   heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order.

suppressPackageStartupMessages({
  library(ShortRead)
  library(ggplot2)
})

out <- "out/bioconductor/visualization"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
save <- function(plot, name) ggsave(file.path(out, name), plot, width = 6, height = 5, dpi = 100)
fmt_list <- function(xs) paste0("[", paste(sprintf("%.4f", xs), collapse = ", "), "]")

# Histogram of read lengths.
lengths <- width(readFastq("data/reads.fastq"))
breaks <- seq(60, 100, by = 5)
h <- hist(lengths, breaks = breaks, right = FALSE, include.lowest = TRUE, plot = FALSE)
cat(sprintf("histogram read length n %d\n", sum(h$counts)))
cat(sprintf("bin %d %d %d\n", head(breaks, -1), breaks[-1], h$counts), sep = "")
save(ggplot(data.frame(length = lengths), aes(length)) +
       geom_histogram(breaks = breaks, closed = "left") + ggtitle("Read length"),
     "histogram.png")

# Box plots of response by group.
points <- read.delim("data/plot_points.tsv")
box <- ggplot(points, aes(group, response)) + geom_boxplot(coef = 1.5)
stats <- layer_data(box)
groups <- levels(factor(points$group))
for (i in seq_along(groups)) {
  s <- stats[i, ]
  cat(sprintf("box %s n %d q1 %.4f median %.4f q3 %.4f whiskers %.4f %.4f outliers %s\n",
              groups[i], sum(points$group == groups[i]), s$lower, s$middle, s$upper,
              s$ymin, s$ymax, fmt_list(s$outliers[[1]])))
}
save(box, "boxplot.png")

# Scatter plot with a least-squares line.
fit <- lm(response ~ dose, data = points)
cat(sprintf("fit response ~ dose slope %.4f intercept %.4f r_squared %.4f\n",
            coef(fit)[["dose"]], coef(fit)[["(Intercept)"]], summary(fit)$r.squared))
save(ggplot(points, aes(dose, response)) + geom_point() + geom_smooth(method = "lm", formula = y ~ x),
     "scatter.png")

# Heatmap of row z-scores of log2(CPM + 1).
counts <- as.matrix(read.delim("data/de_counts.tsv", row.names = "gene"))
logcpm <- log2(sweep(counts, 2, colSums(counts), "/") * 1e6 + 1)
z <- t(scale(t(logcpm)))
cat("heatmap ", paste(colnames(z), collapse = " "), "\n", sep = "")
cat(sprintf("%s %s\n", rownames(z), apply(z, 1, function(x) paste(sprintf("%.4f", x), collapse = " "))), sep = "")
cells <- data.frame(gene = factor(rownames(z)[row(z)], levels = rev(rownames(z))),
                    sample = factor(colnames(z)[col(z)], levels = colnames(z)),
                    z = as.vector(z))
save(ggplot(cells, aes(sample, gene, fill = z)) + geom_tile() + scale_fill_viridis_c() +
       ggtitle("log2(CPM + 1), row z-scores"), "heatmap.png")
