"""Runs every implementation of every sample and compares its output with
expected/<area>/<sample>.txt. run-all.ps1 and run-all.sh call this.

Outputs are compared line by line: the text must be the same, and numbers
may differ within rounding (3, 3.0 and 3.000 are equal; 0.1235 and 0.123457
are equal; so are values within one part in a million). Such a result is
reported as "match within tolerance", with the largest difference.

expected/ holds the output of the reference implementations, Biopython and
Bioconductor, never BioLang's. The two references are run and compared with
the file too, so the summary says for each sample whether they agree; then
each of the eight BioLang implementations (bl and the seven SDKs) either
matches the references or does not. A sample's catalogue entry may say
`"reference": "biopython"` or `"bioconductor"` when only one of them can do
the task, or `"none"` when neither can (something only BioLang has); a sample
without an external reference has no expected/ file, and its BioLang
implementations are compared with each other instead.

    python tools/run_samples.py                      # everything found
    python tools/run_samples.py --impl bl,python     # some implementations
    python tools/run_samples.py --sample stats/      # samples whose name starts so
    python tools/run_samples.py -v                   # show a diff for each failure
    python tools/run_samples.py --write-expected     # write expected/ from the references
    python tools/run_samples.py --internet           # also those that need the internet

Tools are found on PATH, or named by environment variables:

    BL            bl                    PYTHON      python (Python SDK samples)
    PYTHON_REF    python (Biopython)    RSCRIPT     Rscript (R SDK samples)
    RSCRIPT_REF   Rscript (Bioconductor)
    NODE, DOTNET, GO, DART, CMAKE
    BIOLANG_LIBRARY   the BioLang C library, for Go and C (and Dart, if set)
    BIOLANG_C_DIR     the unpacked biolang-c-<platform> folder (include/, lib/), for C
    BIOLANG_NUGET_SOURCE  a folder with BioLang.<version>.nupkg, before it is on nuget.org

The result table is printed and written to out/run-all.md (and .json).
"""

from __future__ import annotations

import argparse
import difflib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "out"
EXE = ".exe" if platform.system() == "Windows" else ""

REFS = ["biopython", "bioconductor"]
BIOLANG = ["bl", "python", "r", "javascript", "dotnet", "go", "dart", "c"]
IMPLS = REFS + BIOLANG
TIMEOUT = int(os.environ.get("SAMPLE_TIMEOUT", "300"))


def tool(env: str, default: str) -> str | None:
    value = os.environ.get(env)
    if value:
        return value
    found = shutil.which(default)
    # On Windows `which` may say dart.EXE, and Dart then starts itself as dart.EXE.exe.
    return found[:-4] + ".exe" if found and found.endswith(".EXE") else found


def samples() -> list[str]:
    """Every sample: one with an expected/ file or a catalogue entry."""
    found = {p.relative_to(ROOT / "expected").with_suffix("").as_posix() for p in (ROOT / "expected").rglob("*.txt")}
    found |= {p.relative_to(ROOT / "catalogue").with_suffix("").as_posix() for p in (ROOT / "catalogue").rglob("*.json")}
    return sorted(found)


# A number standing on its own: not part of a name such as chr1, rs12 or read001.
NUMBER = re.compile(r"(?<![A-Za-z_\d.])[-+]?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][-+]?\d+)?(?![A-Za-z_\d])")


def half_unit(token: str) -> float:
    """Half a unit in the last printed place: 0.1235 -> 0.00005, 1.235e-05 -> 5e-09, 3 -> 0.5."""
    mantissa, _, exp = token.lower().partition("e")
    decimals = len(mantissa.split(".")[1]) if "." in mantissa else 0
    return 0.5 * 10.0 ** (int(exp or 0) - decimals)


