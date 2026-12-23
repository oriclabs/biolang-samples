# Linear regression of NIST's Longley data: employment in the United States from
# 1947 to 1962, explained by six measurements that rise and fall together.
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/longley/

import biolang as bl

data = bl.read_csv("data/nist_longley.csv")
fit = bl.lm("employed ~ deflator + gnp + unemployed + armed_forces + population + year", data)

terms = ["(Intercept)", "deflator", "gnp", "unemployed", "armed_forces", "population", "year"]
estimates = [
    -3482258.63459582, 15.0618722713733, -0.0358191792925910, -2.02022980381683,
    -1.03322686717359, -0.0511041056535807, 1829.15146461355
]
errors = [
    890420.383607373, 84.9149257747669, 0.0334910077722432, 0.488399681651699,
    0.214274163161675, 0.226073200069370, 455.478499142212
]
for term, b, certified, se, certified_se in zip(terms, fit['coefficients'], estimates, fit['std_errors'], errors):
    print(f"{term} {b:.6f} NIST {certified:.6f} error {se:.6f} NIST {certified_se:.6f}")
print(f"R squared {fit['r_squared']:.10f} NIST 0.995479004577296")
print(f"F {fit['f_statistic']:.6f} NIST 330.285339234588")
