"""Rewrites the generated parts of README.md, each between its markers:

- samples: the table of samples with a link to each implementation;
- coverage: for each builtin category in `bl metadata`, the samples that use it;
- gallery: the images written by visualization/plots, copied from out/ to
  docs/gallery/ (run run-all first).

    python tools/update_readme.py
    python tools/update_readme.py --print    # print the blocks instead

The builtins each sample uses are listed in catalogue/<area>/<sample>.json;
the categories come from stress/builtins/metadata.json (the output of
`bl metadata`). Categories that no sample can cover (they need the network,
an API key or an external program) are listed with the reason, from
UNCOVERABLE below.
"""

from __future__ import annotations

import json
import shutil
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
COLUMNS = [("bl", "bl", "bl/{a}/{s}.bl"), ("python", "Python", "python/{a}/{s}.py"),
           ("r", "R", "r/{a}/{s}.R"), ("javascript", "JavaScript", "javascript/{a}/{s}.mjs"),
           ("dotnet", ".NET", "dotnet/{A}/{S}.cs"), ("go", "Go", "go/{a}/{s}/main.go"),
           ("dart", "Dart", "dart/bin/{a}/{s}.dart"), ("c", "C", "c/{a}/{s}.c"),
           ("biopython", "Biopython", "biopython/{a}/{s}.py"),
           ("bioconductor", "Bioconductor", "bioconductor/{a}/{s}.R")]
GALLERY = [("bl", "bl (BioLang plot builtins, SVG)"), ("biopython", "Biopython (matplotlib)"),
           ("bioconductor", "Bioconductor (ggplot2)")]

UNCOVERABLE = {
    "api": "calls public web APIs (NCBI, Ensembl, UniProt and others): needs the network",
    "llm": "calls a language-model provider: needs an API key",
    "transfer": "downloads and uploads files (HTTP, FTP, S3): needs the network",
    "container": "runs tools in Docker or Singularity containers: needs those installed",
}


def coverage_data() -> dict:
    """For each builtin category: how many builtins it has, which the samples use, and where."""
    meta = json.loads((ROOT / "stress" / "builtins" / "metadata.json").read_text(encoding="utf-8"))
    category = {b["name"]: b.get("category") or "other" for b in meta["builtins"]}
    per_cat_total = defaultdict(int)
    for c in category.values():
        per_cat_total[c] += 1
    used: dict[str, dict[str, set[str]]] = defaultdict(lambda: defaultdict(set))
    unknown: dict[str, list[str]] = defaultdict(list)
    for path in sorted((ROOT / "catalogue").rglob("*.json")):
        sample = path.relative_to(ROOT / "catalogue").with_suffix("").as_posix()
        entry = json.loads(path.read_text(encoding="utf-8"))
        for name in entry.get("builtins", []):
            if name in category:
                used[category[name]][sample].add(name)
            else:
                unknown[sample].append(name)
    cats = []
    for cat in sorted(per_cat_total, key=lambda c: (-per_cat_total[c], c)):
        samples = used.get(cat, {})
        names = set().union(*samples.values()) if samples else set()
        item = {"category": cat, "builtins": per_cat_total[cat], "used": sorted(names), "samples": sorted(samples)}
        if not samples:
            item["not_covered"] = UNCOVERABLE.get(cat, "no sample yet")
        cats.append(item)
    return {
        "builtins_total": len(category),
        "builtins_used": len({n for c in used.values() for s in c.values() for n in s}),
        "categories": cats,
        "unknown_names": {s: sorted(set(n)) for s, n in sorted(unknown.items())},
    }


def coverage() -> str:
    data = coverage_data()
    lines = ["| category | builtins | used | samples |", "|---|---:|---:|---|"]
    for c in data["categories"]:
        where = ", ".join(f"`{s}`" for s in c["samples"]) if c["samples"] else "not covered: " + c["not_covered"]
        lines.append(f"| {c['category']} | {c['builtins']} | {len(c['used'])} | {where} |")
    lines.append("")
    lines.append(f"{data['builtins_used']} of {data['builtins_total']} builtins are used by at least one sample. "
                 "The catalogue entry of each sample lists the builtins it uses.")
    if data["unknown_names"]:
        lines.append("")
        lines.append("Names in the catalogue that `bl metadata` does not list: " +
                     "; ".join(f"{s}: {', '.join(n)}" for s, n in data["unknown_names"].items()) + ".")
    return "\n".join(lines)


def pascal(word: str) -> str:
    return "".join(part.capitalize() for part in word.split("_"))


def samples_table() -> str:
    names = sorted({p.relative_to(ROOT / "catalogue").with_suffix("").as_posix()
                    for p in (ROOT / "catalogue").rglob("*.json")})
    lines = ["| sample | " + " | ".join(label for _, label, _ in COLUMNS) + " |",
             "|---|" + "---|" * len(COLUMNS)]
    for name in names:
        area, sample = name.split("/")
        entry = json.loads((ROOT / "catalogue" / f"{name}.json").read_text(encoding="utf-8"))
        na = entry.get("not_applicable") or {}
        refs = {"both": {"biopython", "bioconductor"}, "biopython": {"biopython"},
                "bioconductor": {"bioconductor"}, "none": set()}[entry.get("reference", "both")]
        cells = []
        for key, _, pattern in COLUMNS:
            path = pattern.format(a=area, s=sample, A=pascal(area), S=pascal(sample))
            if key in na:
                cells.append("n/a")
            elif key in ("biopython", "bioconductor") and key not in refs:
                cells.append("none")
            elif (ROOT / path).exists():
                cells.append(f"[{Path(path).name}]({path})")
            else:
                cells.append("not yet")
        title = entry.get("title", "")
        lines.append(f"| [{name}](catalogue/{name}.json)<br>{title} | " + " | ".join(cells) + " |")
    return "\n".join(lines)


def gallery() -> str:
    kinds = ["histogram", "boxplot", "scatter", "heatmap"]
    dest = ROOT / "docs" / "gallery"
    cols = []
    for impl, label in GALLERY:
        found = {}
        for kind in kinds:
            for ext in ("svg", "png"):
                src = ROOT / "out" / impl / "visualization" / f"{kind}.{ext}"
                if src.exists():
                    (dest / impl).mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(src, dest / impl / src.name)
                old = dest / impl / f"{kind}.{ext}"
                if old.exists():
                    found[kind] = old.relative_to(ROOT).as_posix()
        if found:
            cols.append((label, found))
    if not cols:
        return "(run run-all to make the images)"
    lines = ["| | " + " | ".join(label for label, _ in cols) + " |", "|---|" + "---|" * len(cols)]
    for kind in kinds:
        lines.append(f"| {kind} | " + " | ".join(
            f'<img src="{found[kind]}" width="260" alt="{kind}, {label}">' if kind in found else ""
            for label, found in cols) + " |")
    return "\n".join(lines)


def main() -> None:
    blocks = {"samples": samples_table(), "coverage": coverage(), "gallery": gallery()}
    if "--print" in sys.argv:
        for k, v in blocks.items():
            print(f"== {k}\n{v}\n")
        return
    readme = ROOT / "README.md"
    text = readme.read_text(encoding="utf-8")
    for key, block in blocks.items():
        start, end = f"<!-- {key}:start -->", f"<!-- {key}:end -->"
        a, b = text.index(start) + len(start), text.index(end)
        text = text[:a] + "\n" + block + "\n" + text[b:]
    readme.write_text(text, encoding="utf-8", newline="\n")
    print("updated README.md")


if __name__ == "__main__":
    main()