def compare(want: str, got: str):
    """(same, largest difference, where it is). Text must match exactly (trailing spaces aside); numbers may differ
    by the rounding of the less precise of the two, or by one part in a million, and 3, 3.0 and 3.000
    are the same. Two whole numbers must be equal."""
    a = [line.rstrip() for line in want.rstrip("\n").split("\n")]
    b = [line.rstrip() for line in got.rstrip("\n").split("\n")]
    if a == b:
        return True, None, None
    if len(a) != len(b):
        return False, None, None
    worst, where = 0.0, ""
    for x, y in zip(a, b):
        if x == y:
            continue
        if NUMBER.sub("#", x) != NUMBER.sub("#", y):
            return False, None, None
        for p, q in zip(NUMBER.findall(x), NUMBER.findall(y)):
            fp, fq = float(p), float(q)
            if fp == fq:
                continue
            # Whole numbers (counts, positions) must be equal; a printed decimal allows for its rounding.
            places = [half_unit(tok) for tok in (p, q) if re.search(r"[.eE]", tok)]
            if not places:
                return False, None, None
            allowed = max(*places, 1e-6 * max(abs(fp), abs(fq)), 1e-12) * (1 + 1e-9)
            if abs(fp - fq) > allowed:
                return False, None, None
            if abs(fp - fq) >= worst:
                worst, where = abs(fp - fq), f"{p} vs {q}"
    return True, worst, where or "same numbers, written differently"


def references(meta: dict) -> list[str]:
    """The reference implementations of a sample, from its catalogue `reference` (default: both)."""
    ref = meta.get("reference", "both")
    return {"both": REFS, "biopython": ["biopython"], "bioconductor": ["bioconductor"], "none": []}[ref]


def catalogue(name: str) -> dict:
    path = ROOT / "catalogue" / f"{name}.json"
    if path.exists():
        return json.loads(path.read_text(encoding="utf-8"))
    return {}


def pascal(word: str) -> str:
    return "".join(part.capitalize() for part in word.split("_"))


