# Nonlinear regression of NIST's Misra1a: fits y = b1 * (1 - exp(-b2 * x)) from
# the two starting points NIST gives, one far from the answer and one near it.
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/misra1a/

data <- read.csv("data/nist_misra1a.csv")

for (start in list(c(500, 0.0001), c(250, 0.0005))) {
  fit <- nls(y ~ b1 * (1 - exp(-b2 * x)), data, start = list(b1 = start[1], b2 = start[2]))
  estimate <- summary(fit)$coefficients
  cat(sprintf("start %.0f %.4f\n", start[1], start[2]))
  cat(sprintf("b1 %.4f NIST 238.94212918\n", estimate["b1", "Estimate"]))
  cat(sprintf("b2 %.10f NIST 0.00055015643181\n", estimate["b2", "Estimate"]))
  cat(sprintf("b1 error %.6f NIST 2.7070075241\n", estimate["b1", "Std. Error"]))
  cat(sprintf("b2 error %.12f NIST 0.0000072668688436\n", estimate["b2", "Std. Error"]))
  cat(sprintf("sum of squares %.8f NIST 0.12455138894\n", deviance(fit)))
}
