"""Ports the desktop Dart, .NET and JavaScript samples to the mobile apps, and copies
their inputs and expected outputs into the apps' assets.

    python mobile/tools/port_samples.py

For each sample in SAMPLES:

- dart/bin/<area>/<sample>.dart becomes
  mobile/flutter/lib/samples/<area>_<sample>.dart: `void main()` becomes
  `String run()`, and every print() writes to a buffer that run() returns.
- dotnet/<Area>/<Sample>.cs becomes mobile/maui/Samples/<Area>/<Sample>.cs:
  `void Run()` becomes `string Run()`, and Console.WriteLine writes to a
  StringWriter that Run() returns.
- javascript/<area>/<sample>.mjs becomes
  mobile/react-native/src/samples/<area>_<sample>.js: the program becomes
  `export async function run()`, and console.log() adds to the text it
  returns. The JavaScript samples are for the WebAssembly npm package; what
  has to differ for @biolang/react-native is in react_native_changes.py.

Nothing else in the code changes: the same builtins are called the same way.
`repo('data/...')` and `Repo("data", ...)` resolve under the folder each app
copies its assets to. A script that stands alone names its files as they are
on a computer, 'data/...' and 'out/...' from the folder it runs in; the port
puts those under the same folder, with repo() or Repo(), and in JavaScript
writes with BioLang's write_text instead of Node's writeFileSync.

The inputs (each sample's catalogue "inputs"), expected/<area>/<sample>.txt
and a manifest (title, and the catalogue's "failing" note for the samples
whose expected output BioLang does not reproduce yet) go to
mobile/flutter/assets/ and mobile/maui/Resources/Raw/samples/, and, all in one
JSON file, to mobile/react-native/assets/samples.json. Those copies are not
committed; run this script before building any of the apps.
"""

import json
import re
import shutil
import sys
from pathlib import Path

from react_native_changes import CHANGES, WHOLE_FILES

ROOT = Path(__file__).resolve().parents[2]
MOBILE = ROOT / "mobile"

# Every sample but core/provenance, whose catalogue entry says why it is left
# out ("phone").
SAMPLES = [
    "sequences/hello_genomics",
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
    "formats/genbank_alignments",
    "formats/blast_protein",
    "tables/verbs",
    "tables/joins_pivot_missing",
    "stats/descriptive",
    "stats/correlation_regression",
    "stats/tests",
    "stats/multivariate",
    "workflows/diff_expr",
    "workflows/variant_annotation",
    "workflows/enrichment",
    "workflows/rnaseq_models",
    "workflows/structures",
    "workflows/trees",
    "workflows/graphs",
    "visualization/plots",
    "visualization/steroid_plots",
    "core/biolang_code",
    "core/errors_sessions",
    "core/streams",
    "core/utilities",
    "core/text_files",
    "singlecell/qc_normalize",
]

# The sample each app leaves on its screen after an unattended run, for the
# picture the workflow takes: 14 short lines a biologist can read.
PICTURE = "workflows/diff_expr"

# The pictures each drawing sample saves, under the sample folder, which the apps
# show beside its output. {folder} is each app's word in the samples' out/<word>/
# folders, {file} its word in a standalone script's out/<word>-name.svg.
PICTURES = {
    "visualization/plots": [f"out/{{folder}}/visualization/{n}.svg" for n in ("histogram", "boxplot", "scatter", "heatmap")],
    "visualization/steroid_plots": [f"out/{{file}}-{n}.svg" for n in ("histogram", "volcano", "heatmap", "boxplot")],
}
# The screens an unattended run shows after the list, in order, each held for
# a picture: (the screen's name, the sample shown; its pictures when it draws).
# Then PICTURE's result, as "result". Short outputs that fit a phone's screen,
# one from each area.
TOUR = [
    ("formats", "formats/fasta"),
    ("sequences", "sequences/translation"),
    ("tables", "tables/joins_pivot_missing"),
    ("stats", "stats/descriptive"),
    ("plots", "visualization/plots"),
    ("steroid", "visualization/steroid_plots"),
    ("graphs", "workflows/graphs"),
    ("enrichment", "workflows/enrichment"),
]
assert all(sample in SAMPLES for _, sample in TOUR)

