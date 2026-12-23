# BioLang on a phone

Three apps that run the samples of this repository on Android and iOS (and,
for .NET MAUI, on Windows) and check each output against the same
`expected/<area>/<sample>.txt` the desktop run checks:

- [flutter/](flutter/README.md): a Flutter app on the Dart SDK;
- [maui/](maui/README.md): a .NET MAUI app on the .NET SDK;
- [react-native/](react-native/README.md): a React Native app on the npm
  package `@biolang/react-native`.

All have the same screen: a device check (engine version, ABI, the time a
1,000,000-element list and a 100,000-row table take to go into a session and
back, and whether a running eval can be interrupted), a "Run all" button and
the list of samples, each marked pass, pass within rounding, known mismatch,
mismatch, error or n/a, with the time it took. Tap a sample for its output
and the expected output, and, for the two that draw (visualization/plots and
visualization/steroid_plots), the pictures it drew: a histogram, box plots, a
scatter plot with its line, heatmaps and a volcano plot. `PICTURES` in
`tools/port_samples.py` lists each one's files, checked against the code that
saves them.

## What is bundled

34 of the 50 samples, from every area (sequences, formats, tables,
statistics, workflows, plots, single cells and the core of the language), their
inputs from `data/` (3.7 MB with the expected outputs, most of it `many_reads.fastq` for core/streams)
and their expected outputs. Left out are core/provenance, formats/big_fastq,
formats/databases, formats/fastq_qc, formats/patient_variants, tables/gene_table,
sequences/apes, sequences/haemoglobin, stats/trial, the four stats/nist_ samples, workflows/airway,
workflows/pathways and workflows/steroid_genes, for the reason each one's
catalogue entry gives under `phone`: each but core/provenance and
formats/databases (no internet on a phone) has a bundled sample that takes the
same steps.
core/biolang_code has no reference outside BioLang, so its expected output is
what the desktop versions all print (`tools/expected/`). Each
sample is the desktop Dart, .NET or JavaScript sample, ported by
`tools/port_samples.py`: the code is unchanged (the same builtins, called the
same way, through the generated per-builtin methods), except that it returns
what it printed instead of printing it. Files the samples read are copied
from the app's assets to its cache folder first, and `repo('data/...')`
/ `Repo("data", ...)` point there.

The JavaScript samples are written for the WebAssembly build, which has no
files and no functions such as `enrich`. The React Native package runs the
native engine, so `tools/react_native_changes.py` lists, sample by sample,
what is written differently there.

The comparison is the one `tools/run_samples.py` makes, written again in
Dart (`flutter/lib/compare.dart`), C# (`maui/Samples/Comparer.cs`) and
TypeScript (`react-native/src/compare.ts`): line by line, the text must be the
same and numbers may differ within rounding. That is for the app's own screen.
A run that is checked by a script or in CI is judged by `run_samples.py`'s own
comparison (see below).

The catalogue lists no known mismatches now. The last one,
visualization/plots, where `layered_plot` printed "unknown option" warnings
for its own options, is fixed in the engine pull request, as are the five
before it (formats/fastq, formats/vcf, formats/sam, core/utilities,
core/text_files). If a sample is ever listed as a known BioLang bug again,
a run whose output still differs is reported as "known mismatch", not as a
failure.

## Preparing

From the repository root, with a BioLang checkout at `../biolang`:

