# Hypothesis tests on small samples in base R, with the variant of each
# stated as in the other versions: Welch and Student t, paired t; Mann-Whitney
# (wilcox.test) with the normal approximation (tie and continuity corrected)
# and exact; exact Wilcoxon signed-rank; chi-square goodness of fit and
# independence (2x2 with and without Yates' correction, 2x3); Fisher's exact
# test with the sample and conditional odds ratios; p.adjust; and
# distribution functions (lower tail).

control <- c(5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2)
treated <- c(6.2, 6.8, 7.1, 6.9, 7.4, 6.0)
before <- c(12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7)
after <- c(11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1)
low <- c(1.8, 2.4, 3.1, 2.9, 2.2)
high <- c(3.5, 2.7, 4.2, 3.9, 4.8, 3.3)

show_t <- function(label, t) {
  cat(sprintf("%s t=%.4f df=%.4f p=%.3e\n", label, t$statistic, t$parameter, t$p.value))
}
show_t("welch_t", t.test(control, treated, var.equal = FALSE))
show_t("student_t", t.test(control, treated, var.equal = TRUE))
show_t("paired_t", t.test(before, after, paired = TRUE))

mw <- wilcox.test(control, treated, exact = FALSE, correct = TRUE)
cat(sprintf("mann_whitney normal+continuity U=%.1f p=%.3e\n", mw$statistic, mw$p.value))
mw <- wilcox.test(low, high, exact = TRUE)
cat(sprintf("mann_whitney exact U=%.1f p=%.3e\n", mw$statistic, mw$p.value))
sr <- wilcox.test(before, after, paired = TRUE, exact = TRUE)
cat(sprintf("signed_rank exact V=%.1f p=%.3e\n", sr$statistic, sr$p.value))

# Goodness of fit takes expected proportions.
gof <- chisq.test(c(18, 55, 27), p = c(25, 50, 25) / 100)
cat(sprintf("chi_square_gof chi2=%.4f df=%d p=%.3e\n", gof$statistic, as.integer(gof$parameter), gof$p.value))
table2 <- matrix(c(12, 5, 7, 15), nrow = 2, byrow = TRUE)
for (correct in c(TRUE, FALSE)) {
  x <- chisq.test(table2, correct = correct)
  cat(sprintf("chi_square_2x2 %s chi2=%.4f df=%d p=%.3e\n", if (correct) "yates" else "no_correction",
              x$statistic, as.integer(x$parameter), x$p.value))
}
x <- chisq.test(matrix(c(12, 5, 9, 7, 15, 4), nrow = 2, byrow = TRUE))
cat(sprintf("chi_square_2x3 chi2=%.4f df=%d p=%.3e\n", x$statistic, as.integer(x$parameter), x$p.value))

# fisher.test's estimate is the conditional MLE; the sample odds ratio is ad/bc.
fisher <- fisher.test(table2)
sample_or <- (table2[1, 1] * table2[2, 2]) / (table2[1, 2] * table2[2, 1])
cat(sprintf("fisher_exact p=%.3e sample_or=%.4f conditional_or=%.4f\n", fisher$p.value, sample_or, fisher$estimate))

pvalues <- c(0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205)
fmt_list <- function(xs) paste0("[", paste(sprintf("%.3e", xs), collapse = ", "), "]")
for (method in c("bonferroni", "holm", "BH")) {
  cat(sprintf("p_adjust %s %s\n", method, fmt_list(p.adjust(pvalues, method = method))))
}

cat(sprintf("pnorm(1.5) %.4f qnorm(0.975) %.4f\n", pnorm(1.5), qnorm(0.975)))
cat(sprintf("pt(2.1, 9) %.4f qt(0.975, 9) %.4f\n", pt(2.1, 9), qt(0.975, 9)))
cat(sprintf("pchisq(5.2, 2) %.4f qchisq(0.95, 3) %.4f\n", pchisq(5.2, 2), qchisq(0.95, 3)))
cat(sprintf("pbinom(3, 10, 0.2) %.4f dbinom(3, 10, 0.2) %.4f\n", pbinom(3, 10, 0.2), dbinom(3, 10, 0.2)))
cat(sprintf("ppois(2, 4.5) %.4f pf(3.1, 2, 12) %.4f\n", ppois(2, 4.5), pf(3.1, 2, 12)))
