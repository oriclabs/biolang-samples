# Descriptive statistics of one sample of log2 expression values, an R
# numeric vector passed to the BioLang builtins.
# Definitions: variance and sd divide by n - 1; quantiles interpolate
# linearly between order statistics (R type 7); mad is scaled by 1.4826; the
# trimmed mean drops 10% from each end; skewness and excess kurtosis are the
# bias-adjusted type 2 estimators (SAS / SPSS, scipy bias=False).
suppressPackageStartupMessages(library(biolang))

x <- c(7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95)

cat(sprintf("n %d\n", bl$len(x)))
cat(sprintf("mean %.4f\n", bl$mean(x)))
cat(sprintf("median %.4f\n", bl$median(x)))
cat(sprintf("sd %.4f\n", bl$stdev(x)))
cat(sprintf("variance %.4f\n", bl$variance(x)))
cat(sprintf("min %.4f max %.4f\n", bl$min(x), bl$max(x)))
for (q in c(0.1, 0.25, 0.75, 0.9)) {
  cat(sprintf("quantile %.2f %.4f\n", q, bl$quantile(x, q)))
}
cat(sprintf("iqr %.4f\n", bl$iqr(x)))
cat(sprintf("mad %.4f\n", bl$mad(x)))
cat(sprintf("trimmed_mean 0.1 %.4f\n", bl$trimmed_mean(x, 0.1)))
cat(sprintf("skewness %.4f\n", bl$skewness(x)))
cat(sprintf("kurtosis %.4f\n", bl$kurtosis(x)))

# summary collects the usual numbers in one record, a named list in R.
s <- bl$summary(x)
cat(sprintf("summary count %d min %.4f median %.4f mean %.4f max %.4f sd %.4f\n",
            s$count, s$min, s$median, s$mean, s$max, s$sd))
