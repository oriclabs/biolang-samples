# Mean and standard deviation of NIST's NumAcc4: 1001 numbers near ten million
# that differ only in the first decimal. NIST certifies the exact answers.
# Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/numacc4/

import pandas as pd

y = pd.read_csv("data/nist_numacc4.csv")["y"]

print(f"values {len(y)}")
print(f"mean {y.mean():.4f} NIST 10000000.2")
print(f"standard deviation {y.std():.8f} NIST 0.1")
