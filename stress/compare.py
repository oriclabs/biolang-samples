"""Puts the stress reports (stress/reports/<sdk>-<area>.json) side by side in
stress/RESULTS.md.

    python stress/compare.py [--bl-second path/to/second/bl-builtins.json]

The builtins comparison uses `bl run` (reports/bl-builtins.json) as the
reference. A case whose `bl run` output changed between two runs (random
numbers, clocks, temporary names) is counted as nondeterministic and left
out of the comparison when a second run is given.
"""

from __future__ import annotations

import argparse
import json
import re
from collections import Counter, defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPORTS = HERE / "reports"
SDKS = ["python", "r", "javascript", "dotnet", "go", "dart", "c"]


def load(sdk: str, area: str) -> dict | None:
    path = REPORTS / f"{sdk}-{area}.json"
    if not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def cell(text) -> str:
    return str(text).replace("|", "\\|").replace("\n", " ")


# ---------------------------------------------------------------- round trips

def roundtrip_section(out: list[str]) -> None:
    out.append("## 1. Type round trips\n")
    out.append("Each value goes into BioLang and back by every route the SDK has: set then get a variable "
               "(`set`), a call of `fn id(x) { x }` (`call`), and evaluating the BioLang literal (`lit`). "
               "`=` the same value and type came back, `~` something else came back, `x` it was refused "
               "(an error), blank: the case does not exist in that language.\n")
    reports = {s: load(s, "roundtrip") for s in SDKS}
    reports = {s: r for s, r in reports.items() if r}
    ids: list[str] = []
    table: dict[str, dict[str, dict[str, dict]]] = defaultdict(lambda: defaultdict(dict))
    for sdk, rep in reports.items():
        for rec in rep.get("results", []):
            if rec["id"] not in ids:
                ids.append(rec["id"])
            table[rec["id"]][sdk][rec["route"]] = rec
    sdks = list(reports)
    out.append("| value | " + " | ".join(sdks) + " |")
    out.append("|---|" + "---|" * len(sdks))
    sym = {"exact": "=", "changed": "~", "error": "x", "see back": "·"}
    short = {"set_get": "set", "call_id": "call", "eval_literal": "lit"}
    for cid in ids:
        cells = []
        for sdk in sdks:
            routes = table[cid].get(sdk, {})
            cells.append(" ".join(f"{short.get(r, r)}{sym.get(rec.get('verdict'), '?')}" for r, rec in routes.items()))
        out.append(f"| `{cid}` | " + " | ".join(cells) + " |")
    for sdk, rep in reports.items():
        if rep.get("crashed"):
            out.append(f"\n**{sdk}: the round-trip run crashed** (exit {rep.get('exit')}): "
                       f"`{cell(rep.get('stderr', '')[-300:])}`")
    out.append("\n### What came back when it was not the same\n")
    for sdk, rep in reports.items():
        rows = [r for r in rep.get("results", []) if r.get("verdict") not in ("exact",)]
        if not rows:
            continue
        out.append(f"\n**{sdk}**\n")
        out.append("| value | route | sent | came back / error | BioLang saw |")
        out.append("|---|---|---|---|---|")
        for r in rows:
            got = r.get("error") or f"{r.get('back_type')}: {r.get('back')}"
            out.append(f"| `{r['id']}` | {short.get(r['route'], r['route'])} | {cell(r.get('input', ''))[:70]} | "
                       f"{cell(got)[:110]} | {cell(r.get('bl_type', ''))} |")


# ---------------------------------------------------------------- large data

