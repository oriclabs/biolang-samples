"""Writes a small single-cell count matrix: 60 cells x 42 genes.

    python data/make_sc_counts.py

Writes data/sc_genes.txt (gene names, one per line, in column order),
data/sc_cells.tsv (cell, sample, group) and data/sc_counts.tsv (cell, gene,
count: the non-zero entries only, cell by cell, genes in column order).

Plain Python 3, no packages; a small linear congruential generator makes the
files the same on every run. Each count is Poisson with mean = the gene's base
level x the cell's library size x the gene's effect in its group x log-normal
gene noise, so genes are over-dispersed by different amounts. Three genes are
mitochondrial (MT-), two are seen in at most two cells (RARE1, RARE2), and
six cells are of low quality: three with few counts, three with many
mitochondrial counts. Cells belong to group A or B and sample S1 or S2.
"""

import math
from pathlib import Path

SEED = 20261211
N_CELLS = 60


class Lcg:
    """The constants of Numerical Recipes' 32-bit generator."""

    def __init__(self, seed: int):
        self.state = seed & 0xFFFFFFFF

    def next(self) -> int:
        self.state = (1664525 * self.state + 1013904223) & 0xFFFFFFFF
        return self.state

    def uniform(self) -> float:
        # In (0, 1): never exactly 0, so log() is safe.
        return ((self.next() >> 8) + 0.5) / float(1 << 24)

    def normal(self) -> float:
        u1, u2 = self.uniform(), self.uniform()
        return math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2)

    def poisson(self, mean: float) -> int:
        if mean <= 0:
            return 0
        if mean > 30:
            # Normal approximation for large means, rounded, never negative.
            return max(0, int(round(mean + math.sqrt(mean) * self.normal())))
        limit, k, p = math.exp(-mean), 0, 1.0
        while True:
            p *= self.uniform()
            if p <= limit:
                return k
            k += 1


def genes() -> list[tuple[str, float, float, float, float]]:
    """name, base mean, effect in group A, effect in group B, noise sd."""
    rows = [
        ("MT-CO1", 6.0, 1.0, 1.0, 0.3),
        ("MT-ND1", 3.0, 1.0, 1.0, 0.3),
        ("MT-ATP6", 2.0, 1.0, 1.0, 0.3),
    ]
    for i in range(1, 38):
        base = round(0.12 * math.exp(0.15 * i), 3)  # 0.14 .. 31
        effect_a, effect_b = 1.0, 1.0
        if i % 6 == 1:
            effect_a, effect_b = 4.0, 0.25  # up in A
        elif i % 6 == 4:
            effect_a, effect_b = 0.3, 3.0  # up in B
        noise = 0.2 + 0.1 * (i % 5)
        rows.append((f"GENE{i:02d}", base, effect_a, effect_b, noise))
    rows.append(("RARE1", 0.0, 1.0, 1.0, 0.0))
    rows.append(("RARE2", 0.0, 1.0, 1.0, 0.0))
    return rows


def main() -> None:
    rng = Lcg(SEED)
    gene_rows = genes()
    cells, entries = [], []
    for c in range(N_CELLS):
        cell = f"C{c + 1:02d}"
        group = "A" if c < 30 else "B"
        sample = "S1" if c % 2 == 0 else "S2"
        size = 0.6 + 0.8 * rng.uniform()
        mito = 1.0
        if c in (7, 38, 51):
            size = 0.08  # few counts
        if c in (13, 26, 44):
            mito = 6.0  # many mitochondrial counts
        cells.append((cell, sample, group))
        for g, (name, base, effect_a, effect_b, noise) in enumerate(gene_rows):
            effect = effect_a if group == "A" else effect_b
            if name.startswith("MT-"):
                effect *= mito
            mean = base * size * effect * math.exp(noise * rng.normal())
            count = rng.poisson(mean)
            if name == "RARE1" and c == 10:
                count = 2
            if name == "RARE2" and c in (20, 41):
                count = 1
            if count > 0:
                entries.append((cell, g, count))

    here = Path(__file__).parent
    names = [row[0] for row in gene_rows]
    (here / "sc_genes.txt").write_text("\n".join(names) + "\n", encoding="ascii", newline="\n")
    lines = ["cell\tsample\tgroup"] + ["\t".join(row) for row in cells]
    (here / "sc_cells.tsv").write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    lines = ["cell\tgene\tcount"] + [f"{cell}\t{names[g]}\t{count}" for cell, g, count in entries]
    (here / "sc_counts.tsv").write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    print(f"wrote {len(cells)} cells x {len(names)} genes, {len(entries)} non-zero counts")


if __name__ == "__main__":
    main()
