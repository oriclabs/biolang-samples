"""Runs the benchmark with bl, every BioLang SDK, Biopython and Bioconductor.

    python benchmark/run.py [--repeats 10] [--only bl,python,...] [--out results/benchmark]

Each implementation does the same jobs on the same files in one process, each
job twice without counting it and then as often as --repeats says, and prints
the answer with the times. Reading the input file is part of a job for all of
them; starting the program is not. An answer that
differs from the others stops the run: times of different work cannot be
compared.

The tools are found as tools/run_samples.py finds them: BL, PYTHON,
PYTHON_REF, RSCRIPT, RSCRIPT_REF, R_LIBS, BIOLANG_LIBRARY, BIOLANG_C_DIR and
BIOLANG_NUGET_SOURCE. The SDKs must be installed (see .github/workflows).
"""
import argparse
import json
import os
import platform
import shutil
import statistics
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
DATA = HERE / "data"
EXE = ".exe" if os.name == "nt" else ""

JOBS = {
    "reverse_complement": "Reverse complement, 1 Mb",
    "gc_content": "GC content, 1 Mb",
    "translate": "Translation, 1 Mb",
    "edit_distance": "Edit distance, 2 kb and 2 kb",
    "fasta": "Read FASTA, 1,000 reads",
    "fastq": "Read FASTQ, 40,000 reads",
    "kmers": "Count 8-mers, 1 Mb",
    "intervals": "Merge intervals, 100,000",
    "viterbi": "Viterbi path, 100,000 symbols",
    "suffix_array": "Suffix array, 200 kb",
    "reversal_distance": "Reversal distance, three of length 10",
    "small_calls": "10,000 small calls",
    "numbers": "Mean of 1,000,000 numbers handed over",
}
NAMES = {"bl": "bl", "python": "Python", "r": "R", "javascript": "JavaScript", "dotnet": ".NET", "go": "Go",
         "dart": "Dart", "c": "C", "biopython": "Biopython and others", "bioconductor": "Bioconductor and R"}


def tool(variable: str, *names: str) -> str:
    if os.environ.get(variable):
        return os.environ[variable]
    for name in names:
        if found := shutil.which(name):
            # On Windows `which` may say dart.EXE, and Dart then starts itself as dart.EXE.exe.
            return found[:-4] + ".exe" if found.endswith(".EXE") else found
    raise FileNotFoundError(f"{names[0]} is not here; name it with {variable}")


def build(command: list, **options) -> None:
    done = subprocess.run([str(c) for c in command], capture_output=True, text=True, encoding="utf-8",
                          errors="replace", **options)
    if done.returncode:
        raise RuntimeError(f"{command[0]} failed:\n{(done.stdout + done.stderr)[-3000:]}")


def command(name: str) -> list:
    """What runs an implementation, built first where that is needed."""
    work = HERE / name
    if name == "bl":
        return [tool("BL", "bl"), "run", work / "bench.bl"]
    if name == "python":
        return [tool("PYTHON", "python3", "python"), work / "bench.py"]
    if name == "biopython":
        return [tool("PYTHON_REF", "python3", "python"), work / "bench.py"]
    if name == "r":
        return [tool("RSCRIPT", "Rscript"), work / "bench.R"]
    if name == "bioconductor":
        return [tool("RSCRIPT_REF", "Rscript"), work / "bench.R"]
    if name == "javascript":
        return [tool("NODE", "node"), work / "bench.mjs"]
    if name == "dotnet":
        # As tools/run_samples.py: a package that is not on nuget.org yet.
        source = os.environ.get("BIOLANG_NUGET_SOURCE")
        config = [f"-p:RestoreAdditionalProjectSources={source}"] if source else []
        dotnet = tool("DOTNET", "dotnet")
        build([dotnet, "build", work, "-c", "Release", "-o", work / "bin" / "bench", *config])
        return [dotnet, work / "bin" / "bench" / "Benchmark.dll"]
    if name == "go":
        (work / "bin").mkdir(exist_ok=True)
        program = work / "bin" / f"bench{EXE}"
        # With a go.work beside it, for the module from its sources, Go refuses -mod=mod.
        mod = [] if (work / "go.work").exists() else ["-mod=mod"]
        build([tool("GO", "go"), "build", *mod, "-o", program, "."], cwd=work)
        return [program]
    if name == "dart":
        dart = tool("DART", "dart")
        build([dart, "pub", "get"], cwd=work)
        build([dart, "build", "cli", "-t", "bin/bench.dart", "-o", "build"], cwd=work)
        return [next((work / "build").rglob(f"bin/bench{EXE}"))]
    if name == "c":
        cmake = tool("CMAKE", "cmake")
        build([cmake, "-S", work, "-B", work / "build", "-DCMAKE_BUILD_TYPE=Release"])
        build([cmake, "--build", work / "build", "--config", "Release"])
        library = Path(os.environ["BIOLANG_LIBRARY"])
        shutil.copy(library, work / "build" / library.name)
        return [work / "build" / f"bench{EXE}"]
    raise ValueError(name)