WORDS = {"dart": {"folder": "dart", "file": "dart"}, "dotnet": {"folder": "dotnet", "file": "dotnet"},
         "react_native": {"folder": "react-native", "file": "javascript"}}


def pictures(app: str, ported: dict) -> dict:
    """PICTURES with the app's words, each file checked against the ported sample that saves it."""
    out = {}
    for name, files in PICTURES.items():
        out[name] = [f.format(**WORDS[app]) for f in files]
        for f in out[name]:
            folder, file = f.rsplit("/", 1)
            if file not in ported[name] or (folder != "out" and folder not in ported[name]):
                raise SystemExit(f"PICTURES: the {app} port of {name} does not save {f}")
    return out


def expected_file(name: str) -> Path:
    """What a sample should print. core/biolang_code has no reference outside BioLang, so nothing in expected/:
    its file here is what the eight desktop versions all print."""
    path = ROOT / "expected" / f"{name}.txt"
    return path if path.exists() else MOBILE / "tools" / "expected" / f"{name}.txt"


HEADER_DART = "// Ported from dart/bin/{area}/{sample}.dart by mobile/tools/port_samples.py:\n// print() writes to `printed`, which run() returns.\n\n"
HEADER_CS = "// Ported from dotnet/{path} by mobile/tools/port_samples.py:\n// Console.WriteLine writes to `printed`, which Run() returns.\n\n"

HEADER_JS = """// Ported from {source} by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

"""


def pascal(word: str) -> str:
    return "".join(part.capitalize() for part in word.split("_"))


def port_dart(name: str) -> str:
    area, sample = name.split("/")
    src = (ROOT / "dart" / "bin" / area / f"{sample}.dart").read_text(encoding="utf-8")
    src = src.replace("import 'package:biolang_samples/samples.dart';", "import '../support.dart';")
    src = re.sub(r"(?<![\w.])print\(", "printed.writeln(", src)
    # print passed as a function, as in lines.forEach(print).
    src = re.sub(r"([(,]\s?)print(?=\s*[),])", r"\1printed.writeln", src)
    # A script that stands alone (no samples library) names its files from the folder it runs in.
    if "import '../support.dart';" not in src:
        src = re.sub(r"'((?:data|out)/[^'$]+)'", r"repo('\1')", src)
        if "repo(" in src:
            src = src.replace("import 'package:biolang/biolang.dart';", "import 'package:biolang/biolang.dart';\nimport '../support.dart';", 1)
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
    # A script that stands alone (no samples library) names its files from the folder it runs in.
    if "using static BioLangSamples.Common;" not in src:
        src = re.sub(r'"((?:data|out)/[^"{]+)"', r'Repo("\1")', src)
        if "Repo(" in src:
            src = src.replace("using BioLang;", "using BioLang;\nusing static BioLangSamples.Common;", 1)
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


