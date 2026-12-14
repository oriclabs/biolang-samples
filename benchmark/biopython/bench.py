"""The same jobs with the Python tools a practitioner would use, and no BioLang:
Biopython where it has a function for the job, a C library where there is one,
and plain Python where there is neither.

    python benchmark/biopython/bench.py <data folder> <repeats>
"""
import sys
import time
from collections import Counter, deque
from itertools import combinations
from pathlib import Path

import edlib
import numpy as np
from Bio import SeqIO
from Bio.Seq import Seq
from Bio.SeqUtils import gc_fraction
from hmmlearn import hmm
from pydivsufsort import divsufsort

DATA = Path(sys.argv[1])
REPEATS = int(sys.argv[2])
WARMUP = 2
COMPLEMENT = str.maketrans("ACGT", "TGCA")
WORDS = (DATA / "words.txt").read_text().split()
NUMBERS = [float(line) for line in open(DATA / "numbers.txt")]
PAIRS = [
    ([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], [3, 1, 5, 2, 7, 4, 9, 6, 10, 8]),
    ([3, 10, 8, 2, 5, 4, 7, 1, 6, 9], [5, 2, 3, 1, 7, 4, 10, 8, 6, 9]),
    ([8, 6, 7, 9, 4, 1, 3, 10, 2, 5], [8, 2, 7, 6, 9, 1, 5, 3, 10, 4]),
]


def genome() -> Seq:
    return SeqIO.read(DATA / "genome.fa", "fasta").seq


def reverse_complement():
    """Biopython"""
    return str(genome().reverse_complement())[:12]


def gc_content():
    """Biopython"""
    return f"{gc_fraction(genome()):.6f}"


def translate():
    """Biopython"""
    g = genome()
    protein = str(g[:len(g) // 3 * 3].translate())
    return f"{len(protein)} {protein[:12]}"


def edit_distance():
    """edlib (C++)"""
    g = str(genome())
    return edlib.align(g[:2000], g[5000:7000], task="distance")["editDistance"]


def fasta():
    """Biopython"""
    reads = list(SeqIO.parse(DATA / "reads.fa", "fasta"))
    return f"{len(reads)} {sum(len(r) for r in reads)}"


def fastq():
    """Biopython"""
    reads = list(SeqIO.parse(DATA / "reads.fastq", "fastq"))
    return f"{len(reads)} {sum(len(r) for r in reads)}"


def kmers():
    """plain Python"""
    g = str(genome())
    counts = Counter(g[i:i + 8] for i in range(len(g) - 7))
    both_strands = Counter()  # a k-mer and its reverse complement are one, as in kmer_count()
    for kmer, n in counts.items():
        both_strands[min(kmer, kmer.translate(COMPLEMENT)[::-1])] += n
    return len(both_strands)


def intervals():
    """plain Python"""
    rows = []
    for line in open(DATA / "intervals.bed"):
        chrom, start, end, _ = line.split("\t")
        rows.append((chrom, int(start), int(end)))
    rows.sort()
    merged = []
    for chrom, start, end in rows:
        if merged and merged[-1][0] == chrom and start <= merged[-1][2]:
            merged[-1][2] = max(merged[-1][2], end)
        else:
            merged.append([chrom, start, end])
    return f"{len(merged)} {sum(end - start for _, start, end in merged)}"


def viterbi():
    """hmmlearn (C++)"""
    observed = np.frombuffer((DATA / "observed.txt").read_text().strip().encode(), dtype=np.uint8) - ord("x")
    model = hmm.CategoricalHMM(n_components=2, init_params="")
    model.startprob_ = np.array([0.5, 0.5])
    model.transmat_ = np.array([[0.641, 0.359], [0.729, 0.271]])
    model.emissionprob_ = np.array([[0.117, 0.691, 0.192], [0.097, 0.42, 0.483]])
    _, path = model.decode(observed.reshape(-1, 1).astype(int), algorithm="viterbi")
    return "".join("AB"[state] for state in path[:12])


def suffix_array():
    """pydivsufsort (C)"""
    return ",".join(str(i) for i in divsufsort(str(genome())[:200_000].encode())[:4])


def reversal_distance():
    """plain Python"""
    def distance(source, target):
        place = {value: i for i, value in enumerate(target)}
        start, goal = tuple(place[value] for value in source), tuple(range(len(source)))
        if start == goal:
            return 0
        moves = list(combinations(range(len(goal) + 1), 2))
        seen = ({start: 0}, {goal: 0})
        edges = (deque([start]), deque([goal]))
        while True:
            side = 0 if len(edges[0]) <= len(edges[1]) else 1
            found = []
            for _ in range(len(edges[side])):
                current = edges[side].popleft()
                for i, j in moves:
                    after = current[:i] + current[i:j][::-1] + current[j:]
                    if after in seen[side]:
                        continue
                    seen[side][after] = seen[side][current] + 1
                    if after in seen[1 - side]:
                        found.append(seen[side][after] + seen[1 - side][after])
                    edges[side].append(after)
            if found:
                return min(found)

    return " ".join(str(distance(a, b)) for a, b in PAIRS)


def small_calls():
    """plain Python"""
    return sum(sum(x != y for x, y in zip(a, b)) for a, b in zip(WORDS, WORDS[1:]))


def numbers():
    """NumPy"""
    return f"{np.mean(NUMBERS):.6f}"


for job in (reverse_complement, gc_content, translate, edit_distance, fasta, fastq, kmers, intervals, viterbi,
            suffix_array, reversal_distance, small_calls, numbers):
    times = []
    for _ in range(WARMUP + REPEATS):
        start = time.perf_counter()
        answer = job()
        times.append((time.perf_counter() - start) * 1000)
    print(job.__name__, answer, " ".join(f"{t:.4f}" for t in times[WARMUP:]), job.__doc__, sep="\t", flush=True)
