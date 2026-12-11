"""Runs every case in cases.jsonl with `bl run`: the reference the SDK
results are compared with. Writes stress/reports/bl-builtins.json.

    python stress/builtins/run_bl.py [--bl path/to/bl] [--out file] [--timeout 60]

Each case runs in a fresh process, in a sandbox folder holding the files in
fixtures/, with DO_NOT_TRACK=1 and BIOLANG_NO_UPDATE_CHECK=1.
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
MARK = "@@BL_STR@@"
NOISE = re.compile(r"^(▶ running|  compute backend|✓ done|warning:|  at line|  \||  hint:)")


def first_error(stderr: str) -> tuple[str, str]:
    for line in stderr.splitlines():
        if NOISE.match(line) or not line.strip():
            continue
        m = re.match(r"^([A-Za-z]+): (.*)$", line)
        if m:
            return m.group(1), m.group(2)
        return "Error", line.strip()
    return "Error", ""


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--bl", default=os.environ.get("BL", "bl"))
    ap.add_argument("--out", default=str(ROOT / "stress" / "reports" / "bl-builtins.json"))
    ap.add_argument("--timeout", type=int, default=60)
    ap.add_argument("--only", default="")
    args = ap.parse_args()

    sandbox = ROOT / "out" / "stress" / "sandbox-bl"
    shutil.rmtree(sandbox, ignore_errors=True)
    shutil.copytree(HERE / "fixtures", sandbox)
    env = dict(os.environ, DO_NOT_TRACK="1", BIOLANG_NO_UPDATE_CHECK="1", NO_COLOR="1")
    results = {}
    cases = [json.loads(line) for line in (HERE / "cases.jsonl").read_text(encoding="utf-8").splitlines()]
    for i, case in enumerate(cases):
        if args.only and not case["id"].startswith(args.only):
            continue
        if "program" not in case:
            results[case["id"]] = {"status": "skip", "reason": case["skip"]}
            continue
        script = sandbox / "case.bl"
        script.write_text(case["program"] + f'println("{MARK}" + str(__r))\n', encoding="utf-8")
        start = time.time()
        try:
            done = subprocess.run([args.bl, "run", "case.bl"], cwd=sandbox, env=env, capture_output=True,
                                  timeout=args.timeout, stdin=subprocess.DEVNULL)
        except subprocess.TimeoutExpired:
            results[case["id"]] = {"status": "timeout", "ms": args.timeout * 1000}
            print(f"{i:4} {case['id']}: timeout", flush=True)
            continue
        ms = int((time.time() - start) * 1000)
        out = done.stdout.decode("utf-8", "replace").replace("\r\n", "\n")
        err = done.stderr.decode("utf-8", "replace").replace("\r\n", "\n")
        if MARK in out:
            printed, _, text = out.partition(MARK)
            results[case["id"]] = {"status": "ok", "output": printed, "str": text.rstrip("\n"), "ms": ms}
        elif done.returncode in (0, 1):
            kind, message = first_error(err)
            results[case["id"]] = {"status": "error", "kind": kind, "message": message, "output": out, "ms": ms}
        else:
            results[case["id"]] = {"status": "crash", "exit": done.returncode, "stderr": err[-800:], "ms": ms}
        print(f"{i:4} {case['id']}: {results[case['id']]['status']} {ms} ms", flush=True)
    Path(args.out).parent.mkdir(parents=True, exist_ok=True)
    Path(args.out).write_text(json.dumps({"sdk": "bl", "results": results}, indent=1, ensure_ascii=False),
                              encoding="utf-8")


if __name__ == "__main__":
    main()
