"""Writes data/rnaseq_counts.tsv and data/rnaseq_samples.tsv: simulated RNA-seq
counts of 300 genes in 12 samples, two conditions in each of two batches.

    python data/make_rnaseq_counts.py

Plain Python 3, no packages. A count is drawn from a negative binomial
distribution (a Poisson count whose mean varies as a gamma distribution) with
the gene's own mean and dispersion, times the sample's library size. One gene
in five changes with treatment, and every gene differs a little between the
batches. The seed makes the files the same on every run.
"""

import math
import random
from pathlib import Path

SEED = 20261212
GENES = 300
SAMPLES = [(f"s{i + 1}", "ab"[i // 3 % 2], ["control", "treated"][i // 6]) for i in range(12)]


def poisson(rng: random.Random, mean: float) -> int:
    if mean > 50:
        return max(0, round(rng.gauss(mean, math.sqrt(mean))))
    count, product, limit = 0, rng.random(), math.exp(-mean)
    while product > limit:
        count, product = count + 1, product * rng.random()
    return count


def main() -> None:
    rng = random.Random(SEED)
    library = [math.exp(rng.gauss(0, 0.25)) for _ in SAMPLES]
    lines = ["gene\t" + "\t".join(name for name, _, _ in SAMPLES)]
    for g in range(GENES):
        mean = math.exp(rng.uniform(1.5, 8))
        dispersion = (0.03 + 2 / mean) * math.exp(rng.gauss(0, 0.4))
        treated = rng.gauss(0, 1.5) if rng.random() < 0.2 else 0.0
        batch = rng.gauss(0, 0.4)
        counts = []
        for size, (_, b, condition) in zip(library, SAMPLES):
            log2fc = treated * (condition == "treated") + batch * (b == "b")
            spread = rng.gammavariate(1 / dispersion, dispersion)
            counts.append(str(poisson(rng, mean * size * 2**log2fc * spread)))
        lines.append(f"gene{g + 1:03d}\t" + "\t".join(counts))
    here = Path(__file__).parent
    (here / "rnaseq_counts.tsv").write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    rows = ["sample\tbatch\tcondition"] + ["\t".join(s) for s in SAMPLES]
    (here / "rnaseq_samples.tsv").write_text("\n".join(rows) + "\n", encoding="ascii", newline="\n")
    print(f"wrote rnaseq_counts.tsv ({GENES} genes x {len(SAMPLES)} samples) and rnaseq_samples.tsv")


if __name__ == "__main__":
    main()
