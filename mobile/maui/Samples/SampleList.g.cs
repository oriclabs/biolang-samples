// Written by mobile/tools/port_samples.py.
namespace BioLangSamples;

public static class SampleList
{
    /// <summary>Each bundled sample, by name, and the method that runs it.</summary>
    public static readonly IReadOnlyList<(string Name, Func<string> Run)> All =
    [
        ("sequences/hello_genomics", Sequences.HelloGenomics.Run),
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
        ("formats/genbank_alignments", Formats.GenbankAlignments.Run),
        ("formats/blast_protein", Formats.BlastProtein.Run),
        ("tables/verbs", Tables.Verbs.Run),
        ("tables/joins_pivot_missing", Tables.JoinsPivotMissing.Run),
        ("stats/descriptive", Stats.Descriptive.Run),
        ("stats/correlation_regression", Stats.CorrelationRegression.Run),
        ("stats/tests", Stats.Tests.Run),
        ("stats/multivariate", Stats.Multivariate.Run),
        ("workflows/diff_expr", Workflows.DiffExpr.Run),
        ("workflows/variant_annotation", Workflows.VariantAnnotation.Run),
        ("workflows/enrichment", Workflows.Enrichment.Run),
        ("workflows/rnaseq_models", Workflows.RnaseqModels.Run),
        ("workflows/structures", Workflows.Structures.Run),
        ("workflows/trees", Workflows.Trees.Run),
        ("workflows/graphs", Workflows.Graphs.Run),
        ("visualization/plots", Visualization.Plots.Run),
        ("visualization/steroid_plots", Visualization.SteroidPlots.Run),
        ("core/biolang_code", Core.BiolangCode.Run),
        ("core/errors_sessions", Core.ErrorsSessions.Run),
        ("core/streams", Core.Streams.Run),
        ("core/utilities", Core.Utilities.Run),
        ("core/text_files", Core.TextFiles.Run),
        ("singlecell/qc_normalize", Singlecell.QcNormalize.Run),
    ];

    /// <summary>The sample left on the screen for the picture of an unattended run.</summary>
    public const string Picture = "workflows/diff_expr";

    /// <summary>The pictures each drawing sample saves, under the sample folder.</summary>
    public static readonly IReadOnlyDictionary<string, string[]> Pictures = new Dictionary<string, string[]>
    {
        ["visualization/plots"] = ["out/dotnet/visualization/histogram.svg", "out/dotnet/visualization/boxplot.svg", "out/dotnet/visualization/scatter.svg", "out/dotnet/visualization/heatmap.svg"],
        ["visualization/steroid_plots"] = ["out/dotnet-histogram.svg", "out/dotnet-volcano.svg", "out/dotnet-heatmap.svg", "out/dotnet-boxplot.svg"],
    };

    /// <summary>The screens an unattended run shows after the list.</summary>
    public static readonly IReadOnlyList<(string Screen, string Sample)> Tour =
    [
        ("formats", "formats/fasta"),
        ("sequences", "sequences/translation"),
        ("tables", "tables/joins_pivot_missing"),
        ("stats", "stats/descriptive"),
        ("plots", "visualization/plots"),
        ("steroid", "visualization/steroid_plots"),
        ("graphs", "workflows/graphs"),
        ("enrichment", "workflows/enrichment"),
    ];
}
