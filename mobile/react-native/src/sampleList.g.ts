// Written by mobile/tools/port_samples.py.

import { run as sequences_basics } from './samples/sequences_basics';
import { run as sequences_translation } from './samples/sequences_translation';
import { run as sequences_kmers_motifs } from './samples/sequences_kmers_motifs';
import { run as sequences_protein } from './samples/sequences_protein';
import { run as sequences_alignment } from './samples/sequences_alignment';
import { run as formats_fasta } from './samples/formats_fasta';
import { run as formats_fastq } from './samples/formats_fastq';
import { run as formats_vcf } from './samples/formats_vcf';
import { run as formats_intervals } from './samples/formats_intervals';
import { run as formats_sam } from './samples/formats_sam';
import { run as tables_verbs } from './samples/tables_verbs';
import { run as tables_joins_pivot_missing } from './samples/tables_joins_pivot_missing';
import { run as stats_descriptive } from './samples/stats_descriptive';
import { run as stats_correlation_regression } from './samples/stats_correlation_regression';
import { run as stats_tests } from './samples/stats_tests';
import { run as stats_multivariate } from './samples/stats_multivariate';
import { run as workflows_diff_expr } from './samples/workflows_diff_expr';
import { run as workflows_variant_annotation } from './samples/workflows_variant_annotation';
import { run as workflows_enrichment } from './samples/workflows_enrichment';
import { run as visualization_plots } from './samples/visualization_plots';
import { run as core_errors_sessions } from './samples/core_errors_sessions';
import { run as core_streams } from './samples/core_streams';
import { run as core_utilities } from './samples/core_utilities';
import { run as core_text_files } from './samples/core_text_files';
import { run as singlecell_qc_normalize } from './samples/singlecell_qc_normalize';

/** Each bundled sample, by name, and the function that runs it. */
export const sampleRunners: Record<string, () => Promise<string>> = {
  'sequences/basics': sequences_basics,
  'sequences/translation': sequences_translation,
  'sequences/kmers_motifs': sequences_kmers_motifs,
  'sequences/protein': sequences_protein,
  'sequences/alignment': sequences_alignment,
  'formats/fasta': formats_fasta,
  'formats/fastq': formats_fastq,
  'formats/vcf': formats_vcf,
  'formats/intervals': formats_intervals,
  'formats/sam': formats_sam,
  'tables/verbs': tables_verbs,
  'tables/joins_pivot_missing': tables_joins_pivot_missing,
  'stats/descriptive': stats_descriptive,
  'stats/correlation_regression': stats_correlation_regression,
  'stats/tests': stats_tests,
  'stats/multivariate': stats_multivariate,
  'workflows/diff_expr': workflows_diff_expr,
  'workflows/variant_annotation': workflows_variant_annotation,
  'workflows/enrichment': workflows_enrichment,
  'visualization/plots': visualization_plots,
  'core/errors_sessions': core_errors_sessions,
  'core/streams': core_streams,
  'core/utilities': core_utilities,
  'core/text_files': core_text_files,
  'singlecell/qc_normalize': singlecell_qc_normalize,
};
