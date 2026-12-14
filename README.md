# BioLang samples

[![Samples](https://github.com/oriclabs/biolang-samples/actions/workflows/samples.yml/badge.svg)](https://github.com/oriclabs/biolang-samples/actions/workflows/samples.yml)

Each sample here is written ten times, to the same specification:

- once in plain BioLang (run with `bl run`);
- once with each BioLang SDK: Python, R, JavaScript, .NET, Go, Dart and C;
- once with Biopython, and once with R and Bioconductor, without BioLang.

The Biopython and Bioconductor versions are the references. The expected
output of a sample (`expected/<area>/<sample>.txt`) is what those two print,
and they must agree with each other. `run-all` then checks that BioLang
reproduces that output through every way of running it. The output is never
taken from BioLang itself.

## Start here: Hello Genomics

Ten small steps, from a DNA sequence to a short report: GC content, reverse
complement, transcription, translation, slices and a function of your own.
They follow the [first tutorial](https://biolang.dev/docs/tutorials/hello-genomics.html).
Pick the language you know:
[Python](python/sequences/hello_genomics.py),
[R](r/sequences/hello_genomics.R),
[JavaScript](javascript/sequences/hello_genomics.mjs),
[C#](dotnet/Sequences/HelloGenomics.cs),
[Go](go/sequences/hello_genomics/main.go),
[Dart](dart/bin/sequences/hello_genomics.dart),
[C](c/sequences/hello_genomics.c) or
[BioLang](bl/sequences/hello_genomics.bl).

Every version prints [the same result](expected/sequences/hello_genomics.txt),
which comes from [Biopython](biopython/sequences/hello_genomics.py) and
[Bioconductor](bioconductor/sequences/hello_genomics.R).

Then do the same with a small practice file of sequencing reads: check, trim, filter and save a
FASTQ file in nine steps, in
[Python](python/formats/fastq_qc.py),
[R](r/formats/fastq_qc.R),
[JavaScript](javascript/formats/fastq_qc.mjs),
[C#](dotnet/Formats/FastqQc.cs),
[Go](go/formats/fastq_qc/main.go),
[Dart](dart/bin/formats/fastq_qc.dart),
[C](c/formats/fastq_qc.c) or
[BioLang](bl/formats/fastq_qc.bl).

Next, work with a table of genes: choose, filter, sort, group, join, reshape and save it in nine steps, in
[Python](python/tables/gene_table.py),
[R](r/tables/gene_table.R),
[JavaScript](javascript/tables/gene_table.mjs),
[C#](dotnet/Tables/GeneTable.cs),
[Go](go/tables/gene_table/main.go),
[Dart](dart/bin/tables/gene_table.dart),
[C](c/tables/gene_table.c) or
[BioLang](bl/tables/gene_table.bl).

Then test a small trial of 15 patients: describe, compare groups, fit a line and correct for many tests, in
[Python](python/stats/trial.py),
[R](r/stats/trial.R),
[JavaScript](javascript/stats/trial.mjs),
[C#](dotnet/Stats/Trial.cs),
[Go](go/stats/trial/main.go),
[Dart](dart/bin/stats/trial.dart),
[C](c/stats/trial.c) or
[BioLang](bl/stats/trial.bl).

Then read the variants of one person from a VCF file, keep the good ones and find the genes they are in, in
[Python](python/formats/patient_variants.py),
[R](r/formats/patient_variants.R),
[JavaScript](javascript/formats/patient_variants.mjs),
[C#](dotnet/Formats/PatientVariants.cs),
[Go](go/formats/patient_variants/main.go),
[Dart](dart/bin/formats/patient_variants.dart),
[C](c/formats/patient_variants.c) or
[BioLang](bl/formats/patient_variants.bl).

Next, find the genes a steroid switches on or off in a real RNA-seq study, in
[Python](python/workflows/steroid_genes.py),
[R](r/workflows/steroid_genes.R),
[JavaScript](javascript/workflows/steroid_genes.mjs),
[C#](dotnet/Workflows/SteroidGenes.cs),
[Go](go/workflows/steroid_genes/main.go),
[Dart](dart/bin/workflows/steroid_genes.dart),
[C](c/workflows/steroid_genes.c) or
[BioLang](bl/workflows/steroid_genes.bl).

Then, weigh and compare the proteins of haemoglobin, and make the change behind sickle cell, in
[Python](python/sequences/haemoglobin.py),
[R](r/sequences/haemoglobin.R),
[JavaScript](javascript/sequences/haemoglobin.mjs),
[C#](dotnet/Sequences/Haemoglobin.cs),
[Go](go/sequences/haemoglobin/main.go),
[Dart](dart/bin/sequences/haemoglobin.dart),
[C](c/sequences/haemoglobin.c) or
[BioLang](bl/sequences/haemoglobin.bl).

Next, find the pathways those steroid genes share, in
[Python](python/workflows/pathways.py),
[R](r/workflows/pathways.R),
[JavaScript](javascript/workflows/pathways.mjs),
[C#](dotnet/Workflows/Pathways.cs),
[Go](go/workflows/pathways/main.go),
[Dart](dart/bin/workflows/pathways.dart),
[C](c/workflows/pathways.c) or
[BioLang](bl/workflows/pathways.bl).

Then draw those genes: a histogram, a volcano plot, a heatmap and a box plot, in
[Python](python/visualization/steroid_plots.py),
[R](r/visualization/steroid_plots.R),
[JavaScript](javascript/visualization/steroid_plots.mjs),
[C#](dotnet/Visualization/SteroidPlots.cs),
[Go](go/visualization/steroid_plots/main.go),
[Dart](dart/bin/visualization/steroid_plots.dart),
[C](c/visualization/steroid_plots.c) or
[BioLang](bl/visualization/steroid_plots.bl).

Then find our closest relative among the apes from one gene, in
[Python](python/sequences/apes.py),
[R](r/sequences/apes.R),
[JavaScript](javascript/sequences/apes.mjs),
[C#](dotnet/Sequences/Apes.cs),
[Go](go/sequences/apes/main.go),
[Dart](dart/bin/sequences/apes.dart),
[C](c/sequences/apes.c) or
[BioLang](bl/sequences/apes.bl).

Then go through a big FASTQ file in batches, without loading it, in
[Python](python/formats/big_fastq.py),
[R](r/formats/big_fastq.R),
[JavaScript](javascript/formats/big_fastq.mjs),
[C#](dotnet/Formats/BigFastq.cs),
[Go](go/formats/big_fastq/main.go),
[Dart](dart/bin/formats/big_fastq.dart),
[C](c/formats/big_fastq.c) or
[BioLang](bl/formats/big_fastq.bl).

Then score two tumors: how many of their short repeats changed, and how many mutations they have, in
[Python](python/workflows/tumor.py),
[R](r/workflows/tumor.R),
[JavaScript](javascript/workflows/tumor.mjs),
[C#](dotnet/Workflows/Tumor.cs),
[Go](go/workflows/tumor/main.go),
[Dart](dart/bin/workflows/tumor.dart),
[C](c/workflows/tumor.c) or
[BioLang](bl/workflows/tumor.bl).

Then follow one mutation through NCBI, Ensembl, UniProt, KEGG and PDB (this one
needs the internet), in
[Python](python/formats/databases.py),
[R](r/formats/databases.R),
[JavaScript](javascript/formats/databases.mjs),
[C#](dotnet/Formats/Databases.cs),
[Go](go/formats/databases/main.go),
[Dart](dart/bin/formats/databases.dart),
[C](c/formats/databases.c) or
[BioLang](bl/formats/databases.bl).

Last, see what p53 holds together in a network of proteins, in
[Python](python/workflows/graphs.py),
[R](r/workflows/graphs.R),
[JavaScript](javascript/workflows/graphs.mjs),
[C#](dotnet/Workflows/Graphs.cs),
[Go](go/workflows/graphs/main.go),
[Dart](dart/bin/workflows/graphs.dart),
[C](c/workflows/graphs.c) or
[BioLang](bl/workflows/graphs.bl).

## What the samples cover

The samples cover:

- sequences;
- the common file formats (FASTA, FASTQ, VCF, BED/GFF, SAM, GenBank, Stockholm
  and Clustal alignments, BLAST results, PDB and mmCIF);
- tables and statistics;
- six small workflows (differential expression gene by gene and by negative
  binomial and linear models, variant annotation, enrichment, trees, protein
  structures);
- single-cell quality control and normalisation;
- plots;
- streams, text files, errors and sessions, and provenance.

Three mobile apps run all the samples but one on a phone: [Flutter](mobile/flutter/README.md)
(Dart), [.NET MAUI](mobile/maui/README.md) and [React Native](mobile/react-native/README.md)
(JavaScript). See [BioLang on a phone](mobile/README.md).

The SDK guides are at https://biolang.dev/docs/tools/sdks.html.

## Samples

Every output is checked by run-all against the reference output: Biopython and
Bioconductor, or the one of them that can do the task. Numbers are compared
within rounding. `n/a` means the language cannot do that sample, and the
sample's catalogue entry says why.

<!-- samples:start -->
| sample | bl | Python | R | JavaScript | .NET | Go | Dart | C | Biopython | Bioconductor |
|---|---|---|---|---|---|---|---|---|---|---|
| [core/biolang_code](catalogue/core/biolang_code.json)<br>Running BioLang code from an SDK: data in, results out, a BioLang function called like any other, and one table job both ways | [biolang_code.bl](bl/core/biolang_code.bl) | [biolang_code.py](python/core/biolang_code.py) | [biolang_code.R](r/core/biolang_code.R) | [biolang_code.mjs](javascript/core/biolang_code.mjs) | [BiolangCode.cs](dotnet/Core/BiolangCode.cs) | [main.go](go/core/biolang_code/main.go) | [biolang_code.dart](dart/bin/core/biolang_code.dart) | [biolang_code.c](c/core/biolang_code.c) | none | none |
| [core/errors_sessions](catalogue/core/errors_sessions.json)<br>Errors caught, names kept apart in sessions, functions loaded from a script file | [errors_sessions.bl](bl/core/errors_sessions.bl) | [errors_sessions.py](python/core/errors_sessions.py) | [errors_sessions.R](r/core/errors_sessions.R) | [errors_sessions.mjs](javascript/core/errors_sessions.mjs) | [ErrorsSessions.cs](dotnet/Core/ErrorsSessions.cs) | [main.go](go/core/errors_sessions/main.go) | [errors_sessions.dart](dart/bin/core/errors_sessions.dart) | [errors_sessions.c](c/core/errors_sessions.c) | [errors_sessions.py](biopython/core/errors_sessions.py) | [errors_sessions.R](bioconductor/core/errors_sessions.R) |
| [core/provenance](catalogue/core/provenance.json)<br>Provenance and checkpoints: with_provenance, provenance, provenance_chain, checkpoint, resume_checkpoint | [provenance.bl](bl/core/provenance.bl) | [provenance.py](python/core/provenance.py) | [provenance.R](r/core/provenance.R) | [provenance.mjs](javascript/core/provenance.mjs) | [Provenance.cs](dotnet/Core/Provenance.cs) | [main.go](go/core/provenance/main.go) | [provenance.dart](dart/bin/core/provenance.dart) | [provenance.c](c/core/provenance.c) | none | none |
| [core/streams](catalogue/core/streams.json)<br>Streams: take, skip, batches and running totals over a 20,000-read FASTQ | [streams.bl](bl/core/streams.bl) | [streams.py](python/core/streams.py) | [streams.R](r/core/streams.R) | [streams.mjs](javascript/core/streams.mjs) | [Streams.cs](dotnet/Core/Streams.cs) | [main.go](go/core/streams/main.go) | [streams.dart](dart/bin/core/streams.dart) | [streams.c](c/core/streams.c) | [streams.py](biopython/core/streams.py) | [streams.R](bioconductor/core/streams.R) |
| [core/text_files](catalogue/core/text_files.json)<br>Text and files: lines, wc, grep, cut, uniq_count, paste, paths, write, append and read back | [text_files.bl](bl/core/text_files.bl) | [text_files.py](python/core/text_files.py) | [text_files.R](r/core/text_files.R) | [text_files.mjs](javascript/core/text_files.mjs) | [TextFiles.cs](dotnet/Core/TextFiles.cs) | [main.go](go/core/text_files/main.go) | [text_files.dart](dart/bin/core/text_files.dart) | [text_files.c](c/core/text_files.c) | [text_files.py](biopython/core/text_files.py) | [text_files.R](bioconductor/core/text_files.R) |
| [core/utilities](catalogue/core/utilities.json)<br>Small builtins: strings, regex, hashes, base64, dates, JSON, records, types, maths, lists, sets, coordinates, ICD-10 | [utilities.bl](bl/core/utilities.bl) | [utilities.py](python/core/utilities.py) | [utilities.R](r/core/utilities.R) | [utilities.mjs](javascript/core/utilities.mjs) | [Utilities.cs](dotnet/Core/Utilities.cs) | [main.go](go/core/utilities/main.go) | [utilities.dart](dart/bin/core/utilities.dart) | [utilities.c](c/core/utilities.c) | [utilities.py](biopython/core/utilities.py) | [utilities.R](bioconductor/core/utilities.R) |
| [formats/alignment_files](catalogue/formats/alignment_files.json)<br>Reads from a BAM and a CRAM file, reads over a place, and coverage from a bigWig file | [alignment_files.bl](bl/formats/alignment_files.bl) | [alignment_files.py](python/formats/alignment_files.py) | [alignment_files.R](r/formats/alignment_files.R) | [alignment_files.mjs](javascript/formats/alignment_files.mjs) | [AlignmentFiles.cs](dotnet/Formats/AlignmentFiles.cs) | [main.go](go/formats/alignment_files/main.go) | [alignment_files.dart](dart/bin/formats/alignment_files.dart) | [alignment_files.c](c/formats/alignment_files.c) | none | [alignment_files.R](bioconductor/formats/alignment_files.R) |
| [formats/big_fastq](catalogue/formats/big_fastq.json)<br>Streaming, the eleventh tutorial: go through a FASTQ file in batches, stop early and filter from file to file | [big_fastq.bl](bl/formats/big_fastq.bl) | [big_fastq.py](python/formats/big_fastq.py) | [big_fastq.R](r/formats/big_fastq.R) | [big_fastq.mjs](javascript/formats/big_fastq.mjs) | [BigFastq.cs](dotnet/Formats/BigFastq.cs) | [main.go](go/formats/big_fastq/main.go) | [big_fastq.dart](dart/bin/formats/big_fastq.dart) | [big_fastq.c](c/formats/big_fastq.c) | [big_fastq.py](biopython/formats/big_fastq.py) | [big_fastq.R](bioconductor/formats/big_fastq.R) |
| [formats/blast_protein](catalogue/formats/blast_protein.json)<br>BLAST hits and the best of each query, protein properties as ProtParam reports them, primer melting temperatures | [blast_protein.bl](bl/formats/blast_protein.bl) | [blast_protein.py](python/formats/blast_protein.py) | [blast_protein.R](r/formats/blast_protein.R) | [blast_protein.mjs](javascript/formats/blast_protein.mjs) | [BlastProtein.cs](dotnet/Formats/BlastProtein.cs) | [main.go](go/formats/blast_protein/main.go) | [blast_protein.dart](dart/bin/formats/blast_protein.dart) | [blast_protein.c](c/formats/blast_protein.c) | [blast_protein.py](biopython/formats/blast_protein.py) | none |
| [formats/database_lookups](catalogue/formats/database_lookups.json)<br>One record each from NCBI, Ensembl and GEO | [database_lookups.bl](bl/formats/database_lookups.bl) | [database_lookups.py](python/formats/database_lookups.py) | [database_lookups.R](r/formats/database_lookups.R) | [database_lookups.mjs](javascript/formats/database_lookups.mjs) | [DatabaseLookups.cs](dotnet/Formats/DatabaseLookups.cs) | [main.go](go/formats/database_lookups/main.go) | [database_lookups.dart](dart/bin/formats/database_lookups.dart) | [database_lookups.c](c/formats/database_lookups.c) | [database_lookups.py](biopython/formats/database_lookups.py) | [database_lookups.R](bioconductor/formats/database_lookups.R) |
| [formats/databases](catalogue/formats/databases.json)<br>Databases, the twelfth tutorial: follow the mutation behind sickle cell through NCBI, Ensembl, UniProt, KEGG and PDB | [databases.bl](bl/formats/databases.bl) | [databases.py](python/formats/databases.py) | [databases.R](r/formats/databases.R) | [databases.mjs](javascript/formats/databases.mjs) | [Databases.cs](dotnet/Formats/Databases.cs) | [main.go](go/formats/databases/main.go) | [databases.dart](dart/bin/formats/databases.dart) | [databases.c](c/formats/databases.c) | [databases.py](biopython/formats/databases.py) | [databases.R](bioconductor/formats/databases.R) |
| [formats/fasta](catalogue/formats/fasta.json)<br>FASTA: per-record length, GC and N bases, totals and N50, filtering, writing and reading back | [fasta.bl](bl/formats/fasta.bl) | [fasta.py](python/formats/fasta.py) | [fasta.R](r/formats/fasta.R) | [fasta.mjs](javascript/formats/fasta.mjs) | [Fasta.cs](dotnet/Formats/Fasta.cs) | [main.go](go/formats/fasta/main.go) | [fasta.dart](dart/bin/formats/fasta.dart) | [fasta.c](c/formats/fasta.c) | [fasta.py](biopython/formats/fasta.py) | [fasta.R](bioconductor/formats/fasta.R) |
| [formats/fastq](catalogue/formats/fastq.json)<br>FASTQ quality: Phred decoding, mean quality per read, 3' quality trimming, mean-quality filter, summary | [fastq.bl](bl/formats/fastq.bl) | [fastq.py](python/formats/fastq.py) | [fastq.R](r/formats/fastq.R) | [fastq.mjs](javascript/formats/fastq.mjs) | [Fastq.cs](dotnet/Formats/Fastq.cs) | [main.go](go/formats/fastq/main.go) | [fastq.dart](dart/bin/formats/fastq.dart) | [fastq.c](c/formats/fastq.c) | [fastq.py](biopython/formats/fastq.py) | [fastq.R](bioconductor/formats/fastq.R) |
| [formats/fastq_qc](catalogue/formats/fastq_qc.json)<br>FASTQ quality control, the second tutorial: check, trim, filter and save sequencing reads in nine steps | [fastq_qc.bl](bl/formats/fastq_qc.bl) | [fastq_qc.py](python/formats/fastq_qc.py) | [fastq_qc.R](r/formats/fastq_qc.R) | [fastq_qc.mjs](javascript/formats/fastq_qc.mjs) | [FastqQc.cs](dotnet/Formats/FastqQc.cs) | [main.go](go/formats/fastq_qc/main.go) | [fastq_qc.dart](dart/bin/formats/fastq_qc.dart) | [fastq_qc.c](c/formats/fastq_qc.c) | [fastq_qc.py](biopython/formats/fastq_qc.py) | [fastq_qc.R](bioconductor/formats/fastq_qc.R) |
| [formats/genbank_alignments](catalogue/formats/genbank_alignments.json)<br>GenBank features and proteins, a Stockholm alignment, and both written in another format and read back | [genbank_alignments.bl](bl/formats/genbank_alignments.bl) | [genbank_alignments.py](python/formats/genbank_alignments.py) | [genbank_alignments.R](r/formats/genbank_alignments.R) | [genbank_alignments.mjs](javascript/formats/genbank_alignments.mjs) | [GenbankAlignments.cs](dotnet/Formats/GenbankAlignments.cs) | [main.go](go/formats/genbank_alignments/main.go) | [genbank_alignments.dart](dart/bin/formats/genbank_alignments.dart) | [genbank_alignments.c](c/formats/genbank_alignments.c) | [genbank_alignments.py](biopython/formats/genbank_alignments.py) | none |
| [formats/intervals](catalogue/formats/intervals.json)<br>BED and GFF intervals: overlaps, merging, nearest feature, covered bases, features per type, gene lengths | [intervals.bl](bl/formats/intervals.bl) | [intervals.py](python/formats/intervals.py) | [intervals.R](r/formats/intervals.R) | [intervals.mjs](javascript/formats/intervals.mjs) | [Intervals.cs](dotnet/Formats/Intervals.cs) | [main.go](go/formats/intervals/main.go) | [intervals.dart](dart/bin/formats/intervals.dart) | [intervals.c](c/formats/intervals.c) | [intervals.py](biopython/formats/intervals.py) | [intervals.R](bioconductor/formats/intervals.R) |
| [formats/mass_spectra](catalogue/formats/mass_spectra.json)<br>Mass spectra from an mzML file: levels, strongest peaks, fragments and the total ion current | [mass_spectra.bl](bl/formats/mass_spectra.bl) | [mass_spectra.py](python/formats/mass_spectra.py) | [mass_spectra.R](r/formats/mass_spectra.R) | [mass_spectra.mjs](javascript/formats/mass_spectra.mjs) | [MassSpectra.cs](dotnet/Formats/MassSpectra.cs) | [main.go](go/formats/mass_spectra/main.go) | [mass_spectra.dart](dart/bin/formats/mass_spectra.dart) | [mass_spectra.c](c/formats/mass_spectra.c) | [mass_spectra.py](biopython/formats/mass_spectra.py) | [mass_spectra.R](bioconductor/formats/mass_spectra.R) |
| [formats/patient_variants](catalogue/formats/patient_variants.json)<br>Variants, the fifth tutorial: read a VCF file, count, filter, place in genes and save in nine steps | [patient_variants.bl](bl/formats/patient_variants.bl) | [patient_variants.py](python/formats/patient_variants.py) | [patient_variants.R](r/formats/patient_variants.R) | [patient_variants.mjs](javascript/formats/patient_variants.mjs) | [PatientVariants.cs](dotnet/Formats/PatientVariants.cs) | [main.go](go/formats/patient_variants/main.go) | [patient_variants.dart](dart/bin/formats/patient_variants.dart) | [patient_variants.c](c/formats/patient_variants.c) | [patient_variants.py](biopython/formats/patient_variants.py) | [patient_variants.R](bioconductor/formats/patient_variants.R) |
| [formats/sam](catalogue/formats/sam.json)<br>SAM: header, mapped and unmapped counts, flag decoding, primary/secondary/supplementary, MAPQ filter, per-chromosome counts, SAM to BED coordinates | [sam.bl](bl/formats/sam.bl) | [sam.py](python/formats/sam.py) | [sam.R](r/formats/sam.R) | [sam.mjs](javascript/formats/sam.mjs) | [Sam.cs](dotnet/Formats/Sam.cs) | [main.go](go/formats/sam/main.go) | [sam.dart](dart/bin/formats/sam.dart) | [sam.c](c/formats/sam.c) | [sam.py](biopython/formats/sam.py) | [sam.R](bioconductor/formats/sam.R) |
| [formats/vcf](catalogue/formats/vcf.json)<br>VCF: SNPs, indels and multi-allelic sites, FILTER values, QUAL and INFO DP filtering, Ti/Tv | [vcf.bl](bl/formats/vcf.bl) | [vcf.py](python/formats/vcf.py) | [vcf.R](r/formats/vcf.R) | [vcf.mjs](javascript/formats/vcf.mjs) | [Vcf.cs](dotnet/Formats/Vcf.cs) | [main.go](go/formats/vcf/main.go) | [vcf.dart](dart/bin/formats/vcf.dart) | [vcf.c](c/formats/vcf.c) | [vcf.py](biopython/formats/vcf.py) | [vcf.R](bioconductor/formats/vcf.R) |
| [sequences/alignment](catalogue/sequences/alignment.json)<br>Global and local pairwise alignment, linear and affine gaps, BLOSUM62, edit and Hamming distance | [alignment.bl](bl/sequences/alignment.bl) | [alignment.py](python/sequences/alignment.py) | [alignment.R](r/sequences/alignment.R) | [alignment.mjs](javascript/sequences/alignment.mjs) | [Alignment.cs](dotnet/Sequences/Alignment.cs) | [main.go](go/sequences/alignment/main.go) | [alignment.dart](dart/bin/sequences/alignment.dart) | [alignment.c](c/sequences/alignment.c) | [alignment.py](biopython/sequences/alignment.py) | [alignment.R](bioconductor/sequences/alignment.R) |
| [sequences/apes](catalogue/sequences/apes.json)<br>Comparing species, the tenth tutorial: which ape is our closest relative, in seven steps | [apes.bl](bl/sequences/apes.bl) | [apes.py](python/sequences/apes.py) | [apes.R](r/sequences/apes.R) | [apes.mjs](javascript/sequences/apes.mjs) | [Apes.cs](dotnet/Sequences/Apes.cs) | [main.go](go/sequences/apes/main.go) | [apes.dart](dart/bin/sequences/apes.dart) | [apes.c](c/sequences/apes.c) | [apes.py](biopython/sequences/apes.py) | [apes.R](bioconductor/sequences/apes.R) |
| [sequences/basics](catalogue/sequences/basics.json)<br>DNA literal, validation, base counts, GC content, complements, transcription and translation | [basics.bl](bl/sequences/basics.bl) | [basics.py](python/sequences/basics.py) | [basics.R](r/sequences/basics.R) | [basics.mjs](javascript/sequences/basics.mjs) | [Basics.cs](dotnet/Sequences/Basics.cs) | [main.go](go/sequences/basics/main.go) | [basics.dart](dart/bin/sequences/basics.dart) | [basics.c](c/sequences/basics.c) | [basics.py](biopython/sequences/basics.py) | [basics.R](bioconductor/sequences/basics.R) |
| [sequences/haemoglobin](catalogue/sequences/haemoglobin.json)<br>Proteins, the seventh tutorial: haemoglobin and the one change behind sickle cell, in nine steps | [haemoglobin.bl](bl/sequences/haemoglobin.bl) | [haemoglobin.py](python/sequences/haemoglobin.py) | [haemoglobin.R](r/sequences/haemoglobin.R) | [haemoglobin.mjs](javascript/sequences/haemoglobin.mjs) | [Haemoglobin.cs](dotnet/Sequences/Haemoglobin.cs) | [main.go](go/sequences/haemoglobin/main.go) | [haemoglobin.dart](dart/bin/sequences/haemoglobin.dart) | [haemoglobin.c](c/sequences/haemoglobin.c) | [haemoglobin.py](biopython/sequences/haemoglobin.py) | [haemoglobin.R](bioconductor/sequences/haemoglobin.R) |
| [sequences/hello_genomics](catalogue/sequences/hello_genomics.json)<br>Hello Genomics: the ten steps of the first tutorial, from a DNA sequence to a small report | [hello_genomics.bl](bl/sequences/hello_genomics.bl) | [hello_genomics.py](python/sequences/hello_genomics.py) | [hello_genomics.R](r/sequences/hello_genomics.R) | [hello_genomics.mjs](javascript/sequences/hello_genomics.mjs) | [HelloGenomics.cs](dotnet/Sequences/HelloGenomics.cs) | [main.go](go/sequences/hello_genomics/main.go) | [hello_genomics.dart](dart/bin/sequences/hello_genomics.dart) | [hello_genomics.c](c/sequences/hello_genomics.c) | [hello_genomics.py](biopython/sequences/hello_genomics.py) | [hello_genomics.R](bioconductor/sequences/hello_genomics.R) |
| [sequences/hidden_patterns](catalogue/sequences/hidden_patterns.json)<br>Binding sites by a weight matrix, hidden Markov models, and a multiple alignment | [hidden_patterns.bl](bl/sequences/hidden_patterns.bl) | [hidden_patterns.py](python/sequences/hidden_patterns.py) | [hidden_patterns.R](r/sequences/hidden_patterns.R) | [hidden_patterns.mjs](javascript/sequences/hidden_patterns.mjs) | [HiddenPatterns.cs](dotnet/Sequences/HiddenPatterns.cs) | [main.go](go/sequences/hidden_patterns/main.go) | [hidden_patterns.dart](dart/bin/sequences/hidden_patterns.dart) | [hidden_patterns.c](c/sequences/hidden_patterns.c) | none | [hidden_patterns.R](bioconductor/sequences/hidden_patterns.R) |
| [sequences/kmers_motifs](catalogue/sequences/kmers_motifs.json)<br>K-mer counts, motif positions, restriction sites and open reading frames | [kmers_motifs.bl](bl/sequences/kmers_motifs.bl) | [kmers_motifs.py](python/sequences/kmers_motifs.py) | [kmers_motifs.R](r/sequences/kmers_motifs.R) | [kmers_motifs.mjs](javascript/sequences/kmers_motifs.mjs) | [KmersMotifs.cs](dotnet/Sequences/KmersMotifs.cs) | [main.go](go/sequences/kmers_motifs/main.go) | [kmers_motifs.dart](dart/bin/sequences/kmers_motifs.dart) | [kmers_motifs.c](c/sequences/kmers_motifs.c) | [kmers_motifs.py](biopython/sequences/kmers_motifs.py) | [kmers_motifs.R](bioconductor/sequences/kmers_motifs.R) |
| [sequences/protein](catalogue/sequences/protein.json)<br>Protein length, composition, integer peptide mass and mass spectra | [protein.bl](bl/sequences/protein.bl) | [protein.py](python/sequences/protein.py) | [protein.R](r/sequences/protein.R) | [protein.mjs](javascript/sequences/protein.mjs) | [Protein.cs](dotnet/Sequences/Protein.cs) | [main.go](go/sequences/protein/main.go) | [protein.dart](dart/bin/sequences/protein.dart) | [protein.c](c/sequences/protein.c) | [protein.py](biopython/sequences/protein.py) | [protein.R](bioconductor/sequences/protein.R) |
| [sequences/translation](catalogue/sequences/translation.json)<br>Translation to and through stop codons, six frames, codon usage and a TTG start | [translation.bl](bl/sequences/translation.bl) | [translation.py](python/sequences/translation.py) | [translation.R](r/sequences/translation.R) | [translation.mjs](javascript/sequences/translation.mjs) | [Translation.cs](dotnet/Sequences/Translation.cs) | [main.go](go/sequences/translation/main.go) | [translation.dart](dart/bin/sequences/translation.dart) | [translation.c](c/sequences/translation.c) | [translation.py](biopython/sequences/translation.py) | [translation.R](bioconductor/sequences/translation.R) |
| [singlecell/cell_files](catalogue/singlecell/cell_files.json)<br>Single-cell counts from a Cell Ranger folder and an .h5ad file | [cell_files.bl](bl/singlecell/cell_files.bl) | [cell_files.py](python/singlecell/cell_files.py) | [cell_files.R](r/singlecell/cell_files.R) | [cell_files.mjs](javascript/singlecell/cell_files.mjs) | [CellFiles.cs](dotnet/Singlecell/CellFiles.cs) | [main.go](go/singlecell/cell_files/main.go) | [cell_files.dart](dart/bin/singlecell/cell_files.dart) | [cell_files.c](c/singlecell/cell_files.c) | [cell_files.py](biopython/singlecell/cell_files.py) | [cell_files.R](bioconductor/singlecell/cell_files.R) |
| [singlecell/clusters](catalogue/singlecell/clusters.json)<br>Groups of cells by the Leiden method, and a UMAP picture | [clusters.bl](bl/singlecell/clusters.bl) | [clusters.py](python/singlecell/clusters.py) | [clusters.R](r/singlecell/clusters.R) | [clusters.mjs](javascript/singlecell/clusters.mjs) | [Clusters.cs](dotnet/Singlecell/Clusters.cs) | [main.go](go/singlecell/clusters/main.go) | [clusters.dart](dart/bin/singlecell/clusters.dart) | [clusters.c](c/singlecell/clusters.c) | [clusters.py](biopython/singlecell/clusters.py) | [clusters.R](bioconductor/singlecell/clusters.R) |
| [singlecell/qc_normalize](catalogue/singlecell/qc_normalize.json)<br>Single-cell QC and normalisation: cell and gene QC, filtering, normalize_total + log1p, vst HVGs, pseudobulk | [qc_normalize.bl](bl/singlecell/qc_normalize.bl) | [qc_normalize.py](python/singlecell/qc_normalize.py) | [qc_normalize.R](r/singlecell/qc_normalize.R) | [qc_normalize.mjs](javascript/singlecell/qc_normalize.mjs) | [QcNormalize.cs](dotnet/Singlecell/QcNormalize.cs) | [main.go](go/singlecell/qc_normalize/main.go) | [qc_normalize.dart](dart/bin/singlecell/qc_normalize.dart) | [qc_normalize.c](c/singlecell/qc_normalize.c) | [qc_normalize.py](biopython/singlecell/qc_normalize.py) | [qc_normalize.R](bioconductor/singlecell/qc_normalize.R) |
| [stats/copy_number](catalogue/stats/copy_number.json)<br>Where copy number changes: circular binary segmentation | [copy_number.bl](bl/stats/copy_number.bl) | [copy_number.py](python/stats/copy_number.py) | [copy_number.R](r/stats/copy_number.R) | [copy_number.mjs](javascript/stats/copy_number.mjs) | [CopyNumber.cs](dotnet/Stats/CopyNumber.cs) | [main.go](go/stats/copy_number/main.go) | [copy_number.dart](dart/bin/stats/copy_number.dart) | [copy_number.c](c/stats/copy_number.c) | none | [copy_number.R](bioconductor/stats/copy_number.R) |
| [stats/correlation_regression](catalogue/stats/correlation_regression.json)<br>Pearson, Spearman and Kendall correlation; simple and multiple linear regression | [correlation_regression.bl](bl/stats/correlation_regression.bl) | [correlation_regression.py](python/stats/correlation_regression.py) | [correlation_regression.R](r/stats/correlation_regression.R) | [correlation_regression.mjs](javascript/stats/correlation_regression.mjs) | [CorrelationRegression.cs](dotnet/Stats/CorrelationRegression.cs) | [main.go](go/stats/correlation_regression/main.go) | [correlation_regression.dart](dart/bin/stats/correlation_regression.dart) | [correlation_regression.c](c/stats/correlation_regression.c) | [correlation_regression.py](biopython/stats/correlation_regression.py) | [correlation_regression.R](bioconductor/stats/correlation_regression.R) |
| [stats/descriptive](catalogue/stats/descriptive.json)<br>Descriptive statistics: mean, median, sd, variance, quantiles, IQR, MAD, trimmed mean, skewness, kurtosis, summary | [descriptive.bl](bl/stats/descriptive.bl) | [descriptive.py](python/stats/descriptive.py) | [descriptive.R](r/stats/descriptive.R) | [descriptive.mjs](javascript/stats/descriptive.mjs) | [Descriptive.cs](dotnet/Stats/Descriptive.cs) | [main.go](go/stats/descriptive/main.go) | [descriptive.dart](dart/bin/stats/descriptive.dart) | [descriptive.c](c/stats/descriptive.c) | [descriptive.py](biopython/stats/descriptive.py) | [descriptive.R](bioconductor/stats/descriptive.R) |
| [stats/mixed_models](catalogue/stats/mixed_models.json)<br>Mixed models of repeated measurements: numbers, yes or no, and counts | [mixed_models.bl](bl/stats/mixed_models.bl) | [mixed_models.py](python/stats/mixed_models.py) | [mixed_models.R](r/stats/mixed_models.R) | [mixed_models.mjs](javascript/stats/mixed_models.mjs) | [MixedModels.cs](dotnet/Stats/MixedModels.cs) | [main.go](go/stats/mixed_models/main.go) | [mixed_models.dart](dart/bin/stats/mixed_models.dart) | [mixed_models.c](c/stats/mixed_models.c) | none | [mixed_models.R](bioconductor/stats/mixed_models.R) |
| [stats/multivariate](catalogue/stats/multivariate.json)<br>Matrix basics, PCA, k-means and a sparse matrix | [multivariate.bl](bl/stats/multivariate.bl) | [multivariate.py](python/stats/multivariate.py) | [multivariate.R](r/stats/multivariate.R) | [multivariate.mjs](javascript/stats/multivariate.mjs) | [Multivariate.cs](dotnet/Stats/Multivariate.cs) | [main.go](go/stats/multivariate/main.go) | [multivariate.dart](dart/bin/stats/multivariate.dart) | [multivariate.c](c/stats/multivariate.c) | [multivariate.py](biopython/stats/multivariate.py) | [multivariate.R](bioconductor/stats/multivariate.R) |
| [stats/populations](catalogue/stats/populations.json)<br>Hardy-Weinberg proportions, and how far apart two populations are | [populations.bl](bl/stats/populations.bl) | [populations.py](python/stats/populations.py) | [populations.R](r/stats/populations.R) | [populations.mjs](javascript/stats/populations.mjs) | [Populations.cs](dotnet/Stats/Populations.cs) | [main.go](go/stats/populations/main.go) | [populations.dart](dart/bin/stats/populations.dart) | [populations.c](c/stats/populations.c) | none | [populations.R](bioconductor/stats/populations.R) |
| [stats/survival](catalogue/stats/survival.json)<br>Survival: Kaplan-Meier, the log-rank test and Cox regression with ties | [survival.bl](bl/stats/survival.bl) | [survival.py](python/stats/survival.py) | [survival.R](r/stats/survival.R) | [survival.mjs](javascript/stats/survival.mjs) | [Survival.cs](dotnet/Stats/Survival.cs) | [main.go](go/stats/survival/main.go) | [survival.dart](dart/bin/stats/survival.dart) | [survival.c](c/stats/survival.c) | none | [survival.R](bioconductor/stats/survival.R) |
| [stats/tests](catalogue/stats/tests.json)<br>t tests, rank tests, chi-square, Fisher's exact test, p-value adjustment and distribution functions | [tests.bl](bl/stats/tests.bl) | [tests.py](python/stats/tests.py) | [tests.R](r/stats/tests.R) | [tests.mjs](javascript/stats/tests.mjs) | [Tests.cs](dotnet/Stats/Tests.cs) | [main.go](go/stats/tests/main.go) | [tests.dart](dart/bin/stats/tests.dart) | [tests.c](c/stats/tests.c) | [tests.py](biopython/stats/tests.py) | [tests.R](bioconductor/stats/tests.R) |
| [stats/trial](catalogue/stats/trial.json)<br>Statistics, the fourth tutorial: describe, compare groups, correlate, fit a line and correct for many tests in nine steps | [trial.bl](bl/stats/trial.bl) | [trial.py](python/stats/trial.py) | [trial.R](r/stats/trial.R) | [trial.mjs](javascript/stats/trial.mjs) | [Trial.cs](dotnet/Stats/Trial.cs) | [main.go](go/stats/trial/main.go) | [trial.dart](dart/bin/stats/trial.dart) | [trial.c](c/stats/trial.c) | [trial.py](biopython/stats/trial.py) | [trial.R](bioconductor/stats/trial.R) |
| [tables/gene_table](catalogue/tables/gene_table.json)<br>Working with tables, the third tutorial: choose, filter, sort, group, join, reshape and save a gene table in nine steps | [gene_table.bl](bl/tables/gene_table.bl) | [gene_table.py](python/tables/gene_table.py) | [gene_table.R](r/tables/gene_table.R) | [gene_table.mjs](javascript/tables/gene_table.mjs) | [GeneTable.cs](dotnet/Tables/GeneTable.cs) | [main.go](go/tables/gene_table/main.go) | [gene_table.dart](dart/bin/tables/gene_table.dart) | [gene_table.c](c/tables/gene_table.c) | [gene_table.py](biopython/tables/gene_table.py) | [gene_table.R](bioconductor/tables/gene_table.R) |
| [tables/joins_pivot_missing](catalogue/tables/joins_pivot_missing.json)<br>Joins, pivot wider and longer, missing values, distinct and counts | [joins_pivot_missing.bl](bl/tables/joins_pivot_missing.bl) | [joins_pivot_missing.py](python/tables/joins_pivot_missing.py) | [joins_pivot_missing.R](r/tables/joins_pivot_missing.R) | [joins_pivot_missing.mjs](javascript/tables/joins_pivot_missing.mjs) | [JoinsPivotMissing.cs](dotnet/Tables/JoinsPivotMissing.cs) | [main.go](go/tables/joins_pivot_missing/main.go) | [joins_pivot_missing.dart](dart/bin/tables/joins_pivot_missing.dart) | [joins_pivot_missing.c](c/tables/joins_pivot_missing.c) | [joins_pivot_missing.py](biopython/tables/joins_pivot_missing.py) | [joins_pivot_missing.R](bioconductor/tables/joins_pivot_missing.R) |
| [tables/verbs](catalogue/tables/verbs.json)<br>Table verbs: filter, mutate, group_by + summarize, arrange, sort_by, select | [verbs.bl](bl/tables/verbs.bl) | [verbs.py](python/tables/verbs.py) | [verbs.R](r/tables/verbs.R) | [verbs.mjs](javascript/tables/verbs.mjs) | [Verbs.cs](dotnet/Tables/Verbs.cs) | [main.go](go/tables/verbs/main.go) | [verbs.dart](dart/bin/tables/verbs.dart) | [verbs.c](c/tables/verbs.c) | [verbs.py](biopython/tables/verbs.py) | [verbs.R](bioconductor/tables/verbs.R) |
| [visualization/plots](catalogue/visualization/plots.json)<br>Plots: histogram, box plots, scatter with a fitted line, heatmap; the plotted data printed | [plots.bl](bl/visualization/plots.bl) | [plots.py](python/visualization/plots.py) | [plots.R](r/visualization/plots.R) | [plots.mjs](javascript/visualization/plots.mjs) | [Plots.cs](dotnet/Visualization/Plots.cs) | [main.go](go/visualization/plots/main.go) | [plots.dart](dart/bin/visualization/plots.dart) | [plots.c](c/visualization/plots.c) | [plots.py](biopython/visualization/plots.py) | [plots.R](bioconductor/visualization/plots.R) |
| [visualization/steroid_plots](catalogue/visualization/steroid_plots.json)<br>Plots, the ninth tutorial: see what a steroid does to 14,981 genes, in five steps | [steroid_plots.bl](bl/visualization/steroid_plots.bl) | [steroid_plots.py](python/visualization/steroid_plots.py) | [steroid_plots.R](r/visualization/steroid_plots.R) | [steroid_plots.mjs](javascript/visualization/steroid_plots.mjs) | [SteroidPlots.cs](dotnet/Visualization/SteroidPlots.cs) | [main.go](go/visualization/steroid_plots/main.go) | [steroid_plots.dart](dart/bin/visualization/steroid_plots.dart) | [steroid_plots.c](c/visualization/steroid_plots.c) | [steroid_plots.py](biopython/visualization/steroid_plots.py) | [steroid_plots.R](bioconductor/visualization/steroid_plots.R) |
| [workflows/airway](catalogue/workflows/airway.json)<br>A real RNA-seq study, airway (Himes et al. 2014): 63,677 genes, the response to a steroid by a linear model and by a count model | [airway.bl](bl/workflows/airway.bl) | [airway.py](python/workflows/airway.py) | [airway.R](r/workflows/airway.R) | [airway.mjs](javascript/workflows/airway.mjs) | [Airway.cs](dotnet/Workflows/Airway.cs) | [main.go](go/workflows/airway/main.go) | [airway.dart](dart/bin/workflows/airway.dart) | [airway.c](c/workflows/airway.c) | [airway.py](biopython/workflows/airway.py) | [airway.R](bioconductor/workflows/airway.R) |
| [workflows/diff_expr](catalogue/workflows/diff_expr.json)<br>Differential expression gene by gene: CPM, Welch t-test, log2 fold change, Benjamini-Hochberg | [diff_expr.bl](bl/workflows/diff_expr.bl) | [diff_expr.py](python/workflows/diff_expr.py) | [diff_expr.R](r/workflows/diff_expr.R) | [diff_expr.mjs](javascript/workflows/diff_expr.mjs) | [DiffExpr.cs](dotnet/Workflows/DiffExpr.cs) | [main.go](go/workflows/diff_expr/main.go) | [diff_expr.dart](dart/bin/workflows/diff_expr.dart) | [diff_expr.c](c/workflows/diff_expr.c) | [diff_expr.py](biopython/workflows/diff_expr.py) | [diff_expr.R](bioconductor/workflows/diff_expr.R) |
| [workflows/enrichment](catalogue/workflows/enrichment.json)<br>Over-representation analysis: hypergeometric upper tail and Benjamini-Hochberg | [enrichment.bl](bl/workflows/enrichment.bl) | [enrichment.py](python/workflows/enrichment.py) | [enrichment.R](r/workflows/enrichment.R) | [enrichment.mjs](javascript/workflows/enrichment.mjs) | [Enrichment.cs](dotnet/Workflows/Enrichment.cs) | [main.go](go/workflows/enrichment/main.go) | [enrichment.dart](dart/bin/workflows/enrichment.dart) | [enrichment.c](c/workflows/enrichment.c) | [enrichment.py](biopython/workflows/enrichment.py) | [enrichment.R](bioconductor/workflows/enrichment.R) |
| [workflows/gene_set_scores](catalogue/workflows/gene_set_scores.json)<br>Gene set enrichment analysis of a ranking | [gene_set_scores.bl](bl/workflows/gene_set_scores.bl) | [gene_set_scores.py](python/workflows/gene_set_scores.py) | [gene_set_scores.R](r/workflows/gene_set_scores.R) | [gene_set_scores.mjs](javascript/workflows/gene_set_scores.mjs) | [GeneSetScores.cs](dotnet/Workflows/GeneSetScores.cs) | [main.go](go/workflows/gene_set_scores/main.go) | [gene_set_scores.dart](dart/bin/workflows/gene_set_scores.dart) | [gene_set_scores.c](c/workflows/gene_set_scores.c) | none | [gene_set_scores.R](bioconductor/workflows/gene_set_scores.R) |
| [workflows/graphs](catalogue/workflows/graphs.json)<br>Knowledge graphs, the thirteenth tutorial: the proteins around p53 as a network, in ten steps | [graphs.bl](bl/workflows/graphs.bl) | [graphs.py](python/workflows/graphs.py) | [graphs.R](r/workflows/graphs.R) | [graphs.mjs](javascript/workflows/graphs.mjs) | [Graphs.cs](dotnet/Workflows/Graphs.cs) | [main.go](go/workflows/graphs/main.go) | [graphs.dart](dart/bin/workflows/graphs.dart) | [graphs.c](c/workflows/graphs.c) | [graphs.py](biopython/workflows/graphs.py) | [graphs.R](bioconductor/workflows/graphs.R) |
| [workflows/pathways](catalogue/workflows/pathways.json)<br>Enrichment, the eighth tutorial: which of 1,567 pathways does a steroid turn down, in nine steps | [pathways.bl](bl/workflows/pathways.bl) | [pathways.py](python/workflows/pathways.py) | [pathways.R](r/workflows/pathways.R) | [pathways.mjs](javascript/workflows/pathways.mjs) | [Pathways.cs](dotnet/Workflows/Pathways.cs) | [main.go](go/workflows/pathways/main.go) | [pathways.dart](dart/bin/workflows/pathways.dart) | [pathways.c](c/workflows/pathways.c) | [pathways.py](biopython/workflows/pathways.py) | [pathways.R](bioconductor/workflows/pathways.R) |
| [workflows/rnaseq_models](catalogue/workflows/rnaseq_models.json)<br>RNA-seq models with a batch in the design: negative binomial fits and Wald tests, variance-stabilised counts, moderated linear models | [rnaseq_models.bl](bl/workflows/rnaseq_models.bl) | [rnaseq_models.py](python/workflows/rnaseq_models.py) | [rnaseq_models.R](r/workflows/rnaseq_models.R) | [rnaseq_models.mjs](javascript/workflows/rnaseq_models.mjs) | [RnaseqModels.cs](dotnet/Workflows/RnaseqModels.cs) | [main.go](go/workflows/rnaseq_models/main.go) | [rnaseq_models.dart](dart/bin/workflows/rnaseq_models.dart) | [rnaseq_models.c](c/workflows/rnaseq_models.c) | none | [rnaseq_models.R](bioconductor/workflows/rnaseq_models.R) |
| [workflows/shrunken_changes](catalogue/workflows/shrunken_changes.json)<br>RNA-seq: TMM factors and shrunken changes | [shrunken_changes.bl](bl/workflows/shrunken_changes.bl) | [shrunken_changes.py](python/workflows/shrunken_changes.py) | [shrunken_changes.R](r/workflows/shrunken_changes.R) | [shrunken_changes.mjs](javascript/workflows/shrunken_changes.mjs) | [ShrunkenChanges.cs](dotnet/Workflows/ShrunkenChanges.cs) | [main.go](go/workflows/shrunken_changes/main.go) | [shrunken_changes.dart](dart/bin/workflows/shrunken_changes.dart) | [shrunken_changes.c](c/workflows/shrunken_changes.c) | none | [shrunken_changes.R](bioconductor/workflows/shrunken_changes.R) |
| [workflows/steroid_genes](catalogue/workflows/steroid_genes.json)<br>RNA-seq, the sixth tutorial: which of 63,677 genes answer to a steroid, in nine steps | [steroid_genes.bl](bl/workflows/steroid_genes.bl) | [steroid_genes.py](python/workflows/steroid_genes.py) | [steroid_genes.R](r/workflows/steroid_genes.R) | [steroid_genes.mjs](javascript/workflows/steroid_genes.mjs) | [SteroidGenes.cs](dotnet/Workflows/SteroidGenes.cs) | [main.go](go/workflows/steroid_genes/main.go) | [steroid_genes.dart](dart/bin/workflows/steroid_genes.dart) | [steroid_genes.c](c/workflows/steroid_genes.c) | [steroid_genes.py](biopython/workflows/steroid_genes.py) | [steroid_genes.R](bioconductor/workflows/steroid_genes.R) |
| [workflows/structures](catalogue/workflows/structures.json)<br>Protein structures: backbone angles, disulfide bonds, contacts, solvent-accessible surface and the fit of two crystal structures | [structures.bl](bl/workflows/structures.bl) | [structures.py](python/workflows/structures.py) | [structures.R](r/workflows/structures.R) | [structures.mjs](javascript/workflows/structures.mjs) | [Structures.cs](dotnet/Workflows/Structures.cs) | [main.go](go/workflows/structures/main.go) | [structures.dart](dart/bin/workflows/structures.dart) | [structures.c](c/workflows/structures.c) | [structures.py](biopython/workflows/structures.py) | none |
| [workflows/trees](catalogue/workflows/trees.json)<br>Phylogenetic trees: rooting on an outgroup, pruning, distances, neighbour joining and the Robinson-Foulds distance | [trees.bl](bl/workflows/trees.bl) | [trees.py](python/workflows/trees.py) | [trees.R](r/workflows/trees.R) | [trees.mjs](javascript/workflows/trees.mjs) | [Trees.cs](dotnet/Workflows/Trees.cs) | [main.go](go/workflows/trees/main.go) | [trees.dart](dart/bin/workflows/trees.dart) | [trees.c](c/workflows/trees.c) | [trees.py](biopython/workflows/trees.py) | [trees.R](bioconductor/workflows/trees.R) |
| [workflows/tumor](catalogue/workflows/tumor.json)<br>Tumor scores, a tutorial: how many of a tumor's repeats changed, and how many mutations it has, in ten steps | [tumor.bl](bl/workflows/tumor.bl) | [tumor.py](python/workflows/tumor.py) | [tumor.R](r/workflows/tumor.R) | [tumor.mjs](javascript/workflows/tumor.mjs) | [Tumor.cs](dotnet/Workflows/Tumor.cs) | [main.go](go/workflows/tumor/main.go) | [tumor.dart](dart/bin/workflows/tumor.dart) | [tumor.c](c/workflows/tumor.c) | n/a | [tumor.R](bioconductor/workflows/tumor.R) |
| [workflows/variant_annotation](catalogue/workflows/variant_annotation.json)<br>Variant annotation: gene overlap, SNP/indel, transition/transversion, counts per gene | [variant_annotation.bl](bl/workflows/variant_annotation.bl) | [variant_annotation.py](python/workflows/variant_annotation.py) | [variant_annotation.R](r/workflows/variant_annotation.R) | [variant_annotation.mjs](javascript/workflows/variant_annotation.mjs) | [VariantAnnotation.cs](dotnet/Workflows/VariantAnnotation.cs) | [main.go](go/workflows/variant_annotation/main.go) | [variant_annotation.dart](dart/bin/workflows/variant_annotation.dart) | [variant_annotation.c](c/workflows/variant_annotation.c) | [variant_annotation.py](biopython/workflows/variant_annotation.py) | [variant_annotation.R](bioconductor/workflows/variant_annotation.R) |
<!-- samples:end -->

The last full run of `run-all` (2026-12-14, Windows 11 x64, BioLang 1.9.1 from each package registry, R from the GitHub release, Biopython 1.87, Bioconductor 3.24). The same run on Linux x64 and macOS arm64 gave the same table:

<!-- runall:start -->
| sample | Biopython and Bioconductor agree | bl | python | r | javascript | dotnet | go | dart | c |
|---|---|---|---|---|---|---|---|---|---|
| core/biolang_code | no external reference | match | match | match | match | match | match | match | match |
| core/errors_sessions | yes | match | match | match | match | match | match | match | match |
| core/provenance | no external reference | match | match | match | match (partly n/a) | match | match | match | match |
| core/streams | yes | match | match | match | match | match | match | match | match |
| core/text_files | yes | match | match | match | match (partly n/a) | match | match | match | match |
| core/utilities | yes | match | match | match | match | match | match | match | match |
| formats/big_fastq | yes | match | match | match | match | match | match | match | match |
| formats/blast_protein | biopython only | match | match | match | match | match | match | match | match |
| formats/fasta | yes | match | match | match | match (partly n/a) | match | match | match | match |
| formats/fastq | yes | match | match | match | match | match | match | match | match |
| formats/fastq_qc | yes | match | match | match | match | match | match | match | match |
| formats/genbank_alignments | biopython only | match | match | match | match | match | match | match | match |
| formats/intervals | yes | match | match | match | match | match | match | match | match |
| formats/patient_variants | yes | match | match | match | match | match | match | match | match |
| formats/sam | yes | match | match | match | match | match | match | match | match |
| formats/vcf | yes | match | match | match | match (partly n/a) | match | match | match | match |
| sequences/alignment | yes | match | match | match | match | match | match | match | match |
| sequences/apes | yes | match | match | match | match | match | match | match | match |
| sequences/basics | yes | match | match | match | match | match | match | match | match |
| sequences/haemoglobin | yes | match | match | match | match | match | match | match | match |
| sequences/hello_genomics | yes | match | match | match | match | match | match | match | match |
| sequences/kmers_motifs | yes | match | match | match | match | match | match | match | match |
| sequences/protein | yes | match | match | match | match | match | match | match | match |
| sequences/translation | yes | match | match | match | match | match | match | match | match |
| singlecell/qc_normalize | yes | match | match | match | match | match | match | match | match |
| stats/correlation_regression | yes | match | match | match | match | match | match | match | match |
| stats/descriptive | yes | match | match | match | match | match | match | match | match |
| stats/multivariate | yes | match | match | match | match | match | match | match | match |
| stats/tests | yes | match | match | match | match | match | match | match | match |
| stats/trial | yes | match | match | match | match | match | match | match | match |
| tables/gene_table | yes | match | match | match | match | match | match | match | match |
| tables/joins_pivot_missing | yes | match | match | match | match | match | match | match | match |
| tables/verbs | yes | match | match | match | match | match | match | match | match |
| visualization/plots | yes | match | match | match | match | match | match | match | match |
| visualization/steroid_plots | yes | match | match | match | match | match | match | match | match |
| workflows/airway | yes | match | match | match | match | match | match | match | match |
| workflows/diff_expr | yes | match | match | match | match | match | match | match | match |
| workflows/enrichment | yes | match | match | match | n/a | match | match | match | match |
| workflows/graphs | yes | match | match | match | match | match | match | match | match |
| workflows/pathways | yes | match | match | match | match | match | match | match | match |
| workflows/rnaseq_models | bioconductor only | match | match | match | match | match | match | match | match |
| workflows/steroid_genes | yes | match | match | match | match | match | match | match | match |
| workflows/structures | biopython only | match | match | match | match | match | match | match | match |
| workflows/trees | yes | match (within tolerance) | match (within tolerance) | match (within tolerance) | match (within tolerance) | match (within tolerance) | match (within tolerance) | match (within tolerance) | match (within tolerance) |
| workflows/variant_annotation | yes | match | match | match | match | match | match | match | match |
<!-- runall:end -->

Every BioLang implementation now matches the references on every sample it
runs. A known mismatch is a BioLang bug that the sample reproduces, listed in
the sample's catalogue entry; none are left. The last one, `layered_plot`
warning "unknown option" for its own `x`, `y` and `layers` options (printed with
the output by the SDKs built on the C interface or WebAssembly), is fixed in
the engine pull request, as are the five before it (`trim_quality` on a read
with no passing window, a missing VCF QUAL read as 0.0, the BED interval of an
aligned read, `coord_convert` with `pos`, `write_lines` without the final
newline).


The catalogue entry linked from each sample lists:

- the builtins it uses;
- its input files;
- the choices made so that the implementations answer the same question,
  for example which quantile method or which variance;
- the samples on which BioLang currently gives a different answer from the
  references. Those are kept as they are and marked as known mismatches,
  rather than changed to agree.

## SDK methods or BioLang code?

The samples use each SDK's own methods (`session.GcContent(...)`,
`bl.read_vcf(...)`), and plain code of the language around them. An SDK can
also run BioLang code given as text. Use that when the methods cannot do the
job, or when you have measured that it is faster. The times below say when that
is likely.

[core/biolang_code](catalogue/core/biolang_code.json) shows how, in every
language: run code, send data in and get it back, define a BioLang function
once and call it like any other, and do one table job both ways.
[core/errors_sessions](catalogue/core/errors_sessions.json) shows errors, and
names kept apart in sessions. `tools/check_sdk_only.py` fails if any other
sample runs BioLang code without a listed reason.

Both ways were timed for two jobs, in milliseconds. The table job is the last
section of core/biolang_code: keep some rows, add a column, and take a mean for
each of four groups.

| table job | rows | SDK methods | BioLang code |
|---|---:|---:|---:|
| Python | 1,000 | 2.9 | 3.1 |
| Python | 100,000 | 254 | 291 |
| Python | 1,000,000 | 3012 | 3346 |
| .NET | 1,000 | 4.8 | 3.2 |
| .NET | 100,000 | 275 | 276 |
| .NET | 1,000,000 | 2653 | 2946 |
| Go | 1,000 | 4.1 | 3.1 |
| Go | 100,000 | 360 | 303 |
| Go | 1,000,000 | 3503 | 3093 |

The stream job is the single pass of core/streams over 20,000 reads.

| stream job | methods, a call for each figure of each read | methods, a call for each batch | BioLang code |
|---|---:|---:|---:|
| Python | 596 | 114 | 59 |
| .NET | 725 | 144 | 62 |

- For the table there is little between them, as most of the time goes into
  sending the rows, which both do. At
  1,000,000 rows the code was about 12% faster in Go, and about 11% slower in
  Python and .NET.
- For the stream, what costs is the number of calls. A method that takes a
  whole batch (`qc_report`) is about five times as fast as a call for each
  read. BioLang code is twice as fast again, because the reads never leave the
  engine.

So use methods, and give them whole tables and batches. Consider BioLang code
where a loop would call the engine once per row, or where data that the engine
reads from a file need not come out.

Measured on 2026-12-13 with `stress/timings/`: medians of five runs (three for
1,000,000 rows) after one that is not counted, and both ways checked to give the
same answer. Machine: Dell XPS 8950, Intel Core i9-12900K, 32 GB, Windows 11
x64. Build: the release build of BioLang 1.9.0 made by its "SDK builds" workflow
on 2026-12-12 (commit 5e8f7812), before the release itself; Python 3.13,
.NET 8, Go 1.27.

## Running

From the repository root:

```
./run-all.sh            # or: .\run-all.ps1
./run-all.sh --impl bl,biopython,bioconductor --sample formats/ -v
```

run-all:

1. runs every implementation of every sample;
2. compares each output with the expected file;
3. prints a table and writes it to `out/run-all.md`.

The table has one row per sample. It shows whether Biopython and Bioconductor
agree, and then, for each BioLang implementation, one of:

- **match**;
- **match within tolerance**, with the largest difference;
- **mismatch**;
- **known mismatch**, a BioLang bug listed in the catalogue;
- **n/a**.

How outputs are compared:

- The text between numbers must be identical.
- `3`, `3.0` and `3.000` count as equal.
- Two decimals count as equal when they differ by no more than the rounding of
  the less precise one, or by one part in a million.
- Whole numbers, such as counts and positions, must be equal.

Implementations whose tools are not installed are skipped.

To run one sample by hand, see the README in its language folder. Every
program is run from the repository root and reads `data/`.

## Results file

A full run writes `results/results.json`. A full run means no `--impl` and no
`--sample`. The results page on biolang.dev is built from this file. Apart from
`run_date`, it changes only when a result or a version changes.

```
{
  "run_date": "2026-12-11",
  "versions": {
    "bl": "1.9.0",
    "sdks": {"python": "1.9.0", "r": "1.9.0", "javascript": "1.9.0", "dotnet": "1.9.0",
             "go": "1.9.0", "dart": "1.9.0", "c": "1.9.0"},
    "references": {"Biopython": "1.87", "Bioconductor": "3.23", "Biostrings": "2.80.1",
                   "Python": "3.13.14", "R": "4.6.1"},
    "os": "Windows 11 x64"
  },
  "samples": [
    {
      "area": "formats",                  // sequences, formats, tables, stats, workflows,
                                          // visualization, singlecell or core
      "name": "vcf",                      // the sample's file name, with - for _
      "path": "catalogue/formats/vcf.json",
      "note": "VCF: SNPs, indels and multi-allelic sites, ...",
      "reference": "both",                // both, biopython, bioconductor or none
      "references_agree": true,           // null when there is one reference or none
      "results": {                        // the eight BioLang implementations
        "bl":     {"status": "mismatch", "finding": "catalogue/formats/vcf.json"},
        "python": {"status": "match-within-tolerance", "max_diff": "4.3e-05"},
        "c":      {"status": "not-applicable", "reason": "..."}
      }
    }
  ],
  "coverage": [
    {"category": "bio", "samples": ["basics", "fasta"]},
    {"category": "llm", "samples": []}
  ]
}
```

The `status` of an implementation is one of these:

- `match`
- `match-within-tolerance`: `max_diff` gives the largest numeric difference.
- `mismatch`: `finding` points to the catalogue entry that describes a known
  BioLang bug. If `finding` is absent, the mismatch is new.
- `not-applicable`: `reason` says why. When only some lines are not
  applicable, the status is `match` and `reason` says what was left out.
- `error`: the program failed or timed out, and `reason` says how.
- `not-run`: the program does not exist yet, or its tools are not installed.

The plots in the gallery are in `docs/gallery/<implementation>/`.

## Requirements

Each language folder's README says how to install its SDK from the package
registry, version 1.9.1:

| implementation | needs |
|---|---|
| [bl](bl/) | the `bl` command, from https://biolang.dev |
| [python](python/) | Python 3.9+, `pip install biolang==1.9.1 pandas` |
| [r](r/) | R 4.2+, the `biolang` package from R-universe |
| [javascript](javascript/) | Node.js 18+, `npm install` (the `biolang` package) |
| [dotnet](dotnet/) | .NET 8 SDK, the `BioLang` NuGet package |
| [go](go/) | Go 1.22+ with cgo, the Go module and the BioLang C library |
| [dart](dart/) | Dart 3.10+, `dart pub get` (its build hook fetches the engine) |
| [c](c/) | a C compiler and CMake, the `biolang-c` release archive |
| [biopython](biopython/) | Python with `pip install -r biopython/requirements.txt` |
| [bioconductor](bioconductor/) | R with the Bioconductor packages listed in [bioconductor/README.md](bioconductor/README.md) |

## Layout

The repository is organised by language: `python/`, `r/`, `go/` and so on. Each
folder is one ordinary project for its language: one `package.json`, one
`.csproj`, one `go.mod`, one `pubspec.yaml`, one CMake file. You can copy a
folder out and build it on its own.

Organising by sample instead would mean ten build setups inside every sample
folder. The cross-language view is the table above.

| path | what it holds |
|---|---|
| `<language>/<area>/<sample>` | one implementation |
| `expected/<area>/<sample>.txt` | the reference output |
| `catalogue/<area>/<sample>.json` | the description, builtins used, notes, known mismatches |
| `data/` | the inputs, with the scripts that generated them |
| `tools/run_samples.py` | the run-all runner |
| `tools/update_readme.py` | regenerates the tables in this file |
| `mobile/` | the Flutter, .NET MAUI and React Native apps, see [mobile/README.md](mobile/README.md) |
| `stress/` | the stress tests for the SDKs (not samples), see [stress/README.md](stress/README.md) |

[CONTRIBUTING.md](CONTRIBUTING.md) describes how to add a sample: the output
rules, and how the expected file is written from the references.

## Builtin coverage

BioLang groups its builtins into categories (`bl metadata`). For each category,
the table below shows how many of its builtins the samples use, and in which
samples.

<!-- coverage:start -->
| category | builtins | used | samples |
|---|---:|---:|---|
| bio | 333 | 112 | `core/biolang_code`, `core/errors_sessions`, `core/streams`, `formats/alignment_files`, `formats/big_fastq`, `formats/blast_protein`, `formats/databases`, `formats/fasta`, `formats/fastq`, `formats/fastq_qc`, `formats/genbank_alignments`, `formats/intervals`, `formats/patient_variants`, `formats/sam`, `formats/vcf`, `sequences/alignment`, `sequences/apes`, `sequences/basics`, `sequences/haemoglobin`, `sequences/hello_genomics`, `sequences/hidden_patterns`, `sequences/kmers_motifs`, `sequences/protein`, `sequences/translation`, `singlecell/clusters`, `stats/copy_number`, `stats/populations`, `visualization/plots`, `workflows/airway`, `workflows/diff_expr`, `workflows/rnaseq_models`, `workflows/shrunken_changes`, `workflows/steroid_genes`, `workflows/structures`, `workflows/trees`, `workflows/tumor`, `workflows/variant_annotation` |
| stats | 214 | 45 | `core/biolang_code`, `core/provenance`, `core/streams`, `formats/alignment_files`, `formats/fastq`, `formats/fastq_qc`, `formats/intervals`, `formats/patient_variants`, `singlecell/cell_files`, `singlecell/qc_normalize`, `stats/correlation_regression`, `stats/descriptive`, `stats/mixed_models`, `stats/multivariate`, `stats/survival`, `stats/tests`, `stats/trial`, `tables/gene_table`, `tables/joins_pivot_missing`, `tables/verbs`, `visualization/plots`, `visualization/steroid_plots`, `workflows/airway`, `workflows/diff_expr`, `workflows/pathways`, `workflows/rnaseq_models`, `workflows/shrunken_changes`, `workflows/steroid_genes` |
| table | 100 | 32 | `core/biolang_code`, `formats/alignment_files`, `formats/blast_protein`, `formats/fasta`, `formats/fastq`, `formats/genbank_alignments`, `formats/intervals`, `formats/mass_spectra`, `formats/patient_variants`, `formats/sam`, `formats/vcf`, `sequences/haemoglobin`, `singlecell/cell_files`, `singlecell/clusters`, `singlecell/qc_normalize`, `stats/correlation_regression`, `stats/mixed_models`, `stats/multivariate`, `stats/trial`, `tables/gene_table`, `tables/joins_pivot_missing`, `tables/verbs`, `visualization/plots`, `visualization/steroid_plots`, `workflows/airway`, `workflows/diff_expr`, `workflows/gene_set_scores`, `workflows/graphs`, `workflows/pathways`, `workflows/rnaseq_models`, `workflows/shrunken_changes`, `workflows/steroid_genes`, `workflows/tumor`, `workflows/variant_annotation` |
| api | 91 | 14 | `formats/database_lookups`, `formats/databases` |
| plot | 69 | 9 | `sequences/apes`, `stats/survival`, `visualization/plots`, `visualization/steroid_plots` |
| singlecell | 59 | 9 | `singlecell/cell_files`, `singlecell/clusters`, `singlecell/qc_normalize` |
| matrix | 35 | 12 | `singlecell/cell_files`, `singlecell/clusters`, `singlecell/qc_normalize`, `stats/multivariate`, `workflows/trees` |
| data | 33 | 14 | `core/utilities`, `workflows/graphs` |
| list | 33 | 19 | `core/biolang_code`, `core/provenance`, `core/streams`, `core/text_files`, `core/utilities`, `formats/alignment_files`, `formats/blast_protein`, `formats/database_lookups`, `formats/fasta`, `formats/fastq`, `formats/genbank_alignments`, `formats/intervals`, `formats/mass_spectra`, `formats/sam`, `formats/vcf`, `sequences/haemoglobin`, `sequences/hello_genomics`, `sequences/hidden_patterns`, `sequences/kmers_motifs`, `sequences/protein`, `sequences/translation`, `singlecell/cell_files`, `singlecell/clusters`, `singlecell/qc_normalize`, `stats/multivariate`, `stats/survival`, `stats/tests`, `tables/gene_table`, `visualization/plots`, `workflows/airway`, `workflows/rnaseq_models`, `workflows/shrunken_changes`, `workflows/structures`, `workflows/trees`, `workflows/tumor` |
| math | 33 | 13 | `core/errors_sessions`, `core/utilities`, `formats/alignment_files`, `formats/blast_protein`, `formats/intervals`, `formats/mass_spectra`, `singlecell/clusters`, `singlecell/qc_normalize`, `stats/correlation_regression`, `stats/descriptive`, `stats/mixed_models`, `stats/multivariate`, `tables/gene_table`, `visualization/plots`, `workflows/airway`, `workflows/rnaseq_models`, `workflows/structures` |
| core | 32 | 9 | `core/biolang_code`, `core/errors_sessions`, `core/provenance`, `core/streams`, `core/text_files`, `core/utilities`, `formats/alignment_files`, `formats/blast_protein`, `formats/database_lookups`, `formats/fasta`, `formats/fastq`, `formats/genbank_alignments`, `formats/intervals`, `formats/mass_spectra`, `formats/sam`, `formats/vcf`, `sequences/alignment`, `sequences/basics`, `sequences/hello_genomics`, `sequences/hidden_patterns`, `sequences/kmers_motifs`, `sequences/protein`, `sequences/translation`, `singlecell/cell_files`, `singlecell/clusters`, `singlecell/qc_normalize`, `stats/copy_number`, `stats/correlation_regression`, `stats/descriptive`, `stats/mixed_models`, `stats/multivariate`, `stats/populations`, `stats/survival`, `stats/tests`, `tables/joins_pivot_missing`, `tables/verbs`, `visualization/plots`, `workflows/airway`, `workflows/diff_expr`, `workflows/enrichment`, `workflows/gene_set_scores`, `workflows/rnaseq_models`, `workflows/shrunken_changes`, `workflows/structures`, `workflows/trees`, `workflows/tumor`, `workflows/variant_annotation` |
| hof | 32 | 8 | `core/biolang_code`, `core/errors_sessions`, `core/provenance`, `core/streams`, `core/text_files`, `core/utilities`, `formats/alignment_files`, `formats/blast_protein`, `formats/fasta`, `formats/fastq`, `formats/genbank_alignments`, `formats/intervals`, `formats/mass_spectra`, `formats/sam`, `formats/vcf`, `sequences/hidden_patterns`, `sequences/kmers_motifs`, `sequences/protein`, `sequences/translation`, `singlecell/cell_files`, `singlecell/clusters`, `singlecell/qc_normalize`, `stats/copy_number`, `stats/correlation_regression`, `stats/descriptive`, `stats/mixed_models`, `stats/multivariate`, `stats/survival`, `stats/tests`, `tables/joins_pivot_missing`, `tables/verbs`, `visualization/plots`, `workflows/airway`, `workflows/diff_expr`, `workflows/enrichment`, `workflows/gene_set_scores`, `workflows/rnaseq_models`, `workflows/shrunken_changes`, `workflows/structures`, `workflows/tumor`, `workflows/variant_annotation` |
| fs | 31 | 9 | `core/text_files`, `formats/fasta`, `formats/fastq`, `formats/genbank_alignments`, `singlecell/qc_normalize`, `stats/copy_number`, `visualization/plots`, `workflows/enrichment`, `workflows/trees` |
| type | 30 | 8 | `core/utilities`, `sequences/protein`, `tables/joins_pivot_missing` |
| coord | 26 | 7 | `core/biolang_code`, `core/utilities`, `formats/intervals`, `workflows/variant_annotation` |
| string | 26 | 12 | `core/text_files`, `core/utilities`, `formats/blast_protein`, `formats/database_lookups`, `formats/genbank_alignments`, `formats/mass_spectra`, `sequences/haemoglobin`, `sequences/hidden_patterns`, `sequences/protein`, `singlecell/qc_normalize`, `stats/multivariate`, `workflows/diff_expr`, `workflows/gene_set_scores`, `workflows/trees`, `workflows/variant_annotation` |
| text | 20 | 12 | `core/provenance`, `core/text_files`, `core/utilities` |
| transfer | 20 | 0 | not covered: downloads and uploads files (HTTP, FTP, S3): needs the network |
| container | 14 | 0 | not covered: runs tools in Docker or Singularity containers: needs those installed |
| enrich | 12 | 3 | `workflows/enrichment`, `workflows/gene_set_scores`, `workflows/pathways` |
| kmer | 12 | 2 | `sequences/kmers_motifs` |
| datetime | 11 | 5 | `core/utilities` |
| hash | 11 | 4 | `core/utilities` |
| stream | 10 | 4 | `core/streams`, `core/utilities`, `formats/big_fastq`, `singlecell/clusters`, `stats/copy_number` |
| sparse | 8 | 5 | `singlecell/cell_files`, `singlecell/qc_normalize`, `stats/multivariate` |
| provenance | 7 | 5 | `core/provenance` |
| clinical | 6 | 2 | `core/utilities` |
| map | 5 | 3 | `core/provenance`, `core/utilities`, `sequences/kmers_motifs`, `sequences/protein`, `sequences/translation`, `workflows/enrichment` |
| llm | 3 | 0 | not covered: calls a language-model provider: needs an API key |

377 of 1316 builtins are used by at least one sample. The catalogue entry of each sample lists the builtins it uses.
<!-- coverage:end -->

## Plots

`visualization/plots` prints the data behind each plot, and that output is
compared like any other. Each implementation also draws the plots into
`out/<implementation>/visualization/`. Here they are side by side:

<!-- gallery:start -->
| | bl (BioLang plot builtins, SVG) | Biopython (matplotlib) | Bioconductor (ggplot2) |
|---|---|---|---|
| histogram | <img src="docs/gallery/bl/histogram.svg" width="260" alt="histogram, bl (BioLang plot builtins, SVG)"> | <img src="docs/gallery/biopython/histogram.png" width="260" alt="histogram, Biopython (matplotlib)"> | <img src="docs/gallery/bioconductor/histogram.png" width="260" alt="histogram, Bioconductor (ggplot2)"> |
| boxplot | <img src="docs/gallery/bl/boxplot.svg" width="260" alt="boxplot, bl (BioLang plot builtins, SVG)"> | <img src="docs/gallery/biopython/boxplot.png" width="260" alt="boxplot, Biopython (matplotlib)"> | <img src="docs/gallery/bioconductor/boxplot.png" width="260" alt="boxplot, Bioconductor (ggplot2)"> |
| scatter | <img src="docs/gallery/bl/scatter.svg" width="260" alt="scatter, bl (BioLang plot builtins, SVG)"> | <img src="docs/gallery/biopython/scatter.png" width="260" alt="scatter, Biopython (matplotlib)"> | <img src="docs/gallery/bioconductor/scatter.png" width="260" alt="scatter, Bioconductor (ggplot2)"> |
| heatmap | <img src="docs/gallery/bl/heatmap.svg" width="260" alt="heatmap, bl (BioLang plot builtins, SVG)"> | <img src="docs/gallery/biopython/heatmap.png" width="260" alt="heatmap, Biopython (matplotlib)"> | <img src="docs/gallery/bioconductor/heatmap.png" width="260" alt="heatmap, Bioconductor (ggplot2)"> |
<!-- gallery:end -->

## Testing a local build

To test an unreleased engine, point each
language at local packages instead of the registries:

| implementation | how to use a local package |
|---|---|
| Python | install a locally built wheel into a virtual environment, and set `PYTHON` to its interpreter |
| R | install the package into a private library, and set `R_LIBS` |
| JavaScript | `npm install --no-save <path to the package folder>` in `javascript/` |
| .NET | a folder holding the `.nupkg`, given to run-all as `BIOLANG_NUGET_SOURCE` |
| Go | a `go.work` that uses a checkout's `sdk/go`, with `BIOLANG_LIBRARY` set to the built library |
| Dart | a `pubspec_overrides.yaml` that points `biolang` at a checkout's `sdk/dart` |
| C | `BIOLANG_C_DIR` set to a folder with `include/biolang.h` and `lib/` |

The language READMEs give the details.

## Continuous integration

[`.github/workflows/samples.yml`](.github/workflows/samples.yml) runs run-all
on Linux x64, macOS (Apple silicon) and Windows x64, every Monday and when
started by hand. It installs everything the way the language READMEs say:
`bl` from the GitHub release, each SDK from its registry, Biopython from PyPI
and the Bioconductor and CRAN packages from their repositories.

When a registry does not have the version under test yet, that SDK comes
from the files the GitHub release carries, or else is built from the
release's sources. The job summary lists which way each one was installed.
Started by hand, the workflow takes:

- `biolang_version`: the version to test (default: the latest release);
- `biolang_ref`: a branch, tag or commit of oriclabs/biolang to build
  everything from instead, for testing an unreleased engine.

A run fails when an output differs and the catalogue does not list that as a
known BioLang bug, when Biopython and Bioconductor disagree, or when an
implementation could not run at all ([`tools/ci_check.py`](tools/ci_check.py)).
Each platform's `results/results.json` and `out/` are kept as the run's
artifacts.

## Licence

MIT, see [LICENSE](LICENSE).

`data/airway_counts.tsv` and `data/airway_samples.tsv` come from the Bioconductor
package [airway](https://bioconductor.org/packages/airway) by Michael Love, which is
under the LGPL; [data/make_airway.R](data/make_airway.R) says how they were made.

`data/steroid_results.csv` was worked out from those counts, with gene symbols of the
[HGNC](https://www.genenames.org/) (CC0);
[data/make_steroid_results.py](data/make_steroid_results.py) says how.
`data/steroid_levels.csv` has the levels of its first 20 genes in each sample, from the same script.

`data/p53_interactions.tsv` holds physical interactions of 19 human proteins from
[STRING](https://string-db.org/) 12.0 (CC BY 4.0).

`data/reactome.gmt` is the pathway file of [Reactome](https://reactome.org/) version 98
(CC0), unchanged.

`data/haemoglobin.fasta` holds the entries P69905, P68871 and P02088 of
[UniProt](https://www.uniprot.org/), under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
