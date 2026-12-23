# One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
# measured five times on each of five instruments. Do the instruments agree?
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/

data <- stack(read.csv("data/nist_sirstv.csv")) # columns values and ind, the instrument
table <- anova(lm(values ~ ind, data))
ss <- table[["Sum Sq"]] # between, within

cat(sprintf("degrees of freedom %.0f and %.0f NIST 4 and 20\n", table$Df[1], table$Df[2]))
cat(sprintf("sum of squares between %.10f NIST 0.0511462616\n", ss[1]))
cat(sprintf("sum of squares within %.10f NIST 0.21663656\n", ss[2]))
cat(sprintf("F %.8f NIST 1.18046237440255\n", table[["F value"]][1]))
cat(sprintf("R squared %.8f NIST 0.190999039051129\n", ss[1] / sum(ss)))
# NIST gives no p-value. A large one means the instruments agree.
cat(sprintf("p %.4f\n", table[["Pr(>F)"]][1]))
