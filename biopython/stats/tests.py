"""Hypothesis tests on small samples with scipy and statsmodels, with the
variant of each stated as in the other versions: Welch and Student t, paired
t; Mann-Whitney with the normal approximation (tie and continuity corrected)
and exact; exact Wilcoxon signed-rank; chi-square goodness of fit and
independence (2x2 with and without Yates' correction, 2x3); Fisher's exact
test with the sample and conditional odds ratios; p-value adjustment; and
distribution functions (lower tail)."""

from scipy import stats
from scipy.stats.contingency import odds_ratio
from statsmodels.stats.multitest import multipletests

control = [5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2]
treated = [6.2, 6.8, 7.1, 6.9, 7.4, 6.0]
before = [12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7]
after = [11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1]
low = [1.8, 2.4, 3.1, 2.9, 2.2]
high = [3.5, 2.7, 4.2, 3.9, 4.8, 3.3]

welch = stats.ttest_ind(control, treated, equal_var=False)
print(f"welch_t t={welch.statistic:.4f} df={welch.df:.4f} p={welch.pvalue:.3e}")
student = stats.ttest_ind(control, treated, equal_var=True)
print(f"student_t t={student.statistic:.4f} df={student.df:.4f} p={student.pvalue:.3e}")
paired = stats.ttest_rel(before, after)
print(f"paired_t t={paired.statistic:.4f} df={paired.df:.4f} p={paired.pvalue:.3e}")

# mannwhitneyu reports U of the first sample, as R's W.
mw_normal = stats.mannwhitneyu(control, treated, alternative="two-sided",
                               method="asymptotic", use_continuity=True)
print(f"mann_whitney normal+continuity U={mw_normal.statistic:.1f} p={mw_normal.pvalue:.3e}")
mw_exact = stats.mannwhitneyu(low, high, alternative="two-sided", method="exact")
print(f"mann_whitney exact U={mw_exact.statistic:.1f} p={mw_exact.pvalue:.3e}")
# scipy's statistic is the smaller rank sum; R's V is the sum of the positive ranks.
diffs = [b - a for b, a in zip(before, after)]
signed_rank = stats.wilcoxon(diffs, method="exact")
ranks = stats.rankdata([abs(d) for d in diffs])
v = sum(r for r, d in zip(ranks, diffs) if d > 0)
print(f"signed_rank exact V={v:.1f} p={signed_rank.pvalue:.3e}")

gof = stats.chisquare([18, 55, 27], [25, 50, 25])
print(f"chi_square_gof chi2={gof.statistic:.4f} df=2 p={gof.pvalue:.3e}")
table2 = [[12, 5], [7, 15]]
yates = stats.chi2_contingency(table2, correction=True)
print(f"chi_square_2x2 yates chi2={yates.statistic:.4f} df={yates.dof} p={yates.pvalue:.3e}")
plain = stats.chi2_contingency(table2, correction=False)
print(f"chi_square_2x2 no_correction chi2={plain.statistic:.4f} df={plain.dof} p={plain.pvalue:.3e}")
wide = stats.chi2_contingency([[12, 5, 9], [7, 15, 4]])
print(f"chi_square_2x3 chi2={wide.statistic:.4f} df={wide.dof} p={wide.pvalue:.3e}")

# fisher_exact's statistic is the sample odds ratio; odds_ratio() gives the
# conditional maximum-likelihood estimate that R reports.
fisher = stats.fisher_exact(table2)
conditional = odds_ratio(table2, kind="conditional").statistic
print(f"fisher_exact p={fisher.pvalue:.3e} sample_or={fisher.statistic:.4f} conditional_or={conditional:.4f}")

pvalues = [0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205]


def fmt_list(xs):
    return "[" + ", ".join(f"{p:.3e}" for p in xs) + "]"


for label, method in [("bonferroni", "bonferroni"), ("holm", "holm"), ("BH", "fdr_bh")]:
    print(f"p_adjust {label} {fmt_list(multipletests(pvalues, method=method)[1])}")

print(f"pnorm(1.5) {stats.norm.cdf(1.5):.4f} qnorm(0.975) {stats.norm.ppf(0.975):.4f}")
print(f"pt(2.1, 9) {stats.t.cdf(2.1, 9):.4f} qt(0.975, 9) {stats.t.ppf(0.975, 9):.4f}")
print(f"pchisq(5.2, 2) {stats.chi2.cdf(5.2, 2):.4f} qchisq(0.95, 3) {stats.chi2.ppf(0.95, 3):.4f}")
print(f"pbinom(3, 10, 0.2) {stats.binom.cdf(3, 10, 0.2):.4f} dbinom(3, 10, 0.2) {stats.binom.pmf(3, 10, 0.2):.4f}")
print(f"ppois(2, 4.5) {stats.poisson.cdf(2, 4.5):.4f} pf(3.1, 2, 12) {stats.f.cdf(3.1, 2, 12):.4f}")
