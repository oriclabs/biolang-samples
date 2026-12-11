"""Writes data/reads.fastq: 200 synthetic Illumina-style reads, the same file every run.

    python data/make_reads.py

Plain Python 3, no packages. A small linear congruential generator stands in
for `random` so the file is byte-for-byte the same on every Python version.
Read lengths are 60 to 100 bases; quality falls along each read, and one read
in five is a low-quality read, so a mean-quality filter has something to remove.
"""

from pathlib import Path

N_READS = 200
SEED = 20261211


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
        length = 60 + rng.below(41)
        bases = "".join("ACGT"[rng.below(4)] for _ in range(length))
        poor = i % 5 == 0
        top = 22 if poor else 38
        quals = []
        for pos in range(length):
            q = top - (pos * 12) // length - rng.below(6)
            quals.append(chr(33 + max(2, min(41, q))))
        lines += [f"@read{i:03d} sample=S1", bases, "+", "".join(quals)]
    out = Path(__file__).with_name("reads.fastq")
    out.write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    print(f"wrote {out} ({N_READS} reads)")


if __name__ == "__main__":
    main()
