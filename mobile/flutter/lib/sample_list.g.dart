// Written by mobile/tools/port_samples.py.

import 'samples/sequences_hello_genomics.dart' as sequences_hello_genomics;
import 'samples/sequences_basics.dart' as sequences_basics;
import 'samples/sequences_translation.dart' as sequences_translation;
import 'samples/sequences_kmers_motifs.dart' as sequences_kmers_motifs;
import 'samples/sequences_protein.dart' as sequences_protein;
import 'samples/sequences_alignment.dart' as sequences_alignment;
import 'samples/formats_fasta.dart' as formats_fasta;
import 'samples/formats_fastq.dart' as formats_fastq;
import 'samples/formats_vcf.dart' as formats_vcf;
import 'samples/formats_intervals.dart' as formats_intervals;
import 'samples/formats_sam.dart' as formats_sam;
import 'samples/formats_genbank_alignments.dart' as formats_genbank_alignments;
import 'samples/formats_blast_protein.dart' as formats_blast_protein;
import 'samples/tables_verbs.dart' as tables_verbs;
import 'samples/tables_joins_pivot_missing.dart' as tables_joins_pivot_missing;
import 'samples/stats_descriptive.dart' as stats_descriptive;
import 'samples/stats_correlation_regression.dart' as stats_correlation_regression;
import 'samples/stats_tests.dart' as stats_tests;
import 'samples/stats_multivariate.dart' as stats_multivariate;
import 'samples/workflows_diff_expr.dart' as workflows_diff_expr;
import 'samples/workflows_variant_annotation.dart' as workflows_variant_annotation;
import 'samples/workflows_enrichment.dart' as workflows_enrichment;
import 'samples/workflows_rnaseq_models.dart' as workflows_rnaseq_models;
import 'samples/workflows_structures.dart' as workflows_structures;
import 'samples/workflows_trees.dart' as workflows_trees;
import 'samples/workflows_graphs.dart' as workflows_graphs;
import 'samples/visualization_plots.dart' as visualization_plots;
import 'samples/visualization_steroid_plots.dart' as visualization_steroid_plots;
import 'samples/core_biolang_code.dart' as core_biolang_code;
import 'samples/core_errors_sessions.dart' as core_errors_sessions;
import 'samples/core_streams.dart' as core_streams;
import 'samples/core_utilities.dart' as core_utilities;
import 'samples/core_text_files.dart' as core_text_files;
import 'samples/singlecell_qc_normalize.dart' as singlecell_qc_normalize;

/// Each bundled sample, by name, and the function that runs it.
final Map<String, String Function()> sampleRunners = {
  'sequences/hello_genomics': sequences_hello_genomics.run,
  'sequences/basics': sequences_basics.run,
  'sequences/translation': sequences_translation.run,
  'sequences/kmers_motifs': sequences_kmers_motifs.run,
  'sequences/protein': sequences_protein.run,
  'sequences/alignment': sequences_alignment.run,
  'formats/fasta': formats_fasta.run,
  'formats/fastq': formats_fastq.run,
  'formats/vcf': formats_vcf.run,
  'formats/intervals': formats_intervals.run,
  'formats/sam': formats_sam.run,
  'formats/genbank_alignments': formats_genbank_alignments.run,
  'formats/blast_protein': formats_blast_protein.run,
  'tables/verbs': tables_verbs.run,
  'tables/joins_pivot_missing': tables_joins_pivot_missing.run,
  'stats/descriptive': stats_descriptive.run,
  'stats/correlation_regression': stats_correlation_regression.run,
  'stats/tests': stats_tests.run,
  'stats/multivariate': stats_multivariate.run,
  'workflows/diff_expr': workflows_diff_expr.run,
  'workflows/variant_annotation': workflows_variant_annotation.run,
  'workflows/enrichment': workflows_enrichment.run,
  'workflows/rnaseq_models': workflows_rnaseq_models.run,
  'workflows/structures': workflows_structures.run,
  'workflows/trees': workflows_trees.run,
  'workflows/graphs': workflows_graphs.run,
  'visualization/plots': visualization_plots.run,
  'visualization/steroid_plots': visualization_steroid_plots.run,
  'core/biolang_code': core_biolang_code.run,
  'core/errors_sessions': core_errors_sessions.run,
  'core/streams': core_streams.run,
  'core/utilities': core_utilities.run,
  'core/text_files': core_text_files.run,
  'singlecell/qc_normalize': singlecell_qc_normalize.run,
};

/// The sample left on the screen for the picture of an unattended run.
const pictureSample = 'workflows/diff_expr';

/// The pictures each drawing sample saves, under the sample folder.
const samplePictures = <String, List<String>>{
  'visualization/plots': ['out/dart/visualization/histogram.svg', 'out/dart/visualization/boxplot.svg', 'out/dart/visualization/scatter.svg', 'out/dart/visualization/heatmap.svg'],
  'visualization/steroid_plots': ['out/dart-histogram.svg', 'out/dart-volcano.svg', 'out/dart-heatmap.svg', 'out/dart-boxplot.svg'],
};

/// The screens an unattended run shows after the list, as (name, sample).
const tour = <(String, String)>[
  ('formats', 'formats/fasta'),
  ('sequences', 'sequences/translation'),
  ('tables', 'tables/joins_pivot_missing'),
  ('stats', 'stats/descriptive'),
  ('plots', 'visualization/plots'),
  ('steroid', 'visualization/steroid_plots'),
  ('graphs', 'workflows/graphs'),
  ('enrichment', 'workflows/enrichment'),
];
