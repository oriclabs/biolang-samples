# Do two groups of measurements differ? Welch's t-test.
suppressPackageStartupMessages(library(biolang))

control <- c(5.1, 4.9, 5.6, 5.3, 5.0)
treated <- c(6.2, 6.8, 6.5, 5.9, 6.4)
result <- bl$ttest(control, treated)

cat(sprintf("mean of control: %.2f\n", bl$mean(control)))
cat(sprintf("mean of treated: %.2f\n", bl$mean(treated)))
cat(sprintf("t = %.3f, df = %.2f, p = %.5f\n", result$statistic, result$df, result$p_value))