class Runner:
    """Knows how to build (once) and run each implementation."""

    def __init__(self) -> None:
        self.built: dict[str, str | None] = {}
        self.env = dict(os.environ, DO_NOT_TRACK="1", BIOLANG_NO_UPDATE_CHECK="1",
                        PYTHONIOENCODING="utf-8", PYTHONUTF8="1", MPLBACKEND="Agg")

    # Each returns (command, None) or (None, reason it cannot run).
    def command(self, impl: str, name: str):
        area, sample = name.split("/")
        if impl == "bl":
            bl = tool("BL", "bl")
            file = ROOT / "bl" / area / f"{sample}.bl"
            return ([bl, "run", file.relative_to(ROOT).as_posix()] if bl else None), file, "bl not found"
        if impl in ("python", "biopython"):
            py = tool("PYTHON" if impl == "python" else "PYTHON_REF", "python") or tool("PYTHON", "python")
            file = ROOT / impl / area / f"{sample}.py"
            return ([py, "-X", "utf8", str(file.relative_to(ROOT))] if py else None), file, "python not found"
        if impl in ("r", "bioconductor"):
            rs = tool("RSCRIPT" if impl == "r" else "RSCRIPT_REF", "Rscript") or tool("RSCRIPT", "Rscript")
            file = ROOT / impl / area / f"{sample}.R"
            return ([rs, "--no-echo", str(file.relative_to(ROOT))] if rs else None), file, "Rscript not found"
        if impl == "javascript":
            node = tool("NODE", "node")
            file = ROOT / "javascript" / area / f"{sample}.mjs"
            if not (ROOT / "javascript" / "node_modules" / "biolang").exists():
                return None, file, "run npm install in javascript/"
            return ([node, str(file.relative_to(ROOT))] if node else None), file, "node not found"
        if impl == "dotnet":
            file = ROOT / "dotnet" / pascal(area) / f"{pascal(sample)}.cs"
            exe = self.build_dotnet()
            return ([exe, name] if exe else None), file, self.built.get("dotnet-error", "dotnet build failed")
        if impl == "go":
            file = ROOT / "go" / area / sample / "main.go"
            if not file.exists():
                return None, file, None
            exe = self.build_go(area, sample)
            return ([exe] if exe else None), file, self.built.get("go-error", "go build failed")
        if impl == "dart":
            dart = tool("DART", "dart")
            file = ROOT / "dart" / "bin" / area / f"{sample}.dart"
            if dart and not self.built.get("dart"):
                self.built["dart"] = "1"
                # `dart run` runs the package's build hook, which brings the engine library, only from
                # inside the package, and then says so on standard output. So one program is run there
                # first, its output ignored; the samples themselves run from the root, like the others.
                for step in (["pub", "get"], ["run", "bin/sequences/basics.dart"]):
                    subprocess.run([dart, *step], cwd=ROOT / "dart", env=self.env, capture_output=True)
            return ([dart, "run", str(file.relative_to(ROOT))] if dart else None), file, "dart not found"
        if impl == "c":
            file = ROOT / "c" / area / f"{sample}.c"
            build = self.build_c()
            exe = (Path(build) / f"{area}_{sample}{EXE}") if build else None
            return ([str(exe)] if exe else None), file, self.built.get("c-error", "C build failed")
        raise ValueError(impl)

    def build_dotnet(self) -> str | None:
        if "dotnet" in self.built:
            return self.built["dotnet"]
        dotnet = tool("DOTNET", "dotnet")
        self.built["dotnet"] = None
        if not dotnet:
            self.built["dotnet-error"] = "dotnet not found"
            return None
        args = [dotnet, "build", "dotnet", "-nologo", "-v:q", "-c", "Release", "-o", str(OUT / "bin" / "dotnet")]
        source = os.environ.get("BIOLANG_NUGET_SOURCE")
        if source:
            args.append(f"-p:RestoreAdditionalProjectSources={source}")
        done = subprocess.run(args, cwd=ROOT, env=self.env, capture_output=True, text=True)
        if done.returncode != 0:
            self.built["dotnet-error"] = "dotnet build failed: " + (done.stdout + done.stderr).strip()[-400:]
            return None
        self.built["dotnet"] = str(OUT / "bin" / "dotnet" / f"BioLangSamples{EXE}")
        return self.built["dotnet"]

    def build_go(self, area: str, sample: str) -> str | None:
        go = tool("GO", "go")
        if not go:
            self.built["go-error"] = "go not found"
            return None
        exe = OUT / "bin" / "go" / f"{area}_{sample}{EXE}"
        env = dict(self.env, CGO_ENABLED="1")
        done = subprocess.run([go, "build", "-o", str(exe), f"./{area}/{sample}"], cwd=ROOT / "go",
                              env=env, capture_output=True, text=True)
        if done.returncode != 0:
            self.built["go-error"] = "go build failed: " + (done.stdout + done.stderr).strip()[-400:]
            return None
        return str(exe)

    def build_c(self) -> str | None:
        if "c" in self.built:
            return self.built["c"]
        self.built["c"] = None
        cmake = tool("CMAKE", "cmake")
        cdir = os.environ.get("BIOLANG_C_DIR")
        if not cmake or not cdir:
            self.built["c-error"] = "set BIOLANG_C_DIR (and have cmake)"
            return None
        build = OUT / "bin" / "c"
        generator = ["-G", "MinGW Makefiles"] if platform.system() == "Windows" and shutil.which("mingw32-make") else []
        steps = [[cmake, "-S", "c", "-B", str(build), *generator, f"-DBIOLANG_C_DIR={cdir}",
                  "-DCMAKE_BUILD_TYPE=Release"],
                 [cmake, "--build", str(build)]]
        for step in steps:
            done = subprocess.run(step, cwd=ROOT, env=self.env, capture_output=True, text=True)
            if done.returncode != 0:
                self.built["c-error"] = "C build failed: " + (done.stdout + done.stderr).strip()[-400:]
                return None
        self.built["c"] = str(build)
        return self.built["c"]

    def execute(self, impl: str, name: str):
        """Runs one implementation: (status, note, output). status is None when it ran."""
        meta = catalogue(name)
        reason = (meta.get("not_applicable") or {}).get(impl)
        if reason:
            return "n/a", reason, None
        cmd, file, why = self.command(impl, name)
        if not file.exists():
            return "missing", f"no {file.relative_to(ROOT).as_posix()}", None
        if not cmd:
            return "skip", why, None
        env = dict(self.env)
        if impl in ("go", "c") and os.environ.get("BIOLANG_LIBRARY"):
            # A C program finds biolang.dll next to it or on PATH.
            env["PATH"] = str(Path(os.environ["BIOLANG_LIBRARY"]).parent) + os.pathsep + env["PATH"]
        start = time.time()
        try:
            done = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, timeout=TIMEOUT)
        except subprocess.TimeoutExpired:
            return "error", f"timed out after {TIMEOUT} s", None
        out = done.stdout.decode("utf-8", "replace").replace("\r\n", "\n")
        if done.returncode != 0:
            # What went wrong is at the top of a Dart or Go trace and at the end of a Python one.
            err = " / ".join(done.stderr.decode("utf-8", "replace").strip().splitlines())
            if len(err) > 600:
                err = err[:300] + " ... " + err[-300:]
            return "error", f"exit {done.returncode}: {err}", out
        return None, f"{time.time() - start:.1f} s", out

    def judge(self, impl: str, name: str, status, note, out, want: str | None, against: str):
        """Compares an output with what it should be: (status, note, diff, largest numeric difference)."""
        if status is not None:
            return status, note, "", None
        # A wrong answer from the engine (listed for bl) is the same wrong answer in every SDK.
        marked = catalogue(name).get("failing") or {}
        failing = marked.get(impl) or (marked.get("bl") if impl in BIOLANG else None)
        if want is None:
            return "skip", "nothing to compare with", "", None
        partial = (catalogue(name).get("partial") or {}).get(impl)
        if partial:
            # Lines this implementation cannot produce (the catalogue says why) are left out of the comparison.
            want = "".join(line for line in want.splitlines(True)
                           if not any(line.startswith(prefix) for prefix in partial["omit"]))
        same, worst, where = compare(want, out)
        if same:
            if failing and not partial:
                return "XPASS", note, "", worst
            if partial:
                # The lines left out may be the very ones the engine gets wrong.
                return "partial", partial["reason"], "", worst
            if worst is None:
                return "ok", note, "", None
            how = f"largest difference {worst:.3g} ({where})" if worst else where
            return "ok~", how, "", worst
        diff = "".join(difflib.unified_diff(want.splitlines(True), out.splitlines(True), against, impl, n=1))
        if failing:
            return "xfail", failing, diff, None
        return "FAIL", "output differs", diff, None


