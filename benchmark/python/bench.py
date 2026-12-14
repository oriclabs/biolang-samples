"""The benchmark with the Python SDK: python benchmark/python/bench.py <data folder> <repeats>"""
import sys
import time
from pathlib import Path

import biolang as bl

DATA = Path(sys.argv[1])
REPEATS = int(sys.argv[2])
WARMUP = 2


def genome():
    return bl.read_fasta(str(DATA / "genome.fa"))["seq"][0]


WORDS = (DATA / "words.txt").read_text().split()
NUMBERS = [float(line) for line in open(DATA / "numbers.txt")]
MODEL = {
    "states": ["A", "B"], "symbols": ["x", "y", "z"],
    "transition": {"A": {"A": 0.641, "B": 0.359}, "B": {"A": 0.729, "B": 0.271}},
    "emission": {"A": {"x": 0.117, "y": 0.691, "z": 0.192}, "B": {"x": 0.097, "y": 0.42, "z": 0.483}},
}
PAIRS = [
    ([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], [3, 1, 5, 2, 7, 4, 9, 6, 10, 8]),
    ([3, 10, 8, 2, 5, 4, 7, 1, 6, 9], [5, 2, 3, 1, 7, 4, 10, 8, 6, 9]),
    ([8, 6, 7, 9, 4, 1, 3, 10, 2, 5], [8, 2, 7, 6, 9, 1, 5, 3, 10, 4]),
]


def reverse_complement():
    return str(bl.reverse_complement(genome()))[:12]


def gc_content():
    return f"{bl.gc_content(genome()):.6f}"


def translate():
    protein = str(bl.translate(genome(), to_stop=False))  # or it ends at the first stop codon
    return f"{len(protein)} {protein[:12]}"


def edit_distance():
    g = str(genome())
    return bl.edit_distance(g[:2000], g[5000:7000])


def fasta():
    reads = bl.read_fasta(str(DATA / "reads.fa"))
    return f"{len(reads)} {sum(len(s) for s in reads['seq'])}"


def fastq():
    reads = bl.read_fastq(str(DATA / "reads.fastq"))
    return f"{len(reads)} {sum(reads['length'])}"


def kmers():
    return len(bl.kmer_count(genome(), 8))


def intervals():
    merged = bl.bed_merge(bl.read_bed(str(DATA / "intervals.bed")))
    return f"{len(merged)} {sum(merged['end']) - sum(merged['start'])}"


def viterbi():
    return "".join(bl.viterbi((DATA / "observed.txt").read_text().strip(), MODEL)[:12])


def suffix_array():
    return ",".join(str(i) for i in bl.suffix_array(str(genome())[:200_000])[:4])


def reversal_distance():
    return " ".join(str(bl.reversal_distance(a, b)) for a, b in PAIRS)


def small_calls():
    """10,000 calls, each with little to do: what is measured is the way into BioLang and back."""
    return sum(bl.hamming_distance(a, b) for a, b in zip(WORDS, WORDS[1:]))


def numbers():
    """A million numbers of Python's own, handed to BioLang."""
    return f"{bl.mean(NUMBERS):.6f}"


for job in (reverse_complement, gc_content, translate, edit_distance, fasta, fastq, kmers, intervals, viterbi,
            suffix_array, reversal_distance, small_calls, numbers):
    times = []
    for _ in range(WARMUP + REPEATS):
        start = time.perf_counter()
        answer = job()
        times.append((time.perf_counter() - start) * 1000)
    print(job.__name__, answer, " ".join(f"{t:.4f}" for t in times[WARMUP:]), sep="\t", flush=True)
