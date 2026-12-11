"""Correlation and linear regression on ten samples with scipy and
statsmodels: response against dose, with patient age as a second predictor.
Spearman's and Kendall's p-values are the large-sample approximations
(scipy's spearmanr default, kendalltau method="asymptotic"), as in the other
versions."""

import numpy as np
import statsmodels.api as sm
from scipy import stats

dose = np.array([0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0])
age = np.array([34.0, 51.0, 29.0, 62.0, 45.0, 38.0, 57.0, 41.0, 66.0, 49.0])
response = np.array([2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9])
n = len(dose)

pearson = stats.pearsonr(dose, response)
r = pearson.statistic
t = r * np.sqrt((n - 2) / (1 - r * r))
print(f"pearson r={r:.4f} t={t:.4f} p={pearson.pvalue:.3e}")

rho = stats.spearmanr(dose, response)
print(f"spearman rho={rho.statistic:.4f} p={rho.pvalue:.3e}")
tau = stats.kendalltau(dose, response, method="asymptotic")
print(f"kendall tau={tau.statistic:.4f} p={tau.pvalue:.3e}")
print(f"pearson age r={stats.pearsonr(age, response).statistic:.4f}")

fit = stats.linregress(dose, response)
print(f"lm response ~ dose slope={fit.slope:.4f} intercept={fit.intercept:.4f} "
      f"r2={fit.rvalue ** 2:.4f} se_slope={fit.stderr:.4f} p_slope={fit.pvalue:.3e}")

# Ordinary least squares with an intercept column, as R's lm adds one.
multi = sm.OLS(response, sm.add_constant(np.column_stack([dose, age]))).fit()
for term, est, se, p in zip(["(Intercept)", "dose", "age"], multi.params, multi.bse, multi.pvalues):
    print(f"lm response ~ dose + age {term} estimate={est:.4f} se={se:.4f} p={p:.3e}")
print(f"lm response ~ dose + age r2={multi.rsquared:.4f} adj_r2={multi.rsquared_adj:.4f} "
      f"F={multi.fvalue:.4f} p={multi.f_pvalue:.3e}")