# results.json statuses (the report page on biolang.dev reads these).
STATUS = {"ok": "match", "ok~": "match-within-tolerance", "partial": "match", "XPASS": "match",
          "FAIL": "mismatch", "xfail": "mismatch", "error": "error", "n/a": "not-applicable",
          "missing": "not-run", "skip": "not-run"}


def capture(cmd: list, cwd: Path = ROOT) -> str | None:
    """The first line a command prints, or None."""
    if not cmd[0]:
        return None
    try:
        done = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=120,
                              env=dict(os.environ, DO_NOT_TRACK="1", BIOLANG_NO_UPDATE_CHECK="1"))
    except (OSError, subprocess.TimeoutExpired):
        return None
    text = (done.stdout or done.stderr).strip()
    return text.splitlines()[0].strip() if done.returncode == 0 and text else None


def c_library_version() -> str | None:
    """bl_version() of the C library in BIOLANG_C_DIR/lib, called through ctypes."""
    import ctypes
    folder = Path(os.environ.get("BIOLANG_C_DIR", "-")) / "lib"
    for name in ("biolang.dll", "libbiolang.so", "libbiolang.dylib"):
        if (folder / name).exists():
            try:
                lib = ctypes.CDLL(str(folder / name))
                lib.bl_version.restype = ctypes.c_char_p
                return lib.bl_version().decode()
            except OSError:
                return None
    return None


