"""Writes data/plot_points.tsv: 36 measurements (dose, response) in three groups.

    python data/make_plot_points.py

Plain Python 3, no packages; a small linear congruential generator makes the
file the same on every run. Response rises with dose (about 1.5 + 0.8 * dose)
plus noise; group C is shifted up, and two responses are set far from the rest
so the box plot has outliers to show. Values have two decimals.
"""

from pathlib import Path

SEED = 20261213
GROUPS = [("A", 0.0), ("B", 0.6), ("C", 1.8)]
OUTLIERS = {("A", 11): 14.25, ("C", 6): 22.5}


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
    lines = ["group\tdose\tresponse"]
    for group, shift in GROUPS:
        for i in range(12):
            dose = round(0.5 + i * 0.75 + rng.uniform() * 0.5, 2)
            response = round(1.5 + 0.8 * dose + shift + (rng.uniform() - 0.5) * 2.0, 2)
            response = OUTLIERS.get((group, i), response)
            lines.append(f"{group}\t{dose:.2f}\t{response:.2f}")
    out = Path(__file__).with_name("plot_points.tsv")
    out.write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    print(f"wrote {out} ({len(lines) - 1} rows)")


if __name__ == "__main__":
    main()
