# Dart SDK samples

Each sample uses the Dart package [`biolang`](https://pub.dev/packages/biolang):
the BioLang engine's C library, bundled with the program by the package's
build hook and called through `dart:ffi`. The data starts as Dart lists,
maps, strings and the package's value classes (`Dna`, `Protein`, `BlTable`,
`Matrix`); builtins are called on it as methods of a `Session`
(`session.gcContent(const Dna('ATGC'))`, returning `Object?`). BioLang code
can be run too, with `session.eval(...)`: see
[SDK methods or BioLang code?](../README.md#sdk-methods-or-biolang-code).
Every program prints `expected/<area>/<sample>.txt`.

The folder is one package (`biolang_samples`); each sample is a program in
`bin/<area>/<sample>.dart`. `lib/samples.dart` opens a session, finds the
repository root, and has the two number formats the output uses (`fixed`,
`sci`).

## Install

Dart 3.10 or later (or Flutter, which includes it). The package, version
1.9.1, is already a dependency in `pubspec.yaml`; in a project of your own:

```
dart pub add biolang
```

`dart pub get` (run by `dart run` too) fetches it. The first build runs the
package's build hook, which downloads the engine library for your platform
from the matching [GitHub release](https://github.com/oriclabs/biolang/releases/tag/v1.9.1)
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
| sequences/hello_genomics | `bin/sequences/hello_genomics.dart` | Start here: the ten steps of the [first tutorial](https://biolang.dev/docs/tutorials/hello-genomics.html), from a DNA sequence to a small report |
| formats/fastq_qc | `bin/formats/fastq_qc.dart` | Then this: the nine steps of the [second tutorial](https://biolang.dev/docs/tutorials/fastq-pipeline.html): check, trim, filter and save sequencing reads |
| sequences/basics | `bin/sequences/basics.dart` | `Dna` values, validation (a `BioLangException` from `dna()`), base counts, GC content, complements, transcription, translation |
| sequences/translation | `bin/sequences/translation.dart` | translation to the first stop codon and, with `to_stop` off, through stops; six frames; codon usage; a TTG start |
| sequences/kmers_motifs | `bin/sequences/kmers_motifs.dart` | k-mer and canonical k-mer counts ranked in Dart, motif positions, restriction sites, ORFs on both strands as Dart records |
| sequences/protein | `bin/sequences/protein.dart` | `Protein` values, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `bin/sequences/alignment.dart` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| sequences/hidden_patterns | `bin/sequences/hidden_patterns.dart` | binding sites by a weight matrix, a hidden Markov model as maps, a multiple alignment |
| formats/fasta | `bin/formats/fasta.dart` | `read_fasta` as a `BlTable`, per-record GC, N50, filtering in Dart, records written with `write_fasta` and read back |
| formats/fastq | `bin/formats/fastq.dart` | Phred decoding, mean quality, 3' trimming, a quality filter, `fastq_stats` of FASTQ text read by Dart |
| formats/vcf | `bin/formats/vcf.dart` | Variant values as `Opaque` handles: their fields read in Dart, the handles sent back to `is_snp`, `to_table` and `tstv_ratio` |
| formats/intervals | `bin/formats/intervals.dart` | BED overlaps, merging, coverage, nearest feature, GFF genes as a BED `BlTable` built in Dart |
| formats/sam | `bin/formats/sam.dart` | AlignedRead values as `Opaque` handles, their fields read in Dart, flagstat, FLAG bits, MAPQ filters |
| formats/alignment_files | `bin/formats/alignment_files.dart` | BAM and CRAM reads as a `BlTable`, a region by its index, options as a map, coverage from a bigWig file |
| formats/mass_spectra | `bin/formats/mass_spectra.dart` | mzML spectra as a table whose cells hold the lists of peaks, fragments, the total ion current |
| formats/genbank_alignments | `bin/formats/genbank_alignments.dart` | records and alignments as maps, each CDS translated, EMBL and Clustal written and read back |
| formats/blast_protein | `bin/formats/blast_protein.dart` | BLAST XML as a `BlTable`, `proteinProperties`, `tm` with nearest-neighbour conditions |
| formats/database_lookups | `bin/formats/database_lookups.dart` | one record each from NCBI, Ensembl and GEO; needs the internet |
| tables/verbs | `bin/tables/verbs.dart` | `BlTable.fromRecords` through filter and mutate in Dart, and group_by, arrange and select |
| tables/joins_pivot_missing | `bin/tables/joins_pivot_missing.dart` | joins, pivot_wider / pivot_longer, Dart `null` as nil, drop_null, fill_null, count_by |
| stats/descriptive | `bin/stats/descriptive.dart` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis of a `List<double>` |
| stats/correlation_regression | `bin/stats/correlation_regression.dart` | Pearson (p-value from `pt`), Spearman, Kendall, simple regression, multiple regression on a `BlTable` |
| stats/tests | `bin/stats/tests.dart` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions; options as maps |
| stats/multivariate | `bin/stats/multivariate.dart` | `Matrix` both ways: transpose, product, inverse, solve; PCA, k-means, a sparse matrix kept in the session |
| stats/copy_number | `bin/stats/copy_number.dart` | a `List<double>` of log2 ratios cut into segments (`cbsSegment`), the table passed on to `cnCall` |
| stats/mixed_models | `bin/stats/mixed_models.dart` | `lmer` and `glmer`: repeated measurements of patients, as numbers, yes or no, and counts |
| stats/populations | `bin/stats/populations.dart` | Hardy-Weinberg proportions, and Fst between two populations |
| stats/survival | `bin/stats/survival.dart` | `kaplanMeier`, `logRankTest`, and `coxPh` with two ways to treat ties |
| workflows/diff_expr | `bin/workflows/diff_expr.dart` | CPM computed in Dart, then a per-gene Welch test with Benjamini-Hochberg, ranked in Dart |
| workflows/variant_annotation | `bin/workflows/variant_annotation.dart` | an interval tree, a Variant handle per row sent back for its type and Ti/Tv, then released; counts per gene in Dart |
| workflows/enrichment | `bin/workflows/enrichment.dart` | over-representation analysis of GMT gene sets against gene lists read by Dart (`enrich`) |
| workflows/gene_set_scores | `bin/workflows/gene_set_scores.dart` | gene set enrichment analysis of a ranking (`gsea`) |
| workflows/rnaseq_models | `bin/workflows/rnaseq_models.dart` | design matrix from a formula, `nbFit` and `nbTest`, `vst`, `geneLmFit` on log2 CPM made in Dart |
| workflows/shrunken_changes | `bin/workflows/shrunken_changes.dart` | `tmmFactors`, and log2 fold changes with and without shrinking (`nbShrink`) |
| workflows/trees | `bin/workflows/trees.dart` | trees as tables of nodes: rooting, pruning, a `Matrix` of distances, neighbour joining, Robinson-Foulds |
| workflows/structures | `bin/workflows/structures.dart` | a structure as a `BlTable` of atoms: torsion angles, contacts, surface, superposition |
| workflows/tumor | `bin/workflows/tumor.dart` | repeats that changed length (`msiScore`) and mutations for each million bases (`mutationBurden`) of two tumors (the [tutorial](https://biolang.dev/docs/tutorials/tumor-scores.html)) |
| visualization/plots | `bin/visualization/plots.dart` | histogram, box plots, scatter with fit, heatmap: the data printed, SVGs in `out/dart/visualization/` |
| core/biolang_code | `bin/core/biolang_code.dart` | `eval`, `session['x'] = ...` and `call`: Dart data in, results out, a BioLang function as a Dart function, a handle released, an error caught, one table job by methods and as a pipeline |
| core/errors_sessions | `bin/core/errors_sessions.dart` | `BioLangException`, two sessions, functions from a .bl file called with `Session.call()` |
| core/streams | `bin/core/streams.dart` | a FASTQ stream handle: take, skip, batches pulled with `stream_take`, a QC report per batch, running totals |
| core/utilities | `bin/core/utilities.dart` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists, sets, coordinates, ICD-10 |
| core/text_files | `bin/core/text_files.dart` | text read by Dart through lines, wc, grep, cut, uniq_count, paste; paths; a file written, appended to and read back |
| core/provenance | `bin/core/provenance.dart` | with_provenance records as Dart maps passed back as parents, provenance chains, checkpoints |
| singlecell/qc_normalize | `bin/singlecell/qc_normalize.dart` | a sparse matrix handle, cell and gene QC tables, filtering in Dart, normalize_total + log1p, vst HVGs, pseudobulk |
| singlecell/cell_files | `bin/singlecell/cell_files.dart` | a 10x folder and an .h5ad file: its sparse matrix as a handle, its cells and genes as tables |
| singlecell/clusters | `bin/singlecell/clusters.dart` | Leiden groups of 200 cells, and a UMAP picture as a `Matrix` |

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
  matrices) stay in the session and come out as an `Opaque`, a handle with
  the value's `type`, `text` and, when it has them, `fields`. Pass it back as
  an argument as it is. It lasts until the session closes or
  `session.release(value)`; release them in a loop that makes many.
- A Dart function cannot be passed to BioLang, so where a builtin takes a
  function (`filter`, `mutate`, `map`...) the samples do that step in Dart.

## Testing a local build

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