```sh
python mobile/tools/port_samples.py               # ports the samples, copies data and expected outputs into the apps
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

## Running all samples without a hand on the phone

Each app can run everything by itself: MAUI and React Native when started with
an auto-run argument, Flutter in its integration test (see each README). It
writes the output and time of each sample and the device check as JSON, then
shows, one after another, the list and one sample of each area (`TOUR` in
`tools/port_samples.py`: formats/fasta, sequences/translation,
tables/joins_pivot_missing, stats/descriptive, the pictures of
visualization/plots and visualization/steroid_plots, workflows/graphs and
workflows/enrichment), and leaves the result of workflows/diff_expr on the
screen. It names each screen as it shows it, in the log and in `screen.txt`
beside its results; `.github/scripts/screens.sh` takes a picture of each and
writes its name to `taken.txt` in the same folder, and only then does the app
show the next (a picture can take over ten seconds on the iOS simulator).
`tools/check_results.py` compares the outputs with the expected ones, with the
comparison of `tools/run_samples.py`, and writes `results.json` in the form of
[results/results.json](../results/results.json), plus the system, the device
or simulator, the SDK version, the date and the link of the run:

```sh
python mobile/tools/check_results.py biolang-results.json --app maui \
  --sdk-version 1.9.0 --system "Android 14" --device "Pixel 6" --out results.json
```

On Android, with an emulator running, one script installs an app, runs it,
fetches the JSON and takes the picture:

```sh
.github/scripts/android-autorun.sh app.apk dev.biolang.mauisamples \
  dev.biolang.mauisamples.MainActivity BioLangSamples "RESULT done" out/maui
