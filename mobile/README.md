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

Five samples are known mismatches: BioLang bugs, described in each sample's
catalogue entry, that every implementation shows the same way on the desktop
(formats/fastq, formats/vcf, formats/sam, core/utilities, core/text_files).
They are reported as "known mismatch", not as failures.

## Preparing

From the repository root, with a BioLang checkout at `../biolang`:

```sh
python mobile/tools/port_samples.py          # ports the samples, copies data and expected outputs into both apps
CARGO_TARGET_DIR=... mobile/tools/build-android-libs.sh ../biolang          # libbiolang.so for x86_64 and arm64-v8a
```

`build-android-libs.sh` builds the engine's C library (crates/bl-ffi) for
Android with the NDK, as the BioLang release workflow does, into
`mobile/native/android/<abi>/libbiolang.so`. It needs Rust with the Android
targets (`rustup target add aarch64-linux-android x86_64-linux-android`) and
an NDK. A release build takes 13 to 17 minutes per ABI on a desktop.

Then see each app's README.
