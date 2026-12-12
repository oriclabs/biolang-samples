# .NET SDK samples

Each sample uses the `BioLang` NuGet package: the BioLang engine, a native
library the package carries, called from C#. The data starts as .NET
records, lists, arrays and strings; builtins are called on it as methods of
a `Session` (`session.GcContent(Wire.Dna("ATGC"))`), and code that is
naturally BioLang (a pipeline with lambdas such as `filter(|r| ...)`, a `fn`
definition) runs with `session.Eval(...)` on variables set with
`session.Set(...)`. Every program prints `expected/<area>/<sample>.txt`.

The folder is one console project: `Program.cs` runs the sample named on the
command line, and each sample is a static class marked
`[Sample("area/sample")]` with a `Run()` method. `Common.cs` has the paths
and the two number formats the output uses.

## Install

The .NET 8 SDK or later, then the package, version 1.9.0, from NuGet. The
project file already refers to it:

```
cd dotnet
dotnet add package BioLang --version 1.9.0     # already in BioLangSamples.csproj
```

The package carries the engine for Windows x64, Linux x64 and arm64 (glibc
2.28 or later) and macOS (Intel and Apple silicon), so there is nothing else
to install. `NuGet.config` lists only nuget.org, so a restore never waits on
a private feed configured elsewhere on the machine. The package's README
describes the wire format values cross in, errors and sessions.

## Run

From the repository root (programs read `data/` and write to `out/dotnet/`):

```
dotnet run --project dotnet -- sequences/basics
./run-all.sh --impl dotnet                                   # all .NET samples
python tools/run_samples.py --impl dotnet --sample stats/ -v  # one area, with diffs
```

run-all builds the project once (`dotnet build -c Release` into
`out/bin/dotnet/`) and runs the program once per sample. The programs also
run from inside `dotnet/`: `Common.Root` walks up to the folder that holds
`data/` and `expected/`.

## Samples

| Sample | File | What it shows |
|---|---|---|
| sequences/basics | `Sequences/Basics.cs` | `Wire.Dna`, validation (a `BioLangException` from `Dna`), base counts, GC content, complements, transcription, translation |
| sequences/translation | `Sequences/Translation.cs` | translation to and through stop codons (a lambda pipeline in `Eval`), six frames, codon usage, a TTG start |
| sequences/kmers_motifs | `Sequences/KmersMotifs.cs` | k-mer and canonical k-mer counts ranked in LINQ, motif positions, restriction sites, ORFs on both strands as records |
| sequences/protein | `Sequences/Protein.cs` | `Wire.Protein`, composition, integer peptide masses, linear and cyclic spectra |
| sequences/alignment | `Sequences/Alignment.cs` | global and local alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance |
| formats/fasta | `Formats/Fasta.cs` | FASTA rows as records, per-record GC, N50, filtering in LINQ, a table built with `Wire.Table` written and read back |
| formats/fastq | `Formats/Fastq.cs` | Phred decoding, mean quality, 3' trimming, a quality filter, statistics of FASTQ text read by .NET |
| formats/vcf | `Formats/Vcf.cs` | Variant values kept in the session, lambdas in `Eval`, `to_table()` out to .NET and back in, Ti/Tv |
| formats/intervals | `Formats/Intervals.cs` | BED overlaps, merging, coverage, nearest feature, GFF genes as BED intervals built in .NET |
| formats/sam | `Formats/Sam.cs` | the SAM table set into the session, AlignedRead values there, flagstat, FLAG bits decoded in C#, MAPQ filters |
| formats/genbank_alignments | `Formats/GenbankAlignments.cs` | records and alignments as `JsonObject`, each CDS translated, EMBL and Clustal written and read back |
| formats/blast_protein | `Formats/BlastProtein.cs` | BLAST XML as a `Table`, `ProteinProperties`, `Tm` with nearest-neighbour conditions |
| tables/verbs | `Tables/Verbs.cs` | a list of records as a table through filter, mutate, group_by + summarize, arrange, sort_by, select |
| tables/joins_pivot_missing | `Tables/JoinsPivotMissing.cs` | joins, pivot_wider / pivot_longer, a null `double?` as nil, drop_null, fill_null, count_by |
| stats/descriptive | `Stats/Descriptive.cs` | mean, median, sd, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis of a `double[]` |
| stats/correlation_regression | `Stats/CorrelationRegression.cs` | Pearson (p-value from `Pt`), Spearman, Kendall, simple regression, multiple regression on a table |
| stats/tests | `Stats/Tests.cs` | t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment, distributions; options as `JsonObject` |
| stats/multivariate | `Stats/Multivariate.cs` | `double[][]` as matrices: transpose, product, inverse, solve; PCA, k-means, a sparse matrix |
| workflows/diff_expr | `Workflows/DiffExpr.cs` | CPM in `Eval`, then a per-gene Welch test with Benjamini-Hochberg (`DiffExpr`), ranked in LINQ |
| workflows/variant_annotation | `Workflows/VariantAnnotation.cs` | an interval tree, a BioLang `fn` called by name per variant, counts per gene in LINQ |
| workflows/enrichment | `Workflows/Enrichment.cs` | over-representation analysis of GMT gene sets against gene lists read by .NET (`Enrich`) |
| workflows/rnaseq_models | `Workflows/RnaseqModels.cs` | design matrix from a formula, `NbFit` and `NbTest`, `Vst`, `GeneLmFit` on log2 CPM made in C# |
| workflows/trees | `Workflows/Trees.cs` | trees as tables of nodes: rooting, pruning, distances, neighbour joining, Robinson-Foulds |
| workflows/structures | `Workflows/Structures.cs` | a structure as a table of atoms: torsion angles, contacts, surface, superposition |
| visualization/plots | `Visualization/Plots.cs` | histogram, box plots, scatter with fit, heatmap: the data printed, SVGs in `out/dotnet/visualization/` |
| singlecell/qc_normalize | `Singlecell/QcNormalize.cs` | a sparse matrix kept in the session, QC tables out to .NET, filtering in LINQ, normalize_total + log1p, vst HVGs, pseudobulk |
| core/errors_sessions | `Core/ErrorsSessions.cs` | `BioLangException`, two sessions, functions from a .bl file called with `Session.Call()` |
| core/streams | `Core/Streams.cs` | a lazy FASTQ stream kept in the session: take, skip, batches, running totals |
| core/utilities | `Core/Utilities.cs` | strings, regex, hashes, dates, JSON, records, type checks, maths, lists, sets, coordinates, ICD-10 |
| core/text_files | `Core/TextFiles.cs` | lines, wc, grep with options as `JsonObject`, cut, uniq_count, paste, paths, writing, appending and reading a file |
| core/provenance | `Core/Provenance.cs` | with_provenance records as `JsonObject`, provenance chains, checkpoint and resume_checkpoint |

