"""Runs the stress harness for one SDK and writes stress/reports/<sdk>-<area>.json.

    python stress/run_stress.py --sdk python --area all
    python stress/run_stress.py --sdk go --area large --max-size 1000000

Needs psutil (pip install psutil) to measure memory. Each SDK has a driver
(stress/<sdk>/) with the same command line; DRIVERS below says how to start
it. The tools are found as in tools/run_samples.py (PYTHON, RSCRIPT, NODE,
DART, BIOLANG_LIBRARY...); a compiled driver (.NET, Go, C) is built first.

Memory: before each large-data step the free physical memory is checked
(MIN_FREE_MB), and a step whose process grows past CAP_MB is stopped and
recorded as over the cap. Only one SDK process runs at a time.
"""

from __future__ import annotations

import argparse
import json
import os
import platform
import shutil
import subprocess
import sys
import time
from pathlib import Path

import psutil

ROOT = Path(__file__).resolve().parent.parent
STRESS = ROOT / "stress"
REPORTS = STRESS / "reports"
EXE = ".exe" if platform.system() == "Windows" else ""
CAP_MB = int(os.environ.get("STRESS_CAP_MB", "1600"))
MIN_FREE_MB = int(os.environ.get("STRESS_MIN_FREE_MB", "4000"))

LARGE = [
    ("table_in", [10_000, 100_000, 1_000_000]),
    ("table_out", [10_000, 100_000, 1_000_000]),
    ("list_in", [1_000_000, 10_000_000]),
    ("list_out", [1_000_000, 10_000_000]),
    ("dna_in", [1_000_000, 10_000_000, 100_000_000]),
    ("dna_out", [1_000_000, 10_000_000, 100_000_000]),
    ("calls", [100_000]),
    ("leak", [100_000]),
]


def env() -> dict:
    e = dict(os.environ, DO_NOT_TRACK="1", BIOLANG_NO_UPDATE_CHECK="1", PYTHONUTF8="1", CGO_ENABLED="1")
    lib = os.environ.get("BIOLANG_LIBRARY")
    if lib:
        e["PATH"] = str(Path(lib).parent) + os.pathsep + e["PATH"]
    return e


def tool(name: str, default: str) -> str:
    found = os.environ.get(name) or shutil.which(default) or default
    # On Windows `which` may say dart.EXE, and Dart then starts itself as dart.EXE.exe.
    return found[:-4] + ".exe" if found.endswith(".EXE") else found


def build(sdk: str) -> list[str]:
    """The command that starts the SDK's driver, building it first if needed."""
    out = ROOT / "out" / "bin" / f"stress-{sdk}"
    if sdk == "python":
        return [tool("PYTHON", "python"), "-X", "utf8", str(STRESS / "python" / "stress.py")]
    if sdk == "r":
        return [tool("RSCRIPT", "Rscript"), "--no-echo", str(STRESS / "r" / "stress.R")]
    if sdk == "javascript":
        return [tool("NODE", "node"), "--max-old-space-size=3072", str(STRESS / "javascript" / "stress.mjs")]
    if sdk == "dart":
        dart = tool("DART", "dart")
        subprocess.run([dart, "pub", "get"], cwd=STRESS / "dart", env=env(), check=True, capture_output=True)
        # Only a run inside the package runs the build hook that brings the engine library.
        subprocess.run([dart, "run", "bin/stress.dart"], cwd=STRESS / "dart", env=env(), capture_output=True)
        return [dart, "run", str(STRESS / "dart" / "bin" / "stress.dart")]
    if sdk == "dotnet":
        args = [tool("DOTNET", "dotnet"), "build", str(STRESS / "dotnet"), "-nologo", "-v:q", "-c", "Release",
                "-o", str(out)]
        if os.environ.get("BIOLANG_NUGET_SOURCE"):
            args.append(f"-p:RestoreAdditionalProjectSources={os.environ['BIOLANG_NUGET_SOURCE']}")
        subprocess.run(args, cwd=ROOT, env=env(), check=True)
        return [str(out / f"BioLangStress{EXE}")]
    if sdk == "go":
        subprocess.run([tool("GO", "go"), "build", "-o", str(out / f"stress{EXE}"), "."], cwd=STRESS / "go",
                       env=env(), check=True)
        return [str(out / f"stress{EXE}")]
    if sdk == "c":
        cdir = os.environ["BIOLANG_C_DIR"]
        gen = ["-G", "MinGW Makefiles"] if platform.system() == "Windows" and shutil.which("mingw32-make") else []
        subprocess.run([tool("CMAKE", "cmake"), "-S", str(STRESS / "c"), "-B", str(out), *gen,
                        f"-DBIOLANG_C_DIR={cdir}", "-DCMAKE_BUILD_TYPE=Release"], env=env(), check=True)
        subprocess.run([tool("CMAKE", "cmake"), "--build", str(out)], env=env(), check=True)
        return [str(out / f"stress{EXE}")]
    raise SystemExit(f"unknown sdk {sdk}")


