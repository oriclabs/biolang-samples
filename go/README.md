# Go SDK samples

Each sample uses the Go module `github.com/oriclabs/biolang/sdk/go`: the
BioLang engine's C library, loaded at run time and called through cgo. The
data starts as Go structs, slices, maps and strings; builtins are called on
it as methods of a `*biolang.Session` (`s.GcContent(biolang.DNA("ATGC"))`,
returning `(any, error)`), and code that is naturally BioLang (a pipeline
with lambdas such as `filter(|r| ...)`, a `fn` definition) runs with
`s.Eval(...)` on variables set with `s.Set(...)`. Every program prints
`expected/<area>/<sample>.txt`.

The folder is one module; each sample is a `main` package in
`<area>/<sample>/`. `internal/sample` opens the library and a session, finds
the repository root, and has the two number formats the output uses.

## Install

Go 1.22 or later and a C compiler for cgo (gcc or clang; on Windows, for
example, MinGW-w64). Then the module, version 1.9.0:

```
cd go
go get github.com/oriclabs/biolang/sdk/go@v1.9.0     # already in go.mod
```

The module does not contain the engine. Download the C library for your
platform from the [v1.9.0 release](https://github.com/oriclabs/biolang/releases/tag/v1.9.0)
(`biolang-c-linux-x64.tar.gz`, `biolang-c-linux-arm64.tar.gz`,
`biolang-c-macos-arm64.tar.gz`, `biolang-c-macos-x64.tar.gz` or
`biolang-c-windows-x64.zip`), unpack it, and set `BIOLANG_LIBRARY` to the
library in its `lib` folder:

```
export BIOLANG_LIBRARY=/path/to/biolang-c-linux-x64/lib/libbiolang.so
# macOS: .../lib/libbiolang.dylib   Windows: ...\lib\biolang.dll
```

The module's README describes how Go values map to BioLang values, errors
and sessions.

## Run

From the repository root (programs read `data/` and write to `out/go/`):

```
(cd go && go run ./sequences/basics)
./run-all.sh --impl go                                   # all Go samples
python tools/run_samples.py --impl go --sample stats/ -v  # one area, with diffs
```

run-all builds each sample (`go build` into `out/bin/go/`) and runs it from
the repository root. The programs find the root by walking up to the folder
that holds `data/` and `expected/`, so `go run` from inside `go/` works too.

## Samples

| Sample | File | What it shows |
|---|---|---|
| sequences/basics | `sequences/basics/main.go` | `biolang.DNA`, validation (an error from `Dna`), base counts, GC content, complements, transcription, translation |
| sequences/translation | `sequences/translation/main.go` | translation to and through stop codons (a lambda pipeline in `Eval`), six frames, codon usage, a TTG start |
| sequences/kmers_motifs | `sequences/kmers_motifs/main.go` | k-mer and canonical k-mer counts ranked in Go, motif positions, restriction sites, ORFs on both strands as structs |
| sequences/protein | `sequences/protein/main.go` | `biolang.Protein`, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `sequences/alignment/main.go` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| formats/fasta | `formats/fasta/main.go` | FASTA rows as structs, per-record GC, N50, filtering in Go, a `biolang.Table` written and read back |
| formats/fastq | `formats/fastq/main.go` | Phred decoding, mean quality, 3' trimming, a quality filter, statistics of FASTQ text read by Go |
| formats/vcf | `formats/vcf/main.go` | Variant values kept in the session, lambdas in `Eval`, `to_table()` out to Go and back in, Ti/Tv |
| formats/intervals | `formats/intervals/main.go` | BED overlaps, merging, coverage, nearest feature, GFF genes as BED intervals built in Go |
| formats/sam | `formats/sam/main.go` | the SAM table set into the session, AlignedRead values there, flagstat, FLAG bits decoded in Go, MAPQ filters |
| formats/genbank_alignments | `formats/genbank_alignments/main.go` | records and alignments as maps, each CDS translated, EMBL and Clustal written and read back |
| formats/blast_protein | `formats/blast_protein/main.go` | BLAST XML as a `biolang.Table`, `ProteinProperties`, `Tm` with nearest-neighbour conditions |
| tables/verbs | `tables/verbs/main.go` | structs as a `biolang.Table` through filter, mutate, group_by + summarize, arrange, sort_by, select |
| tables/joins_pivot_missing | `tables/joins_pivot_missing/main.go` | joins, pivot_wider / pivot_longer, a nil `*float64` as nil, drop_null, fill_null, count_by |
| stats/descriptive | `stats/descriptive/main.go` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis of a `[]float64` |
| stats/correlation_regression | `stats/correlation_regression/main.go` | Pearson (p-value from `Pt`), Spearman, Kendall, simple regression, multiple regression on a table |
| stats/tests | `stats/tests/main.go` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions; options as maps |
| stats/multivariate | `stats/multivariate/main.go` | `biolang.Matrix` both ways: transpose, product, inverse, solve; PCA, k-means, a sparse matrix |
| workflows/diff_expr | `workflows/diff_expr/main.go` | CPM in `Eval`, then a per-gene Welch test with Benjamini-Hochberg (`DiffExpr`), ranked in Go |
| workflows/variant_annotation | `workflows/variant_annotation/main.go` | an interval tree, a BioLang `fn` called by name per variant, counts per gene in Go |
| workflows/enrichment | `workflows/enrichment/main.go` | over-representation analysis of GMT gene sets against gene lists read by Go (`Enrich`) |
| workflows/rnaseq_models | `workflows/rnaseq_models/main.go` | design matrix from a formula, `NbFit` and `NbTest`, `Vst`, `GeneLmFit` on log2 CPM made in Go |
| workflows/trees | `workflows/trees/main.go` | trees as tables of nodes: rooting, pruning, a `biolang.Matrix` of distances, neighbour joining, Robinson-Foulds |
| workflows/structures | `workflows/structures/main.go` | a structure as a `biolang.Table` of atoms: torsion angles, contacts, surface, superposition |
| visualization/plots | `visualization/plots/main.go` | histogram, box plots, scatter with fit, heatmap: the data printed, SVGs in `out/go/visualization/` |
| singlecell/qc_normalize | `singlecell/qc_normalize/main.go` | a sparse matrix kept in the session, QC tables out to Go, filtering in Go, normalize_total + log1p, vst HVGs, pseudobulk |
| core/errors_sessions | `core/errors_sessions/main.go` | `*biolang.Error`, two sessions, functions from a .bl file called with `Session.Call()` |
| core/streams | `core/streams/main.go` | a lazy FASTQ stream kept in the session: take, skip, batches, running totals |
| core/utilities | `core/utilities/main.go` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists, sets, coordinates, ICD-10 |
| core/text_files | `core/text_files/main.go` | lines, wc, grep with options as maps, cut, uniq_count, paste, paths, writing, appending and reading a file |
| core/provenance | `core/provenance/main.go` | with_provenance records as maps, provenance chains, checkpoint and resume_checkpoint |

formats/fastq, formats/vcf, formats/sam and core/utilities print what BioLang
itself prints, which differs from the references in one line each; the
catalogue entry of each sample says why.

## Go values to keep in mind

- Values come back as `int64`, `float64`, `string`, `bool`, `nil`, `[]any`,
  `map[string]any` (records and maps), `biolang.DNA` / `RNA` / `Protein`,
  `biolang.Table` (`Records()`, `Column()`), `biolang.Matrix` and
  `biolang.Set`. A type assertion reads each one.
- Going in, slices, arrays, maps with string keys, numbers, strings and the
  `biolang` types are taken as they are; `6.0` stays a Float. Structs are
  refused, so the samples turn them into a `biolang.Table` or a map in a
  small helper.
- Values with no Go form (streams, VCF variants, aligned reads, sparse
  matrices) come back as `biolang.Opaque` and cannot be sent back. The
  samples keep them in the session and work on them with `Eval`, or turn
  them into a plain value with a builtin (`to_table()`).
- A Go function cannot be passed to BioLang; write the lambda in BioLang and
  run it with `Eval`.

## Before 1.9.0 is published / testing a local build

Point the module at a BioLang checkout's `sdk/go` with a workspace file
(`go/go.work` is ignored by git), and `BIOLANG_LIBRARY` at a library built
from the same checkout (`cargo build --release -p bl-ffi` gives
`target/release/libbiolang.so`, `libbiolang.dylib` or `biolang.dll`):

```
cd go
go work init . /path/to/biolang/sdk/go
export BIOLANG_LIBRARY=/path/to/biolang/target/release/libbiolang.so
cd .. && python tools/run_samples.py --impl go -v
```

A `go.work` elsewhere works the same way when `GOWORK` names it. The module
checks at `Open` that the library speaks its interface version.
