# Descriptive statistics of one sample of log2 expression values in base R.
# Definitions shared by all three versions: var and sd divide by n - 1;
# quantile() type 7 (R's default) interpolates linearly; mad() is scaled by
# 1.4826; the trimmed mean drops 10% from each end. Base R has no skewness or
# kurtosis, so the bias-adjusted type 2 estimators (e1071 type = 2, SAS,
# SPSS) are written out.

x <- c(7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95)

skewness2 <- function(x) {
  n <- length(x); d <- x - mean(x)
  g1 <- mean(d^3) / mean(d^2)^1.5
  g1 * sqrt(n * (n - 1)) / (n - 2)
}
kurtosis2 <- function(x) {
  n <- length(x); d <- x - mean(x)
  g2 <- mean(d^4) / mean(d^2)^2 - 3
  ((n + 1) * g2 + 6) * (n - 1) / ((n - 2) * (n - 3))
}

cat(sprintf("n %d\n", length(x)))
cat(sprintf("mean %.4f\n", mean(x)))
cat(sprintf("median %.4f\n", median(x)))
cat(sprintf("sd %.4f\n", sd(x)))
cat(sprintf("variance %.4f\n", var(x)))
cat(sprintf("min %.4f max %.4f\n", min(x), max(x)))
qs <- c(0.1, 0.25, 0.75, 0.9)
cat(sprintf("quantile %.2f %.4f\n", qs, quantile(x, qs, type = 7, names = FALSE)), sep = "")
cat(sprintf("iqr %.4f\n", IQR(x, type = 7)))
cat(sprintf("mad %.4f\n", mad(x)))
cat(sprintf("trimmed_mean 0.1 %.4f\n", mean(x, trim = 0.1)))
cat(sprintf("skewness %.4f\n", skewness2(x)))
cat(sprintf("kurtosis %.4f\n", kurtosis2(x)))

cat(sprintf("summary count %d min %.4f median %.4f mean %.4f max %.4f sd %.4f\n",
            length(x), min(x), median(x), mean(x), max(x), sd(x)))
