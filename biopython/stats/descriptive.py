"""Descriptive statistics of one sample of log2 expression values with
numpy and scipy. Definitions shared by all three versions: variance and sd
divide by n - 1 (ddof=1); quantiles interpolate linearly (numpy "linear",
R type 7); mad is scaled by 1.4826; the trimmed mean drops 10% from each end;
skewness and excess kurtosis are the bias-adjusted estimators (bias=False)."""

import numpy as np
from scipy import stats

x = np.array([7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95])

print(f"n {len(x)}")
print(f"mean {x.mean():.4f}")
print(f"median {np.median(x):.4f}")
print(f"sd {x.std(ddof=1):.4f}")
print(f"variance {x.var(ddof=1):.4f}")
print(f"min {x.min():.4f} max {x.max():.4f}")
for q in [0.1, 0.25, 0.75, 0.9]:
    print(f"quantile {q:.2f} {np.quantile(x, q, method='linear'):.4f}")
print(f"iqr {stats.iqr(x):.4f}")
print(f"mad {stats.median_abs_deviation(x, scale=1 / 1.4826):.4f}")
print(f"trimmed_mean 0.1 {stats.trim_mean(x, 0.1):.4f}")
print(f"skewness {stats.skew(x, bias=False):.4f}")
print(f"kurtosis {stats.kurtosis(x, fisher=True, bias=False):.4f}")

print(f"summary count {len(x)} min {x.min():.4f} median {np.median(x):.4f} "
      f"mean {x.mean():.4f} max {x.max():.4f} sd {x.std(ddof=1):.4f}")
