# BioLang on a phone

Two apps that run the samples of this repository on Android (and, for .NET
MAUI, on Windows) and check each output against the same
`expected/<area>/<sample>.txt` the desktop run checks:

- [flutter/](flutter/README.md): a Flutter app on the Dart SDK;
- [maui/](maui/README.md): a .NET MAUI app on the .NET SDK.

Both have the same screen: a device check (engine version, ABI, the time a
1,000,000-element list and a 100,000-row table take to go into a session and
back, and whether a running eval can be interrupted), a "Run all" button and
the list of samples, each marked pass, pass within rounding, known mismatch,
mismatch, error or n/a, with the time it took. Tap a sample for its output
and the expected output.

## What is bundled

The 25 samples that have an expected output (all but core/provenance, which
only BioLang can do and so has none), their inputs from `data/` (3.4 MB, most
of it `many_reads.fastq` for core/streams) and their expected outputs. Each
sample is the desktop Dart or .NET sample, ported by
`tools/port_samples.py`: the code is unchanged (the same builtins, called the
same way, through the generated per-builtin methods), except that it returns
what it printed instead of printing it. Files the samples read are copied
from the app's assets to its cache folder first, and `repo('data/...')`
/ `Repo("data", ...)` point there.

The comparison is the one `tools/run_samples.py` makes, written again in
Dart (`flutter/lib/compare.dart`) and C# (`maui/Samples/Comparer.cs`): line
by line, the text must be the same and numbers may differ within rounding.

The catalogue lists one known mismatch for the Dart and .NET SDKs:
visualization/plots, where `layered_plot` prints "unknown option" warnings
for its own options. On the desktop the warnings land in the output; in the
apps they go to the process's standard error, not into the text a sample
prints, so the sample matches and the app notes that the catalogue lists
it as failing. A sample whose output still differs from a known bug is
reported as "known mismatch", not as a failure. The five bugs listed
before (formats/fastq, formats/vcf, formats/sam, core/utilities,
core/text_files) are fixed in the engine pull requests, and those samples
match.

## Preparing

From the repository root, with a BioLang checkout at `../biolang`:

```sh
python mobile/tools/port_samples.py               # ports the samples, copies data and expected outputs into both apps
mobile/tools/build-android-libs.sh ../biolang     # libbiolang.so for x86_64 and arm64-v8a
```

`build-android-libs.sh` builds the engine's C library (crates/bl-ffi) for
Android with the NDK, as the BioLang release workflow does, into
`mobile/native/android/<abi>/libbiolang.so`. It needs Rust with the Android
targets (`rustup target add aarch64-linux-android x86_64-linux-android`) and
an NDK. A release build takes 11 to 17 minutes per ABI on a desktop
(CARGO_BUILD_JOBS=4); set CARGO_TARGET_DIR to a folder of its own, so that
no build of another branch shares it.

Then see each app's README.

## Results

2026-12-11. Engine: BioLang 1.9.0 from the branch engine-fixes (e5a40969),
built here for each ABI; SDKs: the Dart and .NET SDKs from the branch
sdk-fixes (6c25581f). Android: the emulator `biolang_sdk_test`, Android 14
(API 34, Google APIs x86_64 image, 2 GB), which also runs arm64-v8a code by
translation; Windows: Windows 11 x64 (build 26300), Dell XPS 8950. The
machine was compiling Rust for other work at the same time, so the times on
the emulator vary by a factor of two or so from run to run.

All 25 samples match on every platform and build: 25 pass (none only within
rounding), no mismatches, no errors.

Time each sample took in the app (its run function, on a background isolate
or worker thread):

