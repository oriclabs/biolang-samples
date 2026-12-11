# Descriptive statistics of one sample of log2 expression values, a plain
# Python list passed to each per-builtin call.
# Definitions: variance and sd divide by n - 1; quantiles interpolate
# linearly between order statistics (R type 7, numpy "linear"); mad is
# scaled by 1.4826; the trimmed mean drops 10% from each end; skewness and
# excess kurtosis are the bias-adjusted type 2 estimators (SAS / SPSS, scipy
# bias=False).

import biolang as bl

x = [7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95]

print(f"n {len(x)}")
print(f"mean {bl.mean(x):.4f}")
print(f"median {bl.median(x):.4f}")
print(f"sd {bl.stdev(x):.4f}")
print(f"variance {bl.variance(x):.4f}")
print(f"min {bl.min(x):.4f} max {bl.max(x):.4f}")
for q in [0.1, 0.25, 0.75, 0.9]:
    print(f"quantile {q:.2f} {bl.quantile(x, q):.4f}")
print(f"iqr {bl.iqr(x):.4f}")
print(f"mad {bl.mad(x):.4f}")
print(f"trimmed_mean 0.1 {bl.trimmed_mean(x, 0.1):.4f}")
print(f"skewness {bl.skewness(x):.4f}")
print(f"kurtosis {bl.kurtosis(x):.4f}")

# summary collects the usual numbers in one record, a dict in Python.
s = bl.summary(x)
print(f"summary count {s['count']} min {s['min']:.4f} median {s['median']:.4f} "
      f"mean {s['mean']:.4f} max {s['max']:.4f} sd {s['sd']:.4f}")
