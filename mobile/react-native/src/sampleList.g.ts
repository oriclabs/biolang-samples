// Written by mobile/tools/port_samples.py.

import { run as sequences_hello_genomics } from './samples/sequences_hello_genomics';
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
import { run as formats_genbank_alignments } from './samples/formats_genbank_alignments';
import { run as formats_blast_protein } from './samples/formats_blast_protein';
import { run as tables_verbs } from './samples/tables_verbs';
import { run as tables_joins_pivot_missing } from './samples/tables_joins_pivot_missing';
import { run as stats_descriptive } from './samples/stats_descriptive';
import { run as stats_correlation_regression } from './samples/stats_correlation_regression';
import { run as stats_tests } from './samples/stats_tests';
import { run as stats_multivariate } from './samples/stats_multivariate';
import { run as workflows_diff_expr } from './samples/workflows_diff_expr';
import { run as workflows_variant_annotation } from './samples/workflows_variant_annotation';
import { run as workflows_enrichment } from './samples/workflows_enrichment';
import { run as workflows_rnaseq_models } from './samples/workflows_rnaseq_models';
import { run as workflows_structures } from './samples/workflows_structures';
import { run as workflows_trees } from './samples/workflows_trees';
import { run as workflows_graphs } from './samples/workflows_graphs';
import { run as visualization_plots } from './samples/visualization_plots';
import { run as visualization_steroid_plots } from './samples/visualization_steroid_plots';
import { run as core_biolang_code } from './samples/core_biolang_code';
import { run as core_errors_sessions } from './samples/core_errors_sessions';
import { run as core_streams } from './samples/core_streams';
import { run as core_utilities } from './samples/core_utilities';
import { run as core_text_files } from './samples/core_text_files';
import { run as singlecell_qc_normalize } from './samples/singlecell_qc_normalize';

/** Each bundled sample, by name, and the function that runs it. */
export const sampleRunners: Record<string, () => Promise<string>> = {
  'sequences/hello_genomics': sequences_hello_genomics,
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
  'formats/genbank_alignments': formats_genbank_alignments,
  'formats/blast_protein': formats_blast_protein,
  'tables/verbs': tables_verbs,
  'tables/joins_pivot_missing': tables_joins_pivot_missing,
  'stats/descriptive': stats_descriptive,
  'stats/correlation_regression': stats_correlation_regression,
  'stats/tests': stats_tests,
  'stats/multivariate': stats_multivariate,
  'workflows/diff_expr': workflows_diff_expr,
  'workflows/variant_annotation': workflows_variant_annotation,
  'workflows/enrichment': workflows_enrichment,
  'workflows/rnaseq_models': workflows_rnaseq_models,
  'workflows/structures': workflows_structures,
  'workflows/trees': workflows_trees,
  'workflows/graphs': workflows_graphs,
  'visualization/plots': visualization_plots,
  'visualization/steroid_plots': visualization_steroid_plots,
  'core/biolang_code': core_biolang_code,
  'core/errors_sessions': core_errors_sessions,
  'core/streams': core_streams,
  'core/utilities': core_utilities,
  'core/text_files': core_text_files,
  'singlecell/qc_normalize': singlecell_qc_normalize,
};

/** The sample left on the screen for the picture of an unattended run. */
export const pictureSample = 'workflows/diff_expr';

/** The pictures each drawing sample saves, under the sample folder. */
export const samplePictures: Record<string, string[]> = {
  'visualization/plots': ['out/react-native/visualization/histogram.svg', 'out/react-native/visualization/boxplot.svg', 'out/react-native/visualization/scatter.svg', 'out/react-native/visualization/heatmap.svg'],
  'visualization/steroid_plots': ['out/javascript-histogram.svg', 'out/javascript-volcano.svg', 'out/javascript-heatmap.svg', 'out/javascript-boxplot.svg'],
};

/** The screens an unattended run shows after the list, as [name, sample]. */
export const tour: [string, string][] = [
  ['formats', 'formats/fasta'],
  ['sequences', 'sequences/translation'],
  ['tables', 'tables/joins_pivot_missing'],
  ['stats', 'stats/descriptive'],
  ['plots', 'visualization/plots'],
  ['steroid', 'visualization/steroid_plots'],
  ['graphs', 'workflows/graphs'],
  ['enrichment', 'workflows/enrichment'],
];
