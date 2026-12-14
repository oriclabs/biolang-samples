# JavaScript SDK samples

Each sample uses the `biolang` npm package: the BioLang engine compiled to
WebAssembly, called from JavaScript in Node or in a browser. The data starts
as JavaScript arrays, objects and strings; builtins are called on them as
methods of a session (`bl.gcContent(...)`). BioLang code can be run too,
with `bl.evalValue()`: see [SDK methods or BioLang code?](../README.md#sdk-methods-or-biolang-code).
Every program prints `expected/<area>/<sample>.txt`.

The WebAssembly build has 1,041 of BioLang's 1,265 builtins (the list is
`node_modules/biolang/wasm-builtins.json`; `bl.supports(name)` checks one at
run time). It cannot write files, start processes or call web APIs. Where a
sample needs something it lacks, the sample says so in its header comment.

## Install

Node.js 18 or later, then the package, version 1.9.1, from npm:

```
cd javascript
npm install
```

`biolang` has no dependencies and needs no compiler: the same WebAssembly
module serves Node and browsers. The package's README describes how
JavaScript values map to BioLang values (tables, matrices, sequences,
handles for large or engine-only values), errors and sessions.

## Run

From the repository root (programs read `data/` and write to
`out/javascript/`):

```
node javascript/sequences/basics.mjs
./run-all.sh --impl javascript                                   # all JavaScript samples
python tools/run_samples.py --impl javascript --sample stats/ -v  # one area, with diffs
```

The programs also run from inside `javascript/`: `lib/root.mjs` finds the
repository root by walking up to the folder that holds `data/` and
`expected/`, and the samples pass it to `BioLang.create({ cwd })`, the folder
relative paths are read from. run-all uses `node` from `PATH`, or the
program named by `NODE`.

## The browser page

`browser/index.html` runs five of the samples in a page, with no bundler: an
import map points `biolang` at the package's browser build. A browser has no
file system, so the page fetches the data files first and hands them to
BioLang through the synchronous `fetchSync` reader of `BioLang.create`. It
prints exactly the expected output of, in order: sequences/basics,
sequences/translation, tables/verbs, stats/tests and formats/intervals.

```
python -m http.server 8000        # from the repository root, then open
                                  # http://localhost:8000/javascript/browser/
node javascript/browser/check.mjs # runs the page in headless Chrome or Edge
```

`check.mjs` serves the repository root, loads the page with a headless
Chrome or Edge (set `BROWSER` to its path if it is not found) and prints
what the page wrote. To use the page without `npm install`, change the
import map to the published copy:
`"biolang": "https://cdn.jsdelivr.net/npm/biolang@1.9.1/browser.js"`.

## Samples

