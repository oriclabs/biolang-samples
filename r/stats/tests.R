# Hypothesis tests on small samples, with the variant of each stated:
# - t tests: Welch (unequal variances, the default) and Student (pooled);
#   paired t on before/after pairs.
# - Mann-Whitney rank-sum: normal approximation with tie correction and
#   continuity correction on tied data, and the exact test on untied data.
#   U is the statistic of the first group (R's W).
# - Wilcoxon signed-rank on the pairs: exact (no ties, no zero differences).
# - Chi-square: goodness of fit, and independence on a 2x2 table with and
#   without Yates' continuity correction, and on a 2x3 table (no correction).
# - Fisher's exact test, two-sided, with the sample odds ratio ad/bc and the
#   conditional maximum-likelihood one (R's estimate).
# - p-value adjustment (Bonferroni, Holm, Benjamini-Hochberg) and some
#   distribution functions (lower tail).
# Options are a named list, which BioLang receives as a record. Counts and
# degrees of freedom are R integers (L suffix), as they are Ints in BioLang.
suppressPackageStartupMessages(library(biolang))

control <- c(5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2)
treated <- c(6.2, 6.8, 7.1, 6.9, 7.4, 6.0)
before <- c(12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7)
after <- c(11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1)
low <- c(1.8, 2.4, 3.1, 2.9, 2.2)
high <- c(3.5, 2.7, 4.2, 3.9, 4.8, 3.3)

welch <- bl$ttest(control, treated)
cat(sprintf("welch_t t=%.4f df=%.4f p=%.3e\n", welch$statistic, welch$df, welch$p_value))
student <- bl$ttest(control, treated, list(variance = "pooled"))
cat(sprintf("student_t t=%.4f df=%.4f p=%.3e\n", student$statistic, student$df, student$p_value))
paired <- bl$ttest_paired(before, after)
cat(sprintf("paired_t t=%.4f df=%.4f p=%.3e\n", paired$statistic, paired$df, paired$p_value))

mw_normal <- bl$wilcoxon(control, treated, list(method = "normal", continuity = TRUE))
cat(sprintf("mann_whitney normal+continuity U=%.1f p=%.3e\n", mw_normal$u_statistic, mw_normal$p_value))
mw_exact <- bl$wilcoxon(low, high, list(method = "exact"))
cat(sprintf("mann_whitney exact U=%.1f p=%.3e\n", mw_exact$u_statistic, mw_exact$p_value))
signed_rank <- bl$wilcoxon_paired(before, after, list(method = "exact"))
cat(sprintf("signed_rank exact V=%.1f p=%.3e\n", signed_rank$v_statistic, signed_rank$p_value))

# Goodness of fit: observed counts against expected counts with the same total.
gof <- bl$chi_square(c(18L, 55L, 27L), c(25L, 50L, 25L))
cat(sprintf("chi_square_gof chi2=%.4f df=%d p=%.3e\n", gof$chi2, gof$df, gof$p_value))
# Rows: mutation yes / no; columns: responder yes / no. chi_square_contingency()
# takes a table or a list of rows, not a matrix, so the rows are a list of
# integer vectors rather than an R matrix.
table2 <- list(c(12L, 5L), c(7L, 15L))
yates <- bl$chi_square_contingency(table2)
cat(sprintf("chi_square_2x2 yates chi2=%.4f df=%d p=%.3e\n", yates$chi2, yates$df, yates$p_value))
plain <- bl$chi_square_contingency(table2, list(correct = FALSE))
cat(sprintf("chi_square_2x2 no_correction chi2=%.4f df=%d p=%.3e\n", plain$chi2, plain$df, plain$p_value))
wide <- bl$chi_square_contingency(list(c(12L, 5L, 9L), c(7L, 15L, 4L)))
cat(sprintf("chi_square_2x3 chi2=%.4f df=%d p=%.3e\n", wide$chi2, wide$df, wide$p_value))

fisher <- bl$fisher_exact(12L, 5L, 7L, 15L)
cat(sprintf("fisher_exact p=%.3e sample_or=%.4f conditional_or=%.4f\n", fisher$p_value,
            fisher$odds_ratio, fisher$conditional_odds_ratio))

# Adjusted p-values keep the input order.
pvalues <- c(0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205)
fmt_list <- function(xs) paste0("[", paste(sprintf("%.3e", xs), collapse = ", "), "]")
cat(sprintf("p_adjust bonferroni %s\n", fmt_list(bl$p_adjust(pvalues, "bonferroni"))))
cat(sprintf("p_adjust holm %s\n", fmt_list(bl$p_adjust(pvalues, "holm"))))
cat(sprintf("p_adjust BH %s\n", fmt_list(bl$p_adjust(pvalues, "BH"))))

cat(sprintf("pnorm(1.5) %.4f qnorm(0.975) %.4f\n", bl$pnorm(1.5), bl$qnorm(0.975)))
cat(sprintf("pt(2.1, 9) %.4f qt(0.975, 9) %.4f\n", bl$pt(2.1, 9L), bl$qt(0.975, 9L)))
cat(sprintf("pchisq(5.2, 2) %.4f qchisq(0.95, 3) %.4f\n", bl$pchisq(5.2, 2L), bl$qchisq(0.95, 3L)))
cat(sprintf("pbinom(3, 10, 0.2) %.4f dbinom(3, 10, 0.2) %.4f\n", bl$pbinom(3L, 10L, 0.2),
            bl$dbinom(3L, 10L, 0.2)))
cat(sprintf("ppois(2, 4.5) %.4f pf(3.1, 2, 12) %.4f\n", bl$ppois(2L, 4.5), bl$pf(3.1, 2L, 12L)))
