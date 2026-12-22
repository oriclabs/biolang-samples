# How the samples are written

Every sample exists once per implementation, and every implementation of a
sample prints exactly the same text. `run-all` runs each one and compares its
standard output, byte for byte after line endings are normalised, with
`expected/<area>/<sample>.txt`. Follow these rules so that stays true.

## Branches

`main` holds the samples for the published BioLang release; `next` holds those
for the next one, and is merged into `main` when that release is published.
Pull requests for new samples go into `next`.

## Layout

The repository is organised by language: each language folder is one
project (one `package.json`, one `.csproj`, one `go.mod`, one
`pubspec.yaml`, one `CMakeLists.txt`), so someone who only uses Go clones
the repository and works in `go/` alone. The same sample has the same path
in every folder:

| Implementation | File for sample `<area>/<sample>` | Run from the repository root |
|---|---|---|
| BioLang | `bl/<area>/<sample>.bl` | `bl run bl/<area>/<sample>.bl` |
| Python SDK | `python/<area>/<sample>.py` | `python python/<area>/<sample>.py` |
| R SDK | `r/<area>/<sample>.R` | `Rscript r/<area>/<sample>.R` |
| JavaScript SDK | `javascript/<area>/<sample>.mjs` | `node javascript/<area>/<sample>.mjs` |
| .NET SDK | `dotnet/<Area>/<Sample>.cs` | `dotnet run --project dotnet -- <area>/<sample>` |
| Go SDK | `go/<area>/<sample>/main.go` | `go run ./<area>/<sample>` (in `go/`) |
| Dart SDK | `dart/bin/<area>/<sample>.dart` | `dart run dart/bin/<area>/<sample>.dart` (the first time inside `dart/`, see its README) |
| C | `c/<area>/<sample>.c` | `c/build/<area>_<sample>` |
| Biopython | `biopython/<area>/<sample>.py` | `python biopython/<area>/<sample>.py` |
| Bioconductor | `bioconductor/<area>/<sample>.R` | `Rscript bioconductor/<area>/<sample>.R` |

Shared inputs live in `data/`, with the script that generated each synthetic
file. Files a sample writes (images, FASTA) go to `out/<implementation>/<area>/`,
which git ignores.

`catalogue/<area>/<sample>.json` describes each sample:

```json
{
  "title": "GC content, complements, transcription and translation",
  "about": {
    "what": "The first things to do with a DNA sequence.",
    "when": "You are new here, or need one of these steps in your own program.",
    "look": "GC content is the share of G and C.",
    "learn": "https://learn.biolang.dev/tutorials/hello-genomics/"
  },
  "builtins": ["gc_content", "reverse_complement", "transcribe", "translate"],
  "inputs": ["data/sequences.fa"],
  "notes": ["Biostrings translate() keeps going past a stop codon; the sample cuts at the first '*'."],
  "reference": "both",
  "not_applicable": {"javascript": "WebAssembly cannot write files"},
  "failing": {"bl": "describe the wrong answer, if BioLang disagrees with both references and is wrong (applies to every SDK too)"}
}
```

`about` is for someone who opens the sample for the first time, and is shown
above its code: what it does, when to use it, what to look at in the output,
each in a sentence or two of plain words, and a Learn tutorial if one fits.
`notes` are for checking: how the versions differ.

`partial` names an implementation that can do only part of a sample: `{"javascript": {"reason": "...", "omit": ["read back:"]}}`
leaves the expected lines starting with those prefixes out of its comparison, and run-all reports "match (partly n/a)".

`reference` is `both` (the default, may be left out), `biopython` or
`bioconductor` when only one of them can do the task, or `none` when
neither can (something only BioLang has); say why in the notes.

## Paths

Programs are run with the repository root as the working directory, and use
paths relative to it (`data/reads.fastq`, `out/python/formats/`). SDK
programs may instead find the root by walking up from the working directory
to the first folder that holds both `data/` and `expected/`, so they also
run from inside their language folder. A program creates its `out/` folder
if it writes one.

## Output

- Plain lines, single spaces, no alignment padding, no colour, nothing on
  standard output except the sample's result. Warnings and banners go to
  standard error, which is not compared.
- Print non-integer numbers with an explicit format (fixed decimals such
  as `%.4f`, or `%.3e` for p-values and other very small numbers) rather
  than a language's default float text, so the output stays readable.
  Implementations need not use the same number of decimals: run-all
  compares numbers within rounding (see below).
- Avoid values that sit exactly on a rounding tie at the printed precision
  (2.5 printed with no decimals): languages round ties differently.
- Integers print without decimals. Booleans print as `true` / `false`.
  Missing values print as `NA`. Lists print as `[a, b, c]`.
- Order is always explicit: sort anything that comes from a map, a set or
  a group-by before printing it.

## How outputs are compared

run-all compares each output with the expected file line by line. The text
between numbers must be identical (trailing spaces aside). Numbers are
compared as numbers: `3`, `3.0` and `3.000` are equal; two decimals are
equal when they differ by no more than the rounding of the less precise one
(`0.1235` and `0.123457`), or by one part in a million; two whole numbers
(counts, positions) must be equal. A number that is part of a name
(`chr1`, `rs12`, `read001`) is text. The result is "match", "match within
tolerance" (with the largest difference) or "mismatch".

## Matching the references

Biopython and Bioconductor are the reference implementations, and
`expected/` is their output, never BioLang's. Write the two references
first, make them print the same text, then write the expected file from
them:

```
python tools/run_samples.py --write-expected --sample area/sample
```

which runs both references and writes the file only if their outputs are
identical (from the one reference when the catalogue names one). Then write
the BioLang versions, which must reproduce it. A sample with `"reference":
"none"` has no expected file; run-all compares its BioLang implementations
with each other.

Biopython and Bioconductor are not always alike either. Where they and
BioLang answer slightly different questions (Biostrings' `translate()` goes
past a stop codon; R's `hist()` closes intervals on the right), choose one
definition, make every implementation (the references included) use it, and
write the difference in the
sample's catalogue notes. Do not hide a real disagreement: if BioLang's
answer is wrong, keep the sample, keep the expected output that the
references agree on, and list the sample under `failing` in the catalogue.

## SDK samples

The SDK versions start from data in the host language (lists, records,
data frames, structs, typed arrays) and use the SDK's own calls on it:
per-builtin methods in Python (`bl.gc_content`), R (`bl$gc_content`),
JavaScript (`bl.gcContent`), .NET (`session.GcContent(...)`), Go
(`s.GcContent(...)`) and Dart (`session.gcContent(...)`); `bl_call` and
`bl_eval` with JSON text in C. The samples use
methods, not BioLang code (`eval`). Where a builtin takes a function and the
SDK cannot pass one, do that step in the host language. `core/biolang_code`
and `core/errors_sessions` show BioLang code on purpose; any other sample that
needs it (the methods cannot do it, or were measured to be slower) goes into a
small named function with the reason, and into `EXCEPTIONS` in
`tools/check_sdk_only.py`, which fails otherwise.
