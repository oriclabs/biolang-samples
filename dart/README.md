# Dart SDK samples

Each sample uses the Dart package [`biolang`](https://pub.dev/packages/biolang):
the BioLang engine's C library, bundled with the program by the package's
build hook and called through `dart:ffi`. The data starts as Dart lists,
maps, strings and the package's value classes (`Dna`, `Protein`, `BlTable`,
`Matrix`); builtins are called on it as methods of a `Session`
(`session.gcContent(const Dna('ATGC'))`, returning `Object?`), and code that
is naturally BioLang (a pipeline with lambdas such as `filter(|r| ...)`, a
`fn` definition) runs with `session.eval(...)` on variables set with
`session['name'] = value`. Every program prints `expected/<area>/<sample>.txt`.

The folder is one package (`biolang_samples`); each sample is a program in
`bin/<area>/<sample>.dart`. `lib/samples.dart` opens a session, finds the
repository root, and has the two number formats the output uses (`fixed`,
`sci`).

## Install

Dart 3.6 or later (or Flutter, which includes it). The package, version
1.9.0, is already a dependency in `pubspec.yaml`; in a project of your own:

```
dart pub add biolang
```

`dart pub get` (run by `dart run` too) fetches it. The first build runs the
package's build hook, which downloads the engine library for your platform
from the matching [GitHub release](https://github.com/oriclabs/biolang/releases/tag/v1.9.0)
(Windows x64, Linux x64 and arm64, macOS Intel and Apple silicon), checks
its SHA-256 and keeps it, so no Rust is needed. `BioLang.open()` with no
argument opens that bundled library; `BioLang.open(path)` opens another.

## Run

From the repository root (programs read `data/` and write to `out/dart/`):

```
(cd dart && dart pub get && dart run bin/sequences/basics.dart)   # once: brings the engine library
dart run dart/bin/sequences/basics.dart
./run-all.sh --impl dart                                    # all Dart samples
python tools/run_samples.py --impl dart --sample stats/ -v  # one area, with diffs
```

The first `dart run` has to be inside `dart/`: Dart runs a package's build hook
only there, and from the root in a fresh checkout a program stops with "No asset
with id 'package:biolang/biolang.dart' found". Do the same after changing the
version of the package. `run_samples.py` does it by itself.

The programs find the root by walking up to the folder that holds `data/`
and `expected/`, so they also run from inside `dart/`, where Dart prints
"Running build hooks..." before the output. Each `dart run` compiles its
program first, which takes some seconds; with Dart 3.10 or later,
`dart build cli -t bin/sequences/basics.dart` (inside `dart/`) gives a program
that starts at once, with the library next to it.

## Samples

| Sample | File | What it shows |
|---|---|---|
| sequences/basics | `bin/sequences/basics.dart` | `Dna` values, validation (a `BioLangException` from `dna()`), base counts, GC content, complements, transcription, translation |
| sequences/translation | `bin/sequences/translation.dart` | translation to the first stop and, codon by codon in Dart, through stops; six frames; codon usage; a TTG start |
| sequences/kmers_motifs | `bin/sequences/kmers_motifs.dart` | k-mer and canonical k-mer counts ranked in Dart, motif positions, restriction sites, ORFs on both strands as Dart records |
| sequences/protein | `bin/sequences/protein.dart` | `Protein` values, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `bin/sequences/alignment.dart` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| formats/fasta | `bin/formats/fasta.dart` | `read_fasta` as a `BlTable`, per-record GC, N50, filtering in Dart, records written with `write_fasta` and read back |
| formats/fastq | `bin/formats/fastq.dart` | Phred decoding, mean quality, 3' trimming, a quality filter, `fastq_stats` of FASTQ text read by Dart |
| formats/vcf | `bin/formats/vcf.dart` | Variant values kept in the session, lambdas in `eval`, `to_table()` out to Dart and into `variant_stats`, Ti/Tv |
| formats/intervals | `bin/formats/intervals.dart` | BED overlaps, merging, coverage, nearest feature, GFF genes as a BED `BlTable` built in Dart |
| formats/sam | `bin/formats/sam.dart` | AlignedRead values kept in the session, flagstat, FLAG bits decoded in Dart, MAPQ filters |
| formats/genbank_alignments | `bin/formats/genbank_alignments.dart` | records and alignments as maps, each CDS translated, EMBL and Clustal written and read back |
| formats/blast_protein | `bin/formats/blast_protein.dart` | BLAST XML as a `BlTable`, `proteinProperties`, `tm` with nearest-neighbour conditions |
| tables/verbs | `bin/tables/verbs.dart` | `BlTable.fromRecords` through filter, mutate, group_by + summarize (in `eval`), arrange, sort_by, select |
| tables/joins_pivot_missing | `bin/tables/joins_pivot_missing.dart` | joins, pivot_wider / pivot_longer, Dart `null` as nil, drop_null, fill_null, count_by |
| stats/descriptive | `bin/stats/descriptive.dart` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis of a `List<double>` |
| stats/correlation_regression | `bin/stats/correlation_regression.dart` | Pearson (p-value from `pt`), Spearman, Kendall, simple regression, multiple regression on a `BlTable` |
| stats/tests | `bin/stats/tests.dart` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions; options as maps |
| stats/multivariate | `bin/stats/multivariate.dart` | `Matrix` both ways: transpose, product, inverse, solve; PCA, k-means, a sparse matrix kept in the session |
| workflows/diff_expr | `bin/workflows/diff_expr.dart` | CPM computed in Dart, then a per-gene Welch test with Benjamini-Hochberg (`diffExpr`), ranked in Dart |
| workflows/variant_annotation | `bin/workflows/variant_annotation.dart` | an interval tree, a BioLang `fn` called by name per variant, counts per gene in Dart |
| workflows/enrichment | `bin/workflows/enrichment.dart` | over-representation analysis of GMT gene sets against gene lists read by Dart (`enrich`) |
| workflows/rnaseq_models | `bin/workflows/rnaseq_models.dart` | design matrix from a formula, `nbFit` and `nbTest`, `vst`, `geneLmFit` on log2 CPM made in Dart |
| workflows/trees | `bin/workflows/trees.dart` | trees as tables of nodes: rooting, pruning, a `Matrix` of distances, neighbour joining, Robinson-Foulds |
| workflows/structures | `bin/workflows/structures.dart` | a structure as a `BlTable` of atoms: torsion angles, contacts, surface, superposition |
| visualization/plots | `bin/visualization/plots.dart` | histogram, box plots, scatter with fit, heatmap: the data printed, SVGs in `out/dart/visualization/` |
| core/errors_sessions | `bin/core/errors_sessions.dart` | `BioLangException`, two sessions, functions from a .bl file called with `Session.call()` |
| core/streams | `bin/core/streams.dart` | a lazy FASTQ stream kept in the session: take, skip, batches, running totals |
| core/utilities | `bin/core/utilities.dart` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists, sets, coordinates, ICD-10 |
| core/text_files | `bin/core/text_files.dart` | text read by Dart through lines, wc, grep, cut, uniq_count, paste; paths; a file written, appended to and read back |
| core/provenance | `bin/core/provenance.dart` | with_provenance records as Dart maps passed back as parents, provenance chains, checkpoints |
| singlecell/qc_normalize | `bin/singlecell/qc_normalize.dart` | a sparse count matrix kept in the session: cell and gene QC, filtering chosen in Dart, normalisation, HVGs, pseudobulk |

formats/fastq, formats/vcf, formats/sam, core/utilities and core/text_files
print what BioLang itself prints, which differs from the references in one
or two lines each; the catalogue entry of each sample says why.
core/provenance has no reference and is compared with the other BioLang
implementations.

## Dart values to keep in mind

- Values come back as `int`, `double`, `String`, `bool`, `null`, `List`,
  `Map<String, Object?>` (records and maps), `Set`, `Dna` / `Rna` /
  `Protein`, `BlTable` (`toRecords()`, `column()`) and `Matrix`. A cast
  (`as BlTable`) reads each one.
- Going in, `4.0` stays a Float and `4` an Int; a `Map` with string keys is
  a record and a `Set` a set.
- Values with no Dart form (streams, VCF variants, aligned reads, sparse
  matrices, the result of `variant()`) come back as `Opaque` and cannot be
  sent back. The samples keep them in the session and work on them with
  `eval`, or turn them into a plain value with a builtin (`to_table()`).
- A Dart function cannot be passed to BioLang; write the lambda in BioLang
  and run it with `eval`, or define a `fn` and call it with `call`.

## Before 1.9.0 is published / testing a local build

Point the dependency at a checkout of BioLang's `sdk/dart` with a
`pubspec_overrides.yaml` next to `pubspec.yaml` (git ignores it here):

```yaml
dependency_overrides:
  biolang:
    path: /path/to/biolang/sdk/dart
```

Inside a BioLang checkout the build hook compiles the engine with cargo,
which needs Rust. To bundle a library built or downloaded elsewhere
instead, name it in this folder's `pubspec.yaml` (the path is relative to
it):

```yaml
hooks:
  user_defines:
    biolang:
      prebuilt: /path/to/biolang-c-windows-x64/lib/biolang.dll
```

or list it, with its SHA-256, in the checkout's `sdk/dart/hook/prebuilt.json`
(a `file:///` `base_url` works), which is what the hook reads for a
published package. Then `dart pub get` in `dart/` and run the samples as
above. `BioLang.open()` checks that the library speaks the package's
interface version.
