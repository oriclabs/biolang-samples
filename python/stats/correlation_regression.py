# Correlation and linear regression on ten samples: response against dose,
# with patient age as a second predictor. Pearson's p-value is the usual t
# test on n - 2 degrees of freedom; Spearman's and Kendall's p-values are the
# large-sample approximations (R cor.test exact = FALSE, scipy's defaults /
# method="asymptotic"). The data are Python lists; the multiple regression
# takes them as a pandas DataFrame.

import math

import pandas as pd

import biolang as bl

dose = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0]
age = [34.0, 51.0, 29.0, 62.0, 45.0, 38.0, 57.0, 41.0, 66.0, 49.0]
response = [2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9]
n = len(dose)

# cor gives the coefficient; its test statistic is r * sqrt((n - 2) / (1 - r^2)).
r = bl.cor(dose, response)
t = r * math.sqrt((n - 2) / (1 - r * r))
p_pearson = 2 * bl.pt(-abs(t), n - 2)
print(f"pearson r={r:.4f} t={t:.4f} p={p_pearson:.3e}")

rho = bl.spearman(dose, response)  # a dict with coefficient and p_value
print(f"spearman rho={rho['coefficient']:.4f} p={rho['p_value']:.3e}")
tau = bl.kendall(dose, response)
print(f"kendall tau={tau['coefficient']:.4f} p={tau['p_value']:.3e}")
print(f"pearson age r={bl.cor(age, response):.4f}")

# Simple linear regression: lm(x, y).
fit = bl.lm(dose, response)
print(f"lm response ~ dose slope={fit['slope']:.4f} intercept={fit['intercept']:.4f} "
      f"r2={fit['r_squared']:.4f} se_slope={fit['std_error']:.4f} p_slope={fit['p_value']:.3e}")

# Multiple regression: a formula over a table, coefficients in formula order.
samples = pd.DataFrame({"dose": dose, "age": age, "response": response})
multi = bl.lm("response ~ dose + age", samples)
terms = ["(Intercept)", "dose", "age"]
for i, term in enumerate(terms):
    print(f"lm response ~ dose + age {term} estimate={multi['coefficients'][i]:.4f} "
          f"se={multi['std_errors'][i]:.4f} p={multi['p_values'][i]:.3e}")
print(f"lm response ~ dose + age r2={multi['r_squared']:.4f} adj_r2={multi['adj_r_squared']:.4f} "
      f"F={multi['f_statistic']:.4f} p={multi['f_p_value']:.3e}")