def run(name: str, repeats: int) -> dict:
    program = [str(part) for part in command(name)]
    env = dict(os.environ, BENCH_DATA=DATA.as_posix(), BENCH_REPEATS=str(repeats), DO_NOT_TRACK="1",
               BIOLANG_NO_UPDATE_CHECK="1", PYTHONUTF8="1")
    started = time.perf_counter()
    done = subprocess.run([*program, DATA.as_posix(), str(repeats)] if name != "bl" else program, env=env,
                          capture_output=True, text=True, encoding="utf-8", errors="replace")
    if done.returncode:
        raise RuntimeError((done.stdout[-500:] + done.stderr[-3000:]).strip())
    jobs = {}
    for line in done.stdout.splitlines():
        fields = line.split("\t")
        if fields[0] in JOBS and len(fields) >= 3:
            times = [float(t) for t in fields[2].split()]
            middle = statistics.median(times)
            jobs[fields[0]] = {"answer": fields[1].strip(), "median_ms": middle,
                               "mad_ms": statistics.median(abs(t - middle) for t in times),
                               "with": fields[3].strip() if len(fields) > 3 else "BioLang"}
    return {"jobs": jobs, "seconds": round(time.perf_counter() - started, 1)}


def version(command: list) -> str:
    try:
        done = subprocess.run([str(c) for c in command], capture_output=True, text=True, timeout=120,
                              env=dict(os.environ, DO_NOT_TRACK="1", BIOLANG_NO_UPDATE_CHECK="1"))
        return (done.stdout or done.stderr).strip().splitlines()[-1]
    except (OSError, IndexError, subprocess.SubprocessError):
        return "?"


def processor() -> str:
    if Path("/proc/cpuinfo").exists():
        for line in open("/proc/cpuinfo"):
            if line.startswith("model name"):
                return line.split(":", 1)[1].strip()
    return os.environ.get("PROCESSOR_IDENTIFIER") or platform.processor()


def shown(ms: float) -> str:
    return f"{ms:.1f}" if ms < 100 else f"{ms:,.0f}"


def table(results: dict) -> str:
    names = list(results)
    lines = ["| ms, median | " + " | ".join(NAMES[n] for n in names) + " |", "|---|" + "---:|" * len(names)]
    for job, title in JOBS.items():
        cells = [results[n]["jobs"].get(job) for n in names]
        lines.append(f"| {title} | " + " | ".join(shown(c["median_ms"]) if c else "-" for c in cells) + " |")
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--repeats", type=int, default=10)
    parser.add_argument("--only", default=",".join(NAMES))
    parser.add_argument("--out", type=Path, default=HERE / "out" / "benchmark")
    options = parser.parse_args()
    build([sys.executable, HERE / "make_data.py"])

    results, problems = {}, []
    for name in options.only.split(","):
        print(f"{NAMES[name]} ...", flush=True)
        try:
            results[name] = run(name, options.repeats)
            print(f"  {results[name]['seconds']} s", flush=True)
        except Exception as error:  # the others are still worth having
            problems.append(f"{NAMES[name]}: {error}")
            print(f"  failed: {error}", flush=True)

    for job in JOBS:
        answers = {n: r["jobs"][job]["answer"] for n, r in results.items() if job in r["jobs"]}
        if len(set(answers.values())) > 1:
            problems.append(f"{job}: the answers differ: {answers}")
        for name in results:
            if job not in results[name]["jobs"] and name != "bioconductor":
                problems.append(f"{NAMES[name]} has no result for {job}")

    about = {
        "machine": f"{platform.system()} {platform.release()} ({platform.machine()})", "processor": processor(),
        "cores": os.cpu_count(), "repeats": options.repeats, "date": time.strftime("%Y-%m-%d"),
        "bl": version([os.environ.get("BL", "bl"), "--version"]),
        "python": platform.python_version(),
        "biopython": version([os.environ.get("PYTHON_REF", sys.executable), "-c", "import Bio; print(Bio.__version__)"]),
        "r": version([os.environ.get("RSCRIPT_REF", "Rscript"), "-e", "cat(as.character(getRversion()))"]),
        "biostrings": version([os.environ.get("RSCRIPT_REF", "Rscript"), "-e",
                               "cat(as.character(packageVersion('Biostrings')))"]),
    }
    options.out.parent.mkdir(parents=True, exist_ok=True)
    options.out.with_suffix(".json").write_text(
        json.dumps({"about": about, "jobs": JOBS, "names": NAMES, "results": results, "problems": problems}, indent=1) + "\n",
        encoding="utf-8")
    text = "\n".join(f"- {key}: {value}" for key, value in about.items()) + "\n\n" + table(results)
    if problems:
        text += "\nProblems:\n" + "\n".join(f"- {p}" for p in problems) + "\n"
    options.out.with_suffix(".md").write_text(text, encoding="utf-8")
    print("\n" + text)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
