"""Writes data/many_reads.fastq: 20,000 synthetic reads (about 3 MB), the same file every run.

    python data/make_many_reads.py

The streaming sample reads this file record by record instead of loading it.
Plain Python 3, no packages; the generator is the one in make_reads.py, with
another seed. Read lengths are 50 to 90 bases; quality falls along each read,
and one read in eight is a low-quality read. GC content drifts slowly along
the file, so batch means differ from one batch to the next.
"""

from pathlib import Path

N_READS = 20_000
SEED = 20261214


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
    for i in range(1, N_READS + 1):
        length = 50 + rng.below(41)
        gc_percent = 35 + (i * 30) // N_READS  # 35% at the start, 64% at the end
        bases = []
        for _ in range(length):
            if rng.below(100) < gc_percent:
                bases.append("GC"[rng.below(2)])
            else:
                bases.append("AT"[rng.below(2)])
        top = 24 if i % 8 == 0 else 39
        quals = []
        for pos in range(length):
            q = top - (pos * 10) // length - rng.below(6)
            quals.append(chr(33 + max(2, min(41, q))))
        lines += [f"@many{i:05d}", "".join(bases), "+", "".join(quals)]
    out = Path(__file__).with_name("many_reads.fastq")
    out.write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    print(f"wrote {out} ({N_READS} reads)")


if __name__ == "__main__":
    main()
