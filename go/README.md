# Go SDK samples

Each sample uses the Go module `github.com/oriclabs/biolang/sdk/go`: the
BioLang engine's C library, loaded at run time and called through cgo. The
data starts as Go structs, slices, maps and strings; builtins are called on
it as methods of a `*biolang.Session` (`s.GcContent(biolang.DNA("ATGC"))`,
returning `(any, error)`). BioLang code can be run too,
with `s.Eval(...)`: see
[SDK methods or BioLang code?](../README.md#sdk-methods-or-biolang-code).
Every program prints
`expected/<area>/<sample>.txt`.

The folder is one module; each sample is a `main` package in
`<area>/<sample>/`. `internal/sample` opens the library and a session, finds
the repository root, and has the two number formats the output uses.

## Install

Go 1.22 or later and a C compiler for cgo (gcc or clang; on Windows, for
example, MinGW-w64). Then the module, version 1.9.1:

```
cd go
go get github.com/oriclabs/biolang/sdk/go@v1.9.1     # already in go.mod
```

The module does not contain the engine. Download the C library for your
platform from the [v1.9.1 release](https://github.com/oriclabs/biolang/releases/tag/v1.9.1)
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
| sequences/hello_genomics | `sequences/hello_genomics/main.go` | Start here: the ten steps of the [first tutorial](https://biolang.dev/docs/tutorials/hello-genomics.html), from a DNA sequence to a small report |
| formats/fastq_qc | `formats/fastq_qc/main.go` | Then this: the nine steps of the [second tutorial](https://biolang.dev/docs/tutorials/fastq-pipeline.html): check, trim, filter and save sequencing reads |
| sequences/basics | `sequences/basics/main.go` | `biolang.DNA`, validation (an error from `Dna`), base counts, GC content, complements, transcription, translation |
| sequences/translation | `sequences/translation/main.go` | translation to the first stop codon and, with `to_stop` off, through stops; six frames; codon usage; a TTG start |
| sequences/kmers_motifs | `sequences/kmers_motifs/main.go` | k-mer and canonical k-mer counts ranked in Go, motif positions, restriction sites, ORFs on both strands as structs |
| sequences/protein | `sequences/protein/main.go` | `biolang.Protein`, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `sequences/alignment/main.go` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| sequences/hidden_patterns | `sequences/hidden_patterns/main.go` | binding sites by a weight matrix, a hidden Markov model as maps, a multiple alignment |
| formats/fasta | `formats/fasta/main.go` | FASTA rows as structs, per-record GC, N50, filtering in Go, a `biolang.Table` written and read back |
| formats/fastq | `formats/fastq/main.go` | Phred decoding, mean quality, 3' trimming, a quality filter, statistics of FASTQ text read by Go |
| formats/vcf | `formats/vcf/main.go` | Variant values as `biolang.Opaque` handles: their fields read in Go, the handles sent back to `is_snp`, `to_table` and `tstv_ratio` |
| formats/intervals | `formats/intervals/main.go` | BED overlaps, merging, coverage, nearest feature, GFF genes as BED intervals built in Go |
| formats/sam | `formats/sam/main.go` | AlignedRead values as `biolang.Opaque` handles, their fields read in Go, flagstat, FLAG bits, MAPQ filters |
| formats/alignment_files | `formats/alignment_files/main.go` | BAM and CRAM reads as a `biolang.Table`, a region by its index, options as a map, coverage from a bigWig file |
| formats/mass_spectra | `formats/mass_spectra/main.go` | mzML spectra as a table whose cells hold the lists of peaks, fragments, the total ion current |
| formats/genbank_alignments | `formats/genbank_alignments/main.go` | records and alignments as maps, each CDS translated, EMBL and Clustal written and read back |
| formats/blast_protein | `formats/blast_protein/main.go` | BLAST XML as a `biolang.Table`, `ProteinProperties`, `Tm` with nearest-neighbour conditions |
| formats/database_lookups | `formats/database_lookups/main.go` | one record each from NCBI, Ensembl and GEO; needs the internet |
| tables/verbs | `tables/verbs/main.go` | structs through filter and mutate in Go, and as a `biolang.Table` through group_by, arrange and select |
| tables/joins_pivot_missing | `tables/joins_pivot_missing/main.go` | joins, pivot_wider / pivot_longer, a nil `*float64` as nil, drop_null, fill_null, count_by |
| stats/descriptive | `stats/descriptive/main.go` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis of a `[]float64` |
| stats/correlation_regression | `stats/correlation_regression/main.go` | Pearson (p-value from `Pt`), Spearman, Kendall, simple regression, multiple regression on a table |
| stats/tests | `stats/tests/main.go` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions; options as maps |
| stats/multivariate | `stats/multivariate/main.go` | `biolang.Matrix` both ways: transpose, product, inverse, solve; PCA, k-means, a sparse matrix |
| stats/copy_number | `stats/copy_number/main.go` | a `[]float64` of log2 ratios cut into segments (`CbsSegment`), the table passed on to `CnCall` |
| stats/mixed_models | `stats/mixed_models/main.go` | `Lmer` and `Glmer`: repeated measurements of patients, as numbers, yes or no, and counts |
| stats/populations | `stats/populations/main.go` | Hardy-Weinberg proportions, and Fst between two populations |
| stats/survival | `stats/survival/main.go` | `KaplanMeier`, `LogRankTest`, and `CoxPh` with two ways to treat ties |
| workflows/diff_expr | `workflows/diff_expr/main.go` | CPM computed in Go, then a per-gene Welch test with Benjamini-Hochberg, ranked in Go |
| workflows/variant_annotation | `workflows/variant_annotation/main.go` | an interval tree, a Variant handle per row sent back for its type and Ti/Tv, then released; counts per gene in Go |
| workflows/enrichment | `workflows/enrichment/main.go` | over-representation analysis of GMT gene sets against gene lists read by Go (`Enrich`) |
| workflows/gene_set_scores | `workflows/gene_set_scores/main.go` | gene set enrichment analysis of a ranking (`Gsea`) |
| workflows/rnaseq_models | `workflows/rnaseq_models/main.go` | design matrix from a formula, `NbFit` and `NbTest`, `Vst`, `GeneLmFit` on log2 CPM made in Go |
| workflows/shrunken_changes | `workflows/shrunken_changes/main.go` | `TmmFactors`, and log2 fold changes with and without shrinking (`NbShrink`) |
| workflows/trees | `workflows/trees/main.go` | trees as tables of nodes: rooting, pruning, a `biolang.Matrix` of distances, neighbour joining, Robinson-Foulds |
| workflows/structures | `workflows/structures/main.go` | a structure as a `biolang.Table` of atoms: torsion angles, contacts, surface, superposition |
| workflows/tumor | `workflows/tumor/main.go` | repeats that changed length (`MsiScore`) and mutations for each million bases (`MutationBurden`) of two tumors (the [tutorial](https://biolang.dev/docs/tutorials/tumor-scores.html)) |
| visualization/plots | `visualization/plots/main.go` | histogram, box plots, scatter with fit, heatmap: the data printed, SVGs in `out/go/visualization/` |
| singlecell/qc_normalize | `singlecell/qc_normalize/main.go` | a sparse matrix handle, cell and gene QC tables, filtering in Go, normalize_total + log1p, vst HVGs, pseudobulk |
| singlecell/cell_files | `singlecell/cell_files/main.go` | a 10x folder and an .h5ad file: its sparse matrix as a handle, its cells and genes as tables |
| singlecell/clusters | `singlecell/clusters/main.go` | Leiden groups of 200 cells, and a UMAP picture as a `biolang.Matrix` |
| core/biolang_code | `core/biolang_code/main.go` | `Eval`, `Set` and `Call`: Go data in, results out, a BioLang function as a Go function, a handle released, an error caught, one table job by methods and as a pipeline |
| core/errors_sessions | `core/errors_sessions/main.go` | `*biolang.Error`, two sessions, functions from a .bl file called with `Session.Call()` |
| core/streams | `core/streams/main.go` | a FASTQ stream handle: take, skip, batches pulled with `stream_take`, a QC report per batch, running totals |
| core/utilities | `core/utilities/main.go` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists, sets, coordinates, ICD-10 |
| core/text_files | `core/text_files/main.go` | lines, wc, grep with options as maps, cut, uniq_count, paste, paths, writing, appending and reading a file |
| core/provenance | `core/provenance/main.go` | with_provenance records as maps, provenance chains, checkpoint and resume_checkpoint |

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
  matrices) stay in the session and come out as a `biolang.Opaque`, a handle
  with the value's `Type`, `Text` and, when it has them, `Fields`. Pass it
  back as an argument as it is. It lasts until the session closes or
  `s.Release(value)`; release them in a loop that makes many.
- A Go function cannot be passed to BioLang, so where a builtin takes a
  function (`filter`, `mutate`, `map`...) the samples do that step in Go.

## Testing a local build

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
