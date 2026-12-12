# Stress tests for the BioLang SDKs

These are not samples. They push each SDK on purpose, to find values that convert
badly, sizes that get slow or fail, and session states that break. Results from the
last run are in [RESULTS.md](RESULTS.md). The raw reports are in `reports/`.
The builtins reports (about 2.5 MB per SDK) and `builtins/cases.jsonl` are not
committed. Regenerate them with the commands below.

Each SDK has a driver in its own folder (`python/stress.py`, `r/stress.R`,
`javascript/stress.mjs`, `dotnet/`, `go/`, `dart/`, `c/`). All drivers take the same
command line and write the same JSON, so `compare.py` can put them side by side.

## Areas

| area | what it does |
|---|---|
| `roundtrip` | Sends each kind of host value into BioLang and back by every route: set then get a variable, a call of `fn id(x) { x }`, and evaluating the BioLang literal. Covers integer limits (0, -1, 2^31, 2^53+1, 2^63-1, minimum int64, 2^64), floats (0.1, -0.0, 1e308, 5e-324, NaN, infinities), strings (empty, accents, emoji, combining marks, NUL, 1 MB), booleans, null, lists, maps with unusual keys, sets, DNA/RNA/protein, tables (mixed types, missing values in each column type, no rows, one column, non-ASCII column names) and each language's own types (numpy and pandas types; R factors, NA kinds, named vectors, dates; JavaScript BigInt, undefined, typed arrays; .NET decimal, long, DateTime; Go int64, uint64, byte slices, nil slices). Each result is `exact`, `changed` or `error`. |
| `large` | Moves big values each way and times the transfer alone: tables of 10k, 100k and 1M rows by 5 columns (with missing values), lists of 1M and 10M floats, DNA of 1M, 10M and 100M bases, 100k calls of a small builtin, and a 100k-row table sent in and out 50 times while memory is sampled (a leak check). `run_stress.py` measures the peak memory of the process from outside. |
| `builtins` | Runs every builtin listed by `bl metadata` (its example where it has one, otherwise a call with arguments chosen from the parameter names) through the SDK, and through `bl run` as the reference. Each case runs in a fresh session with a time limit. Builtins that need the network, an external program or a terminal are skipped, with the reason. |
| `lifecycle` | Two sessions at once, one session used from two threads, closing twice, use after close, stopping a long evaluation (a loop and a long builtin), deep recursion, opening and closing 500 sessions, and 200 sessions dropped without closing. |

`timings/` is something else: it times SDK methods against BioLang code for the
tables in the README at the root ("SDK methods or BioLang code?"), with a
released build. How to run each is in the file itself.

## Running

The drivers use the SDKs installed for the samples (see the language folders at the
repository root). `run_stress.py` needs `psutil`.

```
python stress/builtins/gen_cases.py                # writes builtins/cases.jsonl from metadata.json
python stress/builtins/run_bl.py --bl path/to/bl   # the bl run reference: reports/bl-builtins.json
python stress/run_stress.py --sdk python --area all
python stress/run_stress.py --sdk r --area roundtrip,lifecycle
python stress/run_stress.py --sdk go --area large --max-size 1000000
python stress/compare.py                           # writes RESULTS.md
```

`--sdk` is one of python, r, javascript, dotnet, go, dart, c. `--area` is `all` or a
comma-separated list. `--timeout` is the per-builtin limit in seconds (default 20).
The .NET, Go and C drivers are built first; the tools are found from the same
environment variables as `tools/run_samples.py` (`PYTHON`, `RSCRIPT`, `NODE`, `DART`,
`BIOLANG_LIBRARY`, `BIOLANG_C_DIR` and so on).

`builtins/metadata.json` is the output of `bl metadata` for the version tested, and
`builtins/wasm-builtins.json` is the list of builtins in the WebAssembly build used by
the JavaScript package; refresh both when testing a new version.
`metadata.json` is newer than the results in `RESULTS.md`: it lists the 1313 builtins of
1.9.0, the results cover the 1265 there were when the harness ran.

## Limits and safety

- Only one SDK process runs at a time.
- Before each large-data step, `run_stress.py` waits until there is at least
  `STRESS_MIN_FREE_MB` (default 4000) of free memory, and skips the step if there
  is not. A step whose process grows past `STRESS_CAP_MB` (default 1600) is stopped
  and recorded as over the cap. When a size fails, the larger sizes of that test
  are not tried.
- In the builtins area a case that makes no progress for the time limit plus 30
  seconds is killed and recorded as a hang; the driver restarts after it.
- Builtins run in a scratch folder under `out/stress/`, so file-writing builtins do
  not touch the repository.

## How a timeout is applied

| SDK | how a long evaluation is stopped |
|---|---|
| Python | `Session.interrupt()` from a timer thread |
| R | `setTimeLimit(elapsed = ...)`, which the package turns into an interrupt |
| JavaScript | no interrupt exists; the case is run and `run_stress.py` kills the process if it stalls |
| .NET, Go, Dart, C | the SDK's interrupt (or cancellation) from another thread |

## Comparing with `bl run`

A builtin result counts as the same when the value's `str()` and the printed output
match `bl run`, after ignoring the name of the scratch folder and floats that agree to
twelve significant digits (the last digit of a float can differ between the debug and
release builds). Builtins whose output changes from one `bl run` to the next (random
numbers, clocks, temporary file names) are found by running the reference twice
(`compare.py --bl-second`), and are left out.

## The last run

The run in `RESULTS.md` used BioLang 1.9.0 release builds:

- Python: the wheel.
- R: the Windows binary package.
- JavaScript: the npm package (WebAssembly).
- .NET: the NuGet package.
- Go, Dart and C: the `biolang-c-windows-x64` library.

The `bl run` reference used a debug build of `bl` 1.9.0.

The machine ran Windows 11 x64. Each step was limited to 1.6 GB.
