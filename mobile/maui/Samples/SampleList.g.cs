// Written by mobile/tools/port_samples.py.
namespace BioLangSamples;

public static class SampleList
{
    /// <summary>Each bundled sample, by name, and the method that runs it.</summary>
    public static readonly IReadOnlyList<(string Name, Func<string> Run)> All =
    [
        ("sequences/basics", Sequences.Basics.Run),
        ("sequences/translation", Sequences.Translation.Run),
        ("sequences/kmers_motifs", Sequences.KmersMotifs.Run),
        ("sequences/protein", Sequences.Protein.Run),
        ("sequences/alignment", Sequences.Alignment.Run),
        ("formats/fasta", Formats.Fasta.Run),
        ("formats/fastq", Formats.Fastq.Run),
        ("formats/vcf", Formats.Vcf.Run),
        ("formats/intervals", Formats.Intervals.Run),
        ("formats/sam", Formats.Sam.Run),
        ("tables/verbs", Tables.Verbs.Run),
        ("tables/joins_pivot_missing", Tables.JoinsPivotMissing.Run),
        ("stats/descriptive", Stats.Descriptive.Run),
        ("stats/correlation_regression", Stats.CorrelationRegression.Run),
        ("stats/tests", Stats.Tests.Run),
        ("stats/multivariate", Stats.Multivariate.Run),
        ("workflows/diff_expr", Workflows.DiffExpr.Run),
        ("workflows/variant_annotation", Workflows.VariantAnnotation.Run),
        ("workflows/enrichment", Workflows.Enrichment.Run),
        ("visualization/plots", Visualization.Plots.Run),
        ("core/errors_sessions", Core.ErrorsSessions.Run),
        ("core/streams", Core.Streams.Run),
        ("core/utilities", Core.Utilities.Run),
        ("core/text_files", Core.TextFiles.Run),
        ("singlecell/qc_normalize", Singlecell.QcNormalize.Run),
    ];
}
