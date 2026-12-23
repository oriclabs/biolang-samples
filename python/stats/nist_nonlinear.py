# Nonlinear regression of NIST's Misra1a: fits y = b1 * (1 - exp(-b2 * x)) from
# the two starting points NIST gives, one far from the answer and one near it.
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/misra1a/

import biolang as bl

data = bl.read_csv("data/nist_misra1a.csv")
x, y = bl.col(data, "x"), bl.col(data, "y")
# The model is written in BioLang: the engine calls it for every point.
model = bl.eval("|x, b| b[0] * (1 - exp(-b[1] * x))")

for start in [[500.0, 0.0001], [250.0, 0.0005]]:
    fit = bl.nls(x, y, model, start)
    print(f"start {start[0]:.0f} {start[1]:.4f}")
    print(f"b1 {fit['params'][0]:.4f} NIST 238.94212918")
    print(f"b2 {fit['params'][1]:.10f} NIST 0.00055015643181")
    print(f"b1 error {fit['std_errors'][0]:.6f} NIST 2.7070075241")
    print(f"b2 error {fit['std_errors'][1]:.12f} NIST 0.0000072668688436")
    print(f"sum of squares {fit['rss']:.8f} NIST 0.12455138894")
