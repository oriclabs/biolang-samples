"""Writes the input files of the benchmark into benchmark/data/, the same ones every time."""
import random
import sys
from pathlib import Path

DATA = Path(__file__).resolve().parent / "data"


def write(name: str, lines) -> None:
    path = DATA / name
    if not path.exists():
        path.write_bytes(("\n".join(lines) + "\n").encode())
        print(f"wrote {path.name} ({path.stat().st_size / 1e6:.1f} MB)", file=sys.stderr)


def letters(rng: random.Random, n: int) -> str:
    return "".join(rng.choices("ACGT", k=n))


def fastq():
    rng = random.Random(3)
    for i in range(40_000):
        yield f"@read{i}"
        yield letters(rng, 150)
        yield "+"
        yield "".join(chr(33 + q) for q in rng.choices(range(2, 41), k=150))


def bed(seed: int):
    rng = random.Random(seed)
    for i in range(100_000):
        start = rng.randrange(100_000_000)
        yield f"chr{rng.randrange(1, 23)}\t{start}\t{start + rng.randrange(50, 2000)}\tr{i}"


def main() -> None:
    DATA.mkdir(exist_ok=True)
    genome = letters(random.Random(1), 1_000_000)
    write("genome.fa", [">genome"] + [genome[i:i + 60] for i in range(0, len(genome), 60)])
    reads = random.Random(2)
    write("reads.fa", (f">read{i}\n{letters(reads, 300)}" for i in range(1000)))
    write("reads.fastq", fastq())
    write("intervals.bed", bed(4))
    write("observed.txt", ["".join("xyz"[i % 3] for i in range(100_000))])
    words = random.Random(5)
    write("words.txt", (letters(words, 20) for _ in range(10_000)))
    numbers = random.Random(6)
    write("numbers.txt", (f"{numbers.gauss(10, 3):.6f}" for _ in range(1_000_000)))


if __name__ == "__main__":
    main()
