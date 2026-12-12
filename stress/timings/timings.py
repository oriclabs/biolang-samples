"""Times SDK methods against BioLang code in Python, for the table in README.md.

    python stress/timings/timings.py [rows ...]

Install the released package: a debug build of the engine is many times slower.
Each figure is the median of five runs (three from 1,000,000 rows), after one
run that is not counted. Both ways start from the same DataFrame and are
checked to give the same answer, so the time of sending the data is in it.
"""
import statistics
import sys
import time
from pathlib import Path

import pandas as pd

import biolang as bl

ROOT = Path(__file__).resolve().parents[2]
READS = str(ROOT / "data" / "many_reads.fastq")
session = bl.Session()
session.eval((ROOT / "stress" / "timings" / "functions.bl").read_text(encoding="utf-8"))


def table(n: int) -> pd.DataFrame:
    tissues = ["brain", "kidney", "liver", "lung"]
    return pd.DataFrame({
        "gene": [f"G{i}" for i in range(n)],
        "tissue": [tissues[i % 4] for i in range(n)],
        "count": [i * 7919 % 301 for i in range(n)],
        "length_kb": [0.5 + i % 97 / 8 for i in range(n)],
    })


def by_methods(genes: pd.DataFrame) -> list:
    kept = genes[genes["count"] > 20]
    kept = kept.assign(per_kb=kept["count"] / kept["length_kb"])
    groups = bl.group_by(kept, "tissue")
    return [(t, bl.nrow(groups[t]), bl.mean(bl.col(groups[t], "per_kb"))) for t in sorted(groups)]


def by_code(genes: pd.DataFrame) -> list:
    return [(r["tissue"], r["genes"], r["mean_per_kb"]) for r in session.call("per_kb_by_tissue", genes).to_dicts()]


def batches():
    stream = bl.fastq(READS)
    while batch := bl.stream_take(stream, 5000):
        yield batch


def stream_per_read(_) -> list:
    """One call for each figure of each read: 40,000 calls."""
    out = []
    for batch in batches():
        quality = [bl.mean_phred(r["quality"]) for r in batch]
        gc = [bl.gc_content(r["seq"]) for r in batch]
        out.append((len(batch), sum(r["length"] for r in batch), statistics.fmean(quality), statistics.fmean(gc),
                    sum(q >= 32.0 for q in quality)))
    return out


def stream_per_batch(_) -> list:
    """What core/streams does: qc_report for a batch, the rest in Python."""
    out = []
    for batch in batches():
        qc = bl.qc_report(batch)
        out.append((len(batch), qc["total_bases"], qc["mean_quality"], qc["gc_mean"],
                    sum(1 for r in batch if statistics.fmean(r["quality"].encode()) - 33 >= 32.0)))
    return out


def stream_code(_) -> list:
    return [(b["reads"], b["bases"], b["quality"], b["gc"], b["good"]) for b in session.call("batch_figures", READS)]


def same(a: list, b: list) -> bool:
    return len(a) == len(b) and all(
        x == y if isinstance(x, (str, int)) else abs(x - y) <= 1e-9 * abs(x) for p, q in zip(a, b) for x, y in zip(p, q))


def timed(job, data, runs: int):
    answer = job(data)
    times = []
    for _ in range(runs):
        start = time.perf_counter()
        job(data)
        times.append(time.perf_counter() - start)
    return statistics.median(times) * 1000, answer


def main() -> None:
    print(f"python, biolang {bl.__version__}")
    for n in [int(a) for a in sys.argv[1:]] or [1_000, 100_000, 1_000_000]:
        genes = table(n)
        runs = 5 if n < 1_000_000 else 3
        (m, a), (c, b) = timed(by_methods, genes, runs), timed(by_code, genes, runs)
        print(f"table {n} methods {m:.1f} ms code {c:.1f} ms {'same answer' if same(a, b) else 'DIFFERENT ANSWERS'}")
    (p, a), (q, b), (c, d) = (timed(job, None, 5) for job in (stream_per_read, stream_per_batch, stream_code))
    print(f"streams per read {p:.1f} ms per batch {q:.1f} ms code {c:.1f} ms "
          f"{'same answer' if same(a, b) and same(a, d) else 'DIFFERENT ANSWERS'}")


main()