formats/fastq, formats/vcf, formats/sam and core/utilities print what BioLang
itself prints, which differs from the references in one line each; the
catalogue entry of each sample says why.

## .NET values to keep in mind

- A method returns the value in BioLang's JSON wire format, a `JsonNode?`:
  numbers, strings, booleans, arrays and objects (records) as plain JSON,
  and the other types tagged: `{"$dna": "..."}`, `{"$table": {"columns",
  "rows"}}`, `{"$matrix": {"nrow", "ncol", "data"}}`, `{"$map": {...}}`,
  `{"$set": [...]}`. `Common.Letters` reads a sequence and `Common.Rows` a
  table; casts such as `(double)node` and `(long)node` read numbers.
- Arguments are `JsonNode?` too: strings, numbers and booleans convert on
  their own; `Wire.Dna`, `Wire.Protein`, `Wire.Table`, `Wire.Set` and
  `Wire.From` (lists, arrays, dictionaries) make the rest. `null` is nil.
- System.Text.Json writes a whole `double` such as `4.0` as `4`, which
  BioLang reads as an Int. None of these samples prints a different result
  because of it (an Int divides and averages like the Float here), but send
  a value with a fraction, or build the JSON text yourself, where the type
  matters.
- Values with no wire form (streams, VCF variants, aligned reads, sparse
  matrices) come back as `{"$opaque": ...}` and cannot be sent back. The
  samples keep them in the session and work on them with `Eval`, or turn
  them into a plain value with a builtin (`to_table()`).
- A C# lambda cannot be passed to BioLang; write the lambda in BioLang and
  run it with `Eval`.

## Before 1.9.0 is published / testing a local build

The project needs `BioLang` 1.9.0 from some package source. Put a local
`BioLang.1.9.0.nupkg` (from a GitHub release, or `dotnet pack` of
`sdk/dotnet/BioLang` in a BioLang checkout after building the native
library) in a folder, and add that folder as a source for the restore.
Use a separate package cache, so the local package does not stay in the
global cache under the same version as the published one:

```
export NUGET_PACKAGES=/path/to/private-cache
dotnet build dotnet -p:RestoreAdditionalProjectSources=/path/to/folder-with-nupkg
export BIOLANG_NUGET_SOURCE=/path/to/folder-with-nupkg     # run-all passes it the same way
python tools/run_samples.py --impl dotnet -v
```
