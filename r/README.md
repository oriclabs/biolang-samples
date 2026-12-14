# R SDK samples

Each sample uses the `biolang` R package: the BioLang engine called from R.
The data starts as R vectors, lists, data frames and matrices; builtins are
called on them with `bl$name(...)`. BioLang code can be run too,
with `bl_eval()`: see [SDK methods or BioLang code?](../README.md#sdk-methods-or-biolang-code).
Every program prints exactly `expected/<area>/<sample>.txt`.

## Install

R 4.3 or later, then the package, version 1.9.1, from R-universe (binaries
for Windows, macOS and Linux):

```r
install.packages("biolang", repos = c("https://oriclabs.r-universe.dev", "https://cloud.r-project.org"))
```

No other packages are needed. The package's README describes how R values
map to BioLang values, errors and sessions.

## Run

From the repository root (programs read `data/` and write to `out/r/`):

```
Rscript r/sequences/basics.R
./run-all.sh --impl r                  # all R samples, compared with expected/
python tools/run_samples.py --impl r --sample stats/ -v   # one area, with diffs
```

`run-all` finds `Rscript` on `PATH`, or in the `RSCRIPT` environment variable.
A binary package built for a newer R patch release prints a "built under R
version" warning; it goes to standard error, which is not compared.

## Samples

| Sample | File | What it shows |
|---|---|---|
| sequences/hello_genomics | `sequences/hello_genomics.R` | Start here: the ten steps of the [first tutorial](https://biolang.dev/docs/tutorials/hello-genomics.html), from a DNA sequence to a small report |
| formats/fastq_qc | `formats/fastq_qc.R` | Then this: the nine steps of the [second tutorial](https://biolang.dev/docs/tutorials/fastq-pipeline.html): check, trim, filter and save sequencing reads |
| sequences/basics | `sequences/basics.R` | `bl_dna()`, validation, base counts, GC content, complements, transcription, translation |
| sequences/translation | `sequences/translation.R` | translation to and through stop codons, six frames, codon usage, a TTG start |
| sequences/kmers_motifs | `sequences/kmers_motifs.R` | k-mer and canonical k-mer counts, motif positions, restriction sites, ORFs on both strands |
| sequences/protein | `sequences/protein.R` | `bl_protein()`, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `sequences/alignment.R` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| formats/fasta | `formats/fasta.R` | FASTA as a data frame, per-record GC, N50, filtering, writing and reading back |
| formats/fastq | `formats/fastq.R` | Phred decoding, mean quality, 3' trimming, a quality filter, file statistics |
| formats/vcf | `formats/vcf.R` | Variant values, their fields with `to_record()`, SNP/indel counts, QUAL and INFO filters, Ti/Tv |
| formats/intervals | `formats/intervals.R` | BED overlaps, merging, coverage, nearest feature, GFF genes as BED intervals |
| formats/sam | `formats/sam.R` | SAM as a data frame, AlignedRead values, flagstat, FLAG bits, MAPQ filters |
| formats/genbank_alignments | `formats/genbank_alignments.R` | records and alignments as lists, each CDS translated, EMBL and Clustal written and read back |
| formats/blast_protein | `formats/blast_protein.R` | BLAST XML as a data frame, `protein_properties`, `tm` with nearest-neighbour conditions |
| tables/verbs | `tables/verbs.R` | a data frame through filter and mutate in R, and group_by, arrange and select |
| tables/joins_pivot_missing | `tables/joins_pivot_missing.R` | joins, pivot_wider / pivot_longer, NA as nil, drop_null, fill_null, count_by |
| stats/descriptive | `stats/descriptive.R` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis |
| stats/correlation_regression | `stats/correlation_regression.R` | Pearson, Spearman, Kendall, simple and multiple regression on a data frame |
| stats/tests | `stats/tests.R` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions |
| stats/multivariate | `stats/multivariate.R` | R matrices: transpose, product, inverse, solve; PCA, k-means, a sparse matrix |
| workflows/diff_expr | `workflows/diff_expr.R` | CPM in R, then a per-gene Welch test with Benjamini-Hochberg (diff_expr) |
| workflows/variant_annotation | `workflows/variant_annotation.R` | an interval tree, variant type and Ti/Tv per variant, counts per gene |
| workflows/enrichment | `workflows/enrichment.R` | over-representation analysis of GMT gene sets (enrich) |
| workflows/rnaseq_models | `workflows/rnaseq_models.R` | design matrix from a formula, `nb_fit` and `nb_test`, `vst`, `gene_lm_fit` on log2 CPM made in R |
| workflows/trees | `workflows/trees.R` | trees as data frames of nodes: rooting, pruning, a named distance matrix, neighbour joining, Robinson-Foulds |
| workflows/structures | `workflows/structures.R` | a structure as a data frame of atoms: torsion angles, contacts, surface, superposition |
| workflows/tumor | `workflows/tumor.R` | repeats that changed length (`msi_score`) and mutations for each million bases (`mutation_burden`) of two tumours, as data frames (the [tutorial](https://biolang.dev/docs/tutorials/tumor-scores.html)) |
| visualization/plots | `visualization/plots.R` | histogram, box plots, scatter with fit, heatmap: the data printed, SVGs in `out/r/visualization/` |
| singlecell/qc_normalize | `singlecell/qc_normalize.R` | a sparse count matrix handle from R rows, cell and gene QC as data frames, filtering, normalize_total + log1p, vst HVGs, pseudobulk |
| core/biolang_code | `core/biolang_code.R` | `bl_eval`, `bl_assign` and `bl_call`: R data in, results out, a BioLang `fn` as an R function, a Variant kept in the engine, an error caught, one table job by methods and as a pipeline |
| core/errors_sessions | `core/errors_sessions.R` | `biolang_error` conditions, separate sessions, functions from a .bl file called with `bl_call()` |
| core/streams | `core/streams.R` | a FASTQ stream handle: take, skip, batches pulled with `stream_take`, a QC report per batch, running totals |
| core/utilities | `core/utilities.R` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists, sets, coordinates, ICD-10 |
| core/text_files | `core/text_files.R` | lines, wc, grep with options as named lists, cut, uniq_count, paste, paths, writing, appending and reading a file |
| core/provenance | `core/provenance.R` | with_provenance records as named lists, provenance chains, checkpoint and resume_checkpoint |

formats/fastq, formats/vcf, formats/sam and core/utilities print what BioLang
itself prints, which differs from the references in one line each; the
catalogue entry of each sample says why.

## R values to keep in mind

- A vector of length one is sent as a single value. Wrap it in `I()` (or use
  `list()`) when BioLang should get a list of one.
- `5L` is a BioLang Int and `5` a Float; the samples pass counts, sizes and
  degrees of freedom as integers, as the `.bl` versions do.
- `NA` is nil. A named list is a record, a data frame a table, a matrix a
  matrix.
- Values R has no type for (streams, VCF variants, aligned reads, sparse
  matrices) come back as `bl_value` handles, which go back to BioLang
  unchanged; `bl$to_record(v)` gives a value's fields as a named list.

## Testing a local build

Install the package into a private library and point R at it with
`R_LIBS`, so the samples load that build instead of an installed release:

```
R CMD INSTALL --library=/path/to/rlib biolang_1.9.1.zip     # or a .tgz / source .tar.gz
export R_LIBS=/path/to/rlib
export RSCRIPT=/path/to/Rscript    # if Rscript is not on PATH
python tools/run_samples.py --impl r -v
```

A binary package from a GitHub release works the same way
(`install.packages("biolang_<version>.zip", repos = NULL, lib = "/path/to/rlib")`),
as does a source package built from a BioLang checkout (this needs Rust).