def large_section(out: list[str]) -> None:
    out.append("\n## 2. Large data\n")
    out.append("Seconds for the transfer alone (the value is built before the clock starts), and the peak "
               "memory of the whole process as measured from outside (`peak MB`, with the process's "
               "baseline after loading the SDK). `in` is host to BioLang, `out` BioLang to host. A step "
               "that failed stops the larger sizes of that test.\n")
    for sdk in SDKS:
        rep = load(sdk, "large")
        if not rep:
            continue
        out.append(f"\n**{sdk}** (baseline {rep.get('baseline_mb')} MB, cap {rep.get('cap_mb')} MB)\n")
        out.append("| test | size | ok | seconds | peak MB | note |")
        out.append("|---|---:|---|---:|---:|---|")
        for r in rep["results"]:
            note = r.get("error", "")
            if r["test"] == "calls" and r.get("us_per_call") is not None:
                note = f"{r['us_per_call']:.1f} µs per call" + (
                    f"; method {r['method_us_per_call']:.1f} µs" if r.get("method_us_per_call") else "")
            if r["test"] == "leak":
                series = r.get("rss_mb_by_iteration") or r.get("rss_mb_every_5") or []
                tl = r.get("rss_timeline") or []
                if series:
                    note = f"RSS over 50 rounds: {series[0]} → {series[len(series) // 2]} → {series[-1]} MB"
                elif tl:
                    note = f"RSS timeline: {tl[0][1]} → {tl[len(tl) // 2][1]} → {tl[-1][1]} MB"
            if r.get("check_type"):
                note = (note + "; " if note else "") + f"element type in BioLang: {r['check_type']}"
            for extra in ("to_pandas_seconds", "to_rows_seconds", "decode_seconds", "convert_seconds",
                          "wire_seconds", "scan_seconds"):
                if r.get(extra) is not None:
                    note = (note + "; " if note else "") + f"{extra.replace('_seconds', '')} {r[extra]:.3f} s"
            secs = f"{r['seconds']:.3f}" if isinstance(r.get("seconds"), (int, float)) else ""
            out.append(f"| {r['test']} | {r['size']:,} | {'yes' if r.get('ok') else '**no**'} | {secs} | "
                       f"{r.get('peak_mb', '')} | {cell(note)[:160]} |")


# ---------------------------------------------------------------- builtins

def norm(text) -> str:
    if text is None:
        return ""
    text = re.sub(r"sandbox-[a-z]+", "sandbox-X", str(text))
    return "\n".join(line.rstrip() for line in text.replace("\r\n", "\n").strip().splitlines())


NUMBER = re.compile(r"-?\d+\.\d+(?:e[-+]?\d+)?")


def close_floats(a: str, b: str) -> bool:
    """True when a and b differ only in floating-point numbers that agree to 1e-12 (relative)."""
    a, b = re.sub(r"[ \t]+", " ", a), re.sub(r"[ \t]+", " ", b)  # table columns widen with a longer number
    if NUMBER.sub("#", a) != NUMBER.sub("#", b):
        return False
    xs, ys = NUMBER.findall(a), NUMBER.findall(b)
    if len(xs) != len(ys):
        return False
    for x, y in zip(xs, ys):
        fx, fy = float(x), float(y)
        if abs(fx - fy) > 1e-12 * max(1.0, abs(fx), abs(fy)):
            return False
    return True