def versions() -> dict:
    """The versions of everything the run used, found as well as can be without network access."""
    py, pyref = tool("PYTHON", "python"), tool("PYTHON_REF", "python")
    rs, rsref = tool("RSCRIPT", "Rscript"), tool("RSCRIPT_REF", "Rscript")
    def from_file(path: Path, pattern: str):
        try:
            m = re.search(pattern, path.read_text(encoding="utf-8"), re.M)
            return m.group(1) if m else None
        except OSError:
            return None
    bl = capture([tool("BL", "bl"), "--version"])
    m = re.search(r"\d+\.\d+\.\d+\S*", bl or "")
    machine = {"amd64": "x64", "x86_64": "x64", "arm64": "arm64", "aarch64": "arm64"}.get(
        platform.machine().lower(), platform.machine())
    system = platform.system()
    if system == "Windows":
        build = int(platform.version().split(".")[-1]) if platform.version().split(".")[-1].isdigit() else 0
        os_name = f"Windows {'11' if build >= 22000 else platform.release()} {machine}"
    elif system == "Darwin":
        os_name = f"macOS {platform.mac_ver()[0]} {machine}"
    else:
        os_name = f"{system} {platform.release()} {machine}"
    return {
        "bl": m.group(0) if m else bl,
        "sdks": {
            "python": capture([py, "-c", "import biolang; print(biolang.__version__)"]),
            "r": capture([rs, "-e", "cat(as.character(packageVersion('biolang')))"]),
            "javascript": from_file(ROOT / "javascript" / "node_modules" / "biolang" / "package.json",
                                    r'"version"\s*:\s*"([^"]+)"'),
            "dotnet": from_file(ROOT / "dotnet" / "BioLangSamples.csproj",
                                r'Include="BioLang"\s+Version="([^"]+)"'),
            "go": from_file(ROOT / "go" / "go.mod", r"github.com/oriclabs/biolang/sdk/go\s+v(\S+)"),
            "dart": from_file(ROOT / "dart" / "pubspec.lock", r'^  biolang:\n(?:    .*\n)*?    version: "([^"]+)"')
                    or from_file(ROOT / "dart" / "pubspec.yaml", r"^\s*biolang:\s*\^?(\S+)"),
            "c": c_library_version(),
        },
        "references": {
            "Biopython": capture([pyref, "-c", "import Bio; print(Bio.__version__)"]),
            "Bioconductor": capture([rsref, "-e", "cat(as.character(BiocManager::version()))"]),
            "Biostrings": capture([rsref, "-e", "cat(as.character(packageVersion('Biostrings')))"]),
            "Python": capture([pyref, "-c", "import platform; print(platform.python_version())"]),
            "R": capture([rsref, "-e", "cat(paste(R.version$major, R.version$minor, sep='.'))"]),
        },
        "os": os_name,
    }


def page_name(name: str) -> str:
    """The sample's name on the report page: formats/fastq -> fastq, kmers_motifs -> kmers-motifs."""
    return name.split("/")[1].replace("_", "-")


