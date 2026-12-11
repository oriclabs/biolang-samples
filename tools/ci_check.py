"""Decides whether a run-all run passes, for CI: reads out/run-all.json and
fails (exit 1) when

- an implementation's output differs from the expected output, and the
  sample's catalogue entry does not list that as a known BioLang bug
  (`failing`);
- an output matches where the catalogue says it should not (the bug is
  fixed: update the catalogue);
- a program failed or timed out;
- Biopython and Bioconductor disagree, or one of them did not run;
- an implementation did not run at all (its tools or package were not
  installed, or its build failed). CI_ALLOW_NOT_RUN=dart,c lets named
  implementations be absent.

Known mismatches, n/a and partly n/a samples pass. The table and the
problems go to the job summary when GITHUB_STEP_SUMMARY is set.

    python tools/ci_check.py
"""

from __future__ import annotations

import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REFS = {"biopython", "bioconductor"}


def problems(results: dict, allowed: set[str]) -> list[str]:
    found = []
    for name, res in results.items():
        if res["reference"] == "**no**":
            found.append(f"{name}: Biopython and Bioconductor disagree")
        elif res["reference"] == "not run":
            found.append(f"{name}: a reference implementation did not run")
        for impl, (status, note, *_) in res["results"].items():
            where = f"{name} [{impl}]"
            if status == "FAIL":
                kind = "the reference output" if impl in REFS else "a new mismatch, not a known BioLang bug"
                found.append(f"{where}: output differs from the expected file ({kind})")
            elif status == "XPASS":
                found.append(f"{where}: matches, but the catalogue lists it as failing; update catalogue/{name}.json")
            elif status == "error":
                found.append(f"{where}: {note}")
            elif status in ("skip", "missing") and impl not in allowed:
                found.append(f"{where}: did not run ({note})")
    return found


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")
    path = ROOT / "out" / "run-all.json"
    if not path.exists():
        print("out/run-all.json is missing: run-all did not finish")
        return 1
    results = json.loads(path.read_text(encoding="utf-8"))
    allowed = {i.strip() for i in os.environ.get("CI_ALLOW_NOT_RUN", "").split(",") if i.strip()}
    found = problems(results, allowed)

    lines = []
    if found:
        lines.append(f"**{len(found)} problem{'s' if len(found) != 1 else ''}:**\n")
        lines += [f"- {p}" for p in found]
    else:
        lines.append("Every output matches the references, or is a known mismatch listed in the catalogue.")
    table = ROOT / "out" / "run-all.md"
    if table.exists():
        lines += ["", table.read_text(encoding="utf-8")]
    text = "\n".join(lines) + "\n"
    print(text)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as out:
            out.write("## Samples\n\n" + text)
    for p in found:
        # One annotation each, so they show on the run's page.
        print(f"::error title=samples::{p}")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