def free_mb() -> int:
    return int(psutil.virtual_memory().available / 2**20)


def watch(cmd: list[str], timeout: float, cwd: Path | None = None) -> dict:
    """Runs cmd, polling its memory (and its children's). Stops it past CAP_MB or timeout."""
    start = time.time()
    proc = subprocess.Popen(cmd, cwd=cwd or ROOT, env=env(), stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                            stdin=subprocess.DEVNULL)
    ps = psutil.Process(proc.pid)
    peak, timeline, stopped = 0.0, [], None
    stdout_chunks: list[bytes] = []
    import threading
    reader = threading.Thread(target=lambda: stdout_chunks.append(proc.stdout.read()), daemon=True)
    reader.start()
    err_chunks: list[bytes] = []
    ereader = threading.Thread(target=lambda: err_chunks.append(proc.stderr.read()), daemon=True)
    ereader.start()
    last_sample = 0.0
    while proc.poll() is None:
        try:
            procs = [ps] + ps.children(recursive=True)
            rss = sum(p.memory_info().rss for p in procs) / 2**20
        except psutil.Error:
            rss = 0.0
        peak = max(peak, rss)
        now = time.time() - start
        if now - last_sample >= 1.0:
            timeline.append([round(now, 1), round(rss)])
            last_sample = now
        if rss > CAP_MB:
            stopped = f"over the {CAP_MB} MB cap"
        elif now > timeout:
            stopped = f"timed out after {timeout:.0f} s"
        if stopped:
            for p in [ps] + ps.children(recursive=True):
                try:
                    p.kill()
                except psutil.Error:
                    pass
            break
        time.sleep(0.05)
    proc.wait()
    reader.join(5)
    ereader.join(5)
    return {"exit": proc.returncode, "stdout": b"".join(stdout_chunks).decode("utf-8", "replace"),
            "stderr": b"".join(err_chunks).decode("utf-8", "replace"), "peak_mb": round(peak),
            "timeline": timeline, "stopped": stopped, "wall": round(time.time() - start, 2)}


def run_large(sdk: str, cmd: list[str], max_size: int) -> None:
    results = []
    base = watch(cmd + ["large", "calls", "1"], 300)
    baseline = base["peak_mb"]
    for test, sizes in LARGE:
        for size in sizes:
            if size > max_size:
                continue
            waited = 0
            while free_mb() < MIN_FREE_MB and waited < 120:
                time.sleep(5)
                waited += 5
            rec = {"test": test, "size": size, "free_mb_before": free_mb()}
            if free_mb() < MIN_FREE_MB:
                rec.update(ok=False, error=f"skipped: only {free_mb()} MB free")
                results.append(rec)
                print(json.dumps(rec), flush=True)
                break
            run = watch(cmd + ["large", test, str(size)], 900)
            line = next((l for l in run["stdout"].splitlines() if l.startswith("{")), None)
            if line:
                rec.update(json.loads(line))
            rec.update(peak_mb=run["peak_mb"], baseline_mb=baseline, wall=run["wall"])
            if test == "leak":
                rec["rss_timeline"] = run["timeline"]
            if run["stopped"] or run["exit"] != 0 or not line:
                rec["ok"] = False
                rec["error"] = (rec.get("error") or run["stopped"]
                                or f"exit {run['exit']}: {run['stderr'].strip()[-300:]}")
            results.append(rec)
            print(json.dumps({k: v for k, v in rec.items() if k != "rss_timeline"}), flush=True)
            if not rec.get("ok"):
                break  # larger sizes of this test would fail too
    save(sdk, "large", {"baseline_mb": baseline, "cap_mb": CAP_MB, "results": results})


