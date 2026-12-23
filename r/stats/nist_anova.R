# One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
# measured five times on each of five instruments. Do the instruments agree?
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/

suppressPackageStartupMessages(library(biolang))

data <- bl$read_csv("data/nist_sirstv.csv") # one column for each instrument
result <- bl$anova(unname(as.list(data)))

cat(sprintf("degrees of freedom %.0f and %.0f NIST 4 and 20\n", result$df_between, result$df_within))
cat(sprintf("sum of squares between %.10f NIST 0.0511462616\n", result$ss_between))
cat(sprintf("sum of squares within %.10f NIST 0.21663656\n", result$ss_within))
cat(sprintf("F %.8f NIST 1.18046237440255\n", result$f_statistic))
cat(sprintf("R squared %.8f NIST 0.190999039051129\n", result$eta_squared))
# NIST gives no p-value. A large one means the instruments agree.
cat(sprintf("p %.4f\n", result$p_value))
