# Do two groups of measurements differ? Welch's t-test.
import biolang as bl

control = [5.1, 4.9, 5.6, 5.3, 5.0]
treated = [6.2, 6.8, 6.5, 5.9, 6.4]
result = bl.ttest(control, treated)

print(f"mean of control: {bl.mean(control):.2f}")
print(f"mean of treated: {bl.mean(treated):.2f}")
print(f"t = {result['statistic']:.3f}, df = {result['df']:.2f}, p = {result['p_value']:.5f}")