def port_js(name: str) -> str:
    area, sample = name.split("/")
    if name in WHOLE_FILES:
        source, src = "mobile/tools/react_native_changes.py", WHOLE_FILES[name]
    else:
        source = f"javascript/{name}.mjs"
        src = (ROOT / source).read_text(encoding="utf-8")
    for old, new in CHANGES.get(name, []):
        if src.count(old) != 1:
            raise SystemExit(f"react_native_changes.py, {name}: this text is in {source} {src.count(old)} times, not once:\n{old}")
        src = src.replace(old, new)
    # Files are read through BioLang, by whole path.
    src = re.sub(r'readFileSync\(join\(root\(\), ("data/[^"]+")\), "utf8"\)', r"bl.readText(\1)", src)
    src = re.sub(r'(bl\.(?:read\w+|samHeader|fastaStats)\(|const path = )("data/[^"]+")', r"\1repo(\2)", src)
    # A script that stands alone (no samples library) writes with Node; on a phone BioLang
    # writes, under the sample folder.
    if 'from "../lib/' not in src:
        src = src.replace('import { writeFileSync } from "node:fs";\n', "")
        src = src.replace("writeFileSync(", "bl.writeText(")
        src = re.sub(r'"(out/[^"]+)"', r'repo("\1")', src)
    src = src.replace("BioLang.create({ cwd: root() })", "BioLang.create()")
    src = re.sub(r'\.field\("(\w+)"\)', r".fields.\1", src)
    src = src.replace("console.log(", "print(")

    lines = src.rstrip("\n").split("\n")
    imports = [i for i, l in enumerate(lines) if l.startswith("import ")]
    head, body = lines[:imports[0]], lines[imports[-1] + 1:]
    code = "\n".join(body)
    if re.search(r"\b(root\(|readFileSync|writeFileSync|process\.|node:|WebAssembly|wasm)", "\n".join(head) + code):
        raise SystemExit(f"{source}: something left that only Node or the npm package has")
    used = [n for n in ("fixed", "repo", "sci") if re.search(rf"\b{n}\(", code) or re.search(rf"\b{n}\)", code)]
    if "BioLang.create(" not in code:
        raise SystemExit(f"{source}: opens no session")
    names = re.search(r'import \{ ([\w, ]+) \} from "biolang";', src)
    out = head + [f"import {{ {names[1] if names else 'BioLang'} }} from '@biolang/react-native';"]
    if used:
        out.append(f"import {{ {', '.join(used)} }} from '../support';")
    out += ["", "export async function run() {", "  const printed = [];",
            "  // As console.log: its arguments with a space between them.",
            "  const print = (...parts) => printed.push(parts.join(' '));"]
    out += [("  " + l) if l else l for l in body]
    if "bl.dispose();" not in code and "a.dispose();" not in code:
        out += ["", "  bl.dispose();"]
    out += ["  return `${printed.join('\\n')}\\n`;", "}", ""]
    return HEADER_JS.format(source=source) + "\n".join(out)


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if not path.exists() or path.read_text(encoding="utf-8") != text:
        path.write_text(text, encoding="utf-8", newline="\n")


