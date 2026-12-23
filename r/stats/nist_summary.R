# Mean and standard deviation of NIST's NumAcc4: 1001 numbers near ten million
# that differ only in the first decimal. NIST certifies the exact answers.
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/numacc4/

suppressPackageStartupMessages(library(biolang))

y <- bl$read_csv("data/nist_numacc4.csv")$y

cat(sprintf("values %d\n", length(y)))
cat(sprintf("mean %.4f NIST 10000000.2\n", bl$mean(y)))
cat(sprintf("standard deviation %.8f NIST 0.1\n", bl$stdev(y)))
