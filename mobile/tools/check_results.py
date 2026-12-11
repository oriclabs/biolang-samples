"""Checks what one of the mobile apps wrote when it ran every sample.

    python mobile/tools/check_results.py <log> [--title "Flutter on iOS"]

Each app writes one line for each sample, starting with RESULT: its name, its
status and its time. This reads those lines (from a log that may hold
anything else besides), and fails unless every sample of port_samples.py has a
line and passed, alone or within rounding. A known mismatch is not a pass
here. With GITHUB_STEP_SUMMARY set, it adds a table to the job's summary.
"""

import argparse
import os
import re
import sys
from pathlib import Path

from port_samples import SAMPLES

LINE = re.compile(r"RESULT (\w+/\w+)\s+(pass within rounding|pass|known mismatch|mismatch|error|n/a)\s+([\d.]+) ms(?: \| (.*))?")
OTHER = re.compile(r"RESULT ([^|/]+?): (.*)")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("log", type=Path)
    parser.add_argument("--title", default="Samples")
    args = parser.parse_args()
    text = args.log.read_text(encoding="utf-8", errors="replace") if args.log.exists() else ""

    results, about = {}, {}
    for line in text.splitlines():
        if m := LINE.search(line):
            results[m[1]] = (m[2], m[3], m[4] or "")
        elif m := OTHER.search(line):
            about[m[1]] = m[2].strip()
    bad = [f"{n}: {results[n][0] + ' ' + results[n][2] if n in results else 'no result'}".strip()
           for n in SAMPLES if n not in results or not results[n][0].startswith("pass")]
    for sign in ("BIOLANG_SAMPLES FAIL", "RESULT device check FAILED", "RESULT load failed", "RESULT failed"):
        bad += [line.strip() for line in text.splitlines() if sign in line]

    passed = len(SAMPLES) - sum(n not in results or not results[n][0].startswith("pass") for n in SAMPLES)
    print(f"{args.title}: {passed} of {len(SAMPLES)} pass")
    for problem in bad:
        print(f"  {problem}")
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        out = [f"## {args.title}: {passed} of {len(SAMPLES)} pass", ""]
        out += [f"- {k}: {v}" for k, v in about.items()]
        out += ["", "| sample | result | ms |", "|---|---|---|"]
        out += [f"| {n} | {results[n][0] if n in results else 'no result'} | {results[n][1] if n in results else ''} |" for n in SAMPLES]
        with open(summary, "a", encoding="utf-8") as f:
            f.write("\n".join(out) + "\n\n")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
