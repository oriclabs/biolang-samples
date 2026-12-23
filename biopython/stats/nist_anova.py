# One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
# measured five times on each of five instruments. Do the instruments agree?
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/

import pandas as pd
import statsmodels.api as sm
from statsmodels.formula.api import ols

data = pd.read_csv("data/nist_sirstv.csv").melt(var_name="instrument", value_name="resistance")
table = sm.stats.anova_lm(ols("resistance ~ instrument", data).fit())
between, within = table.loc["instrument"], table.loc["Residual"]

print(f"degrees of freedom {between['df']:.0f} and {within['df']:.0f} NIST 4 and 20")
print(f"sum of squares between {between['sum_sq']:.10f} NIST 0.0511462616")
print(f"sum of squares within {within['sum_sq']:.10f} NIST 0.21663656")
print(f"F {between['F']:.8f} NIST 1.18046237440255")
print(f"R squared {between['sum_sq'] / table['sum_sq'].sum():.8f} NIST 0.190999039051129")
# NIST gives no p-value. A large one means the instruments agree.
print(f"p {between['PR(>F)']:.4f}")
