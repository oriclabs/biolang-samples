# Python SDK samples

Each sample uses the `biolang` Python package: the BioLang engine called from
Python. The data starts as Python lists, dicts, strings, pandas DataFrames
and NumPy arrays; builtins are called on them as functions of the module
(`bl.gc_content(...)`). BioLang code can be run too, with
`Session.eval()`: see [SDK methods or BioLang code?](../README.md#sdk-methods-or-biolang-code).
Every program prints `expected/<area>/<sample>.txt`.

## Install

Python 3.9 or later, then the package, version 1.9.1, from PyPI (wheels for
Windows x64, Linux x86_64 and aarch64, and macOS), with pandas and NumPy:

```
python -m venv python/.venv
python/.venv/bin/pip install -r python/requirements.txt     # Windows: python\.venv\Scripts\pip
```

`biolang` itself has no required dependencies; pandas and NumPy are only
needed by the samples that pass DataFrames or arrays. The package's README
describes how Python values map to BioLang values, errors and sessions.

## Run

From the repository root (programs read `data/` and write to `out/python/`):

```
python python/sequences/basics.py
PYTHON=python/.venv/bin/python ./run-all.sh --impl python                    # all Python samples
python tools/run_samples.py --impl python --sample stats/ -v                   # one area, with diffs
```

run-all runs these programs with the interpreter named by `PYTHON`, or with
`python` if that is not set.

## Samples

| Sample | File | What it shows |
|---|---|---|
| sequences/hello_genomics | `sequences/hello_genomics.py` | Start here: the ten steps of the [first tutorial](https://biolang.dev/docs/tutorials/hello-genomics.html), from a DNA sequence to a small report |
| formats/fastq_qc | `formats/fastq_qc.py` | Then this: the nine steps of the [second tutorial](https://biolang.dev/docs/tutorials/fastq-pipeline.html): check, trim, filter and save sequencing reads |
| sequences/basics | `sequences/basics.py` | `bl.DNA`, validation with `bl.dna()`, base counts, GC content, complements, transcription, translation |
| sequences/translation | `sequences/translation.py` | translation to and through stop codons, six frames, codon usage, a TTG start |
| sequences/kmers_motifs | `sequences/kmers_motifs.py` | k-mer and canonical k-mer counts, motif positions, restriction sites, ORFs on both strands |
| sequences/protein | `sequences/protein.py` | `bl.Protein`, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `sequences/alignment.py` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| sequences/hidden_patterns | `sequences/hidden_patterns.py` | binding sites by a weight matrix, a hidden Markov model as a dict, a multiple alignment |
| formats/fasta | `formats/fasta.py` | FASTA rows as dicts, per-record GC, N50, filtering in Python, writing a list of dicts and reading back |
| formats/fastq | `formats/fastq.py` | Phred decoding, mean quality, 3' trimming, a quality filter, statistics of FASTQ text read by Python |
| formats/vcf | `formats/vcf.py` | Variant values and their fields, SNP/indel counts, QUAL and INFO filters, Ti/Tv |
| formats/intervals | `formats/intervals.py` | BED overlaps, merging, coverage, nearest feature, GFF genes as a pandas DataFrame of BED intervals |
| formats/sam | `formats/sam.py` | SAM rows, AlignedRead values and their fields, flagstat, FLAG bits, MAPQ filters |
| formats/alignment_files | `formats/alignment_files.py` | BAM and CRAM reads, a region by its index, coverage from a bigWig file |
| formats/mass_spectra | `formats/mass_spectra.py` | mzML spectra as dicts that hold the lists of peaks, fragments, the total ion current |
| formats/genbank_alignments | `formats/genbank_alignments.py` | records and alignments as dicts, each CDS translated, EMBL and Clustal written and read back |
| formats/blast_protein | `formats/blast_protein.py` | BLAST XML as a pandas data frame, `protein_properties`, `tm` with nearest-neighbour conditions |
| formats/database_lookups | `formats/database_lookups.py` | one record each from NCBI, Ensembl and GEO; needs the internet |
| tables/verbs | `tables/verbs.py` | a DataFrame through filter and mutate in pandas, and group_by, arrange and select |
| tables/joins_pivot_missing | `tables/joins_pivot_missing.py` | joins, pivot_wider / pivot_longer, None/NaN as nil, drop_null, fill_null, count_by |
| stats/descriptive | `stats/descriptive.py` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis |
| stats/correlation_regression | `stats/correlation_regression.py` | Pearson, Spearman, Kendall, simple regression, multiple regression on a DataFrame |
| stats/tests | `stats/tests.py` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions; options as dicts |
| stats/multivariate | `stats/multivariate.py` | NumPy arrays as matrices: transpose, product, inverse, solve; PCA, k-means, a sparse matrix |
| stats/copy_number | `stats/copy_number.py` | log2 ratios cut into segments (`cbs_segment`), the table passed on to `cn_call` |
| stats/mixed_models | `stats/mixed_models.py` | `lmer` and `glmer`: repeated measurements of patients, as numbers, yes or no, and counts |
| stats/populations | `stats/populations.py` | Hardy-Weinberg proportions, and Fst between two populations |
| stats/survival | `stats/survival.py` | `kaplan_meier`, `log_rank_test`, and `cox_ph` with two ways to treat ties |
| workflows/diff_expr | `workflows/diff_expr.py` | CPM in pandas, then a per-gene Welch test with Benjamini-Hochberg (`diff_expr`) |
| workflows/variant_annotation | `workflows/variant_annotation.py` | variants from pandas as Variant values, an interval tree, variant type and Ti/Tv, counts per gene |
| workflows/enrichment | `workflows/enrichment.py` | over-representation analysis of gene sets parsed from GMT in Python (`enrich`) |
| workflows/gene_set_scores | `workflows/gene_set_scores.py` | gene set enrichment analysis of a ranking (`gsea`) |
| workflows/rnaseq_models | `workflows/rnaseq_models.py` | design matrix from a formula, `nb_fit` and `nb_test`, `vst`, `gene_lm_fit` on log2 CPM made in pandas |
| workflows/shrunken_changes | `workflows/shrunken_changes.py` | `tmm_factors`, and log2 fold changes with and without shrinking (`nb_shrink`) |
| workflows/trees | `workflows/trees.py` | trees as tables of nodes: rooting, pruning, distances, neighbour joining, Robinson-Foulds |
| workflows/structures | `workflows/structures.py` | a structure as a data frame of atoms: torsion angles, contacts, surface, superposition |
| visualization/plots | `visualization/plots.py` | histogram, box plots, scatter with fit, heatmap: the data printed, SVGs in `out/python/visualization/` |
| singlecell/qc_normalize | `singlecell/qc_normalize.py` | a sparse count matrix from pandas rows, cell and gene QC, filtering, normalize_total + log1p, vst HVGs, pseudobulk |
| singlecell/cell_files | `singlecell/cell_files.py` | a 10x folder and an .h5ad file: the sparse matrix, its cells and genes as tables |
| singlecell/clusters | `singlecell/clusters.py` | a UMAP picture of cells and their clusters (`umap`, `leiden_cluster`) |
| core/biolang_code | `core/biolang_code.py` | `eval`, `session["x"] = ...` and `call`: Python and pandas data in, results out, a BioLang `fn` as a Python function, a Variant kept in the engine, an error caught, one table job by methods and as a pipeline |
| core/errors_sessions | `core/errors_sessions.py` | `bl.BioLangError`, separate sessions, functions imported from a .bl file and called with `Session.call()` |
| core/streams | `core/streams.py` | a FASTQ stream handle: take, skip, batches pulled with `stream_take`, a QC report per batch, running totals |
| core/utilities | `core/utilities.py` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists, sets, coordinates, ICD-10 |
| core/text_files | `core/text_files.py` | lines, wc, grep with options as dicts, cut, uniq_count, paste, paths, writing, appending and reading a file |
| core/provenance | `core/provenance.py` | with_provenance records as dicts, provenance chains, checkpoint and resume_checkpoint |

## Python values to keep in mind

- A BioLang record comes back as a `dict`, a list as a `list`, a set as a
  `set` (sort it before printing), a table as `bl.Table` (`.to_pandas()`,
  `.to_dicts()`), a matrix as `bl.Matrix` (`.to_numpy()`).
- `bl.DNA("...")` is checked when a builtin first receives it; `bl.dna("...")`
  checks it at once and raises `bl.BioLangError`.
- Values Python has no type for (streams, VCF variants, aligned reads,
  intervals, sparse matrices) come back as `bl.Value` handles, which go back
  to BioLang as they are. A value's fields read as attributes (`v.pos`,
  `v.info["DP"]`). A `for` loop goes through a stream one record at a
  time, and `bl.stream_take()` pulls many at once, which is faster.
- A Python function cannot be passed to BioLang, so where a builtin takes a
  function (`filter`, `mutate`, `map`...) the samples do that step in Python
  or pandas.
- Module-level calls (`bl.gc_content(...)`, `bl.eval(...)`) share one session;
  `bl.Session()` makes a separate one.

## Testing a local build

Install the wheel (or a build from a BioLang checkout) into a separate virtual
environment and point run-all at that interpreter with `PYTHON`:

```
python -m venv /path/to/venv
/path/to/venv/bin/pip install /path/to/biolang-1.9.1-<platform>.whl pandas numpy
export PYTHON=/path/to/venv/bin/python      # Windows: /path/to/venv/Scripts/python.exe
python tools/run_samples.py --impl python -v
```

A wheel from a GitHub release works the same way. To build from a BioLang
checkout (this needs Rust), run `pip install maturin` and then
`maturin develop` in `crates/bl-py` with the virtual environment active.
