# Nonlinear regression of NIST's Misra1a: fits y = b1 * (1 - exp(-b2 * x)) from
# the two starting points NIST gives, one far from the answer and one near it.
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/misra1a/

import numpy as np
import pandas as pd
from scipy.optimize import curve_fit

data = pd.read_csv("data/nist_misra1a.csv")


def model(x, b1, b2):
    return b1 * (1 - np.exp(-b2 * x))


for start in [[500.0, 0.0001], [250.0, 0.0005]]:
    b, covariance = curve_fit(model, data["x"], data["y"], p0=start, xtol=1e-12, ftol=1e-12)
    error = np.sqrt(np.diag(covariance))
    print(f"start {start[0]:.0f} {start[1]:.4f}")
    print(f"b1 {b[0]:.4f} NIST 238.94212918")
    print(f"b2 {b[1]:.10f} NIST 0.00055015643181")
    print(f"b1 error {error[0]:.6f} NIST 2.7070075241")
    print(f"b2 error {error[1]:.12f} NIST 0.0000072668688436")
    print(f"sum of squares {((data['y'] - model(data['x'], *b)) ** 2).sum():.8f} NIST 0.12455138894")
