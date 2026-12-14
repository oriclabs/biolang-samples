# C samples

Each sample is a C99 program that uses the BioLang engine's C interface,
`biolang.h`: open a session, then `bl_eval` (run BioLang source),
`bl_call` (call a builtin, or a function the session defined, by name),
`bl_set` and `bl_get` (session variables). Values cross as JSON text in
BioLang's wire format, and every string the library returns is freed with
`bl_string_free`. Every program prints `expected/<area>/<sample>.txt`.

The data starts as C arrays, structs and strings, written as wire JSON:
a DNA sequence is `{"$dna":"ACGT"}`, a table
`{"$table":{"columns":[...],"rows":[[...]]}}`, a matrix
`{"$matrix":{"nrow":2,"ncol":2,"data":[...]}}`, a set `{"$set":[...]}`, and
a float is always written with a decimal point (`4.0`, not `4`) so it
stays a Float. BioLang code can be run too, with `bl_eval`: see
[SDK methods or BioLang code?](../README.md#sdk-methods-or-biolang-code).

## The helper in `common/`

- `sample.h` / `sample.c`: `open_session()`; `eval`, `call`, `set` (and
  `evalf` / `callf` with printf-style text, `call_on` to pass back a value
  BioLang returned) which parse the result, print what BioLang printed,
  free the library's string and stop the program on an error; `try_eval`
  and `try_call`, which return NULL on an error instead; `Text`, a growing
  string for writing wire JSON (`text_string`, `text_float`,
  `text_floats`, `text_json`); `root()` and `repo()` for paths under the
  repository root; `read_file`, `make_dirs`; `sci()`, the `%.3e` format with
  a two-digit exponent.
- `json.h` / `json.c`: a small JSON reader (about 300 lines). The samples
  parse every result into a tree and read it with `jget` (a record's
  field), `jat` / `jlen` (list items), `jnum`, `jint`, `jstr`, `jbool`,
  `jnil`, and `jcell` (one cell of a table). It understands the wire tags
  the samples meet: `$dna` / `$rna` / `$protein` read as strings, `$float`
  (NaN, infinities) as numbers, `$record`, `$map`, `$set`, `$tuple` and
  `$table`. A tree goes back to wire JSON with `to_wire`.

## Install

A C compiler (gcc, clang, or MSVC) and CMake 3.16 or later. Then the
engine, version 1.9.1: download the C package for your platform from the
[v1.9.1 release](https://github.com/oriclabs/biolang/releases/tag/v1.9.1)
(`biolang-c-linux-x64.tar.gz`, `biolang-c-linux-arm64.tar.gz`,
`biolang-c-macos-arm64.tar.gz`, `biolang-c-macos-x64.tar.gz` or
`biolang-c-windows-x64.zip`) and unpack it. It holds `include/biolang.h`
and `lib/` with `libbiolang.so`, `libbiolang.dylib`, or `biolang.dll` and
its import library `biolang.lib`. On macOS, clear the quarantine flag of a
library a browser downloaded:
`xattr -dr com.apple.quarantine biolang-c-macos-arm64`.

## Build and run

From the repository root, with the unpacked folder:

```
./c/build.sh /path/to/biolang-c-linux-x64          # Linux, macOS, Git Bash
.\c\build.ps1 C:\path\to\biolang-c-windows-x64      # Windows PowerShell
```

or with CMake directly:

```
cmake -S c -B c/build -DBIOLANG_C_DIR=/path/to/biolang-c-linux-x64 -DCMAKE_BUILD_TYPE=Release
cmake --build c/build --config Release
```

On Windows, `build.ps1` uses MinGW-w64 (`-G "MinGW Makefiles"`) when
`mingw32-make` is on PATH, and otherwise CMake's default generator (Visual
Studio, linking `lib/biolang.lib`). The build writes one program per sample
into `c/build/`, named `<area>_<sample>`, and copies the library next to
them (the programs look for it there: `$ORIGIN` / `@loader_path` on Linux and
macOS, the program's folder on Windows).

Run a program from the repository root (programs read `data/` and write to
`out/c/`); they find the root by walking up to the folder that holds `data/`
and `expected/`, so they also run from inside `c/`:

```
c/build/sequences_basics
BIOLANG_C_DIR=/path/to/biolang-c-linux-x64 ./run-all.sh --impl c
python tools/run_samples.py --impl c --sample stats/ -v      # one area, with diffs
```

run-all builds into `out/bin/c/` with `BIOLANG_C_DIR`, then runs each
program from the repository root.

## Samples

| Sample | File | What it shows |
|---|---|---|
| sequences/hello_genomics | `sequences/hello_genomics.c` | Start here: the ten steps of the [first tutorial](https://biolang.dev/docs/tutorials/hello-genomics.html), from a DNA sequence to a small report |
| formats/fastq_qc | `formats/fastq_qc.c` | Then this: the nine steps of the [second tutorial](https://biolang.dev/docs/tutorials/fastq-pipeline.html): check, trim, filter and save sequencing reads |
| sequences/basics | `sequences/basics.c` | `$dna` values, validation (`try_call` on `dna()`), base counts, GC content, complements, transcription, translation |
| sequences/translation | `sequences/translation.c` | translation to the first stop codon and, with `to_stop` off, through stops; six frames; codon usage; a TTG start |
| sequences/kmers_motifs | `sequences/kmers_motifs.c` | k-mer and canonical k-mer counts ranked with qsort, motif positions, restriction sites, ORFs on both strands as structs |
| sequences/protein | `sequences/protein.c` | `$protein` values, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `sequences/alignment.c` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| sequences/hidden_patterns | `sequences/hidden_patterns.c` | binding sites by a weight matrix, a hidden Markov model as a JSON record, a multiple alignment |
| formats/fasta | `formats/fasta.c` | `read_fasta` as a table, per-record GC, N50, filtering in C, records written with `write_fasta` and read back |
| formats/fastq | `formats/fastq.c` | Phred decoding, mean quality, 3' trimming, a quality filter, `fastq_stats` of FASTQ text read by C |
| formats/vcf | `formats/vcf.c` | Variant values as `$handle` values: their fields read in C, the handles sent back to `is_snp`, `to_table` and `tstv_ratio` |
| formats/intervals | `formats/intervals.c` | BED overlaps, merging, coverage, nearest feature; tables passed back with `to_wire`; GFF genes as a BED table written in C |
| formats/sam | `formats/sam.c` | AlignedRead values as `$handle` values, their fields read in C, flagstat, FLAG bits, MAPQ filters |
| formats/alignment_files | `formats/alignment_files.c` | BAM and CRAM reads as a wire table, a region by its index, options as a JSON record, coverage from a bigWig file |
| formats/mass_spectra | `formats/mass_spectra.c` | mzML spectra as a table whose cells hold the lists of peaks, fragments, the total ion current |
| formats/genbank_alignments | `formats/genbank_alignments.c` | records and alignments as JSON, each CDS translated, EMBL and Clustal written and read back |
| formats/blast_protein | `formats/blast_protein.c` | BLAST XML as a wire table, `protein_properties`, `tm` with nearest-neighbour conditions |
| formats/database_lookups | `formats/database_lookups.c` | one record each from NCBI, Ensembl and GEO; needs the internet |
| tables/verbs | `tables/verbs.c` | an array of structs through filter and mutate in C, and as a wire table through group_by, arrange and select |
| tables/joins_pivot_missing | `tables/joins_pivot_missing.c` | joins, pivot_wider / pivot_longer, JSON `null` as nil, drop_null, fill_null, count_by |
| stats/descriptive | `stats/descriptive.c` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis of a `double[]` |
| stats/correlation_regression | `stats/correlation_regression.c` | Pearson (p-value from `pt`), Spearman, Kendall, simple regression, multiple regression on a table |
| stats/tests | `stats/tests.c` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions; options as JSON records |
| stats/multivariate | `stats/multivariate.c` | `$matrix` both ways: transpose, product, inverse, solve; PCA, k-means, a sparse matrix kept in the session |
| stats/copy_number | `stats/copy_number.c` | log2 ratios read by C, cut into segments (`cbs_segment`), the table passed on to `cn_call` |
| stats/mixed_models | `stats/mixed_models.c` | `lmer` and `glmer`: repeated measurements of patients, as numbers, yes or no, and counts |
| stats/populations | `stats/populations.c` | Hardy-Weinberg proportions, and Fst between two populations |
| stats/survival | `stats/survival.c` | `kaplan_meier`, `log_rank_test`, and `cox_ph` with two ways to treat ties |
| workflows/diff_expr | `workflows/diff_expr.c` | CPM computed in C, then a per-gene Welch test with Benjamini-Hochberg, ranked in C |
| workflows/variant_annotation | `workflows/variant_annotation.c` | an interval tree, a Variant handle per row sent back for its type and Ti/Tv, then released; counts per gene in C |
| workflows/enrichment | `workflows/enrichment.c` | over-representation analysis of GMT gene sets against gene lists read by C (`enrich`) |
| workflows/gene_set_scores | `workflows/gene_set_scores.c` | gene set enrichment analysis of a ranking (`gsea`) |
| workflows/rnaseq_models | `workflows/rnaseq_models.c` | design matrix from a formula, `nb_fit` and `nb_test`, `vst`, `gene_lm_fit` on log2 CPM made in C |
| workflows/shrunken_changes | `workflows/shrunken_changes.c` | `tmm_factors`, and log2 fold changes with and without shrinking (`nb_shrink`) |
| workflows/trees | `workflows/trees.c` | trees as tables of nodes: rooting, pruning, distances, neighbour joining, Robinson-Foulds |
| workflows/structures | `workflows/structures.c` | a structure as a table of atoms: torsion angles, contacts, surface, superposition |
| workflows/tumor | `workflows/tumor.c` | repeats that changed length (`msi_score`) and mutations for each million bases (`mutation_burden`) of two tumors (the [tutorial](https://biolang.dev/docs/tutorials/tumor-scores.html)) |
| visualization/plots | `visualization/plots.c` | histogram, box plots, scatter with fit, heatmap: the data printed, SVGs in `out/c/visualization/` |
| core/biolang_code | `core/biolang_code.c` | `bl_eval`, `bl_set` and `bl_call`: JSON in, results out, a BioLang function as a C function, a handle released, an error caught, one table job by calls and as a pipeline |
| core/errors_sessions | `core/errors_sessions.c` | errors as `{"ok": false}`, two sessions (one read with `bl_get` directly), functions from a .bl file |
| core/streams | `core/streams.c` | a FASTQ stream handle: take, skip, batches pulled with `stream_take`, a QC report per batch, running totals |
| core/utilities | `core/utilities.c` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists, sets, coordinates, ICD-10 |
| core/text_files | `core/text_files.c` | text read by C through lines, wc, grep, cut, uniq_count, paste; paths; a file written, appended to and read back |
| core/provenance | `core/provenance.c` | with_provenance records passed back as parents with `to_wire`, provenance chains, checkpoints |
| singlecell/qc_normalize | `singlecell/qc_normalize.c` | a sparse matrix handle, cell and gene QC tables, filtering in C, normalize_total + log1p, vst HVGs, pseudobulk |
| singlecell/cell_files | `singlecell/cell_files.c` | a 10x folder and an .h5ad file: its sparse matrix as a handle, its cells and genes as tables |
| singlecell/clusters | `singlecell/clusters.c` | Leiden groups of 200 cells, and a UMAP picture, a matrix read in C |

core/provenance has no reference and is compared with the other BioLang
implementations.

## C values to keep in mind

- Integers come back as JSON numbers without a fraction (`jint`), floats
  with one (`jnum`); a whole float such as a total of counts may arrive as
  `20772.0`, so `jint` also accepts it.
- Values with no plain form (streams, VCF variants, aligned reads, sparse
  matrices) stay in the session and come out as a handle:
  `{"$handle": n, "type": "Variant", "text": "...", "fields": {...}}`. Read
  the fields, and send the same JSON (or just `{"$handle": n}`) back as an
  argument. A handle lasts until the session closes or
  `bl_handle_release(session, n)`; release them in a loop that makes many.
- A C function cannot be passed to BioLang, so where a builtin takes a
  function (`filter`, `mutate`, `map`...) the samples do that step in C.
- What BioLang prints comes back in each result's `"output"` (the helper
  writes it to stdout); `bl_session_set_output` streams it instead.

## Testing a local build

Any folder with `include/biolang.h` and `lib/` works as `BIOLANG_C_DIR`. To
use a library built from a BioLang checkout (`cargo build --release -p
bl-ffi` gives `target/release/libbiolang.so`, `libbiolang.dylib` or
`biolang.dll` and `biolang.dll.lib`), make such a folder: copy
`crates/bl-ffi/include/biolang.h` to `include/`, and the library to `lib/`
(on Windows with MSVC, also the import library as `lib/biolang.lib`).
Then build as above with `BIOLANG_C_DIR` set to it. `open_session()` checks
that the library speaks interface version 1.