def main() -> int:
    manifest = []
    inputs = set()
    ported = {"dart": {}, "dotnet": {}, "react_native": {}}
    for name in SAMPLES:
        area, sample = name.split("/")
        meta = json.loads((ROOT / "catalogue" / f"{name}.json").read_text(encoding="utf-8"))
        failing = (meta.get("failing") or {})
        manifest.append({
            "name": name,
            "title": meta["title"],
            "dart": (failing.get("dart") or failing.get("bl")),
            "dotnet": (failing.get("dotnet") or failing.get("bl")),
            "react_native": (failing.get("react_native") or failing.get("bl")),
            "not_applicable": meta.get("not_applicable") or {},
        })
        inputs.update(meta.get("inputs") or [])
        ported["dart"][name], ported["dotnet"][name], ported["react_native"][name] = port_dart(name), port_cs(name), port_js(name)
        write(MOBILE / "flutter" / "lib" / "samples" / f"{area}_{sample}.dart", ported["dart"][name])
        write(MOBILE / "maui" / "Samples" / pascal(area) / f"{pascal(sample)}.cs", ported["dotnet"][name])
        write(MOBILE / "react-native" / "src" / "samples" / f"{area}_{sample}.js", ported["react_native"][name])

    # The list the apps run, in order.
    registry = ["// Written by mobile/tools/port_samples.py.", ""]
    registry += [f"import 'samples/{n.replace('/', '_')}.dart' as {n.replace('/', '_')};" for n in SAMPLES]
    registry += ["", "/// Each bundled sample, by name, and the function that runs it.",
                 "final Map<String, String Function()> sampleRunners = {"]
    registry += [f"  '{n}': {n.replace('/', '_')}.run," for n in SAMPLES]
    registry += ["};", "", "/// The sample left on the screen for the picture of an unattended run.",
                 f"const pictureSample = '{PICTURE}';", "",
                 "/// The pictures each drawing sample saves, under the sample folder.",
                 "const samplePictures = <String, List<String>>{"]
    registry += [f"  '{n}': [{', '.join(repr(f) for f in fs)}]," for n, fs in pictures("dart", ported["dart"]).items()]
    registry += ["};", "", "/// The screens an unattended run shows after the list, as (name, sample).",
                 "const tour = <(String, String)>["]
    registry += [f"  ('{screen}', '{sample}')," for screen, sample in TOUR]
    registry += ["];", ""]
    write(MOBILE / "flutter" / "lib" / "sample_list.g.dart", "\n".join(registry))

    cs = ["// Written by mobile/tools/port_samples.py.", "namespace BioLangSamples;", "",
          "public static class SampleList", "{",
          "    /// <summary>Each bundled sample, by name, and the method that runs it.</summary>",
          "    public static readonly IReadOnlyList<(string Name, Func<string> Run)> All =", "    ["]
    for n in SAMPLES:
        area, sample = n.split("/")
        cs.append(f"        (\"{n}\", {pascal(area)}.{pascal(sample)}.Run),")
    cs += ["    ];", "", "    /// <summary>The sample left on the screen for the picture of an unattended run.</summary>",
           f"    public const string Picture = \"{PICTURE}\";", "",
           "    /// <summary>The pictures each drawing sample saves, under the sample folder.</summary>",
           "    public static readonly IReadOnlyDictionary<string, string[]> Pictures = new Dictionary<string, string[]>", "    {"]
    cs += [f"        [\"{n}\"] = [{', '.join(json.dumps(f) for f in fs)}]," for n, fs in pictures("dotnet", ported["dotnet"]).items()]
    cs += ["    };", "", "    /// <summary>The screens an unattended run shows after the list.</summary>",
           "    public static readonly IReadOnlyList<(string Screen, string Sample)> Tour =", "    ["]
    cs += [f"        (\"{screen}\", \"{sample}\")," for screen, sample in TOUR]
    cs += ["    ];", "}", ""]
    write(MOBILE / "maui" / "Samples" / "SampleList.g.cs", "\n".join(cs))

    js = ["// Written by mobile/tools/port_samples.py.", ""]
    js += [f"import {{ run as {n.replace('/', '_')} }} from './samples/{n.replace('/', '_')}';" for n in SAMPLES]
    js += ["", "/** Each bundled sample, by name, and the function that runs it. */",
           "export const sampleRunners: Record<string, () => Promise<string>> = {"]
    js += [f"  '{n}': {n.replace('/', '_')}," for n in SAMPLES]
    js += ["};", "", "/** The sample left on the screen for the picture of an unattended run. */",
           f"export const pictureSample = '{PICTURE}';", "",
           "/** The pictures each drawing sample saves, under the sample folder. */",
           "export const samplePictures: Record<string, string[]> = {"]
    js += [f"  '{n}': [{', '.join(repr(f) for f in fs)}]," for n, fs in pictures("react_native", ported["react_native"]).items()]
    js += ["};", "", "/** The screens an unattended run shows after the list, as [name, sample]. */",
           "export const tour: [string, string][] = ["]
    js += [f"  ['{screen}', '{sample}']," for screen, sample in TOUR]
    js += ["];", ""]
    write(MOBILE / "react-native" / "src" / "sampleList.g.ts", "\n".join(js))

    # The React Native app's assets are one JSON file, which Metro bundles
    # with the code; the app writes the inputs to its cache folder.
    def text(path: Path) -> str:
        return path.read_bytes().decode("utf-8")

    write(MOBILE / "react-native" / "assets" / "samples.json", json.dumps({
        "samples": [{"name": m["name"], "title": m["title"], "known_failure": m["react_native"],
                     "not_applicable": m["not_applicable"].get("react_native")} for m in manifest],
        "files": {rel: text(ROOT / rel) for rel in sorted(inputs)},
        "expected": {name: text(expected_file(name)) for name in SAMPLES},
    }, indent=1))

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
            shutil.copyfile(expected_file(name), target)
        (dest / "manifest.json").write_text(json.dumps({"samples": manifest, "files": sorted(inputs)}, indent=1), encoding="utf-8")
    print(f"{len(SAMPLES)} samples, {len(inputs)} input files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