```

## On simulators and emulators, in CI

`.github/workflows/mobile-ios.yml` ("Mobile apps") builds the three apps, runs
every sample in each on an iOS simulator and an Android emulator, and fails
unless all of them pass. Each job keeps `results.json`, `screen.png` (the
diff_expr result) and `screen-<name>.png` for each screen of the tour
(samples, formats, sequences, tables, stats, plots, steroid, graphs,
enrichment, result) as the artifact `phone-<app>-<system>`; a picture never
decides whether a run passed. It is started by hand, and each run says which BioLang it tests:

```sh
# the latest release, from pub.dev, nuget.org and npm
gh workflow run mobile-ios.yml
# one version
gh workflow run mobile-ios.yml -f biolang_version=1.9.0
# before a release: the packages an "SDK builds" run of oriclabs/biolang made
gh workflow run mobile-ios.yml -f biolang_run_id=<run id>
# one app only: flutter, maui or react-native
gh workflow run mobile-ios.yml -f app=maui
# Android only (ios, android or both)
gh workflow run mobile-ios.yml -f system=android
```

## Results

2026-12-13, all 31 samples, with the engine libraries and the NuGet package that
BioLang's "SDK builds" workflow made on 2026-12-12, before the release of 1.9.0,
and the Dart and React Native packages from a checkout. Every sample
passes in every app, workflows/trees within rounding, and every device check is
good. Android: the emulator `biolang_sdk_test`, Android 14 (API 34, x86_64,
2 GB), on the Windows PC, Windows 11 x64, Dell XPS 8950.

| sample | Flutter, Android debug | MAUI, Android release | React Native, Android release | MAUI, Windows debug |
|---|---|---|---|---|
| sequences/basics | 196 ms | 46 ms | 5.3 ms | 12 ms |
| sequences/translation | 5.0 ms | 10 ms | 2.9 ms | 4.4 ms |
| sequences/kmers_motifs | 39 ms | 28 ms | 4.9 ms | 11 ms |
| sequences/protein | 4.9 ms | 21 ms | 6.5 ms | 2.4 ms |
| sequences/alignment | 7.7 ms | 3.6 ms | 5.8 ms | 1.9 ms |
| formats/fasta | 27 ms | 65 ms | 9.7 ms | 16 ms |
| formats/fastq | 88 ms | 118 ms | 75 ms | 24 ms |
| formats/vcf | 22 ms | 26 ms | 11 ms | 13 ms |
| formats/intervals | 13 ms | 13 ms | 7.9 ms | 7.8 ms |
| formats/sam | 20 ms | 51 ms | 9.1 ms | 12 ms |
| formats/genbank_alignments | 40 ms | 43 ms | 12 ms | 48 ms |
| formats/blast_protein | 9.5 ms | 16 ms | 2.6 ms | 5.1 ms |
| tables/verbs | 9.5 ms | 16 ms | 9.3 ms | 3.6 ms |
| tables/joins_pivot_missing | 14 ms | 17 ms | 9.0 ms | 4.2 ms |
| stats/descriptive | 10 ms | 14 ms | 7.2 ms | 3.4 ms |
| stats/correlation_regression | 8.6 ms | 4.7 ms | 4.0 ms | 3.5 ms |
| stats/tests | 18 ms | 20 ms | 5.6 ms | 5.5 ms |
| stats/multivariate | 15 ms | 33 ms | 13 ms | 11 ms |
| workflows/diff_expr | 11 ms | 21 ms | 9.8 ms | 5.6 ms |
| workflows/variant_annotation | 27 ms | 16 ms | 16 ms | 6.4 ms |
| workflows/enrichment | 7.9 ms | 14 ms | 7.1 ms | 2.9 ms |
| workflows/rnaseq_models | 83 ms | 89 ms | 96 ms | 43 ms |
| workflows/structures | 17 ms | 53 ms | 31 ms | 13 ms |
| workflows/trees | 11 ms | 8.7 ms | 6.5 ms | 3.8 ms |
| visualization/plots | 33 ms | 65 ms | 26 ms | 20 ms |
| core/biolang_code | 16 ms | 16 ms | 11 ms | 6.9 ms |
| core/errors_sessions | 11 ms | 12 ms | 8.3 ms | 3.9 ms |
| core/streams | 439 ms | 498 ms | 728 ms | 262 ms |
| core/utilities | 24 ms | 13 ms | 16 ms | 11 ms |
| core/text_files | 18 ms | 53 ms | 7.5 ms | 15 ms |
| singlecell/qc_normalize | 33 ms | 71 ms | 28 ms | 18 ms |
| **all 31** | **1.3 s** | **1.5 s** | **1.2 s** | **0.6 s** |

On iOS, the workflow above ran the MAUI and React Native apps on an iPhone 17
Pro simulator (iOS 26.4) on 2026-12-12
([run](https://github.com/oriclabs/biolang-samples/actions/runs/48986042638)):
all 31 pass in both, as on its Android emulator. The Flutter app has not run on
iOS yet, and none of the apps on an ARM phone.

### Earlier runs, of the first 25 samples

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

React Native, 2026-12-12: the app's release build (Hermes) on the same
emulator, with `@biolang/react-native` and the engine of BioLang 1.9.0 as
built by BioLang's CI before the release. All 25 pass, none only within
rounding. These times are from a quieter machine than those above, so the
two tables do not compare the frameworks:

| sample | React Native release |
|---|---|
| sequences/basics | 9 ms |
| sequences/translation | 9 ms |
| sequences/kmers_motifs | 12 ms |
| sequences/protein | 3 ms |
| sequences/alignment | 5 ms |
| formats/fasta | 12 ms |
| formats/fastq | 80 ms |
| formats/vcf | 16 ms |
| formats/intervals | 10 ms |
| formats/sam | 11 ms |
| tables/verbs | 5 ms |
| tables/joins_pivot_missing | 8 ms |
| stats/descriptive | 6 ms |
| stats/correlation_regression | 4 ms |
| stats/tests | 7 ms |
| stats/multivariate | 10 ms |
| workflows/diff_expr | 6 ms |
| workflows/variant_annotation | 15 ms |
| workflows/enrichment | 3 ms |
| visualization/plots | 29 ms |
| core/errors_sessions | 8 ms |
| core/streams | 4047 ms |
| core/utilities | 20 ms |
| core/text_files | 8 ms |
| singlecell/qc_normalize | 30 ms |
| **all 25** | **4.4 s** |

Nearly all of it is core/streams, which then made 40,000 calls into the engine
one at a time from JavaScript (3.0 to 4.0 s from run to run). It now makes one
call for each batch, and takes about a fifth of that. The device
check: a 1,000,000-element list 2.1 s (set 0.7, get 1.4), a 100,000-row table
0.57 s (set 0.16, get 0.41), and an endless loop stopped within 4 ms.

The device check of the other two (total, then the part spent sending the value into the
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
