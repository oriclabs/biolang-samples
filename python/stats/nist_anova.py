# One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
# measured five times on each of five instruments. Do the instruments agree?
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/

import biolang as bl

data = bl.read_csv("data/nist_sirstv.csv")
instruments = ["instrument1", "instrument2", "instrument3", "instrument4", "instrument5"]
result = bl.anova([bl.col(data, name) for name in instruments])

print(f"degrees of freedom {result['df_between']:.0f} and {result['df_within']:.0f} NIST 4 and 20")
print(f"sum of squares between {result['ss_between']:.10f} NIST 0.0511462616")
print(f"sum of squares within {result['ss_within']:.10f} NIST 0.21663656")
print(f"F {result['f_statistic']:.8f} NIST 1.18046237440255")
print(f"R squared {result['eta_squared']:.8f} NIST 0.190999039051129")
# NIST gives no p-value. A large one means the instruments agree.
print(f"p {result['p_value']:.4f}")
