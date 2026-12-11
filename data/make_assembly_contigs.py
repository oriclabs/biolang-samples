"""Writes data/assembly_contigs.fa: 8 synthetic contigs, the same file every run.

    python data/make_assembly_contigs.py

Plain Python 3, no packages. A small linear congruential generator stands in
for `random` so the file is byte-for-byte the same on every Python version.
Contigs are 180 to 700 bases, wrapped at 60 columns, each with its own GC
bias. contig05 has a run of 25 N bases (an assembly gap) and a soft-masked
(lowercase) stretch, so the samples can show how each tool treats them.
"""

from pathlib import Path

SEED = 7331
# (length, probability of G or C in percent) per contig
CONTIGS = [(612, 52), (348, 38), (455, 61), (189, 45), (530, 47), (274, 66), (701, 41), (396, 55)]


class Lcg:
    """The constants of Numerical Recipes' 32-bit generator."""

    def __init__(self, seed: int):
        self.state = seed & 0xFFFFFFFF

    def next(self) -> int:
        self.state = (1664525 * self.state + 1013904223) & 0xFFFFFFFF
        return self.state

    def below(self, n: int) -> int:
        return (self.next() >> 8) % n


def main() -> None:
    rng = Lcg(SEED)
    lines = []
    for i, (length, gc_pct) in enumerate(CONTIGS, start=1):
        bases = []
        for _ in range(length):
            if rng.below(100) < gc_pct:
                bases.append("GC"[rng.below(2)])
            else:
                bases.append("AT"[rng.below(2)])
        if i == 5:
            bases[120:145] = ["N"] * 25
            bases[300:360] = [b.lower() for b in bases[300:360]]
        seq = "".join(bases)
        cov = 8 + rng.below(40)
        lines.append(f">contig{i:02d} sample=S1 cov={cov}")
        lines += [seq[p:p + 60] for p in range(0, len(seq), 60)]
    out = Path(__file__).with_name("assembly_contigs.fa")
    out.write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    print(f"wrote {out} ({len(CONTIGS)} contigs)")


if __name__ == "__main__":
    main()