| sample | Flutter debug | Flutter profile | MAUI Android debug | MAUI Android release | MAUI Android release, arm64 (translated) | MAUI Windows debug | MAUI Windows release |
|---|---|---|---|---|---|---|---|
| sequences/basics | 375 ms | 199 ms | 23 ms | 190 ms | 418 ms | 8 ms | 10 ms |
| sequences/translation | 182 ms | 7 ms | 19 ms | 70 ms | 149 ms | 10 ms | 11 ms |
| sequences/kmers_motifs | 204 ms | 127 ms | 119 ms | 122 ms | 299 ms | 13 ms | 25 ms |
| sequences/protein | 50 ms | 59 ms | 17 ms | 48 ms | 68 ms | 5 ms | 7 ms |
| sequences/alignment | 49 ms | 77 ms | 22 ms | 21 ms | 56 ms | 4 ms | 6 ms |
| formats/fasta | 107 ms | 59 ms | 119 ms | 191 ms | 310 ms | 29 ms | 29 ms |
| formats/fastq | 241 ms | 90 ms | 516 ms | 422 ms | 517 ms | 45 ms | 49 ms |
| formats/vcf | 35 ms | 44 ms | 96 ms | 36 ms | 79 ms | 7 ms | 11 ms |
| formats/intervals | 40 ms | 40 ms | 133 ms | 102 ms | 189 ms | 13 ms | 13 ms |
| formats/sam | 24 ms | 76 ms | 50 ms | 176 ms | 371 ms | 12 ms | 13 ms |
| tables/verbs | 24 ms | 48 ms | 31 ms | 24 ms | 114 ms | 6 ms | 6 ms |
| tables/joins_pivot_missing | 66 ms | 22 ms | 61 ms | 77 ms | 198 ms | 9 ms | 10 ms |
| stats/descriptive | 30 ms | 9 ms | 38 ms | 52 ms | 95 ms | 5 ms | 7 ms |
| stats/correlation_regression | 14 ms | 16 ms | 33 ms | 59 ms | 170 ms | 5 ms | 7 ms |
| stats/tests | 33 ms | 68 ms | 68 ms | 74 ms | 165 ms | 10 ms | 14 ms |
| stats/multivariate | 32 ms | 42 ms | 89 ms | 276 ms | 534 ms | 25 ms | 22 ms |
| workflows/diff_expr | 15 ms | 35 ms | 82 ms | 86 ms | 171 ms | 10 ms | 10 ms |
| workflows/variant_annotation | 32 ms | 67 ms | 81 ms | 30 ms | 123 ms | 10 ms | 12 ms |
| workflows/enrichment | 8 ms | 8 ms | 19 ms | 60 ms | 76 ms | 6 ms | 7 ms |
| visualization/plots | 87 ms | 47 ms | 176 ms | 144 ms | 412 ms | 81 ms | 38 ms |
| core/errors_sessions | 99 ms | 47 ms | 19 ms | 22 ms | 72 ms | 8 ms | 8 ms |
| core/streams | 401 ms | 656 ms | 392 ms | 451 ms | 1577 ms | 305 ms | 308 ms |
| core/utilities | 68 ms | 12 ms | 105 ms | 164 ms | 341 ms | 17 ms | 18 ms |
| core/text_files | 98 ms | 8 ms | 90 ms | 97 ms | 230 ms | 26 ms | 30 ms |
| singlecell/qc_normalize | 144 ms | 34 ms | 212 ms | 124 ms | 400 ms | 27 ms | 31 ms |
| **all 25** | **2.5 s** | **1.9 s** | **2.6 s** | **3.1 s** | **7.1 s** | **0.7 s** | **0.7 s** |

The device check (total, then the part spent sending the value into the
session and getting it back):

| | Flutter debug | Flutter profile | MAUI Android debug | MAUI Android release | MAUI arm64 (translated) | MAUI Windows release |
|---|---|---|---|---|---|---|
| 1,000,000-element list | 2.8 s (set 2.1, get 0.8) | 1.8 s (set 1.2, get 0.6) | 11.7 s (set 9.9, get 1.8) | 3.0 s (set 2.5, get 0.5) | 7.7 s (set 5.9, get 1.8) | 1.1 s (set 0.8, get 0.3) |
| 100,000-row table (4 columns) | 1.1 s (set 0.6, get 0.5) | 1.0 s (set 0.5, get 0.5) | 3.1 s (set 2.1, get 1.0) | 1.0 s (set 0.7, get 0.3) | 3.3 s (set 2.5, get 0.8) | 0.6 s (set 0.5, get 0.2) |
| an endless loop interrupted | stopped in 28 ms | stopped in 18 ms | 9 ms (EvalAsync cancel), 2 ms (Interrupt) | 25 ms, 12 ms | 65 ms, 5 ms | 2 ms, 0.4 ms |

Every interrupted session gave "Interrupted" and was still usable. The
engine reports version 1.9.0 and C interface 1 everywhere.

With the engine from the branch sdk-fixes (6c25581f, before the engine
fixes) the same runs gave 20 pass and 5 known mismatches, exactly the five
bugs the catalogue describes (`trim_quality` keeps 4 bases, a missing QUAL
read as 0, the SAM-to-BED interval one base off, `coord_convert` ignoring
`pos`, `write_lines` without the final newline).
