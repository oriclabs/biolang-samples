// Ported from dotnet/Formats/Vcf.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// VCF with the .NET SDK: read a small call set, count SNPs, indels and
// multi-allelic sites, filter on QUAL and the INFO field DP, and compute the
// transition / transversion ratio.
// read_vcf() gives Variant values, which stay in the session: .NET gets a
// handle to each, whose "fields" can be read here and which goes back to
// is_snp(), tstv_ratio() and the rest as it is.
// SNPs and indels are counted at biallelic sites; for Ti/Tv every ALT allele
// that is a single-base change counts once.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/vcf")]
public static class Vcf
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var calls = bl.ReadVcf(Repo("data", "sample_calls.vcf"));
        printed.WriteLine($"records: {calls.Count}");
        printed.WriteLine($"filter values: {Counts(bl.CountBy(calls, "filter"))}");
        // QUAL "." means the caller gave none.
        printed.WriteLine($"missing QUAL: {calls.Count(v => v!["fields"]!["qual"] is null)}");

        var biallelic = calls.Where(v => !bl.IsMultiallelic(v)).ToList();
        printed.WriteLine($"snps: {biallelic.Count(v => bl.IsSnp(v))}");
        printed.WriteLine($"indels: {biallelic.Count(v => bl.IsIndel(v))}");
        var multi = calls.Where(v => bl.IsMultiallelic(v)).Select(v => v!["fields"]!).ToList();
        printed.WriteLine($"multi-allelic: {multi.Count}");
        foreach (var v in multi)
        {
            var af = v["info"]!["AF"]!.AsArray().Select(x => Fixed((double)x!, 2));
            printed.WriteLine($"{v["chrom"]}:{v["pos"]} {v["ref"]}>{v["alt"]} AF={ListText(af)}");
        }

        // A missing QUAL is null, which the QUAL filter leaves out.
        var keptCalls = calls.Where(v => (double?)v!["fields"]!["qual"] >= 30 && (long)v["fields"]!["info"]!["DP"]! >= 10).ToList();
        var kept = Wire.From(keptCalls);
        printed.WriteLine($"QUAL >= 30 and DP >= 10: {keptCalls.Count}");
        printed.WriteLine($"kept: {string.Join(" ", keptCalls.Select(v => $"{v!["fields"]!["chrom"]}:{v["fields"]!["pos"]}"))}");
        printed.WriteLine($"kept per chromosome: {Counts(bl.CountBy(kept, "chrom"))}");

        var stats = bl.VariantStats(bl.ToTable(kept));
        printed.WriteLine($"kept transitions: {stats["transitions"]}");
        printed.WriteLine($"kept transversions: {stats["transversions"]}");
        printed.WriteLine($"kept ti/tv: {Fixed(bl.TstvRatio(kept), 4)}");
        printed.WriteLine($"all records ti/tv: {Fixed(bl.TstvRatio(calls), 4)}");
        return printed.ToString();
    }

    // count_by() gives {key, count} records; print them sorted by key.
    static string Counts(JsonNode? counts) => string.Join(", ", counts!.AsArray()
        .OrderBy(r => (string)r!["key"]!, StringComparer.Ordinal)
        .Select(r => $"{r!["key"]} {r["count"]}"));
}
