// Written by mobile/tools/port_samples.py.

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
import 'samples/tables_verbs.dart' as tables_verbs;
import 'samples/tables_joins_pivot_missing.dart' as tables_joins_pivot_missing;
import 'samples/stats_descriptive.dart' as stats_descriptive;
import 'samples/stats_correlation_regression.dart' as stats_correlation_regression;
import 'samples/stats_tests.dart' as stats_tests;
import 'samples/stats_multivariate.dart' as stats_multivariate;
import 'samples/workflows_diff_expr.dart' as workflows_diff_expr;
import 'samples/workflows_variant_annotation.dart' as workflows_variant_annotation;
import 'samples/workflows_enrichment.dart' as workflows_enrichment;
import 'samples/visualization_plots.dart' as visualization_plots;
import 'samples/core_errors_sessions.dart' as core_errors_sessions;
import 'samples/core_streams.dart' as core_streams;
import 'samples/core_utilities.dart' as core_utilities;
import 'samples/core_text_files.dart' as core_text_files;
import 'samples/singlecell_qc_normalize.dart' as singlecell_qc_normalize;

/// Each bundled sample, by name, and the function that runs it.
final Map<String, String Function()> sampleRunners = {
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
  'tables/verbs': tables_verbs.run,
  'tables/joins_pivot_missing': tables_joins_pivot_missing.run,
  'stats/descriptive': stats_descriptive.run,
  'stats/correlation_regression': stats_correlation_regression.run,
  'stats/tests': stats_tests.run,
  'stats/multivariate': stats_multivariate.run,
  'workflows/diff_expr': workflows_diff_expr.run,
  'workflows/variant_annotation': workflows_variant_annotation.run,
  'workflows/enrichment': workflows_enrichment.run,
  'visualization/plots': visualization_plots.run,
  'core/errors_sessions': core_errors_sessions.run,
  'core/streams': core_streams.run,
  'core/utilities': core_utilities.run,
  'core/text_files': core_text_files.run,
  'singlecell/qc_normalize': singlecell_qc_normalize.run,
};
