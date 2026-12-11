# Hypothesis tests on small samples (Python lists), with the variant of each
# stated. Options go in as a dict, results come back as dicts.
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

import biolang as bl

control = [5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2]
treated = [6.2, 6.8, 7.1, 6.9, 7.4, 6.0]
before = [12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7]
after = [11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1]
low = [1.8, 2.4, 3.1, 2.9, 2.2]
high = [3.5, 2.7, 4.2, 3.9, 4.8, 3.3]

welch = bl.ttest(control, treated)
print(f"welch_t t={welch['statistic']:.4f} df={welch['df']:.4f} p={welch['p_value']:.3e}")
student = bl.ttest(control, treated, {"variance": "pooled"})
print(f"student_t t={student['statistic']:.4f} df={student['df']:.4f} p={student['p_value']:.3e}")
paired = bl.ttest_paired(before, after)
print(f"paired_t t={paired['statistic']:.4f} df={paired['df']:.4f} p={paired['p_value']:.3e}")

mw_normal = bl.wilcoxon(control, treated, {"method": "normal", "continuity": True})
print(f"mann_whitney normal+continuity U={mw_normal['u_statistic']:.1f} p={mw_normal['p_value']:.3e}")
mw_exact = bl.wilcoxon(low, high, {"method": "exact"})
print(f"mann_whitney exact U={mw_exact['u_statistic']:.1f} p={mw_exact['p_value']:.3e}")
signed_rank = bl.wilcoxon_paired(before, after, {"method": "exact"})
print(f"signed_rank exact V={signed_rank['v_statistic']:.1f} p={signed_rank['p_value']:.3e}")

# Goodness of fit: observed counts against expected counts with the same total.
gof = bl.chi_square([18, 55, 27], [25, 50, 25])
print(f"chi_square_gof chi2={gof['chi2']:.4f} df={gof['df']} p={gof['p_value']:.3e}")
# Rows: mutation yes / no; columns: responder yes / no.
table2 = [[12, 5], [7, 15]]
yates = bl.chi_square_contingency(table2)
print(f"chi_square_2x2 yates chi2={yates['chi2']:.4f} df={yates['df']} p={yates['p_value']:.3e}")
plain = bl.chi_square_contingency(table2, {"correct": False})
print(f"chi_square_2x2 no_correction chi2={plain['chi2']:.4f} df={plain['df']} p={plain['p_value']:.3e}")
wide = bl.chi_square_contingency([[12, 5, 9], [7, 15, 4]])
print(f"chi_square_2x3 chi2={wide['chi2']:.4f} df={wide['df']} p={wide['p_value']:.3e}")

fisher = bl.fisher_exact(12, 5, 7, 15)
print(f"fisher_exact p={fisher['p_value']:.3e} sample_or={fisher['odds_ratio']:.4f} "
      f"conditional_or={fisher['conditional_odds_ratio']:.4f}")


def fmt_list(xs):
    return "[" + ", ".join(f"{p:.3e}" for p in xs) + "]"


# Adjusted p-values keep the input order.
pvalues = [0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205]
print(f"p_adjust bonferroni {fmt_list(bl.p_adjust(pvalues, 'bonferroni'))}")
print(f"p_adjust holm {fmt_list(bl.p_adjust(pvalues, 'holm'))}")
print(f"p_adjust BH {fmt_list(bl.p_adjust(pvalues, 'BH'))}")

print(f"pnorm(1.5) {bl.pnorm(1.5):.4f} qnorm(0.975) {bl.qnorm(0.975):.4f}")
print(f"pt(2.1, 9) {bl.pt(2.1, 9):.4f} qt(0.975, 9) {bl.qt(0.975, 9):.4f}")
print(f"pchisq(5.2, 2) {bl.pchisq(5.2, 2):.4f} qchisq(0.95, 3) {bl.qchisq(0.95, 3):.4f}")
print(f"pbinom(3, 10, 0.2) {bl.pbinom(3, 10, 0.2):.4f} dbinom(3, 10, 0.2) {bl.dbinom(3, 10, 0.2):.4f}")
print(f"ppois(2, 4.5) {bl.ppois(2, 4.5):.4f} pf(3.1, 2, 12) {bl.pf(3.1, 2, 12):.4f}")
