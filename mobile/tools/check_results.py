"""Checks what one of the mobile apps wrote when it ran every sample.

    python mobile/tools/check_results.py <results> --app flutter|maui|react-native
        [--log <the app's log>] [--out <results.json>] [--title "Flutter on iOS"]
        [--sdk-version 1.9.0] [--system "iOS 26.5"] [--device "iPhone 17"]
        [--simulator] [--run-url <link>]

<results> is the JSON file the app wrote: the output of each sample, its time,
and the device check. The Flutter test prints it in its log instead, as
RESULT_JSON lines, and a log is taken as well.

The outputs are compared here, with the comparison of tools/run_samples.py, as
those of every other language; what the app itself thought of them is for its
screen only. Fails unless every sample of port_samples.py ran and passed,
alone or within rounding, and the device check was good. A known mismatch is
not a pass here.

--out writes the results in the form of results/results.json (the README
describes it), plus where the run was made. With GITHUB_STEP_SUMMARY set, a
table is added to the job's summary.
"""

import argparse
import base64
import json
import os
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

from port_samples import ROOT, SAMPLES, expected_file

sys.path.insert(0, str(ROOT / "tools"))
from run_samples import catalogue, compare, page_name, references  # noqa: E402

SDK = {"flutter": "dart", "maui": "dotnet", "react-native": "react-native"}


def read(path: Path) -> dict:
    """The app's JSON, from its file or from the RESULT_JSON lines of a log."""
    text = path.read_text(encoding="utf-8", errors="replace") if path.exists() else ""
    if text.lstrip().startswith("{"):
        return json.loads(text)
    parts = {int(m[1]): (int(m[2]), m[3]) for m in re.finditer(r"RESULT_JSON (\d+)/(\d+) ([A-Za-z0-9+/=]+)", text)}
    if not parts or len(parts) != next(iter(parts.values()))[0]:
        return {}
    return json.loads(base64.b64decode("".join(parts[i][1] for i in sorted(parts))).decode("utf-8"))


def judge(name: str, ran: dict | None) -> dict:
    """One sample's entry: status, and why or by how much."""
    if ran is None:
        return {"status": "not-run"}
    entry = {"status": "error", "reason": ran["error"]} if ran.get("error") is not None else {}
    if not entry:
        want = expected_file(name).read_text(encoding="utf-8").replace("\r\n", "\n")
        same, worst, _ = compare(want, ran["output"])
        if same and worst:
            entry = {"status": "match-within-tolerance", "max_diff": f"{worst:.3g}"}
        else:
            entry = {"status": "match" if same else "mismatch"}
        if not same and catalogue(name).get("failing", {}).get("bl"):
            entry["finding"] = f"catalogue/{name}.json"
    entry["ms"] = round(ran["ms"], 1)
    return entry


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("results", type=Path)
    parser.add_argument("--app", choices=list(SDK), required=True)
    parser.add_argument("--log", type=Path)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--title", default="Samples")
    parser.add_argument("--sdk-version")
    parser.add_argument("--system")
    parser.add_argument("--device")
    parser.add_argument("--simulator", action="store_true", help="a simulator or an emulator, not a phone")
    parser.add_argument("--run-url")
    args = parser.parse_args()

    data = read(args.results)
    ran = {s["name"]: s for s in data.get("samples", [])}
    entries = {name: judge(name, ran.get(name)) for name in SAMPLES}
    passed = [n for n, e in entries.items() if e["status"].startswith("match")]
    bad = [f"{n}: {e['status']} {e.get('reason', '')}".strip()[:1500] for n, e in entries.items() if n not in passed]
    if not data:
        bad = ["the app wrote no results"]
    elif not data.get("device_check", {}).get("ok"):
        bad.append("the device check failed")
    if args.log and args.log.exists():
        signs = ("BIOLANG_SAMPLES FAIL the app", "RESULT load failed", "RESULT failed")
        bad += [line.strip() for line in args.log.read_text(encoding="utf-8", errors="replace").splitlines()
                if any(sign in line for sign in signs)]

    print(f"{args.title}: {len(passed)} of {len(SAMPLES)} pass")
    for problem in bad:
        print(f"  {problem}")

    if args.out:
        desktop = ROOT / "results" / "results.json"
        agree = {s["path"]: s["references_agree"] for s in json.loads(desktop.read_text(encoding="utf-8"))["samples"]}
        out = {
            "run_date": (data.get("date") or datetime.now(timezone.utc).isoformat())[:10],
            "run": args.run_url,
            "app": args.app,
            "system": args.system,
            "device": args.device,
            "simulator": args.simulator,
            "versions": {"sdks": {SDK[args.app]: args.sdk_version}, "engine": data.get("engine")},
            "device_check": data.get("device_check"),
            "samples": [{
                "area": name.split("/")[0],
                "name": page_name(name),
                "path": f"catalogue/{name}.json",
                "note": catalogue(name).get("title", ""),
                "reference": (lambda refs: {2: "both", 0: "none"}.get(len(refs), refs[0] if refs else "none"))(
                    references(catalogue(name))),
                "references_agree": agree.get(f"catalogue/{name}.json"),
                "results": {args.app: entry},
            } for name, entry in entries.items()],
        }
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(out, indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
        print(f"wrote {args.out}")

    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        lines = [f"## {args.title}: {len(passed)} of {len(SAMPLES)} pass", ""]
        lines += [f"- {problem}" for problem in bad]
        lines += [f"- {label}: {value}" for label, value in data.get("device_check", {}).get("lines", [])]
        lines += ["", "| sample | result | ms |", "|---|---|---|"]
        lines += [f"| {n} | {e['status']} | {e.get('ms', '')} |" for n, e in entries.items()]
        with open(summary, "a", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n\n")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