| Sample | File | What it shows |
|---|---|---|
| sequences/hello_genomics | `sequences/hello_genomics.mjs` | Start here: the ten steps of the [first tutorial](https://biolang.dev/docs/tutorials/hello-genomics.html), from a DNA sequence to a small report |
| formats/fastq_qc | `formats/fastq_qc.mjs` | Then this: the nine steps of the [second tutorial](https://biolang.dev/docs/tutorials/fastq-pipeline.html): check, trim, filter and save sequencing reads |
| sequences/basics | `sequences/basics.mjs` | `bl.dna()`, validation, base counts, GC content, complements, transcription, translation |
| sequences/translation | `sequences/translation.mjs` | translation to and through stop codons, six frames, codon usage, a TTG start |
| sequences/kmers_motifs | `sequences/kmers_motifs.mjs` | k-mer and canonical k-mer counts, motif positions, restriction sites, ORFs on both strands |
| sequences/protein | `sequences/protein.mjs` | `bl.protein()`, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `sequences/alignment.mjs` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| formats/fasta | `formats/fasta.mjs` | FASTA rows as objects, per-record GC, totals, N50, filtering in JavaScript; no writing (see below) |
| formats/fastq | `formats/fastq.mjs` | Phred decoding, mean quality, 3' trimming, a quality filter, statistics of FASTQ text read by Node |
| formats/vcf | `formats/vcf.mjs` | Variants as table rows and as handles, SNP/indel counts, QUAL and INFO filters, Ti/Tv |
| formats/intervals | `formats/intervals.mjs` | BED overlaps, merging, coverage, nearest feature, GFF genes as BED intervals built in JavaScript |
| formats/sam | `formats/sam.mjs` | SAM rows, AlignedRead handles and their fields, flagstat, FLAG bits, MAPQ filters |
| formats/genbank_alignments | `formats/genbank_alignments.mjs` | records and alignments as objects, each CDS translated, EMBL and Clustal as text and back (no files, see below) |
| formats/blast_protein | `formats/blast_protein.mjs` | BLAST XML as rows, `proteinProperties`, `tm` with nearest-neighbour conditions |
| tables/verbs | `tables/verbs.mjs` | an array of objects as a table through filter, mutate, group_by + summarize, arrange, sort_by, select, with JavaScript functions |
| tables/joins_pivot_missing | `tables/joins_pivot_missing.mjs` | joins, pivot_wider / pivot_longer, `null` as nil, drop_null, fill_null, count_by |
| stats/descriptive | `stats/descriptive.mjs` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis |
| stats/correlation_regression | `stats/correlation_regression.mjs` | Pearson, Spearman, Kendall, simple regression, multiple regression on a table of arrays |
| stats/tests | `stats/tests.mjs` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions; options as objects |
| stats/multivariate | `stats/multivariate.mjs` | matrices from nested arrays: transpose, product, inverse, solve; PCA, k-means, a sparse matrix handle |
| workflows/diff_expr | `workflows/diff_expr.mjs` | CPM in JavaScript, then a per-gene Welch test with Benjamini-Hochberg (`diff_expr`) |
| workflows/variant_annotation | `workflows/variant_annotation.mjs` | Variant values made from JavaScript rows, an interval tree, variant type and Ti/Tv, counts per gene |
| workflows/rnaseq_models | `workflows/rnaseq_models.mjs` | design matrix from a formula, `nbFit` and `nbTest`, `vst`, `geneLmFit` on log2 CPM made in JavaScript |
| workflows/trees | `workflows/trees.mjs` | trees as tables of nodes: rooting, pruning, a `BioMatrixValue` of distances made in JavaScript (see below), neighbour joining, Robinson-Foulds |
| workflows/structures | `workflows/structures.mjs` | a structure as a table of atoms: torsion angles, contacts, surface, superposition |
| workflows/tumor | `workflows/tumor.mjs` | repeats that changed length (`msiScore`) and mutations for each million bases (`mutationBurden`) of two tumours (the [tutorial](https://biolang.dev/docs/tutorials/tumor-scores.html)) |
| visualization/plots | `visualization/plots.mjs` | histogram, box plots, scatter with fit, heatmap: the data printed, SVG text from BioLang saved by Node in `out/javascript/visualization/` |
| singlecell/qc_normalize | `singlecell/qc_normalize.mjs` | a sparse matrix handle, cell and gene QC tables, filtering, normalize_total + log1p, vst HVGs, pseudobulk |
| core/biolang_code | `core/biolang_code.mjs` | `evalValue`, `setValue` and `callValue`: JavaScript data in, results out, a BioLang `fn` as a JavaScript function, a handle disposed, an error caught, one table job by methods and as a pipeline |
| core/errors_sessions | `core/errors_sessions.mjs` | BioLang errors as exceptions, two separate sessions, a `.bl` file registered as a module and imported |
| core/streams | `core/streams.mjs` | a FASTQ stream handle: take, skip, batches pulled with `stream_take`, a QC report per batch, running totals |
| core/utilities | `core/utilities.mjs` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists with JavaScript lambdas, sets, coordinates, ICD-10 |
| core/text_files | `core/text_files.mjs` | lines, wc, grep with options as objects, cut, uniq_count, paste; no paths or files (see below) |
| core/provenance | `core/provenance.mjs` | with_provenance records as objects, provenance chains, checkpoint; no saved checkpoint to resume (see below) |

Not done, or done in part, because the WebAssembly build lacks something:

- workflows/enrichment: `enrich`, `read_gmt` and `read_lines` are not in
  the build, so there is no JavaScript version.
- formats/fasta: `write_fasta` and `mkdir` are not in the build (no file
  writing), so the last step, writing the kept records and reading them back,
  is left out; `fasta_stats` is not either, so the totals come from
  `sum`, `min`, `max`, `mean` and `median` of the columns.
- formats/vcf: `variant_stats` is not in the build, so the transition and
  transversion counts are left out (the Ti/Tv ratios are printed).
- formats/fastq, formats/intervals, formats/sam: `parse_qual`, `parse_attr`
  and `sam_header` are not in the build; the samples decode the quality
  string, split the GFF attributes and read the `@SQ` lines in JavaScript.
- core/text_files: the build has no file system, and `path_join`,
  `file_exists`, `basename`, `extension`, `mkdir`, `write_lines`,
  `append_text`, `read_lines` and `count_lines` are not in it, so the path
  lines and the last step, writing a file, appending to it and reading it
  back, are left out.
- core/provenance: `checkpoint` returns its value but saves nothing, and
  `resume_checkpoint` returns `null`, so the two lines that read a saved
  checkpoint back are left out.
- singlecell/qc_normalize: `read_lines` is not in the build, so the gene
  list is `lines(read_text(...))`.
- formats/genbank_alignments: no file writing, so the record and the
  alignment are written to text (`genbank_text`, `alignment_text`) and read
  back from it; `conservation_scores` is not in the build, so the columns are
  compared in JavaScript.
- workflows/trees: `distance_matrix` is not in the build, so the sample
  works Kimura's distances out itself and passes them on as a matrix.
- `read_tsv` used to fail in the build ("operation not supported on this
  platform"), so most samples read `.tsv` files with `read_csv`.
  workflows/rnaseq_models uses `read_tsv`, which works in 1.9.0.

formats/fastq, formats/vcf, formats/sam and core/utilities print the same
wrong answers as the BioLang versions; their catalogue entries say why.

## Testing a local build

The samples import the bare name `biolang`, so they use whatever copy is in
`javascript/node_modules/biolang`. To test an unpublished build, install it
from a folder or a packed tarball without changing `package.json`:

```
cd javascript
npm install --no-save /path/to/biolang-package-folder   # or /path/to/biolang-1.9.1.tgz
```

`npm pack` in the SDK's `npm/` folder (after building the WebAssembly
module) makes such a tarball. A later plain `npm install` puts the published
version back. The browser page loads the same copy through its import map.
