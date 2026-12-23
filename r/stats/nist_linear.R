# Linear regression of NIST's Longley data: employment in the United States from
# 1947 to 1962, explained by six measurements that rise and fall together.
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/longley/

suppressPackageStartupMessages(library(biolang))

data <- bl$read_csv("data/nist_longley.csv")
fit <- bl$lm("employed ~ deflator + gnp + unemployed + armed_forces + population + year", data)
estimate <- fit$coefficients
error <- fit$std_errors
f <- fit$f_statistic

terms <- c("(Intercept)", "deflator", "gnp", "unemployed", "armed_forces", "population", "year")
estimates <- c(
  -3482258.63459582, 15.0618722713733, -0.0358191792925910, -2.02022980381683,
  -1.03322686717359, -0.0511041056535807, 1829.15146461355
)
errors <- c(
  890420.383607373, 84.9149257747669, 0.0334910077722432, 0.488399681651699,
  0.214274163161675, 0.226073200069370, 455.478499142212
)
cat(sprintf("%s %.6f NIST %.6f error %.6f NIST %.6f\n", terms, estimate, estimates, error, errors), sep = "")
cat(sprintf("R squared %.10f NIST 0.995479004577296\n", fit$r_squared))
cat(sprintf("F %.6f NIST 330.285339234588\n", f))
