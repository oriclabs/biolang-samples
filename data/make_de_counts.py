"""Writes data/de_counts.tsv: read counts for 12 genes in 3 control and 3 treated samples.

    python data/make_de_counts.py

Plain Python 3, no packages; a small linear congruential generator makes the
file the same on every run. Each count is a gene's base level, times the
sample's library size factor, times the gene's fold change in treated samples,
times up to 20% noise. Four genes go up, two go down, six do not change.
"""

from pathlib import Path

SEED = 20261212
SAMPLES = ["ctrl_1", "ctrl_2", "ctrl_3", "treat_1", "treat_2", "treat_3"]
LIBRARY = [1.00, 1.30, 0.80, 1.10, 0.90, 1.25]
# gene, base count, fold change in treated samples
GENES = [
    ("ACTB", 5200, 1.0),
    ("BAX", 310, 2.6),
    ("CDKN1A", 420, 4.0),
    ("EGFR", 880, 0.45),
    ("GAPDH", 6100, 1.0),
    ("HIF1A", 640, 1.0),
    ("IL6", 35, 6.0),
    ("MDM2", 520, 2.0),
    ("MYC", 950, 0.30),
    ("TNF", 60, 1.0),
    ("TP53", 1500, 1.0),
    ("VEGFA", 770, 1.1),
]


class Lcg:
    """The constants of Numerical Recipes' 32-bit generator."""

    def __init__(self, seed: int):
        self.state = seed & 0xFFFFFFFF

    def next(self) -> int:
        self.state = (1664525 * self.state + 1013904223) & 0xFFFFFFFF
        return self.state

    def uniform(self) -> float:
        return (self.next() >> 8) / float(1 << 24)


def main() -> None:
    rng = Lcg(SEED)
    lines = ["gene\t" + "\t".join(SAMPLES)]
    for gene, base, fold in GENES:
        counts = []
        for j, size in enumerate(LIBRARY):
            effect = fold if j >= 3 else 1.0
            noise = 0.8 + 0.4 * rng.uniform()
            counts.append(str(int(base * size * effect * noise)))
        lines.append(gene + "\t" + "\t".join(counts))
    out = Path(__file__).with_name("de_counts.tsv")
    out.write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    print(f"wrote {out} ({len(GENES)} genes x {len(SAMPLES)} samples)")


if __name__ == "__main__":
    main()
