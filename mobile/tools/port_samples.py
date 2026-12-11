"""Ports the desktop Dart and .NET samples to the mobile apps, and copies
their inputs and expected outputs into the apps' assets.

    python mobile/tools/port_samples.py

For each sample in SAMPLES:

- dart/bin/<area>/<sample>.dart becomes
  mobile/flutter/lib/samples/<area>_<sample>.dart: `void main()` becomes
  `String run()`, and every print() writes to a buffer that run() returns.
- dotnet/<Area>/<Sample>.cs becomes mobile/maui/Samples/<Area>/<Sample>.cs:
  `void Run()` becomes `string Run()`, and Console.WriteLine writes to a
  StringWriter that Run() returns.

Nothing else in the code changes: the same builtins are called the same way.
`repo('data/...')` and `Repo("data", ...)` resolve under the folder each app
copies its assets to.

The inputs (each sample's catalogue "inputs"), expected/<area>/<sample>.txt
and a manifest (title, and the catalogue's "failing" note for the samples
whose expected output BioLang does not reproduce yet) go to
mobile/flutter/assets/ and mobile/maui/Resources/Raw/samples/. Those copies
are not committed; run this script before building either app.
"""

import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MOBILE = ROOT / "mobile"

# Every sample that has an expected output. core/provenance has none (only
# BioLang can do it), so it is left out.
SAMPLES = [
    "sequences/basics",
    "sequences/translation",
    "sequences/kmers_motifs",
    "sequences/protein",
    "sequences/alignment",
    "formats/fasta",
    "formats/fastq",
    "formats/vcf",
    "formats/intervals",
    "formats/sam",
    "tables/verbs",
    "tables/joins_pivot_missing",
    "stats/descriptive",
    "stats/correlation_regression",
    "stats/tests",
    "stats/multivariate",
    "workflows/diff_expr",
    "workflows/variant_annotation",
    "workflows/enrichment",
    "visualization/plots",
    "core/errors_sessions",
    "core/streams",
    "core/utilities",
    "core/text_files",
    "singlecell/qc_normalize",
]

HEADER_DART = "// Ported from dart/bin/{area}/{sample}.dart by mobile/tools/port_samples.py:\n// print() writes to `printed`, which run() returns.\n\n"
HEADER_CS = "// Ported from dotnet/{path} by mobile/tools/port_samples.py:\n// Console.WriteLine writes to `printed`, which Run() returns.\n\n"


def pascal(word: str) -> str:
    return "".join(part.capitalize() for part in word.split("_"))


def port_dart(name: str) -> str:
    area, sample = name.split("/")
    src = (ROOT / "dart" / "bin" / area / f"{sample}.dart").read_text(encoding="utf-8")
    src = src.replace("import 'package:biolang_samples/samples.dart';", "import '../support.dart';")
    src = re.sub(r"(?<![\w.])print\(", "printed.writeln(", src)
    lines = src.split("\n")
    start = next(i for i, l in enumerate(lines) if l.startswith("void main() {"))
    end = next(i for i in range(start + 1, len(lines)) if lines[i] == "}")
    lines[start] = "String run() {\n  printed = StringBuffer();"
    lines[end] = "  return printed.toString();\n}"
    # The buffer is a top-level variable so helper functions can print too.
    first_code = next(i for i, l in enumerate(lines) if l and not l.startswith("//") and not l.startswith("import"))
    lines.insert(first_code, "var printed = StringBuffer();\n")
    return HEADER_DART.format(area=area, sample=sample) + "\n".join(lines)


def port_cs(name: str) -> str:
    area, sample = name.split("/")
    rel = f"{pascal(area)}/{pascal(sample)}.cs"
    src = (ROOT / "dotnet" / rel).read_text(encoding="utf-8")
    src = src.replace("Console.WriteLine(", "printed.WriteLine(")
    if "Console." in src:
        raise SystemExit(f"{rel}: Console use the port does not handle")
    lines = src.split("\n")
    start = next(i for i, l in enumerate(lines) if l.strip() == "public static void Run()")
    body = start + 1
    assert lines[body].strip() == "{", rel
    end = next(i for i in range(body + 1, len(lines)) if lines[i] == "    }")
    lines[end] = "        return printed.ToString();\n    }"
    lines[body] = "    {\n        printed = new StringWriter { NewLine = \"\\n\" };"
    lines[start] = lines[start].replace("void Run()", "string Run()")
    # A static field, so helper methods can print too.
    lines.insert(start, "    static StringWriter printed = new();\n")
    return HEADER_CS.format(path=rel) + "\n".join(lines)


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if not path.exists() or path.read_text(encoding="utf-8") != text:
        path.write_text(text, encoding="utf-8", newline="\n")


def main() -> int:
    manifest = []
    inputs = set()
    for name in SAMPLES:
        area, sample = name.split("/")
        meta = json.loads((ROOT / "catalogue" / f"{name}.json").read_text(encoding="utf-8"))
        failing = (meta.get("failing") or {})
        manifest.append({
            "name": name,
            "title": meta["title"],
            "dart": (failing.get("dart") or failing.get("bl")),
            "dotnet": (failing.get("dotnet") or failing.get("bl")),
            "not_applicable": meta.get("not_applicable") or {},
        })
        inputs.update(meta.get("inputs") or [])
        write(MOBILE / "flutter" / "lib" / "samples" / f"{area}_{sample}.dart", port_dart(name))
        write(MOBILE / "maui" / "Samples" / pascal(area) / f"{pascal(sample)}.cs", port_cs(name))

    # The list both apps run, in order.
    registry = ["// Written by mobile/tools/port_samples.py.", ""]
    registry += [f"import 'samples/{n.replace('/', '_')}.dart' as {n.replace('/', '_')};" for n in SAMPLES]
    registry += ["", "/// Each bundled sample, by name, and the function that runs it.",
                 "final Map<String, String Function()> sampleRunners = {"]
    registry += [f"  '{n}': {n.replace('/', '_')}.run," for n in SAMPLES]
    registry += ["};", ""]
    write(MOBILE / "flutter" / "lib" / "sample_list.g.dart", "\n".join(registry))

    cs = ["// Written by mobile/tools/port_samples.py.", "namespace BioLangSamples;", "",
          "public static class SampleList", "{",
          "    /// <summary>Each bundled sample, by name, and the method that runs it.</summary>",
          "    public static readonly IReadOnlyList<(string Name, Func<string> Run)> All =", "    ["]
    for n in SAMPLES:
        area, sample = n.split("/")
        cs.append(f"        (\"{n}\", {pascal(area)}.{pascal(sample)}.Run),")
    cs += ["    ];", "}", ""]
    write(MOBILE / "maui" / "Samples" / "SampleList.g.cs", "\n".join(cs))

    for dest in [MOBILE / "flutter" / "assets", MOBILE / "maui" / "Resources" / "Raw" / "samples"]:
        if dest.exists():
            shutil.rmtree(dest)
        for rel in sorted(inputs):
            target = dest / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / rel, target)
        for name in SAMPLES:
            target = dest / "expected" / f"{name}.txt"
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / "expected" / f"{name}.txt", target)
        (dest / "manifest.json").write_text(json.dumps({"samples": manifest, "files": sorted(inputs)}, indent=1), encoding="utf-8")
    print(f"{len(SAMPLES)} samples, {len(inputs)} input files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