def run_builtins(sdk: str, cmd: list[str], timeout: float) -> None:
    cases = STRESS / "builtins" / "cases.jsonl"
    ids = [json.loads(l)["id"] for l in cases.read_text(encoding="utf-8").splitlines()]
    sandbox = ROOT / "out" / "stress" / f"sandbox-{sdk}"
    shutil.rmtree(sandbox, ignore_errors=True)
    shutil.copytree(STRESS / "builtins" / "fixtures", sandbox)
    raw = sandbox / "results.jsonl"
    raw.write_text("", encoding="utf-8")
    results: dict[str, dict] = {}
    start = 0
    while start < len(ids):
        before = len(raw.read_text(encoding="utf-8").splitlines())
        # stderr goes to a file: a pipe read only at the end would fill up and block the driver.
        errpath = sandbox / "stderr.txt"
        errfile = open(errpath, "wb")
        proc = subprocess.Popen(cmd + ["builtins", "--cases", str(cases), "--start", str(start), "--results",
                                       str(raw), "--timeout", str(timeout)],
                                cwd=sandbox, env=env(), stdin=subprocess.DEVNULL,
                                stdout=subprocess.DEVNULL, stderr=errfile)
        ps = psutil.Process(proc.pid)
        last_change, last_len = time.time(), before
        while proc.poll() is None:
            time.sleep(0.2)
            n = len(raw.read_text(encoding="utf-8").splitlines())
            if n != last_len:
                last_change, last_len = time.time(), n
            try:
                rss = sum(p.memory_info().rss for p in [ps] + ps.children(recursive=True)) / 2**20
            except psutil.Error:
                rss = 0
            if time.time() - last_change > timeout + 30 or rss > CAP_MB:
                why = "hang (no result, killed)" if rss <= CAP_MB else f"over the {CAP_MB} MB cap"
                for p in [ps] + ps.children(recursive=True):
                    try:
                        p.kill()
                    except psutil.Error:
                        pass
                proc.wait()
                proc.returncode = f"killed: {why}"
                break
        errfile.close()
        err = errpath.read_bytes().decode("utf-8", "replace")
        lines = [json.loads(l) for l in raw.read_text(encoding="utf-8").splitlines() if l.strip()]
        for rec in lines:
            if rec.get("status") != "started":
                results[rec["id"]] = rec
        done = {r["id"] for r in lines if r.get("status") != "started"}
        started = [r["id"] for r in lines if r.get("status") == "started"]
        unfinished = [i for i in started if i not in done]
        if not unfinished and proc.returncode == 0:
            break
        if unfinished:
            bad = unfinished[-1]
            status = "hang" if isinstance(proc.returncode, str) and "hang" in proc.returncode else "crash"
            results[bad] = {"id": bad, "status": status, "exit": proc.returncode, "stderr": err.strip()[-600:]}
            with open(raw, "a", encoding="utf-8") as f:
                f.write(json.dumps(results[bad]) + "\n")
            print(f"{sdk}: {bad}: {status} ({proc.returncode})", flush=True)
            start = ids.index(bad) + 1
        else:
            # The driver stopped between cases; carry on after the last one it finished.
            finished = [ids.index(i) for i in done]
            start = (max(finished) + 1) if finished else start + 1
            if proc.returncode != 0:
                print(f"{sdk}: driver exited {proc.returncode} between cases: {err.strip()[-300:]}", flush=True)
    save(sdk, "builtins", {"timeout_s": timeout, "results": results})


def run_simple(sdk: str, cmd: list[str], area: str) -> None:
    out = REPORTS / f"{sdk}-{area}.json"
    run = watch(cmd + [area, "--out", str(out)], 900)
    if run["exit"] != 0 or run["stopped"]:
        print(f"{sdk} {area}: exit {run['exit']} {run['stopped'] or ''}\n{run['stderr'][-1500:]}", flush=True)
        if not out.exists():
            save(sdk, area, {"crashed": True, "exit": run["exit"], "stopped": run["stopped"],
                             "stderr": run["stderr"][-3000:], "results": []})
            return
        report = json.loads(out.read_text(encoding="utf-8"))
        report.update(crashed=True, exit=run["exit"], stderr=run["stderr"][-3000:])
        out.write_text(json.dumps(report, indent=1, ensure_ascii=False), encoding="utf-8")


def save(sdk: str, area: str, body: dict) -> None:
    REPORTS.mkdir(parents=True, exist_ok=True)
    body = {"sdk": sdk, "area": area, **body}
    (REPORTS / f"{sdk}-{area}.json").write_text(json.dumps(body, indent=1, ensure_ascii=False), encoding="utf-8")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sdk", required=True)
    ap.add_argument("--area", default="all")
    ap.add_argument("--max-size", type=int, default=100_000_000)
    ap.add_argument("--timeout", type=float, default=20)
    a = ap.parse_args()
    cmd = build(a.sdk)
    areas = ["roundtrip", "lifecycle", "builtins", "large"] if a.area == "all" else a.area.split(",")
    for area in areas:
        print(f"== {a.sdk} {area}", flush=True)
        if area == "large":
            run_large(a.sdk, cmd, a.max_size)
        elif area == "builtins":
            run_builtins(a.sdk, cmd, a.timeout)
        else:
            run_simple(a.sdk, cmd, area)


if __name__ == "__main__":
    sys.exit(main())