def write_results(results: dict) -> None:
    """results/results.json, read by the report page on biolang.dev. The schema is in README.md."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from update_readme import coverage_data
    samples_out = []
    for name, res in results.items():
        meta = catalogue(name)
        refs = res["refs"]
        impls = {}
        for impl in BIOLANG:
            if impl not in res["results"]:
                impls[impl] = {"status": "not-run"}
                continue
            status, note, worst = res["results"][impl]
            entry = {"status": STATUS.get(status, status)}
            if status == "ok~" and worst:
                entry["max_diff"] = f"{worst:.3g}"
            if status in ("n/a", "error"):
                entry["reason"] = note
            if status == "partial":
                entry["reason"] = "partly not applicable: " + note
            if status == "xfail":
                entry["finding"] = f"catalogue/{name}.json"
            impls[impl] = entry
        samples_out.append({
            "area": name.split("/")[0],
            "name": page_name(name),
            "path": f"catalogue/{name}.json",
            "note": meta.get("title", ""),
            "reference": {2: "both", 0: "none"}.get(len(refs), refs[0] if refs else "none"),
            "references_agree": {"yes": True, "**no**": False}.get(res["reference"]),
            "results": impls,
        })
    cov = coverage_data()
    data = {
        "run_date": time.strftime("%Y-%m-%d"),
        "versions": versions(),
        "samples": samples_out,
        "coverage": [{"category": c["category"], "samples": [page_name(s) for s in c["samples"]]}
                     for c in cov["categories"]],
    }
    (ROOT / "results").mkdir(exist_ok=True)
    (ROOT / "results" / "results.json").write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n",
                                                   encoding="utf-8", newline="\n")
    print("wrote results/results.json")


LABEL = {"ok": "match", "ok~": "match within tolerance", "partial": "match (partly n/a)", "FAIL": "MISMATCH", "xfail": "known mismatch", "XPASS": "match (marked failing)",
         "n/a": "n/a", "missing": "missing", "skip": "skipped", "error": "ERROR"}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--impl", default=",".join(IMPLS))
    parser.add_argument("--sample", default="")
    parser.add_argument("--write-expected", action="store_true",
                        help="write expected/ from the references (only where they agree)")
    parser.add_argument("-v", "--verbose", action="store_true")
    parser.add_argument("--internet", action="store_true",
                        help="also the samples that ask public databases; one named with --sample always runs")
    args = parser.parse_args()
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")
    impls = [i for i in IMPLS if i in args.impl.split(",")]
    names = [n for n in samples() if n.startswith(args.sample)]
    if not args.internet:
        # Their answers change when a database does, and a database can be away.
        names = [n for n in names if n == args.sample or not catalogue(n).get("internet")]
    runner = Runner()

    if args.write_expected:
        bad = 0
        for name in names:
            refs = references(catalogue(name))
            if not refs:
                print(f"{name}: no external reference, no expected file")
                continue
            outs = {}
            for impl in refs:
                status, note, out = runner.execute(impl, name)
                if status is not None:
                    print(f"{name}: {impl} did not run ({status}: {note})")
                outs[impl] = out if status is None else None
            got = [o for o in outs.values() if o is not None]
            if len(got) != len(refs):
                bad += 1
                continue
            if len(got) > 1 and not compare(got[0], got[1])[0]:
                bad += 1
                diff = "".join(difflib.unified_diff(got[0].splitlines(True), got[1].splitlines(True),
                                                    refs[0], refs[1], n=1))
                print(f"{name}: the references disagree; expected/ not written\n    " + diff.replace("\n", "\n    "))
                continue
            path = ROOT / "expected" / f"{name}.txt"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(got[0], encoding="utf-8", newline="\n")
            print(f"{name}: written from {' and '.join(refs)}")
        return 1 if bad else 0

    OUT.mkdir(exist_ok=True)  # some samples write their files here
    results: dict[str, dict] = {}
    for name in names:
        meta = catalogue(name)
        refs = references(meta)
        path = ROOT / "expected" / f"{name}.txt"
        want = path.read_text(encoding="utf-8").replace("\r\n", "\n") if path.exists() else None
        row: dict[str, list] = {}
        ran = {}
        for impl in impls:
            if impl in REFS and impl not in refs:
                row[impl] = ["n/a", "not a reference for this sample"]
                continue
            ran[impl] = runner.execute(impl, name)
        if refs:
            against = "expected (" + " and ".join(refs) + ")"
        else:
            # No external reference: compare the BioLang implementations with each other,
            # taking the output most of them print (bl's when there is a tie).
            outs = [ran[i][2] for i in BIOLANG if i in ran and ran[i][0] is None]
            want = max(outs, key=lambda o: (sum(compare(o, p)[0] for p in outs),
                                             o == ran.get("bl", (0, 0, None))[2])) if outs else None
            against = "the other BioLang implementations"
        for impl, (status, note, out) in ran.items():
            status, note, diff, worst = runner.judge(impl, name, status, note, out, want, against)
            row[impl] = [status, note, worst]
            print(f"{status:7} {impl:12} {name}  {note}".rstrip(), flush=True)
            if args.verbose and diff:
                print("    " + diff.replace("\n", "\n    "))
        if not refs:
            agree = "no external reference"
        elif len(refs) == 1:
            agree = f"{refs[0]} only"
        elif all(i in row for i in refs):
            agree = "yes" if all(row[i][0] in ("ok", "ok~") for i in refs) else "**no**"
        else:
            agree = "not run"
        results[name] = {"reference": agree, "refs": refs, "results": row}

    shown = [i for i in BIOLANG if i in impls]
    lines = ["| sample | Biopython and Bioconductor agree | " + " | ".join(shown) + " |",
             "|---|---|" + "---|" * len(shown)]
    for name, res in results.items():
        row = res["results"]
        cells = []
        for i in shown:
            s = row[i][0]
            cells.append(f"**{LABEL[s]}**" if s in ("FAIL", "XPASS", "error") else LABEL.get(s, s))
        lines.append(f"| {name} | {res['reference']} | " + " | ".join(cells) + " |")
    totals = {i: sum(1 for r in results.values() if r["results"][i][0] in ("ok", "ok~", "partial")) for i in shown}
    lines.append(f"| **matches** ({len(results)} samples) | " +
                 str(sum(1 for r in results.values() if r["reference"] == "yes")) + " agree | " +
                 " | ".join(str(totals[i]) for i in shown) + " |")
    (OUT / "run-all.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    (OUT / "run-all.json").write_text(json.dumps(results, indent=1), encoding="utf-8")
    print()
    print("\n".join(lines))
    if not args.sample and set(impls) == set(IMPLS):
        write_results(results)
    bad = [(n, i) for n, r in results.items() for i, (s, *_) in r["results"].items() if s in ("FAIL", "XPASS", "error")]
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