def builtins_section(out: list[str], second: Path | None) -> None:
    out.append("\n## 3. Every builtin through each SDK\n")
    ref = load("bl", "builtins")
    if not ref:
        out.append("(no `bl run` reference: run stress/builtins/run_bl.py)")
        return
    refres = ref["results"]
    nondet = set()
    if second and second.exists():
        other = json.loads(second.read_text(encoding="utf-8"))["results"]
        for k, a in refres.items():
            b = other.get(k)
            if b and (a.get("status") != b.get("status") or norm(a.get("str")) != norm(b.get("str"))
                      or norm(a.get("output")) != norm(b.get("output"))):
                nondet.add(k)
    cases = [json.loads(l) for l in (HERE / "builtins" / "cases.jsonl").read_text(encoding="utf-8").splitlines()]
    kinds = {c["id"]: c["kind"] for c in cases}
    refcount = Counter(r["status"] for r in refres.values())
    out.append(f"{len(cases)} builtins: {sum(1 for c in cases if c['kind'] == 'example')} run their metadata "
               f"example, the rest a probe call with arguments picked from the parameter names; "
               f"{sum(1 for c in cases if 'skip' in c)} are skipped (network, external tools, terminal). "
               f"`bl run` reference: " + ", ".join(f"{k} {v}" for k, v in sorted(refcount.items())) +
               f". {len(nondet)} cases print something different on each `bl run` (random numbers, clocks) "
               "and are not compared.\n")
    out.append("| SDK | ran | same as bl run | different | of which: SDK error where bl ok | bl error where SDK ok | "
               "different value/text | different output | timeout | crash/hang | value did not convert back | same but for the last float digits |")
    out.append("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    details: dict[str, list[str]] = {}
    for sdk in SDKS:
        rep = load(sdk, "builtins")
        if not rep:
            continue
        res = rep["results"]
        c = Counter()
        rows = []
        for cid, r in res.items():
            st = r.get("status")
            if st in ("skip", "not_in_wasm", None):
                continue
            c["ran"] += 1
            b = refres.get(cid, {})
            if cid in nondet:
                c["nondet"] += 1
                continue
            why = None
            if st in ("crash", "hang"):
                c["crash"] += 1
                why = f"{st}: {cell(r.get('exit', ''))} {cell(r.get('stderr', ''))[:200]}"
            elif st == "timeout" and b.get("status") != "timeout":
                c["timeout"] += 1
                why = f"timed out in the SDK; bl run: {b.get('status')} in {b.get('ms')} ms"
            elif st in ("error", "host_error") and b.get("status") == "ok":
                c["sdk_err"] += 1
                why = f"SDK {r.get('kind')}: {cell(r.get('message'))[:200]} — bl run gave `{cell(b.get('str'))[:80]}`"
            elif st == "ok" and b.get("status") == "error":
                c["bl_err"] += 1
                why = f"bl run {b.get('kind')}: {cell(b.get('message'))[:160]} — SDK gave `{cell(r.get('str'))[:80]}`"
            elif st == "ok" and b.get("status") == "ok":
                if norm(r.get("str")) != norm(b.get("str")) and close_floats(norm(r.get("str")), norm(b.get("str"))):
                    c["float_close"] += 1
                    c["same"] += 1
                    continue
                if norm(r.get("str")) != norm(b.get("str")):
                    c["value"] += 1
                    why = f"str: SDK `{cell(r.get('str'))[:120]}` vs bl `{cell(b.get('str'))[:120]}`"
                elif norm(r.get("output")) != norm(b.get("output")):
                    c["output"] += 1
                    why = f"printed: SDK `{cell(r.get('output'))[:120]}` vs bl `{cell(b.get('output'))[:120]}`"
            elif st == "error" and b.get("status") == "error":
                sk, bk = r.get("kind") or "", b.get("kind") or ""
                if (sk and bk and sk != bk) or norm(r.get("message")) != norm(b.get("message")):
                    c["value"] += 1
                    why = f"error differs: SDK `{sk}: {cell(r.get('message'))[:120]}` vs bl `{bk}: {cell(b.get('message'))[:120]}`"
            if st == "ok" and r.get("conv") not in (None, "ok"):
                c["conv"] += 1
                why = (why + "; " if why else "") + f"get(__r) failed: {cell(r.get('conv'))[:160]}"
            if why:
                rows.append(f"| `{cid}` ({kinds.get(cid, '')}) | {why} |")
            else:
                c["same"] += 1
        diff = c["ran"] - c["same"] - c["nondet"]
        out.append(f"| {sdk} | {c['ran']} | {c['same']} | {diff} | {c['sdk_err']} | {c['bl_err']} | {c['value']} | "
                   f"{c['output']} | {c['timeout']} | {c['crash']} | {c['conv']} | {c['float_close']} |")
        details[sdk] = rows
    for sdk, rows in details.items():
        if not rows:
            continue
        out.append(f"\n<details><summary>{sdk}: {len(rows)} differences from bl run</summary>\n")
        out.append("| builtin | difference |")
        out.append("|---|---|")
        out.extend(rows)
        out.append("\n</details>")


# ---------------------------------------------------------------- lifecycle

def lifecycle_section(out: list[str]) -> None:
    out.append("\n## 4. Sessions: concurrency and lifecycle\n")
    reports = {s: load(s, "lifecycle") for s in SDKS}
    reports = {s: r for s, r in reports.items() if r}
    tests: list[str] = []
    for rep in reports.values():
        for r in rep.get("results", []):
            if r["test"] not in tests:
                tests.append(r["test"])
    out.append("| check | " + " | ".join(reports) + " |")
    out.append("|---|" + "---|" * len(reports))
    for t in tests:
        cells = []
        for sdk, rep in reports.items():
            r = next((x for x in rep.get("results", []) if x["test"] == t), None)
            cells.append("" if r is None else ("ok" if r["ok"] else "**no**") + ": " + cell(r.get("detail", ""))[:140])
        out.append(f"| {t} | " + " | ".join(cells) + " |")
    for sdk, rep in reports.items():
        if rep.get("crashed"):
            out.append(f"\n**{sdk}: the lifecycle run crashed** (exit {rep.get('exit')}): `{cell(rep.get('stderr', '')[-300:])}`")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--bl-second", type=Path)
    a = ap.parse_args()
    out = ["# Stress results\n",
           "Written by `stress/compare.py` from the reports in `stress/reports/`. How each area is run, and "
           "the command lines, are in `stress/README.md`.\n"]
    roundtrip_section(out)
    large_section(out)
    builtins_section(out, a.bl_second)
    lifecycle_section(out)
    (HERE / "RESULTS.md").write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"wrote {HERE / 'RESULTS.md'}")


if __name__ == "__main__":
    main()
